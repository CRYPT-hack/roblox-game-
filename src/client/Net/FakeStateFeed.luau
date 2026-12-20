--!strict
-- No engine dependencies. The adapter drives advance on Heartbeat. Tests supply
-- the same clock to the store, the synthetic stream and the local order queue.
local Store = require("./ClientStateStore")
local OrderClient = require("./OrderClient")

local Core = {}
local ECHO_S = 0.15

local function destinations(points: any)
	local out = {}
	for i = 2, #points do
		table.insert(out, points[i])
	end
	return out
end

local function track(id: string, mission: any, epoch: number)
	local spawn = mission.spawns[id]
	local circle = id == "C02"
	return {
		id = id,
		spawn = spawn,
		at = epoch,
		pos = spawn.pos,
		heading = spawn.heading_deg,
		path = if circle then { spawn.pos } else mission.routes.LEE,
		index = 2,
		version = if circle then 0 else 1,
		speed = "Cruise",
		holding = false,
		circle = circle,
		angle = 0,
	}
end

-- Move up to the next tick or order deadline. Never mutate previously published positions.
local function move(s: any, t: number, d: any)
	local dt = t - s.at
	s.at = t
	local speed = d.classes[s.spawn.class].speeds_sps[s.speed]
	local distance = dt * speed
	local yaw = 0
	if s.circle then
		local center = d.mission.spawns.M08.pos
		local radius = s.spawn.pos.x - center.x
		s.angle += distance / radius
		s.pos = { x = center.x + radius * math.cos(s.angle), z = center.z + radius * math.sin(s.angle) }
		s.heading = d.units.wrapDeg(180 + math.deg(s.angle))
		yaw = math.deg(speed / radius)
	else
		while s.index <= #s.path do
			local nextPoint = s.path[s.index]
			local dx, dz = nextPoint.x - s.pos.x, nextPoint.z - s.pos.z
			local length = math.sqrt(dx * dx + dz * dz)
			if length > 0 then
				s.heading = d.units.dirToHeading(dx, dz)
			end
			if distance < length then
				s.pos = { x = s.pos.x + distance * dx / length, z = s.pos.z + distance * dz / length }
				break
			end
			distance -= length
			s.pos = nextPoint
			s.index += 1
		end
		if s.index > #s.path then
			speed = 0
		end
	end
	return speed, yaw
end

local function sample(s: any, t: number, d: any)
	local speed, yaw = move(s, t, d)
	local speeds = d.classes[s.spawn.class].speeds_sps
	return {
		id = s.id,
		team = s.spawn.team,
		class = s.spawn.class,
		pos = s.pos,
		heading_deg = s.heading,
		speed_sps = speed,
		yawRate_dps = yaw,
		rudder = 0,
		throttle = speed / (speeds.Flank or speeds.Cruise),
		speedSetting = s.speed,
		routeVersion = s.version,
		wpIndex = if s.index <= #s.path then s.index - 1 else 0,
		routeProgress = d.route.progress(s.pos, s.path, s.index),
		flags = if s.holding then d.flags.Holding else 0,
		cargo = 100,
	}
end

local function apply(s: any, order: any, t: number, d: any): string
	if not s then
		return "E_UNKNOWN_SHIP"
	end
	if order.speed and not d.classes[s.spawn.class].speeds_sps[order.speed] then
		return "E_SPEED_NOT_ALLOWED"
	end
	if order.kind == "SetRoute" then
		local b = d.map.bounds
		for _, p in order.waypoints do
			if p.x < b.minX or p.x > b.maxX or p.z < b.minZ or p.z > b.maxZ then
				return "E_OUT_OF_BOUNDS"
			end
		end
	end
	move(s, t, d)
	if order.kind == "SetRoute" then
		local prev = s.pos
		for _, p in order.waypoints do
			if not d.route.legClear(prev, p, d.map, 0) then
				return "E_LAND"
			end
			prev = p
		end
		s.path = { s.pos }
		for _, point in order.waypoints do
			table.insert(s.path, point)
		end
		s.index, s.circle = 2, false
	elseif order.kind == "ClearRoute" then
		s.path, s.index, s.circle = { s.pos }, 2, false
	end
	s.holding = order.kind == "Hold"
	s.speed = order.speed or "Stop"
	s.version += 1
	return "OK"
