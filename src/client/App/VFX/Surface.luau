local Ocean = require("../Ocean/OceanRenderer")
local SeaClock = require("../Ocean/SeaClock")
local Plane = require("../Ocean/Plane")
local Pool = require("../Render/Pool")
local Look = require(script.Parent.Look)
local Surface = {}
local hasLight, lighting = pcall(game.GetService, game, "Lighting")
local function sunDirection()
	return if hasLight then lighting:GetSunDirection() else nil
end
local v, rgb = Vector3.new, Color3.fromRGB
local shoal = rgb(72, 140, 135)
local patches = Pool.new(function()
	return Instance.new("Part")
end, function(p)
	p.Parent = nil
end, function(p)
	p:Destroy()
end, 72)
local function patch(parent)
	local p = patches:acquire()
	p.Shape = Enum.PartType.Block
	p.Name = "Spindrift"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Glass
	p.Color = rgb(205, 238, 241)
	p.Reflectance = 0.42
	p.Transparency = 1
	p.Parent = parent
	return p
end

function Surface.new(map, world, level)
	local folder, bucket = Pool.instance("Folder", "ocean")
	folder.Name = "SurfaceLight"
	local root = workspace:FindFirstChild("ClientOcean")
	local rootPool
	if not root then
		root, rootPool = Pool.instance("Folder", "clientOcean")
		root.Name = "ClientOcean"
		root.Parent = workspace
	end
	folder.Parent = root
	local mesh = Ocean.new(map, folder, level)
	local plane = Plane.new(folder, world, level, map.bounds)
	-- Use vertex wash on the moving surface. Three fixed, layered
	-- bands per island suffice on the fallback, with no per-site loop
	-- over dozens of animated foam parts.
	local bands, glints = {}, {}
	for _, island in map.islands do
		for j, radius in { 9, 46, 103 } do
			local band = patch(folder)
			band.Name = "Coast"
			band.Shape = Enum.PartType.Cylinder
			local diameter = 2 * (island.radius + radius)
			band.Size = v(0.06, diameter, diameter)
			band.CFrame = CFrame.new(island.center.x, level + 0.13 - j * 0.024, island.center.z)
				* CFrame.Angles(0, 0, math.pi / 2)
			band.Material = Enum.Material.SmoothPlastic
			band.Reflectance = 0.025
			band.Color = if j == 1 then rgb(209, 235, 229) else shoal
			table.insert(
				bands,
				{ part = band, site = island, alpha = if j == 1 then 0.48 elseif j == 2 then 0.72 else 0.84 }
			)
		end
	end
	local function count(n)
		while #glints > n do
			patches:release(table.remove(glints))
		end
		for i = #glints + 1, n do
			local p = patch(folder)
			p.Size = v(2 + i % 12, 0.08, 0.38 + i % 3 * 0.28)
			table.insert(glints, p)
		end
	end
	local elapsed = 1
	local controller = {}
	local clock = {}
	function controller:update(params, t, q, dt, ship)
		if not params then
			return
		end
		Ocean.setFocus(ship)
		local seaTime = SeaClock.sample(clock, t, q)
		if self.seaTime ~= seaTime then
			mesh:update(params, seaTime, q)
			self.seaTime = seaTime
			self.params = params
		end
		plane.refresh(mesh.x, mesh.z, t, mesh.half)
		elapsed += dt
		local cam = workspace.CurrentCamera
		if not cam or elapsed < 1 / (8 + q * 3) then
			return
		end
		local delta = elapsed
		elapsed = 0
		for _, band in bands do
			local island = band.site
			local hidden = mesh.x
				and math.max(math.abs(mesh.x - island.center.x), math.abs(mesh.z - island.center.z))
					< mesh.half + island.radius + 103
			band.part.Transparency = if hidden then 1 else band.alpha
		end
		local eye = cam.CFrame.Position
		local daylight, sun = pcall(sunDirection)
		local shine = if daylight and sun then math.clamp(sun.Y * 4, 0, 1) else 1
		local focus = cam.Focus.Position
		local bounds = map.bounds
		count(16 * q)
		for i, p in glints do
			local phase, strength = Look.glint(t, i, q)
			local x = focus.X + ((i * 139) % 823 - 411) + phase * 6
			local z = focus.Z + ((i * 251) % 811 - 405)
			local opacity = 0
			if shine > 0 and x >= bounds.minX and x <= bounds.maxX and z >= bounds.minZ and z <= bounds.maxZ then
				local y = Ocean.getRenderedHeight(x, z) or level
				local alignment = if daylight and sun
					then math.max(0, (v(x, y, z) - eye).Unit:Dot(v(sun.X, -sun.Y, sun.Z)))
					else 1
				p.CFrame = CFrame.new(x, y + 0.14, z)
				opacity = strength * shine * (0.1 + 0.62 * alignment ^ 8)
			end
			p.Transparency += (1 - opacity - p.Transparency) * math.min(1, delta * 6)
		end
	end
	function controller:destroy()
		mesh:destroy()
		plane.destroy()
		for _, p in folder:GetChildren() do
			patches:release(p)
		end
		bucket:release(folder)
		if rootPool and #root:GetChildren() == 0 then
			rootPool:release(root)
		end
	end
	return controller
end
return Surface
