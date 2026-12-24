local storage = game:GetService("ReplicatedStorage")
local Library = require("./MeshLibrary")
local Fleet = require("./Fleet")
local Palette = require("./Palette")
local Adapter = require("./StateAdapter")
local Assets = {}
local vec = Vector3.new
local aliases = { SupportM = "AX_LANTERN", Courier = "AX_COURIER" }
function Assets.spec(class)
	return Fleet[aliases[class] or class]
end
local function rgb(code)
	if type(code) == "number" then
		return Color3.fromRGB(bit32.rshift(code, 16), bit32.band(bit32.rshift(code, 8), 255), bit32.band(code, 255))
	end
	if type(code) == "table" then
		return Color3.fromRGB(code[1], code[2], code[3])
	end
	return code
end
function Assets.paint(pieces, team, config)
	local palette = Palette[team] or Palette.BLUE
	local stripe = Adapter.stripe(team, config, palette.team)
	for part, role in pieces do
		part.Color = rgb(if role == "team" then stripe else palette[role])
	end
end
local function physical(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = part.Name == "Hull" or part.Name == "Superstructure"
	part.Material = Enum.Material.Metal
	return part
end
local function block(parent, name, size, pos, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos)
	p.Color = color
	physical(p)
	p.Parent = parent
	return p
end
local function group(parent, name)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end
local function meshPart(source, name)
	local p = source:Clone()
	for _, item in p:GetChildren() do
		if not item:IsA("SurfaceAppearance") or name == "TeamMarker" then
			item:Destroy()
		end
	end
	local assets = storage:FindFirstChild("Assets")
	local finishes = assets and assets:FindFirstChild("ShipFinishes")
	local key = if name == "Deck"
		then "WetDeck"
		elseif name == "Hull" or name == "Superstructure" then "PaintedSteel"
		else nil
	local finish = key and finishes and finishes:FindFirstChild(key)
	if finish and finish:IsA("SurfaceAppearance") then
		local existing = p:FindFirstChildOfClass("SurfaceAppearance")
		if existing then
			existing:Destroy()
		end
		finish:Clone().Parent = p
	end
	return p
end
-- Muzzles are local to the pitch pivot. The missile box is pre-tilted in the GLB.
local tips = {
	gun_heavy = { 3, 7.2, 48.6 },
	gun_medium = { 1, 0, 30.6 },
	gun_small = { 1, 0, 20.6 },
	pd = { 1, 0, 5.28 },
	torpedo = { 3, 2.3, 7.2 },
	torpedo2 = { 2, 2.3, 6 },
}
local function sockets(barrel, m, center)
	local tip = tips[m.kind]
	if not tip and m.kind == "missile_box" then
		local entry = barrel.Size
		tip = { 2, entry.X / 2, entry.Z / 2 }
	end
	if tip then
		for i = 1, tip[1] do
			local point = Instance.new("Attachment")
			point.Name = "Muzzle" .. i
			point.Position = vec((i - (tip[1] + 1) / 2) * tip[2], 0, -tip[3]) - center
			point.Parent = barrel
		end
	end
end
function Assets.source(spec, lod)
	if lod == 3 or not spec then
		return "Proxy"
	end
	return Library.get(spec).source
end
function Assets.create(spec, profile, lod)
	local model = Instance.new("Model")
	local b, l = profile.beam, math.round(profile.length)
	local h = if profile.id == "HULL_40"
		then 14
		elseif profile.id == "HULL_84" then 30
		else spec.freeboard + profile.draft
	local hull = block(model, "Hull", vec(b, h, l), vec(0, h / 2, 0), rgb(0x1E2F4A))
	hull.PivotOffset = CFrame.new(0, -h / 2, 0)
	model.PrimaryPart = hull
	local function piece(name, x, y, z, w, t, d, color)
		return block(model, name, vec(w * b, t * h, d * l), vec(x * b, y * h, z * l), color)
	end
	local roles, mounts = {}, {}
	if lod == 3 or not spec then
		roles[hull] = "hull"
		roles[piece("TeamMarker", 0, 1.03, -0.29, 1, 0.06, 0.16, rgb(0x3FD0FF))] = "team"
		return model, roles, mounts, piece
	end
	hull.Transparency = 1
	hull.CastShadow = false
	local body = group(model, spec.id)
	local entry = Library.get(spec)
	body:SetAttribute("Source", entry.source)
	local water = CFrame.new(0, profile.draft, 0)
	local function add(parent, name, frame)
		local info = spec.pieces[name]
		if not info then
			return nil
		end
		local p = if entry.parts then meshPart(entry.parts[name], name) else Instance.new("Part")
		p.Name = name
		p.Size = vec(table.unpack(info.size))
		local center = vec(table.unpack(info.center))
		p.CFrame = frame * CFrame.new(center)
		p.PivotOffset = CFrame.new(-center)
		physical(p)
		p.Parent = parent
		roles[p] = info.role
		return p, center
	end
	for _, name in
		{ "Hull", "Superstructure", "Funnel", "TeamMarker", "Deck", "BridgeGlass", "Mast", "FunnelCap", "Helipad" }
	do
		if lod == 2 and name == "Deck" then
			break
		end
		if not entry.parts and name == "TeamMarker" then
			roles[piece("TeamMarker", 0, 1.07, -0.28, 0.92, 0.06, 0.08, rgb(0x3FD0FF))] = "team"
		else
			local p = add(body, name, water)
			if p and not entry.parts and name == "Hull" then
				-- Keep the denied-asset fallback clear of the deck and bridge.
				p.Size = vec(b, profile.draft + spec.freeboard, l)
				p.CFrame = CFrame.new(0, p.Size.Y * 0.5, 0)
			end
		end
	end
	for _, side in { -1, 1 } do
		local mark = piece("Waterline", side * 0.5, (profile.draft + 1) / h, 0.01, 0.015, 0.055, 0.32, rgb(0x3FD0FF))
		roles[mark] = "team"
	end
	local root = group(body, "Mounts")
	for _, m in spec.mounts do
		if lod == 2 and (m.kind == "pd" or m.kind:find("torpedo")) then
			continue
		end
		local mount = group(root, m.id)
		local pivot = water * CFrame.new(table.unpack(m.pivot))
		local frame = pivot * CFrame.Angles(0, -math.rad(m.restYaw_deg), 0)
		local base, baseCenter = add(mount, m.id .. "_Base", frame)
		local hinge = CFrame.new(table.unpack(m.trunnion))
		local barrel, barrelCenter = add(base, m.id .. "_Barrels", frame * hinge)
		if barrel then
			sockets(barrel, m, barrelCenter)
			table.insert(mounts, {
				spec = m,
				base = base,
				barrel = barrel,
				pivot = pivot,
				hinge = hinge,
				baseOffset = CFrame.new(baseCenter),
				barrelOffset = CFrame.new(barrelCenter),
			})
		end
	end
	return model, roles, mounts, piece
end
function Assets.aim(mounts, visual, cf)
	for _, m in mounts do
		local yaw, pitch = Adapter.angles(visual, m.spec)
		local frame = cf * m.pivot * CFrame.Angles(0, -math.rad(yaw), 0)
		local elevation = if m.spec.kind == "missile_box" then 0 else pitch
		m.base.CFrame = frame * m.baseOffset
		m.barrel.CFrame = frame * m.hinge * CFrame.Angles(math.rad(elevation), 0, 0) * m.barrelOffset
	end
end
return Assets
