local Rings = require("./Rings")
local Detail = require("./Detail")
local Pool = require("../Render/Pool")
local wave = require(game:GetService("ReplicatedStorage").Shared.Ocean.WaveField)
local Ocean = {}
local active
local focus
local vec = Vector3.new
local deep = Color3.fromRGB(35, 74, 82)
local shoal = Color3.fromRGB(72, 140, 135)
local foam = Color3.fromRGB(213, 234, 230)
-- Sixteen fixed 480-stud sections keep each MeshPart at most 1920 studs
-- wide even at 4x zoom. Shared border vertices use the same sample index.
local sections = 4
local function dispose(owner)
	for _, tile in owner.tiles do
		if tile.part then
			tile.part:Destroy()
		end
		if tile.mesh then
			tile.mesh:Destroy()
		end
	end
	if owner.root then
		owner.root:Destroy()
	end
	if owner.normal then
		owner.normal:Destroy()
	end
end
local resources = Pool.new(function()
	return { tiles = {} }
end, function(owner)
	owner.root.Parent = nil
end, dispose, 1)

local function vertex(tile, layout, index)
	local slot = tile.indices[index]
	if slot then
		return slot
	end
	local p = layout.vertices[index]
	-- Symmetric bounds establish a fixed vertical scale before sampling.
	local y = if #tile.slots == 0 then -16 elseif #tile.slots == 1 then 16 else 0
	local x, z = p.x - tile.x, p.z - tile.z
	local mesh = tile.mesh
	slot = {
		sample = p,
		x = x,
		z = z,
		id = mesh:AddVertex(vec(x, y, z)),
		uv = mesh:AddUV(Vector2.new(p.x / 96, p.z / 96)),
		color = mesh:AddColor(deep, 1),
	}
	tile.indices[index] = slot
	table.insert(tile.slots, slot)
	return slot
end

local function construct(owner, service)
	if owner.layout then
		return
	end
	local layout = if workspace:GetAttribute("TidewatchReduceOuterRing") ~= false
		then Rings.new(48, 0)
		else Rings.cameraLayout()
	owner.layout = layout
	local half = layout.grids[3].half
	local width = half * 2 / sections
	owner.width = width
	owner.root = Instance.new("Folder")
	owner.root.Name = "TidewatchRings"
	for j = 0, sections - 1 do
		for i = 0, sections - 1 do
			local mesh = service:CreateEditableMesh()
			assert(mesh, "Mesh budget unavailable")
			table.insert(owner.tiles, {
				x = (i + 0.5) * width - half,
				z = (j + 0.5) * width - half,
				mesh = mesh,
				indices = {},
				slots = {},
			})
		end
	end
	local vertices = layout.vertices
	for i, tri in layout.triangles do
		local a, b, c = vertices[tri[1]], vertices[tri[2]], vertices[tri[3]]
		local col = math.floor(((a.x + b.x + c.x) / 3 + half) / width)
		local row = math.floor(((a.z + b.z + c.z) / 3 + half) / width)
		local tile = owner.tiles[1 + col + row * sections]
		local u, v, w = vertex(tile, layout, tri[1]), vertex(tile, layout, tri[2]), vertex(tile, layout, tri[3])
		local mesh = tile.mesh
		local face = mesh:AddTriangle(u.id, v.id, w.id)
		mesh:SetFaceColors(face, { u.color, v.color, w.color })
		mesh:SetFaceUVs(face, { u.uv, v.uv, w.uv })
		if i % 800 == 0 then
			task.wait()
		end
	end
	for index, tile in owner.tiles do
		tile.indices = nil
		local part = service:CreateMeshPartAsync(
			Content.fromObject(tile.mesh),
			{ CollisionFidelity = Enum.CollisionFidelity.Hull }
		)
		tile.part = part
		part.Name = "Section" .. index
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Color = Color3.new(1, 1, 1)
		part.Material = Enum.Material.SmoothPlastic
		part.Reflectance = 0.065
		part.Parent = owner.root
	end
	local ok, appearance = pcall(Detail.create, service, owner)
	if not ok or not appearance then
		owner.pixels = nil
		local template = game:GetService("ReplicatedStorage"):FindFirstChild("TidewatchSeaFinish")
		appearance = if template and template:IsA("SurfaceAppearance") then template:Clone() else nil
	end
	if appearance then
		for index, tile in owner.tiles do
			local finish = if index == 1 then appearance else appearance:Clone()
			finish.Parent = tile.part
		end
	end
end

function Ocean.setFocus(ship)
	focus = ship and ship.transform.Position
end

