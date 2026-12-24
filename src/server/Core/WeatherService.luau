local Weather = {}
function Weather.at(sim)
	local config = sim.config.weather
	local elapsed = if sim.mission.started then sim.time - sim.mission.started.startServerTime else 0
	local timeline = config.timeline
	local intensity = timeline[1].I
	for i = 2, #timeline do
		local a, b = timeline[i - 1], timeline[i]
		if elapsed <= b.t then
			intensity = a.I + (b.I - a.I) * math.clamp((elapsed - a.t) / (b.t - a.t), 0, 1)
			break
		end
		intensity = b.I
	end
	return {
		v = sim.d.version,
		seq = sim.tick,
		serverTime = sim.time,
		intensity = intensity,
		windFrom_deg = config.windFrom_deg,
		windSpeed_mps = 20 * intensity,
		rain = intensity,
		visibility = 1 - 0.8 * intensity,
		timeline = timeline,
		straitClosesAt = sim.deadline,
	}
end
return Weather
