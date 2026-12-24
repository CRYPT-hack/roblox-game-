--!strict
local Signal = require("./Signal")
local Store = {}

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function blend(a: any, b: any, f: number)
	local arc = (b.heading_deg - a.heading_deg + 180) % 360 - 180
	return {
		x = lerp(a.pos.x, b.pos.x, f),
		z = lerp(a.pos.z, b.pos.z, f),
		heading_deg = (a.heading_deg + arc * f) % 360,
		u_sps = lerp(a.speed_sps, b.speed_sps, f),
		r_dps = lerp(a.yawRate_dps, b.yawRate_dps, f),
		rudder = lerp(a.rudder, b.rudder, f),
		throttle = lerp(a.throttle, b.throttle, f),
	}
end

local function hermite(a: any, b: any, f: number, dt: number)
	local p = blend(a, b, f)
	local g = 1 - f
	local u = f * g * g * dt * a.speed_sps
	local v = -g * f * f * dt * b.speed_sps
	local h = f * f * (3 - 2 * f)
	local first, last = math.rad(a.heading_deg), math.rad(b.heading_deg)
	p.x = lerp(a.pos.x, b.pos.x, h) + u * math.sin(first) + v * math.sin(last)
	p.z = lerp(a.pos.z, b.pos.z, h) - u * math.cos(first) - v * math.cos(last)
	return p
end

local function predict(ship: any, dt: number)
	local p = blend(ship, ship, 0)
	local turn = p.r_dps * dt
	local half = math.rad(turn * 0.5)
	local arcScale = if math.abs(half) < 1e-8 then 1 else math.sin(half) / half
	local distance = p.u_sps * dt * arcScale
	local mid = math.rad(p.heading_deg) + half
	p.x += math.sin(mid) * distance
	p.z -= math.cos(mid) * distance
	p.heading_deg = (p.heading_deg + turn) % 360
	return p
end

function Store.new(now: () -> number, tuning: any, initialWeather: any, version: string)
	local store = {
		ShipAdded = Signal.new(),
		ShipRemoved = Signal.new(),
		RouteChanged = Signal.new(),
		WeatherChanged = Signal.new(),
		MissionEvent = Signal.new(),
	}
	local major = version:match("^%d+")
	local seq, lastTime = -1, -math.huge
	local samples: { [string]: { { t: number, state: any } } } = {}
	local missing: { [string]: number } = {}
	local routes: { [string]: any } = {}
	local mission: any = { zones = {}, score = { BLUE = 0, RED = 0 }, controlledTeam = "BLUE" }
	local weather = initialWeather
	local weatherSeq, missionSeq = -1, -1

	function store:pushSnapshot(snapshot: any): boolean
		if type(snapshot.v) ~= "string" or string.match(snapshot.v, "^%d+") ~= major then
			print("WARN TideWatch: Update required")
			return false
		end
		if snapshot.seq <= seq or snapshot.serverTime < lastTime then
			return false
		end
		seq, lastTime = snapshot.seq, snapshot.serverTime
		local added, removed = {}, {}
		for id in samples do
			missing[id] += 1
		end
		for _, ship in snapshot.ships do
			local id = ship.id
			if not samples[id] then
				samples[id] = {}
				table.insert(added, id)
			end
			missing[id] = 0
			local history = samples[id]
			table.insert(history, { t = lastTime, state = ship })
			while #history > 2 and history[2].t <= lastTime - tuning.BUFFER_S do
				table.remove(history, 1)
			end
		end
		for id, count in missing do
			if count >= tuning.MISSING_SNAPSHOTS then
				samples[id], missing[id], routes[id] = nil, nil, nil
				table.insert(removed, id)
			end
		end
		for _, id in removed do
			store.ShipRemoved:Fire(id)
		end
		for _, id in added do
			store.ShipAdded:Fire(id)
		end
		return true
	end

	function store:pushRoute(route: any)
		local prev = routes[route.shipId]
		if prev and prev.routeVersion >= route.routeVersion then
			return
		end
		routes[route.shipId] = route
		store.RouteChanged:Fire(route)
	end
	function store:pushWeather(state: any)
		if state.seq <= weatherSeq then
			return
		end
		weather, weatherSeq = state, state.seq
		store.WeatherChanged:Fire(state)
	end
	function store:pushMission(event: any)
		if event.seq <= missionSeq then
			return
		end
		missionSeq = event.seq
		local kind, data = event.kind, event.data
		if kind == "MissionLoaded" then
			mission =
				{ loaded = data, zones = {}, score = { BLUE = 0, RED = 0 }, controlledTeam = mission.controlledTeam }
		elseif kind == "MissionStarted" then
			mission.started = data
		elseif kind == "MissionEnded" then
			mission.ended, mission.score = data, data.score
		elseif kind == "ZoneState" then
			mission.zones[data.zoneId] = data
		elseif kind == "Score" then
			mission.score = { BLUE = data.BLUE, RED = data.RED }
		end
		store.MissionEvent:Fire(event)
	end
	function store:hydrate(full: any)
		if full.v ~= version then
			return false
		end
		store:pushSnapshot(full.snapshot)
		for _, route in full.routes do
			store:pushRoute(route)
		end
		store:pushWeather(full.weather)
		if missionSeq <= (full.missionSeq or 0) then
			mission = full.mission
			missionSeq = full.missionSeq or 0
		end
		return true
	end
	function store:getShipIds(): { string }
		local ids = {}
		for id in samples do
			table.insert(ids, id)
		end
		table.sort(ids)
		return ids
	end
	function store:getLatest(id: string)
		local history = samples[id]
		return if history then history[#history].state else nil
	end
	function store:planarAt(id: string, t: number): typeof(blend(nil, nil, 0))?
		local history = samples[id]
		if not history then
			return nil
		end
		for i, entry in history do
			if t <= entry.t then
				if i == 1 then
					return blend(entry.state, entry.state, 0)
				end
				local prev = history[i - 1]
				return hermite(prev.state, entry.state, (t - prev.t) / (entry.t - prev.t), entry.t - prev.t)
			end
		end
		local last = history[#history]
		local dt = if now() - last.t > tuning.GAP_THRESHOLD_S
			then math.min(t - last.t, tuning.MAX_EXTRAPOLATION_S)
			else 0
		return predict(last.state, dt)
	end
	function store:getRoute(id: string)
		return routes[id]
	end
	function store:getWeather()
		return weather
	end
	function store:getMission()
		local state = table.clone(mission)
		state.missionTime = if mission.started then now() - mission.started.startServerTime else 0
		return state
	end
	function store:renderTime()
		return now() - tuning.INTERP_DELAY_S
	end
	function store:health()
		local gap = math.max(0, now() - lastTime)
		local frozen = gap >= tuning.INTERP_DELAY_S + tuning.MAX_EXTRAPOLATION_S
		return {
			lastSeq = seq,
			gap_s = gap,
			extrapolating = not frozen and gap > tuning.GAP_THRESHOLD_S,
			frozen = frozen,
		}
	end
	return store
end

return Store
