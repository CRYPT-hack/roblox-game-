local AI = {}
function AI.choose(sim, s)
	local best, utility, current, arrival = nil, -1, 0, nil
	for _, name in { "ALPHA", "BRAVO" } do
		local zone = sim.config.zones[name]
		local dest = zone.center
		local distance = math.sqrt((s.planar.x - dest.x) ^ 2 + (s.planar.z - dest.z) ^ 2)
		local eta = distance / s.profile.cruise_sps
		if not sim.d.routes.legClear(s.planar, dest, sim.d.map, s.profile.beam / 2) then
			continue
		end
		if eta > sim.deadline - sim.time then
			continue
		end
		local status = sim.mission.zones[name]
		local score = (if status and status.contested then 0.5 else 1) / (eta + 10)
		if name == sim.target then
			current = score
		end
		if score > utility then
			best, utility, arrival = name, score, sim.time + eta
		end
	end
	if not best or best == sim.target or utility < current * 1.2 or sim.time - (sim.lastSwitch or -math.huge) < 15 then
		return
	end
	local o = {
		v = sim.d.version,
		kind = "SetRoute",
		shipId = s.id,
		orderId = "AI-" .. tostring(sim.tick),
		issuedAt = sim.time,
		speed = "Cruise",
		waypoints = { sim.config.zones[best].center },
	}
	if sim:submit("AI", o).accepted then
		sim.target, sim.lastSwitch = best, sim.time
		table.insert(sim.decisions, { t = sim.time, arrival = arrival, target = best, utility = utility })
	end
end
return AI
