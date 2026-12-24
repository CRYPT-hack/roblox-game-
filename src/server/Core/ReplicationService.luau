local Registry = require("./ShipRegistry")
local Replication = {}
function Replication.route(sim, s)
	return {
		v = sim.d.version,
		shipId = s.id,
		routeVersion = s.version,
		waypoints = s.route,
		speed = s.speed,
		serverTime = sim.time,
	}
end
function Replication.snapshot(sim)
	local ships = {}
	for _, id in sim.ids do
		local s = sim.ships[id]
		if not s.destroyed then
			table.insert(ships, Registry.state(s))
		end
	end
	return { v = sim.d.version, seq = sim.tick, serverTime = sim.time, ships = ships }
end
function Replication.full(sim)
	local routes = {}
	for _, id in sim.ids do
		local s = sim.ships[id]
		if not s.destroyed then
			routes[id] = sim:route(s)
		end
	end
	local mission = table.clone(sim.mission)
	mission.score = table.clone(mission.score)
	mission.zones = table.clone(mission.zones)
	return {
		v = sim.d.version,
		snapshot = Replication.snapshot(sim),
		routes = routes,
		weather = sim.weather,
		mission = mission,
		missionSeq = sim.eventSeq,
	}
end
function Replication.step(sim)
	if sim.tick % (sim.d.tuning.SIM_HZ / sim.d.tuning.SNAPSHOT_HZ) == 0 then
		sim.emit("StateSnapshot", Replication.snapshot(sim))
	end
end
return Replication
