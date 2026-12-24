local Pool = require("./Pool")
local Presets = require("./Presets")
local available, lighting = pcall(game.GetService, game, "Lighting")
local LookController = {}

local function remember(object, keys)
	local old = {}
	for _, k in keys do
		old[k] = object[k]
	end
	return function()
		for k, v in old do
			object[k] = v
		end
	end
end

function LookController.new()
	-- The baseline offline client has no lighting service.
	if not available or not lighting then
		return nil
	end
	local restore = remember(lighting, {
		"Ambient",
		"OutdoorAmbient",
		"ExposureCompensation",
		"ShadowSoftness",
		"GlobalShadows",
		"ClockTime",
		"EnvironmentDiffuseScale",
		"EnvironmentSpecularScale",
	})
	local created = {}
	local function add(class)
		local effect, pool = Pool.instance(class, "lighting")
		effect.Name = "Tidewatch" .. class
		effect.Parent = lighting
		table.insert(created, { effect, pool })
		return effect
	end
	local air = lighting:FindFirstChildOfClass("Atmosphere") or add("Atmosphere")
	local restoreAir = remember(air, { "Density", "Haze", "Glare", "Color", "Decay", "Offset" })
	air.Offset = 0.13
	local grade = add("ColorCorrectionEffect")
	local bloom = add("BloomEffect")
	bloom.Size, bloom.Threshold = 24, 1.45
	local rays = add("SunRaysEffect")
	rays.Enabled = false
	local lens = add("DepthOfFieldEffect")
	lens.Enabled = false
	lens.NearIntensity, lens.FarIntensity = 0.08, 0.16
	-- Earlier versions of Studio may lack color grading.
	pcall(function()
		local film = add("ColorGradingEffect")
		film.TonemapperPreset = Enum.TonemapperPreset.Default
	end)
	lighting.EnvironmentDiffuseScale = 0.55
	lighting.EnvironmentSpecularScale = 0.84
	local current
	local controller = {}
	function controller:update(weather, distance, q, dt, flash)
		local hour = weather.clockTimeHours or workspace:GetAttribute("TidewatchHour")
		if type(hour) ~= "number" then
			hour = nil
		end
		local forced = workspace:GetAttribute("TidewatchLook")
		local name = Presets.choose(weather.intensity, hour, forced)
		local p = Presets.values[name]
		local k = if current then 1 - math.exp(-dt * 1.65) else 1
		current = name
		local function mix(a, b)
			return a + (b - a) * k
		end
		local function tint(color, v)
			return color:Lerp(Color3.fromRGB(v[1], v[2], v[3]), k)
		end
		local desired = if not forced and hour then hour else p.hour
		lighting.ClockTime = (lighting.ClockTime + Presets.clockDelta(lighting.ClockTime, desired) * k) % 24
		lighting.Ambient = tint(lighting.Ambient, p.ambient)
		lighting.OutdoorAmbient = tint(lighting.OutdoorAmbient, p.ambient)
		lighting.GlobalShadows = q >= 1.5
		lighting.ShadowSoftness = 0.65
		lighting.ExposureCompensation = mix(lighting.ExposureCompensation, p.exposure)
		air.Density = mix(air.Density, p.density)
		air.Haze = mix(air.Haze, p.haze)
		air.Glare = mix(air.Glare, p.glare)
		air.Color = tint(air.Color, p.air)
		air.Decay = tint(air.Decay, p.decay)
		grade.TintColor = tint(grade.TintColor, p.tint)
		grade.Contrast = mix(grade.Contrast, p.contrast)
		grade.Saturation = mix(grade.Saturation, p.saturation)
		grade.Brightness = (flash or 0) * 0.16
		bloom.Intensity = 0.065 * q
		lens.Enabled = workspace:GetAttribute("TidewatchTiltShift") == true and q >= 2
		if lens.Enabled then
			lens.FocusDistance = distance
			lens.InFocusRadius = math.max(90, distance * 0.26)
		end
	end
	function controller:destroy()
		restoreAir()
		restore()
		for _, effect in created do
			effect[2]:release(effect[1])
		end
	end
	return controller
end
return LookController
