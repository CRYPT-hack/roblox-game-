local lighting = game:GetService("Lighting")
local sound = game:GetService("SoundService")
local Environment = {}
local rgb = Color3.fromRGB
local v = Vector3.new

local function add(parent, class, props)
	local obj = Instance.new(class)
	obj.Name = "Tidewatch" .. class
	for key, value in props do
		obj[key] = value
	end
	obj.Parent = parent
	return obj
end

function Environment.new()
	local old = {}
	for key, value in
		{
			EnvironmentDiffuseScale = 0.53,
			EnvironmentSpecularScale = 0.91,
			ExposureCompensation = 0.07,
			ShadowSoftness = 0.34,
			ClockTime = 16.85,
			GlobalShadows = true,
		}
	do
		old[key] = lighting[key]
		lighting[key] = value
	end
	local effects = {}
	local function effect(class, props)
		local obj = add(lighting, class, props)
		table.insert(effects, obj)
		return obj
	end
	local air = lighting:FindFirstChildOfClass("Atmosphere")
	local previous = {}
	if not air then
		air = effect("Atmosphere", {})
	end
	for key, value in
		{
			Density = 0.27,
			Offset = 0.17,
			Color = rgb(198, 222, 236),
			Decay = rgb(94, 125, 153),
			Glare = 0.21,
			Haze = 1.4,
		}
	do
		previous[key] = air[key]
		air[key] = value
	end
	local grade = effect(
		"ColorCorrectionEffect",
		{ Contrast = 0.085, Saturation = -0.11, TintColor = rgb(234, 247, 255), Brightness = 0.012 }
	)
	local bloom = effect("BloomEffect", { Size = 26, Threshold = 1.18, Intensity = 0.1 })
	local rays = effect("SunRaysEffect", { Spread = 0.81, Intensity = 0.04 })
	local lens = effect("DepthOfFieldEffect", { NearIntensity = 0, FarIntensity = 0, InFocusRadius = 160 })
	local sky = add(workspace, "Folder", {})
	local function layer(size, life, opacity)
		local anchor = add(sky, "Part", {
			Anchored = true,
			CanQuery = false,
			CanTouch = false,
			CanCollide = false,
			Transparency = 1,
			CastShadow = false,
			Size = size,
		})
		return anchor,
			add(anchor, "ParticleEmitter", {
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Rate = 0,
				Lifetime = NumberRange.new(life),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.25, opacity),
					NumberSequenceKeypoint.new(1, 1),
				}),
			})
	end
	local shells = {}
	for i = 1, 12 do
		local p, e = layer(v(460, 36, 180), 24, 0.66)
		e.Size = NumberSequence.new(260, 410)
		e.Squash = NumberSequence.new(-0.65)
		e.Speed = NumberRange.new(0)
		e.LightInfluence = 0.52
		e.LockedToPart = true
		table.insert(shells, {
			anchor = p,
			cloud = e,
			offset = CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 270 + 70 * (i % 3), -910),
		})
	end
	local roof, rain = layer(v(105, 1, 105), 0.65, 0.42)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Speed = NumberRange.new(135)
	rain.Size = NumberSequence.new(0.55)
	rain.Squash = NumberSequence.new(2)
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	local gulls = {}
	for i = 1, 5 do
		gulls[i] = {}
		for _, side in { -1, 1 } do
			gulls[i][side] = add(sky, "Part", {
				Name = "Gull",
				Anchored = true,
				CanCollide = false,
				CanTouch = false,
				CanQuery = false,
				CastShadow = false,
				Color = rgb(76, 92, 101),
				Size = v(3, 0.28, 0.83),
			})
		end
	end
	local flight = 0
	local tracks = {}
	for _, name in { "Wind", "Surf", "Creak" } do
		local id = sound:GetAttribute("Tidewatch" .. name)
		if type(id) == "string" and id ~= "" then
			local track = add(sound, "Sound", { SoundId = id, Looped = true, Volume = 0 })
			track:Play()
			tracks[name] = track
		end
	end
	local controller = {}
	function controller:update(camera, ship, weather, q, dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local storm = math.clamp(weather.intensity, 0, 1)
		local k = math.min(1, dt * 2)
		lighting.ClockTime += (16.85 + storm * 0.85 - lighting.ClockTime) * k
		lighting.ShadowSoftness = 0.68 - q * 0.095
		lighting.GlobalShadows = q >= 1.5
		air.Density = 0.24 + 0.022 * (4 - q) + storm * 0.13
		air.Haze = 1.2 + storm * 2.1
		grade.Brightness = 0.012 - 0.06 * storm
		bloom.Intensity = 0.046 * q * (1 - 0.6 * storm)
		rays.Intensity = 0.024 * math.max(0, q - 1) * (1 - storm)
		local aboard = camera.mode == "Ship"
		lens.FocusDistance = (cam.CFrame.Position - cam.Focus.Position).Magnitude
		lens.InFocusRadius = if aboard then 165 else 420
		lens.FarIntensity = if camera.transition and (camera.mode == "Chart" or camera.fromChart)
			then 0.32
			else if aboard then 0.085 else 0
		lens.Enabled = q > 1.5
		local eye = cam.CFrame.Position
		flight += dt
		for i, wings in gulls do
			local body = CFrame.new(cam.Focus.Position)
				* CFrame.Angles(0, flight * 0.061 + i * 0.054, 0)
				* CFrame.new(440 + i * 9, 117 + i * 6, 0)
			for side, wing in wings do
				wing.CFrame = body
					* CFrame.Angles(0, 0, side * (0.14 + 0.31 * math.sin(flight * 4 + i)))
					* CFrame.new(1.5 * side, 0, 0)
				wing.Transparency = if aboard then 0.21 + storm * 0.7 else 1
			end
		end
		roof.Position = eye + v(0, 41, 0)
		rain.Rate = if aboard then q * 115 * weather.rain else 0
		for _, shell in shells do
			shell.anchor.CFrame = CFrame.new(eye) * shell.offset
			shell.cloud.Rate = q * 0.09
		end
		if tracks.Wind then
			tracks.Wind.Volume = 0.12 + storm * 0.24
		end
		if tracks.Surf then
			tracks.Surf.Volume = if aboard then 0.26 else 0.09
		end
		if tracks.Creak then
			tracks.Creak.Volume = if aboard and ship then math.min(0.32, math.abs(ship.roll) * 0.055) else 0
		end
	end
	function controller:destroy()
		for key, value in old do
			lighting[key] = value
		end
		for key, value in previous do
			air[key] = value
		end
		for _, obj in effects do
			obj:Destroy()
		end
		for _, track in tracks do
			track:Destroy()
		end
		sky:Destroy()
	end
	return controller
end
return Environment
