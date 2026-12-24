local Registry = {}
function Registry.load(sim)
	sim.ids, sim.ships = {}, {}
	for id, spawn in sim.config.spawns do
		local profile = sim.d.hulls.get(sim.d.classes[spawn.class].hull)
		local planar = {
			x = spawn.pos.x,
			z = spawn.pos.z,
			heading_deg = spawn.heading_deg,
			u_sps = 0,
			r_dps = 0,
			rudder = 0,
			throttle = 0,
		}
		sim.ships[id] = {
			id = id,
			class = spawn.class,
			team = spawn.team,
			profile = profile,
			planar = planar,
			lastGood = planar,
			pose = sim.d.pose.new(profile),
			speed = "Stop",
			route = {},
			line = {},
			version = 0,
			index = 0,
			progress = 0,
			flags = 0,
			cargo = if id == "M08" then 100 else 0,
		}
		table.insert(sim.ids, id)
	end
	table.sort(sim.ids)
end
function Registry.order(ship, o)
	if o.kind == "SetRoute" or o.kind == "ClearRoute" then
		ship.route = o.waypoints or {}
		ship.line = { { x = ship.planar.x, z = ship.planar.z } }
		for _, p in ship.route do
			table.insert(ship.line, p)
		end
		ship.index = if #ship.route > 0 then 1 else 0
		ship.progress = 0
	end
	ship.speed = o.speed or "Stop"
	ship.holding = o.kind == "Hold" or ship.speed == "Stop"
	ship.version += 1
end
function Registry.state(s)
	local p = s.planar or s.lastGood
	return {
		id = s.id,
		class = s.class,
		team = s.team,
		pos = { x = p.x, z = p.z },
		heading_deg = p.heading_deg,
		speed_sps = p.u_sps,
		yawRate_dps = p.r_dps,
		rudder = p.rudder,
		throttle = p.throttle,
		speedSetting = s.speed,
		routeVersion = s.version,
		wpIndex = s.index,
		routeProgress = s.progress,
		flags = if s.holding then bit32.bor(s.flags, 32) else s.flags,
		cargo = s.cargo,
	}
end
return Registry
