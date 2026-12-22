local Look = require(script.Parent.Look)
local Rig = {}
local v, rgb = Vector3.new, Color3.fromRGB

local function emitter(parent, name, offset, color, size, life)
	local a = Instance.new("Attachment")
	a.Position = offset
	a.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new(size * 0.4, size)
	e.Transparency = NumberSequence.new(0.55, 1)
	e.Speed = NumberRange.new(6, 12)
	e.SpreadAngle = Vector2.new(30, 30)
	e.Lifetime = NumberRange.new(life)
	e.Rate = 0
	e.Parent = a
	return e
end

function Rig.build(model, profile, block)
	local hull = model.PrimaryPart
	local b, h, l = hull.Size.X, hull.Size.Y, hull.Size.Z
	local finish = Look.finish(model.Name)
	local steel = rgb(49, 71, 85):Lerp(rgb(99, 120, 126), finish)
	local white = rgb(221, 229, 222)
	hull.Color = steel
	hull.Material = Enum.Material.Metal
	hull.Reflectance = 0.025 + finish * 0.05
	model.Bow.Color = rgb(228, 165, 76)
	local function piece(name, x, y, z, w, t, d, color)
		return block(model, name, v(w * b, t * h, d * l), v(x * b, y * h, z * l), color)
	end
	piece("Deck", 0, 0.51, 0, 1.01, 0.03, 1, steel:Lerp(white, 0.24))
	piece("Glazing", 0, 1.19, 0.19, 0.76, 0.18, 0.185, rgb(16, 48, 63))
	piece("Roof", 0, 1.36, 0.19, 0.86, 0.06, 0.205, white)
	piece("Mast", 0, 1.75, 0.2, 0.032, 0.8, 0.006, white)
	piece("Yard", 0, 1.94, 0.2, 0.55, 0.035, 0.006, steel)
	piece("Funnel", 0, 1, 0.36, 0.31, 1, 0.078, steel)
	piece("Cap", 0, 1.5, 0.36, 0.34, 0.12, 0.08, rgb(27, 39, 48))
	for i = 1, 3 do
		piece("Hatch", 0, 0.58, -0.43 + i * 0.125, 0.67, 0.11, 0.106, steel)
	end
	local flag = piece("Pennant", 0, 2.08, 0.2, 0.23, 0.14, 0.003, rgb(251, 184, 82))
	local lights = {}
	local wake = Instance.new("Trail")
	wake.Color = ColorSequence.new(rgb(185, 230, 227))
	wake.Transparency = NumberSequence.new(0.45, 1)
	wake.WidthScale = NumberSequence.new(0.48, 1)
	wake.Enabled = false
	wake.Parent = hull
	local line = profile.draft - h / 2
	for _, s in { -1, 1 } do
		piece("Trim", s * 0.5, 0.31, 0, 0.012, 0.055, 0.99, white)
		piece("Rail", s * 0.48, 0.65, 0, 0.012, 0.018, 0.98, white)
		for i = -5, 5 do
			piece("Post", s * 0.48, 0.58, i * 0.097, 0.009, 0.15, 0.0015, white)
		end
		piece("Whip", s * 0.27, 2.08, 0.2, 0.007, 0.3, 0.0015, steel)
		local lamp = piece(
			"RunningLight",
			s * 0.43,
			1.4,
			0.19,
			0.05,
			0.05,
			0.008,
			if s < 0 then rgb(255, 61, 45) else rgb(47, 255, 153)
		)
		lamp.Material = Enum.Material.Neon
		local light = Instance.new("PointLight")
		light.Color = lamp.Color
		light.Range = b * 0.32
		light.Parent = lamp
		table.insert(lights, light)
		local a = Instance.new("Attachment")
		a.Position = v(s * b * 0.72, line + 0.7, l * 0.5)
		a.Parent = hull
		if s < 0 then
			wake.Attachment0 = a
		else
			wake.Attachment1 = a
		end
	end
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.OutlineColor = white
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Parent = model
	local smoke = emitter(hull, "Exhaust", v(0, h * 1.56, l * 0.36), steel, b * 0.28, 3)
	local spray = emitter(hull, "Spray", v(0, line, -l * 0.51), white, b * 0.45, 0.8)
	spray.Speed = NumberRange.new(12, 22)
	spray.SpreadAngle = Vector2.new(75, 35)
	return function(cf, power, wind, time, q, overhead)
		local breeze = CFrame.Angles(0, -math.rad(wind), 0)
		flag.CFrame = CFrame.new(cf:PointToWorldSpace(v(0, h * 1.99, l * 0.2)))
			* breeze
			* CFrame.Angles(0, math.pi / 2 + 0.15 * math.sin(time * 6), 0)
			* CFrame.new(-b * 0.115, 0, 0)
		smoke.Acceleration = breeze:VectorToWorldSpace(v(0, 2, 7))
		smoke.Rate = q * (0.6 + power)
		spray.Rate = power ^ 2 * q * 12
		wake.Enabled = power > 0.02
		wake.Lifetime = 0.55 + power * q * 0.85
		rim.OutlineTransparency = if overhead then 0.28 else 1
		for _, light in lights do
			light.Brightness = if time % 2 < 0.35 then 2 else 0.32
		end
	end
end
return Rig
