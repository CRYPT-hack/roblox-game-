local wave = require(game:GetService("ReplicatedStorage").Shared.Ocean.WaveField)
local Look = require(script.Parent.Look)
local Surface = {}
local v, rgb = Vector3.new, Color3.fromRGB
local deep, shoal = rgb(23, 63, 86), rgb(79, 173, 170)
local function patch(parent)
	local p = Instance.new("Part")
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
	local folder = Instance.new("Folder")
	folder.Name = "SurfaceLight"
	folder.Parent = workspace
	local tiles, points = {}, {}
	if world then
		for _, p in world:GetChildren() do
			if p.Name == "Sea" then
				p.Material = Enum.Material.Glass
				p.Reflectance = 0.14
				table.insert(tiles, p)
			end
		end
	end
	for _, group in { map.islands, map.places } do
		for _, site in group do
			if site.radius and (group == map.islands or site.name:find("Relay")) then
				if group == map.islands and world then
					for j = 1, 4 do
						local band = patch(folder)
						band.Shape = Enum.PartType.Cylinder
						local diameter = site.radius * 2 + j * 56
						band.Size = v(0.06, diameter, diameter)
						band.CFrame = CFrame.new(site.center.x, level + 0.12 - j * 0.018, site.center.z)
							* CFrame.Angles(0, 0, math.pi / 2)
						band.Material = Enum.Material.SmoothPlastic
						band.Reflectance = 0.03
						band.Color = shoal
						band.Transparency = 0.79
					end
				end
				for i = 1, 36 do
					local a = math.pi * i / 18
					local r = site.radius + 8 + 13 * (i % 3)
					local p = patch(folder)
					p.Size = v(r * 0.14, 0.12, 5 + i % 5)
					p.Material = Enum.Material.SmoothPlastic
					table.insert(points, {
						p = p,
						x = site.center.x + r * math.sin(a),
						z = site.center.z + r * math.cos(a),
						angle = a,
						d = r - site.radius,
						weight = if group == map.islands then 0.6 else 0.12,
					})
				end
			end
		end
	end
	for i = 1, 128 do
		local p = patch(folder)
		p.Size = v(2 + i % 12, 0.08, 0.38 + i % 3 * 0.28)
		table.insert(points, { p = p, index = i })
	end
	local elapsed = 1
	local controller = {}
	function controller:update(params, t, q, dt)
		elapsed += dt
		local cam = workspace.CurrentCamera
		if not cam or not params or elapsed < 1 / (8 + q * 3) then
			return
		end
		local delta = elapsed
		elapsed = 0
		local eye = cam.CFrame.Position
		local function height(x, z)
			return wave.heightAt(x, z, t, params)
		end
		for _, p in tiles do
			local x, z = p.CFrame.Position.X, p.CFrame.Position.Z
			local distance = math.huge
			for _, island in map.islands do
				distance =
					math.min(distance, math.sqrt((x - island.center.x) ^ 2 + (z - island.center.z) ^ 2) - island.radius)
			end
			local grazing = 1 - math.abs(eye.Y - level) / math.max(1, (eye - p.CFrame.Position).Magnitude)
			local tint = Look.water(height(x, z) - level, 0, distance, grazing)
			p.Color = deep:Lerp(shoal, tint)
		end
		local focus = cam.Focus.Position
		local bounds = map.bounds
		for _, item in points do
			local p, i = item.p, item.index
			local x, z = item.x, item.z
			local fade = 1
			if i then
				-- Wrap only at zero opacity. Offset is texture motion, never water height.
				local phase, strength = Look.glint(t, i, q)
				x = focus.X + ((i * 139) % 823 - 411) + phase * 6
				z = focus.Z + ((i * 251) % 811 - 405)
				fade = strength
			end
			local opacity = 0
			if
				fade > 0.001
				and x >= bounds.minX
				and x <= bounds.maxX
				and z >= bounds.minZ
				and z <= bounds.maxZ
				and (eye - v(x, level, z)).Magnitude < 900 + q * 850
			then
				local y = height(x, z)
				local curvature = 2 * y - height(x - 5, z) - height(x + 5, z)
				local _, foam = Look.water(y - level, curvature, item.d or math.huge, 0)
				p.CFrame = CFrame.new(x, y + 0.14, z) * CFrame.Angles(0, item.angle or 0, 0)
				opacity = if i then fade * math.clamp(0.44 + foam + 0.05 * (y - level), 0, 1) else item.weight * foam
			end
			p.Transparency += (1 - opacity - p.Transparency) * math.min(1, delta * 6)
		end
	end
	function controller:destroy()
		folder:Destroy()
	end
	return controller
end
return Surface
