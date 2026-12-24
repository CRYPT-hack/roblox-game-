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
local function dispose(owner)
	if owner.part then
		owner.part:Destroy()
	end
	if owner.mesh then
		owner.mesh:Destroy()
	end
	if owner.normal then
		owner.normal:Destroy()
	end
end
-- A single reusable mesh, appearance and normal image. Release on teardown
-- under memory pressure instead of holding an unbounded set of mesh objects.
local resources = Pool.new(function()
	return {}
end, function(o)
	o.part.Parent = nil
end, dispose, 1)

local function construct(owner, service)
	if owner.part then
		return
	end
	local mesh = service:CreateEditableMesh()
	assert(mesh, "Mesh budget unavailable")
	owner.mesh = mesh
	local layout = Rings.new(48)
	owner.layout = layout
	local verts, colors, uv = {}, {}, {}
	owner.verts, owner.colors, owner.uv = verts, colors, uv
	for i, p in layout.vertices do
		-- Set symmetric creation bounds so the part has a nonzero Y span.
		-- Every vertex is resampled before the part becomes visible.
		local y = if i == 1 then -16 elseif i == 2 then 16 else 0
		verts[i] = mesh:AddVertex(vec(p.x, y, p.z))
		colors[i] = mesh:AddColor(deep, 1)
		uv[i] = mesh:AddUV(Vector2.new(p.x / 96, p.z / 96))
	end
	for i, tri in layout.triangles do
		local a, b, c = tri[1], tri[2], tri[3]
		local face = mesh:AddTriangle(verts[a], verts[b], verts[c])
		mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
		mesh:SetFaceUVs(face, { uv[a], uv[b], uv[c] })
		if i % 800 == 0 then
			task.wait()
		end
	end
	local part =
		service:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Hull })
	owner.part = part
	part.Name = "TidewatchRings"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
	part.Reflectance = 0.065
	local ok, appearance = pcall(Detail.create, service, owner)
	if ok and appearance then
		appearance.Parent = part
	else
		owner.pixels = nil
		local template = game:GetService("ReplicatedStorage"):FindFirstChild("TidewatchSeaFinish")
		if template and template:IsA("SurfaceAppearance") then
			template:Clone().Parent = part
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
	local cx, cz = math.round(center.X / 32) * 32, math.round(center.Z / 32) * 32
	cx = math.clamp(cx, math.ceil(self.map.bounds.minX / 32) * 32, math.floor(self.map.bounds.maxX / 32) * 32)
	cz = math.clamp(cz, math.ceil(self.map.bounds.minZ / 32) * 32, math.floor(self.map.bounds.maxZ / 32) * 32)
	local shifted = cx ~= self.x or cz ~= self.z
	if not shifted and self.lastParams == params and #params.components == 0 then
		return
	end
	local layout = owner.layout
	Rings.sample(layout, cx, cz, t, params, wave)
	local recolor = shifted or not self.shaded or t - self.shaded >= 0.125
	for i, p in layout.vertices do
		local grid = layout.grids[p.layer]
		local y = grid.heights[p.sample]
		local edge = math.max(math.abs(p.x), math.abs(p.z))
		-- Blend into the distant plane only on the outermost two cells.
		if edge > 704 then
			y = self.level + (y - self.level) * (768 - edge) / 64
		end
		owner.mesh:SetPosition(owner.verts[i], vec(p.x, y - self.level, p.z))
		if shifted then
			owner.mesh:SetUV(owner.uv[i], Vector2.new((cx + p.x) / 96, (cz + p.z) / 96))
		end
		if recolor then
			owner.mesh:SetColor(owner.colors[i], waterColor(grid, p.sample, cx + p.x, cz + p.z, self.map.islands))
		end
	end
	if recolor then
		self.shaded = t
	end
	self.x, self.z, self.lastParams = cx, cz, params
	owner.part.CFrame = CFrame.new(cx, self.level, cz)
	if not owner.part.Parent then
		owner.part.Parent = self.parent
	end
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
	function controller:update(params, t)
		if not self.resource then
			return false
		end
		local success, err = pcall(update, self, params, t)
		if not success then
			resources:release(self.resource, true)
			self.resource = nil
			self.x = nil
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

function Ocean.getRenderedHeight(x, z)
	if not active then
		return nil
	end
	if active.resource and active.x then
		return Rings.height(active.resource.layout.grids[1], x - active.x, z - active.z)
	end
	local b = active.map.bounds
	if x >= b.minX and x <= b.maxX and z >= b.minZ and z <= b.maxZ then
		return active.level
	end
	return nil
end
return Ocean
