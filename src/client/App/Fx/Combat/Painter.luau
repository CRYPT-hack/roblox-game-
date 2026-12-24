local Pool = require("../../Render/Pool")
local Textures = require("../Textures")
local Painter = {}
Painter.__index = Painter
local vec = Vector3.new
local function color(n)
	return Color3.fromRGB(bit32.rshift(n, 16), bit32.band(bit32.rshift(n, 8), 255), bit32.band(n, 255))
end
local function rigFor(kind)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CastShadow = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = vec(0.1, 0.1, 0.1)
	p.Transparency = 1
	local rig = { root = p }
	local function child(class)
		local o = Instance.new(class)
		o.Parent = p
		return o
	end
	if kind == "burst" or kind == "splash" then
		rig.emitter = child("ParticleEmitter")
		rig.emitter.Enabled = false
		rig.emitter.Rate = 0
	elseif kind == "light" then
		rig.light = child("PointLight")
	elseif kind == "tracer" then
		local beam = child("Beam")
		beam.Attachment0 = child("Attachment")
		beam.Attachment1 = child("Attachment")
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Transparency = NumberSequence.new(0, 0.95)
		rig.beam = beam
	elseif kind == "decal" or kind == "ring" then
		rig.decal = child("Decal")
		rig.decal.Face = Enum.NormalId.Top
	end
	return rig
end
function Painter.new(parent, water)
	for _, name in { "Fireball", "Smoke", "Oil", "Ring" } do
		Textures.prepare(name)
	end
	return setmetatable({ parent = parent, water = water, pools = {} }, Painter)
end
function Painter:distance(point)
	local eye = workspace.CurrentCamera
	return if eye then (eye.CFrame.Position - vec(point.x, point.y, point.z)).Magnitude else math.huge
end
function Painter:add(item, tier)
	local spec = item.spec
	local kind = spec.kind
	if not self.pools[kind] then
		self.pools[kind] = Pool.new(function()
			return rigFor(kind)
		end, function(rig)
			rig.root.Parent = nil
			if rig.emitter then
				rig.emitter:Clear()
			end
		end, function(rig)
			rig.root:Destroy()
		end, 128)
	end
	local rig = self.pools[kind]:acquire()
	item.rig = rig
	local p = rig.root
	p.Name = item.label
	p.Color = color(spec.color)
	local point = item.point
	p.CFrame = CFrame.new(point.x, point.y, point.z)
	local size = spec.size * item.scale
	if rig.emitter then
		local e = rig.emitter
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		local texture = spec.sheet and tier > 1 and Textures.bind(e, "TextureContent", spec.sheet)
		if texture then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
			e.FlipbookFramerate = NumberRange.new(math.min(30, 64 / spec.life))
		end
		e.Color = ColorSequence.new(if not texture and spec.sheet == "Fireball" then color(0xFF8822) else p.Color)
		e.LightEmission = spec.glow or 0
		e.LightInfluence = 0
		e.Lifetime = NumberRange.new(spec.life * 0.8, spec.life)
		e.Speed = NumberRange.new(spec.speed * 0.65, spec.speed)
		e.SpreadAngle = Vector2.new(spec.spread or 24, spec.spread or 24)
		e.Transparency = NumberSequence.new(if spec.glow then 0 else 0.15, 1)
		e.Size = NumberSequence.new(size * 0.45, size)
		e.Acceleration = vec(spec.drift or 0, -(spec.fall or 0), 0)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-18, 18)
	elseif rig.light then
		rig.light.Color = p.Color
		rig.light.Range = math.min(60, size)
	elseif rig.beam then
		local beam = rig.beam
		beam.Color = ColorSequence.new(p.Color)
		beam.LightEmission = 1
		beam.Width0 = size
		beam.Width1 = size * 0.3
	elseif rig.decal then
		rig.textured = Textures.bind(rig.decal, "ColorMapContent", if kind == "ring" then "Ring" else "Oil")
		rig.decal.Color3 = p.Color
		p.Shape = if rig.textured then Enum.PartType.Block else Enum.PartType.Cylinder
		p.Transparency = 1
	else
		p.Size = vec(size, 0.35 * size, 1.7 * size)
		p.Material = Enum.Material.Metal
		p.Transparency = 0
	end
	p.Parent = self.parent
	if rig.emitter then
		rig.emitter:Emit(item.count)
	end
end
function Painter:draw(item, age)
	local rig, point, spec = item.rig, item.point, item.spec
	local p = rig.root
	local f = math.clamp(age / spec.life, 0, 1)
	if rig.light then
		rig.light.Brightness = 6 * (1 - f) ^ 2
	elseif rig.beam then
		p.CFrame = CFrame.new(point.x, point.y, point.z)
		local previous = item.lastVelocity
		local v = if point.vx then vec(point.vx, point.vy, point.vz) else previous
		if v and v.Magnitude > 0 then
			item.lastVelocity = v
			rig.beam.Attachment1.Position = -v.Unit * math.min(spec.length, v.Magnitude * age)
		end
	elseif rig.decal then
		local ring = spec.kind == "ring"
		local size = spec.size * item.scale * (if ring then 0.2 + f ^ 0.65 else 0.4 + math.min(1, age / 8))
		local w = if ring then size else size * 0.65
		local cf = CFrame.new(point.x, self.water(point.x, point.z) + 0.22, point.z)
		local fade = if ring then f else math.clamp((f - 0.75) * 4, 0, 1)
		if rig.textured then
			p.Size = vec(w, 0.06, size)
			p.CFrame = cf
			rig.decal.Transparency = 0.2 + 0.8 * fade
		else
			p.Size = vec(0.06, w, size)
			p.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
			p.Transparency = if ring then 0.75 + 0.25 * fade else 0.38 + 0.62 * fade
		end
	elseif spec.kind == "debris" then
		local a = item.index * 2.4
		local travel = math.min(2, age) * 19 + age * 0.32
		local x, z = point.x + math.cos(a) * travel, point.z + math.sin(a) * travel
		local y = math.max(self.water(x, z), point.y + 28 * age - 18 * age * age)
		p.CFrame = CFrame.new(x, y, z) * CFrame.Angles(a, age * 0.25, a)
		p.Transparency = math.clamp((f - 0.75) * 4, 0, 1)
	end
end
function Painter:release(item)
	self.pools[item.spec.kind]:release(item.rig)
end
function Painter:destroy()
	for _, pool in self.pools do
		pool:destroy()
	end
end
return Painter
