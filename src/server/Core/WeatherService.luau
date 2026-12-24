local Weather = {}
function Weather.at(sim)
	return {
		v = sim.d.version,
		seq = sim.tick,
		serverTime = sim.time,
		intensity = 0.15,
		windFrom_deg = 90,
		windSpeed_mps = 3,
		rain = 0,
		visibility = 1,
		timeline = sim.config.weather.timeline,
		straitClosesAt = sim.epoch + sim.config.closesAt_s,
	}
end
return Weather
