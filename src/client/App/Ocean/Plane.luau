-- Far sea and R1 fallback. Tile four rectangles around an open square
-- rather than putting a plane through the troughs of a displaced mesh.
local Pool = require("../Render/Pool")
local Plane = {}
local template = game:GetService("ReplicatedStorage"):FindFirstChild("TidewatchSeaTile")
local variant = workspace:GetAttribute("TidewatchSeaVariant")
-- Optional pre-authored SmoothPlastic variants work without editable APIs.
-- Never assign protected material maps from a LocalScript.
local phases = {}
local ok, materials = pcall(game.GetService, game, "MaterialService")
if ok and materials then
	for i = 0, 7 do
		local name = "TidewatchSea" .. i
		local frame = materials:FindFirstChild(name)
		if not frame or not frame:IsA("MaterialVariant") then
			table.clear(phases)
			break
		end
		table.insert(phases, name)
	end
end
local function make()
	local tile = if template and template:IsA("MeshPart") then template:Clone() else Instance.new("Part")
	tile.Name = "Sea"
	tile.Anchored = true
	tile.CanQuery = false
	tile.CanTouch = false
	tile.CanCollide = false
	tile.CastShadow = false
	tile.Material = Enum.Material.SmoothPlastic
	if type(variant) == "string" then
		tile.MaterialVariant = variant
	end
	tile.Reflectance = 0.065
	tile.Color = Color3.fromRGB(35, 74, 82)
	return tile
end
local tiles = Pool.new(make, function(p)
	p.Parent = nil
end, function(p)
	p:Destroy()
end, 72)
function Plane.new(folder, world, level, bounds)
	local used, original = {}, {}
	if world then
		for _, p in world:GetChildren() do
			if p.Name == "Sea" then
				original[p] = p.Transparency
			end
		end
	end
	local previousX, previousZ, previousHalf
	local first = true
	local previousPhase
	local function reset()
		for _, p in used do
			tiles:release(p)
		end
		table.clear(used)
	end
	local function cover(x0, z0, x1, z1)
		local nx, nz = math.ceil((x1 - x0) / 1900), math.ceil((z1 - z0) / 1900)
		if nx <= 0 or nz <= 0 then
			return
		end
		local w, d = (x1 - x0) / nx, (z1 - z0) / nz
		for i = 1, nx do
			for j = 1, nz do
				local p = tiles:acquire()
				p.Size = Vector3.new(w, 1, d)
				p.CFrame = CFrame.new(x0 + (i - 0.5) * w, level - 0.5, z0 + (j - 0.5) * d)
				p.Parent = folder
				table.insert(used, p)
			end
		end
	end
	local function layout(cx, cz, half)
		if not first and cx == previousX and cz == previousZ and half == previousHalf then
			return
		end
		first = false
		previousPhase = nil
		previousX, previousZ, previousHalf = cx, cz, half
		reset()
		for p in original do
			p.Transparency = 1
		end
		local x0, x1, z0, z1 = bounds.minX, bounds.maxX, bounds.minZ, bounds.maxZ
		if not cx then
			cover(x0, z0, x1, z1)
			return
		end
		local a, b = math.max(x0, cx - half), math.min(x1, cx + half)
		local c, d = math.max(z0, cz - half), math.min(z1, cz + half)
		cover(x0, z0, x1, c)
		cover(x0, d, x1, z1)
		cover(x0, c, a, d)
		cover(b, c, x1, d)
	end
	local function refresh(cx, cz, t, half)
		layout(cx, cz, half)
		if #phases > 0 then
			local index = 1 + math.floor(t * 6) % #phases
			if previousPhase ~= index then
				for _, tile in used do
					tile.MaterialVariant = phases[index]
				end
				previousPhase = index
			end
		end
	end
	refresh(nil, nil, 0)
	return {
		refresh = refresh,
		destroy = function()
			reset()
			for p, alpha in original do
				p.Transparency = alpha
			end
		end,
	}
end
return Plane
