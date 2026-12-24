local Pattern = {}
function Pattern.values(weather, time, tier, distance)
	local rain = math.clamp(weather.rain or weather.intensity, 0, 1)
	local fog = math.clamp(1 - (weather.visibility or (1 - 0.8 * weather.intensity)), 0, 1)
	local pulse = math.max(0, 1 - (time % 23) / 0.34) ^ 2 * math.clamp((weather.intensity - 0.73) / 0.27, 0, 1)
	local sheet = math.min(100, (18 + tier * 19) * rain)
	local splash = rain * math.clamp(1.5 - distance / 950, 0, 1) * tier * 7
	return sheet, splash, fog * tier, pulse
end
return Pattern