local function waterColor(grid, index, x, z, islands)
	local nearest = math.huge
	for _, island in islands do
		local dx, dz = x - island.center.x, z - island.center.z
		nearest = math.min(nearest, math.sqrt(dx * dx + dz * dz) - island.radius)
	end
	local h = grid.heights
	local side = grid.side
	local crest = 0
	if index > side and index <= #h - side and index % side > 1 then
		local sx = h[index + 1] - h[index - 1]
		local sz = h[index + side] - h[index - side]
		local slope = math.sqrt(sx * sx + sz * sz) / (2 * grid.step)
		crest = math.clamp((slope - 0.064) * 9, 0, 0.8) * math.clamp(h[index] * 0.42, 0, 1)
	end
	local wash = math.clamp(1 - math.abs(nearest - 8) / 24, 0, 1)
	return deep:Lerp(shoal, math.clamp(1 - nearest / 315, 0, 1)):Lerp(foam, math.max(wash, crest))
end

local function update(self, params, t)
	local owner = self.resource
	local camera = workspace.CurrentCamera
	if not camera or not owner then
		return
	end
	if owner.pixels and not pcall(Detail.scroll, owner, t) then
		owner.pixels = nil
	end
	local center = focus or camera.Focus.Position
	if (camera.Focus.Position - center).Magnitude > 400 then
		center = camera.Focus.Position
	end
	local layout = owner.layout
	local scale = Rings.scaleFor((camera.CFrame.Position - camera.Focus.Position).Magnitude)
	local resized = Rings.rescale(layout, scale)
	local snap = layout.grids[3].step
	local bounds = self.map.bounds
	local cx = math.clamp(math.round(center.X / snap), math.ceil(bounds.minX / snap), math.floor(bounds.maxX / snap))
		* snap
	local cz = math.clamp(math.round(center.Z / snap), math.ceil(bounds.minZ / snap), math.floor(bounds.maxZ / snap))
		* snap
	local shifted = resized or cx ~= self.x or cz ~= self.z
	if not shifted and self.lastParams == params and #params.components == 0 then
		return
	end
	Rings.sample(layout, cx, cz, t, params, wave)
	local recolor = shifted or not self.shaded or t - self.shaded >= 0.125
	for _, tile in owner.tiles do
		local mesh = tile.mesh
		if resized or not self.x then
			tile.part.Size = vec(owner.width * scale, 32, owner.width * scale)
		end
		for _, slot in tile.slots do
			local p = slot.sample
			mesh:SetPosition(slot.id, vec(slot.x, p.y - self.level, slot.z))
			if shifted then
				mesh:SetUV(slot.uv, Vector2.new((cx + p.x) / 96, (cz + p.z) / 96))
			end
			if recolor then
				mesh:SetColor(
					slot.color,
					waterColor(layout.grids[p.layer], p.sample, cx + p.x, cz + p.z, self.map.islands)
				)
			end
		end
		if shifted then
			tile.part.CFrame = CFrame.new(cx + tile.x * scale, self.level, cz + tile.z * scale)
		end
	end
	if shifted then
		owner.root:SetAttribute("CenterX", cx)
		owner.root:SetAttribute("CenterZ", cz)
		owner.root:SetAttribute("Scale", scale)
		if not owner.root.Parent then
			owner.root.Parent = self.parent
		end
	end
	if recolor then
		self.shaded = t
	end
	self.x, self.z, self.half, self.lastParams = cx, cz, layout.grids[3].half, params
end

function Ocean.new(map, parent, level)
	local controller = { map = map, parent = parent, level = level }
	active = controller
	local ok, service = pcall(function()
		return game:GetService("AssetService")
	end)
	if ok and service and workspace:GetAttribute("TidewatchStaticSea") ~= true then
		task.spawn(function()
			local owner = resources:acquire()
			local built, err = pcall(construct, owner, service)
			if not built or controller.closed then
				resources:release(owner, not built)
				if not built then
					warn("TideWatch using static ocean", err)
				end
				return
			end
			controller.resource = owner
		end)
	end
	function controller:update(params, t, tier)
		if not self.resource then
			return false
		end
		if tier == 1 and workspace:GetAttribute("TidewatchStaticLow") ~= false then
			if self.x then
				self.resource.root.Parent = nil
				self.x, self.z, self.half = nil, nil, nil
			end
			return false
		end
		local success, err = pcall(update, self, params, t)
		if not success then
			resources:release(self.resource, true)
			self.resource = nil
			self.x, self.z, self.half = nil, nil, nil
			warn("TideWatch restored static ocean", err)
		end
		return self.x ~= nil
	end
	function controller:destroy()
		self.closed = true
		if self.resource then
			resources:release(self.resource)
		end
		if active == self then
			active = nil
			focus = nil
		end
	end
	return controller
end

function Ocean.blendAt(x, z)
	local current = active
	if not current or not current.resource or not current.x then
		return 0
	end
	return Rings.blendAt(current.resource.layout, x - current.x, z - current.z)
end

function Ocean.getRenderedHeight(x, z)
	local current = active
	if not current then
		return nil
	end
	local b = current.map.bounds
	if x < b.minX or x > b.maxX or z < b.minZ or z > b.maxZ then
		return nil
	end
	if current.resource and current.x then
		return Rings.renderedHeight(current.resource.layout, x - current.x, z - current.z, current.level)
	end
	return current.level
end
return Ocean
