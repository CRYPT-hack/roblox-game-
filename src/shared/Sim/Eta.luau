-- Predict on a private planar copy. This includes the current autopilot's
-- turns and arrival radius. Run on route changes, never on the render loop.
local Eta = {}
function Eta.seconds(d, state, profile, points, speed, weather, limit)
	if #points == 0 then
		return 0
	end
	if speed == "Stop" then
		return math.huge
	end
	local p = table.clone(state)
	local index = 1
	local pose = d.pose.new(profile)
	local nextShift, slowUntil = 0, 0
	local params, last
	if profile.id == "HULL_84" and speed == "Cruise" and p.u_sps == 0 then
		p.heading_deg = d.units.dirToHeading(points[1].x - p.x, points[1].z - p.z)
		p.u_sps = profile.cruise_sps
		p.throttle = profile.cruise_sps / profile.maxSpeed_sps
	end
	local dt = d.tuning.SIM_DT_S
	for i = 1, math.ceil((limit or 600) / dt) do
		local t = i * dt
		local w = if type(weather) == "function" then weather(t) else weather
		local env = d.waves.envAt(w, d.map, p.x, p.z, p.heading_deg, w.serverTime)
		local active = speed
		if profile.id == "HULL_84" then
			if math.abs(pose.roll_deg) > 12 and env.exposure > 0.6 and t >= nextShift then
				nextShift, slowUntil = t + 60, t + 20
			end
			if t < slowUntil then
				active = "Slow"
			end
		end
		local c, nextIndex = d.pilot.step(p, points, index, active, profile)
		p = d.dynamics.step(p, c, env, profile, dt)
		if profile.id == "HULL_84" then
			if last ~= w then
				params = d.waves.paramsFor(w, d.map)
				last = w
			end
			d.pose.step(
				pose,
				profile,
				p,
				if type(weather) == "function" then w.serverTime else w.serverTime + t,
				params,
				dt
			)
		end
		index = nextIndex
		if index == 0 and p.u_sps < 2 * d.units.M_TO_STUDS then
			return t
		end
	end
	return math.huge
end
return table.freeze(Eta)
