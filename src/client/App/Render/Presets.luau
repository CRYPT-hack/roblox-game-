--!strict
-- All hours are local lighting hours. The clock input is optional in 0.1.
local presets = {
	Dawn = {
		hour = 6.8,
		density = 0.245,
		haze = 1.16,
		glare = 0.24,
		decay = { 125, 109, 122 },
		air = { 223, 210, 196 },
		tint = { 255, 244, 232 },
		exposure = 0.10,
		saturation = -0.12,
		contrast = 0.075,
		ambient = { 88, 91, 111 },
	},
	Overcast = {
		hour = 14.2,
		density = 0.265,
		haze = 1.42,
		glare = 0.045,
		decay = { 90, 122, 146 },
		air = { 189, 213, 224 },
		tint = { 232, 246, 255 },
		exposure = 0.02,
		saturation = -0.15,
		contrast = 0.09,
		ambient = { 96, 110, 125 },
	},
	Storm = {
		hour = 16.9,
		density = 0.335,
		haze = 2.28,
		glare = 0.01,
		decay = { 69, 90, 118 },
		air = { 133, 156, 176 },
		tint = { 214, 231, 250 },
		exposure = -0.25,
		saturation = -0.22,
		contrast = 0.145,
		ambient = { 71, 89, 109 },
	},
	Night = {
		hour = 22.4,
		density = 0.235,
		haze = 1.05,
		glare = 0,
		decay = { 41, 60, 98 },
		air = { 87, 114, 154 },
		tint = { 189, 216, 255 },
		exposure = -0.32,
		saturation = -0.10,
		contrast = 0.115,
		ambient = { 73, 88, 123 },
	},
}
local function choose(intensity: number, hour: number?, override: string?): string
	if override and (presets :: { [string]: any })[override] then
		return override
	end
	if hour then
		local h = hour % 24
		if h < 5 or h >= 19.5 then
			return "Night"
		end
		if h < 8 and intensity < 0.65 then
			return "Dawn"
		end
	end
	return if intensity >= 0.65 then "Storm" else "Overcast"
end

local function clockDelta(current: number, goal: number): number
	return (goal - current + 12) % 24 - 12
end
return { values = presets, choose = choose, clockDelta = clockDelta }
