local E = require("../_lib/Expect")
local Rings = require("../../../client/App/Ocean/Rings")
local Detail = require("../../../client/App/Ocean/Detail")
local wave = require("../../../shared/Ocean/WaveField")
local profile = require("../../../shared/ShipPhysics/HullProfiles").get("HULL_84")
local function storm()
	return {
		version = wave.FLAT.version,
		seaLevelY = 0,
		exposureScale = wave.FLAT.exposureScale,
		components = {
			{ amp = 5, wavelength = 357.1, dir_deg = 270, phase = 0 },
			{ amp = 2.14, wavelength = 214.3, dir_deg = 250, phase = 0.2 },
			{ amp = 1.25, wavelength = 142.9, dir_deg = 290, phase = 0.8 },
		},
	}
end
return {
	["ring winding, area and seam incidence"] = function()
		local layout = Rings.cameraLayout()
		local edges = {}
		local area = 0
		local function edge(a, b)
			local key = math.min(a, b) * 100000 + math.max(a, b)
			edges[key] = (edges[key] or 0) + 1
		end
		for _, tri in layout.triangles do
			local a, b, c = layout.vertices[tri[1]], layout.vertices[tri[2]], layout.vertices[tri[3]]
			local normalY = (b.z - a.z) * (c.x - a.x) - (b.x - a.x) * (c.z - a.z)
			E.truthy(normalY > 0)
			area += normalY / 2
			edge(tri[1], tri[2])
			edge(tri[2], tri[3])
			edge(tri[3], tri[1])
		end
		local boundary = 0
		for key, n in edges do
			if n == 1 then
				local a = layout.vertices[math.floor(key / 100000)]
				local b = layout.vertices[key % 100000]
				E.truthy((math.abs(a.x) == 960 and a.x == b.x) or (math.abs(a.z) == 960 and a.z == b.z))
				boundary += 1
			else
				E.eq(n, 2)
			end
		end
		E.eq(boundary, 4 * 60)
		E.eq(area, 1920 ^ 2)
		E.truthy(#layout.triangles < 20000)
		print(
			string.format("Ocean %d vertices, %d faces, %d outer edges", #layout.vertices, #layout.triangles, boundary)
		)
	end,
	["sampleGrid matches scalar vertices and fine probe"] = function()
		local layout = Rings.cameraLayout()
		local p = storm()
		Rings.sample(layout, 32, 64, 130, p, wave)
		for _, v in layout.vertices do
			E.near(layout.grids[v.layer].heights[v.sample], wave.heightAt(32 + v.x, 64 + v.z, 130, p), 1e-9)
		end
		local fine = layout.grids[1]
		E.eq(Rings.height(fine, 193, 2), nil)
		E.eq(Rings.height(fine, 192, 192), fine.heights[#fine.heights])
		E.eq(Rings.height(fine, -192, -192), fine.heights[1])
		Rings.sample(layout, 32, 64, 134, wave.FLAT, wave)
		E.eq(Rings.height(fine, 14.5, 16.5), 0)
	end,
	["60 s synthetic sea interpolation at six moving samples"] = function()
		local p = storm()
		local errors = {}
		local grid = table.create(4, 0)
		for frame = 0, 3599 do
			local time = frame / 60
			local angle = time * 0.033
			local sn, cs = math.sin(angle), math.cos(angle)
			for _, point in profile.samplePoints do
				local x = -935 + time * 5 + point.starboard * cs + point.forward * sn
				local z = 2800 - time * 28 + point.starboard * sn - point.forward * cs
				local x0, z0 = math.floor(x / 8) * 8, math.floor(z / 8) * 8
				wave.sampleGrid(x0, z0, 8, 2, 2, time, p, grid)
				local mesh = Rings.interpolate(grid[1], grid[2], grid[3], grid[4], (x - x0) / 8, (z - z0) / 8)
				table.insert(errors, math.abs(mesh - wave.heightAt(x, z, time, p)))
			end
		end
		table.sort(errors)
		local p95 = errors[math.ceil(0.95 * #errors)]
		print(string.format("Mesh vs wave only: %d samples, p95 %.6f, max %.6f studs", #errors, p95, errors[#errors]))
		E.truthy(p95 <= 0.5 and errors[#errors] <= 1.5)
	end,
	["normal scroll preserves bytes and wraps without drift"] = function()
		local pixels = buffer.create(128 * 128 * 4)
		for i = 0, 127 do
			buffer.writeu8(pixels, i * 512, i)
		end
		local owner = { pixels = pixels, shifted = buffer.create(buffer.len(pixels)) }
		local row = Detail.shift(owner, 1 / 12)
		E.eq(row, 1)
		local first = buffer.readu8(owner.shifted, 0)
		local last = buffer.readu8(owner.shifted, 127 * 512)
		E.eq(first, 1)
		E.eq(last, 0)
		E.eq(Detail.shift(owner, 128 / 12), 0)
		E.eq(buffer.tostring(owner.shifted), buffer.tostring(pixels))
	end,
	["normal tile repeats without changing geometry"] = function()
		for i = 0, 16 do
			local a, b, c = Detail.normal(i / 16, 0)
			local x, y, z = Detail.normal(1 + i / 16, 1)
			E.near(a * a + b * b + c * c, 1, 1e-10)
			E.near(x, a, 1e-10)
			E.near(y, b, 1e-10)
			E.near(z, c, 1e-10)
		end
	end,
}
