-- Pre-imported templates win. The lab can also load the supplied GLB buffers
-- without uploading assets. Share one template per class, never per frame.
local storage = game:GetService("ReplicatedStorage")
local library = {}
local cache = {}
local vec = Vector3.new

local function decode(hex)
	local s = string.gsub(hex, "..", function(token)
		return string.char(tonumber(token, 16))
	end)
	return buffer.fromstring(s)
end

local function buildPart(service, mesh, stream, piece, name)
	local points, indices = decode(stream[1]), decode(stream[2])
	local vertices, uv = {}, {}
	local center, size = vec(table.unpack(piece.center)), vec(table.unpack(piece.size))
	for i = 0, buffer.len(points) - 1, 12 do
		local p = vec(buffer.readf32(points, i), buffer.readf32(points, i + 4), buffer.readf32(points, i + 8)) - center
		table.insert(vertices, mesh:AddVertex(p))
		local u = if name == "Hull" then p.Y / size.Y else p.X / size.X
		table.insert(uv, mesh:AddUV(Vector2.new(u + 0.5, p.Z / size.Z + 0.5)))
	end
	for i = 0, buffer.len(indices) - 1, 6 do
		local a, b, c =
			buffer.readu16(indices, i) + 1, buffer.readu16(indices, i + 2) + 1, buffer.readu16(indices, i + 4) + 1
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		mesh:SetFaceUVs(face, { uv[a], uv[b], uv[c] })
	end
	local part =
		service:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = name
	return part
end

local function bake(spec, entry, service)
	local streams = require(script.Parent.Geometry[spec.id])
	local parts = {}
	local ok, why = pcall(function()
		for name, piece in spec.pieces do
			local mesh = service:CreateEditableMesh()
			assert(mesh, "editable mesh budget unavailable")
			table.insert(entry.meshes, mesh)
			parts[name] = buildPart(service, mesh, streams[name], piece, name)
			task.wait()
		end
	end)
	if ok then
		entry.parts = parts
		entry.source = "Embedded"
	else
		for _, p in parts do
			p:Destroy()
		end
		for _, m in entry.meshes do
			m:Destroy()
		end
		table.clear(entry.meshes)
		warn("Tidewatch retaining ship proxies for " .. spec.id, why)
	end
end

function library.get(spec)
	local entry = cache[spec.id]
	if entry then
		return entry
	end
	entry = { source = "Proxy", meshes = {} }
	cache[spec.id] = entry
	local assets = storage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("ShipVisuals")
	local imported = folder and folder:FindFirstChild(spec.id)
	if imported then
		local parts = {}
		local complete = true
		for name in spec.pieces do
			local p = imported:FindFirstChild(name, true)
			if not p or not p:IsA("MeshPart") then
				complete = false
				break
			end
			parts[name] = p
		end
		if complete then
			entry.source, entry.parts = "Imported", parts
			return entry
		end
	end
	if workspace:GetAttribute("TidewatchShipProxies") ~= true then
		local ok, service = pcall(game.GetService, game, "AssetService")
		if ok and service then
			task.spawn(bake, spec, entry, service)
		end
	end
	return entry
end
return library
