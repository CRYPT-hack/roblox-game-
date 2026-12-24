local Score = {}
function Score.add(sim, team, points, reason)
	local totals = sim.mission.score
	totals[team] += points
	sim:event("Score", { team = team, delta = points, reason = reason, BLUE = totals.BLUE, RED = totals.RED })
end
function Score.inside(p, zone)
	return (p.x - zone.center.x) ^ 2 + (p.z - zone.center.z) ^ 2 <= zone.radius ^ 2
end
function Score.zones(sim)
	for _, id in sim.ids do
		local s = sim.ships[id]
		s.flags = bit32.band(s.flags, bit32.bnot(16))
	end
	for id, zone in sim.config.zones do
		if id == "PORT" then
			continue
		end
		local team, contested = nil, false
		for _, key in sim.ids do
			local ship = sim.ships[key]
			if not ship.destroyed and Score.inside(ship.planar, zone) then
				ship.flags = bit32.bor(ship.flags, 16)
				if team and team ~= ship.team then
					contested = true
				end
				team = ship.team
			end
		end
		if contested then
			team = nil
		end
		local old = sim.mission.zones[id]
		if not old or old.holder ~= team or old.contested ~= contested then
			local state = { zoneId = id, holder = team, contested = contested, progress = if team then 1 else 0 }
			sim.mission.zones[id] = state
			sim:event("ZoneState", state)
		end
		if team then
			Score.add(sim, team, 1, id)
		end
	end
end
return Score
