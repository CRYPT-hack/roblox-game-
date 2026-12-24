local Registry = require("./ShipRegistry")
local Orders = require("./OrderService")
local Replication = require("./ReplicationService")
local Weather = require("./WeatherService")
local Sim = {}
Sim.__index = Sim
Sim.route = Replication.route
Sim.snapshot = Replication.snapshot
Sim.full = Replication.full
Sim.submit = Orders.submit

function Sim.new(d, epoch, options)
	local o = options or {}
	local self = setmetatable({
		d = d,
		epoch = epoch,
		tick = 0,
		time = epoch,
		acc = 0,
		dropped = 0,
		errors = 0,
		limits = {},
		config = o.config or d.mission,
		emit = o.emit or function() end,
		log = o.log or print,
		move = o.move,
		eventSeq = 0,
		mission = { score = { BLUE = 0, RED = 0 }, zones = {}, controlledTeam = "BLUE" },
	}, Sim)
	Registry.load(self)
	self.mission.started = { startServerTime = epoch }
	self.mission.loaded = {
		missionId = self.config.missionId,
		briefing = self.config.briefing,
		zones = self.config.zones,
		routes = self.config.routes,
		straitClosesAt = epoch + self.config.closesAt_s,
	}
	self.weather = Weather.at(self)
	return self
end

function Sim:controls(owner, ship)
	if owner == "AI" then
		return ship.team == "RED"
	end
	return ship.team == "BLUE"
end
function Sim:canOrder(_ship)
	return self.mission.ended == nil
end
function Sim:accepted(_ship, _owner) end

local function advanceShip(self, s, dt)
	local d = self.d
	local p = s.planar
	local env = d.waves.envAt(self.weather, d.map, p.x, p.z, p.heading_deg, self.time)
	local control, index = d.pilot.step(p, s.route, s.index, s.speed, s.profile)
	local nextState = d.dynamics.step(p, control, env, s.profile, dt)
	assert(
		math.abs(nextState.x) < math.huge
			and math.abs(nextState.z) < math.huge
			and math.abs(nextState.heading_deg) < math.huge,
		"nonfinite nav state"
	)
	s.planar = nextState
	if index > 0 then
		s.progress = d.routes.progress(nextState, s.line, index + 1)
	elseif s.index > 0 then
		s.progress = 1
		s.speed = "Stop"
	end
	s.index = index
	if self.lastWeather ~= self.weather then
		self.params = d.waves.paramsFor(self.weather, d.map)
		self.lastWeather = self.weather
	end
	local params = self.params
	d.pose.step(s.pose, s.profile, nextState, self.time, params, dt)
	if self.move then
		s.overlap = self.move(s)
	end
end

function Sim:step()
	local dt = self.d.tuning.SIM_DT_S
	self.tick += 1
	self.time = self.epoch + self.tick * dt
	for _, id in self.ids do
		local s = self.ships[id]
		if not s.destroyed then
			local ok, err = pcall(advanceShip, self, s, dt)
			if ok then
				s.lastGood = s.planar
			else
				self.errors += 1
				if self.errors == 1 or self.tick % 20 == 0 then
					self.log("WARN simulation", id, err)
				end
			end
		end
	end
	Replication.step(self)
end

function Sim:advance(frameDt)
	local dt = self.d.tuning.SIM_DT_S
	self.acc += frameDt
	local n = math.floor(self.acc / dt + 1e-9)
	self.acc = math.max(0, self.acc - n * dt)
	if n > 4 then
		self.dropped += n - 4
		self.epoch += (n - 4) * dt
		n = 4
	end
	for _ = 1, n do
		self:step()
	end
end
return Sim
