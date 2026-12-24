local Budget = require("../Render/Budget")
local Adapter = require("../Ships/StateAdapter")
local Textures = require("../Fx/Textures")
local Wake = require("../Fx/Wake")
local Rig = {}
local vec = Vector3.new
local rgb = Color3.fromRGB

local function socket(parent, name, pos)
	local point = Instance.new("Attachment")
	point.Name = name
	point.Position = pos
	point.Parent = parent
	return point
end
local function emitter(parent, name, color, size, life)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new(size * 0.36, size)
	e.Transparency = NumberSequence.new(0.45, 1)
	e.Speed = NumberRange.new(6, 12)
	e.SpreadAngle = Vector2.new(18, 18)
	e.Lifetime = NumberRange.new(life)
	e.Rate = 0
	e.Parent = parent
	return e
end
local function mark(parent, face, key)
	local url = workspace:GetAttribute("Tidewatch" .. key)
	if type(url) ~= "string" or url == "" then
		return nil
	end
	local decal = Instance.new("Decal")
	decal.Name = key
	decal.Face = face
	decal.Texture = url
	decal.Parent = parent
	return decal
end

function Rig.build(model, profile, piece, lod)
	-- Impostors carry no live emitters, lights, marks or wake.
	if lod == 3 or not ColorSequence then
		return function() end
	end
	local hull = model.PrimaryPart
	local b, h, l = hull.Size.X, hull.Size.Y, hull.Size.Z
	local line = profile.draft - h / 2
	local funnel = model:FindFirstChild("FunnelCap", true) or model:FindFirstChild("Funnel", true)
	local vent = if funnel then vec(0, funnel.Size.Y / 2, 0) else vec(0, h * 0.65, l * 0.24)
	local exhaust = emitter(socket(funnel or hull, "FunnelSmoke", vent), "Exhaust", rgb(61, 74, 82), b * 0.48, 4)
	local fires = {}
	for section, z in { BOW = -0.32, MID = 0.06, STERN = 0.34, SUPER = -0.04 } do
		local point = socket(hull, section, vec(0, if section == "SUPER" then h * 1.2 else h * 0.64, l * z))
		local smoke = emitter(point, "DamageSmoke", rgb(38, 40, 44), b * 0.85, 13)
		local fire = emitter(point, "Fire", rgb(255, 126, 24), b * 0.4, 0.85)
		fire.LightEmission = 1
		local scorch = piece("Char", 0, 1.06, z, 0.48, 0.015, 0.09, rgb(33, 32, 29))
		scorch.Transparency = 1
		table.insert(fires, {
			name = section,
			fire = fire,
			smoke = smoke,
			char = scorch,
			decal = mark(scorch, Enum.NormalId.Top, "Scorch"),
		})
	end
	local lights, rust = {}, {}
	local wakeRig
	if lod < 3 then
		local stern = socket(hull, "WakeStern", vec(0, line, l * 0.5))
		local wash = emitter(stern, "PropellerWash", rgb(188, 237, 231), b * 0.38, 1.7)
		wash.EmissionDirection = Enum.NormalId.Back
		wash.Speed = NumberRange.new(4, 10)
		local spray =
			emitter(socket(hull, "BowSpray", vec(0, line, -l * 0.5)), "Spray", rgb(223, 243, 241), b * 0.35, 0.75)
		spray.SpreadAngle = Vector2.new(65, 15)
		spray.Acceleration = vec(0, -25, 0)
		local wake = Instance.new("Trail")
		Textures.prepare("Wake")
		Textures.bind(wake, "TextureContent", "Wake")
		wake.TextureMode = Enum.TextureMode.Wrap
		wake.TextureLength = b
		wake.MinLength = 0.25
		wake.Enabled = false
		wake.Color = ColorSequence.new(rgb(185, 230, 227))
		wake.Transparency = NumberSequence.new(0.42, 1)
		wake.Attachment0 = socket(hull, "WakePort", vec(-b * 0.45, line + 0.6, l * 0.5))
		wake.Attachment1 = socket(hull, "WakeStarboard", vec(b * 0.45, line + 0.6, l * 0.5))
		wake.Parent = hull
		wakeRig = { trail = wake, spray = spray, wash = wash, beam = b, length = l, line = line }
		for _, side in { -1, 1 } do
			local lamp = piece(
				"Lamp",
				side * 0.39,
				1.86,
				0.11,
				0.05,
				0.05,
				0.01,
				if side < 0 then rgb(255, 83, 50) else rgb(54, 255, 165)
			)
			lamp.Material = Enum.Material.Neon
			local light = Instance.new("PointLight")
			light.Color = lamp.Color
			light.Range = b * 0.4
			light.Parent = lamp
			table.insert(lights, light)
			local streak = piece("Oxide", side * 0.503, 0.79, 0.215, 0.008, 0.32, 0.032, rgb(118, 80, 58))
			streak.Transparency = 0.66
			local decal = mark(streak, if side < 0 then Enum.NormalId.Left else Enum.NormalId.Right, "Rust")
			if decal then
				table.insert(rust, decal)
			end
		end
	end
	return function(visual, power, wind, time, q, speed)
		local breeze = CFrame.Angles(0, -math.rad(wind), 0):VectorToWorldSpace(vec(0, 2, 7))
		exhaust.Acceleration = breeze
		Budget.rate(exhaust, if lod == 3 then 0 else q * (0.6 + power))
		for _, slot in fires do
			local on = Adapter.burning(visual, slot.name)
			local damaged = on or (slot.name == "MID" and visual.damage >= 0.5)
			slot.smoke.Acceleration = breeze
			Budget.rate(slot.smoke, if on then 4 * q elseif damaged then 2 * q else 0)
			Budget.rate(slot.fire, if on then 8 * q else 0)
			slot.char.Transparency = if damaged then 0.12 else 1
			if slot.decal then
				slot.decal.Transparency = if damaged and Budget.take("decal", 1) == 1 then 0 else 1
			end
		end
		if wakeRig then
			Wake.update(Budget, wakeRig, speed, power, q)
		end
		for _, light in lights do
			Budget.enable("light", light, true)
			light.Brightness = if time % 2 < 0.35 then 2 else 0.32
		end
		for _, decal in rust do
			decal.Transparency = if Budget.take("decal", 1) == 1 then 0.25 else 1
		end
	end
end
return Rig