end

function Core.new(d: any, now: () -> number, userId: number)
	local epoch = now()
	local store = Store.new(now, d.tuning, d.calm, d.version)
	local mission = d.mission
	local ships: { [string]: any } = { M08 = track("M08", mission, epoch), C02 = track("C02", mission, epoch) }
	local queue: { any } = {}
	local orders = OrderClient.new(d.version, now, userId, function(raw)
		local order, code = d.schema.parse(raw)
		table.insert(
			queue,
			{ at = now() + ECHO_S, order = order, code = code, orderId = raw.orderId, shipId = raw.shipId }
		)
	end)
	local function publishRoute(s: any, t: number)
		store:pushRoute({
			v = d.version,
			shipId = s.id,
			routeVersion = s.version,
			waypoints = destinations(s.path),
			speed = s.speed,
			serverTime = t,
		})
	end
	local function echo(request: any)
		local s = ships[request.shipId]
		local code = request.code
		if request.order then
			code = apply(s, request.order, request.at, d)
		end
		if code == "OK" then
			publishRoute(s, request.at)
		end
		orders:receive({
			v = d.version,
			orderId = request.orderId,
			shipId = request.shipId,
			accepted = code == "OK",
			code = code,
			routeVersion = if s then s.version else 0,
			serverTime = request.at,
		})
	end

	local closes = epoch + mission.closesAt_s
	store:pushMission({
		v = d.version,
		seq = 1,
		serverTime = epoch,
		kind = "MissionLoaded",
		data = {
			missionId = mission.missionId,
			briefing = mission.briefing,
			zones = mission.zones,
			straitClosesAt = closes,
			routes = { LEE = destinations(mission.routes.LEE), NARROWS = destinations(mission.routes.NARROWS) },
		},
	})
	store:pushMission({
		v = d.version,
		seq = 2,
		serverTime = epoch,
		kind = "MissionStarted",
		data = {
			startServerTime = epoch,
		},
	})
	publishRoute(ships.M08, epoch)

	local hz = d.tuning.SNAPSHOT_HZ
	local tickIndex = 0
	local function publish(t: number)
		if tickIndex % (hz * d.tuning.WEATHER_INTERVAL_S) == 0 then
			local timeline = mission.weather.timeline
			local a, b = timeline[2], timeline[3]
			local factor = math.clamp((t - epoch - a.t) / (b.t - a.t), 0, 1)
			local intensity = a.I + (b.I - a.I) * factor
			store:pushWeather({
				v = d.version,
				seq = tickIndex + 1,
				serverTime = t,
				intensity = intensity,
				windFrom_deg = mission.weather.windFrom_deg,
				windSpeed_mps = 20 * intensity,
				rain = intensity,
				visibility = 1 - 0.8 * intensity,
				timeline = timeline,
				straitClosesAt = closes,
			})
		end
		store:pushSnapshot({
			v = d.version,
			seq = tickIndex + 1,
			serverTime = t,
			ships = { sample(ships.M08, t, d), sample(ships.C02, t, d) },
		})
	end
	local function advance()
		local t = now()
		-- Tick times are absolute. Process replies between ticks in time order.
		while true do
			local nextTick = epoch + tickIndex / hz
			if queue[1] and queue[1].at <= math.min(t, nextTick) then
				echo(table.remove(queue, 1))
			elseif nextTick <= t then
				publish(nextTick)
				tickIndex += 1
			else
				break
			end
		end
	end
	advance()
	return { store = store, orderClient = orders, advance = advance }
end

local function new(d: any, now: () -> number, userId: number)
	local core = Core.new(d, now, userId)
	return core.store, core.orderClient, core.advance
end

return { Core = Core, new = new }
