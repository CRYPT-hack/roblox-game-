-- Local lab geometry only. The sea is tiled to stay below the part size limit.
local PlaceholderWorld = {}

local function part(parent, name, size, transform, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = transform
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

function PlaceholderWorld.create(map, seaLevel)
	local world = Instance.new("Folder")
	world.Name = "World"
	local nx, nz = math.ceil(map.width / 2000), math.ceil(map.depth / 2000)
	local width, depth = map.width / nx, map.depth / nz
	for i = 1, nx do
		for j = 1, nz do
			local x = (i - 0.5) * width + map.bounds.minX
			local z = (j - 0.5) * depth + map.bounds.minZ
			-- Top face is precisely at sea level.
			local sea = part(
				world,
				"Sea",
				Vector3.new(width, 1, depth),
				CFrame.new(x, seaLevel - 0.5, z),
				Color3.fromRGB(26, 97, 124)
			)
			sea.Transparency = 0.14
		end
	end
	for _, island in ipairs(map.islands) do
		local diameter = 2 * island.radius
		local land = part(
			world,
			island.name,
			Vector3.new(70, diameter, diameter),
			CFrame.new(island.center.x, seaLevel + 22, island.center.z) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(100, 131, 111)
		)
		land.Shape = Enum.PartType.Cylinder
	end
	world.Parent = workspace
	return world
end

return PlaceholderWorld
