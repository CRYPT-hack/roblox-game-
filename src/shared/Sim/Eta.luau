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
	local dt = d.tuning.SIM_DT_S
	for i = 1, math.ceil((limit or 600) / dt) do
		local t = i * dt
		local w = if type(weather) == "function" then weather(t) else weather
		local env = d.waves.envAt(w, d.map, p.x, p.z, p.heading_deg, w.serverTime)
		local c, nextIndex = d.pilot.step(p, points, index, speed, profile)
		p = d.dynamics.step(p, c, env, profile, dt)
		index = nextIndex
		if index == 0 and p.u_sps < 2 * d.units.M_TO_STUDS then
			return t
		end
	end
	return math.huge
end
return table.freeze(Eta)
