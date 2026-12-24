--!strict
-- Square rings in world studs. Midpoints on the inner edge are reused from
-- the finer layer, so there are no cracks or one-sided boundary vertices.
local Rings = {}
export type Vertex = { x: number, z: number, layer: number, sample: number }
export type Grid = { step: number, half: number, side: number, heights: { number } }
export type Layout = { vertices: { Vertex }, triangles: { { number } }, grids: { Grid } }
function Rings.new(cells: number): Layout
	assert(cells % 4 == 0 and cells >= 8, "Expected a multiple of four")
	local vertices: { Vertex } = {}
	local triangles: { { number } } = {}
	local grids: { Grid } = {}
	local ids: { [number]: number } = {}
	local function key(x: number, z: number): number
		return z * 8192 + x
	end
	local function face(a: number, b: number, c: number)
		table.insert(triangles, { a, b, c })
	end
	-- A coarse cell meets at most one side of the fine square.
	local function tri(a: number, b: number, c: number)
		local function midpoint(i: number, j: number)
			local u, v = vertices[i], vertices[j]
			return ids[key((u.x + v.x) / 2, (u.z + v.z) / 2)]
		end
		local ab = midpoint(a, b)
		local bc = midpoint(b, c)
		local ca = midpoint(c, a)
		if ab then
			face(a, ab, c)
			face(ab, b, c)
		elseif bc then
			face(b, bc, a)
			face(bc, c, a)
		elseif ca then
			face(c, ca, b)
			face(ca, a, b)
		else
			face(a, b, c)
		end
	end
	for layer = 1, 3 do
		local step = 8 * 2 ^ (layer - 1)
		local half = cells * step / 2
		local side = cells + 1
		table.insert(grids, { step = step, half = half, side = side, heights = table.create(side ^ 2, 0) })
		local inner = if layer == 1 then 0 else half / 2
		for j = 0, cells do
			local z = j * step - half
			for i = 0, cells do
				local x = i * step - half
				if math.max(math.abs(x), math.abs(z)) >= inner and not ids[key(x, z)] then
					table.insert(vertices, { x = x, z = z, layer = layer, sample = 1 + j * side + i })
					ids[key(x, z)] = #vertices
				end
			end
		end
		for j = 0, cells - 1 do
			local z = j * step - half
			for i = 0, cells - 1 do
				local x = i * step - half
				if math.max(math.abs(x + step / 2), math.abs(z + step / 2)) > inner then
					local a, b = ids[key(x, z)], ids[key(x + step, z)]
					local c, d = ids[key(x, z + step)], ids[key(x + step, z + step)]
					tri(a, c, b)
					tri(b, c, d)
				end
			end
		end
	end
	return { vertices = vertices, triangles = triangles, grids = grids }
end

function Rings.sample(layout: Layout, x: number, z: number, t: number, params: any, wave: any)
	for _, grid in layout.grids do
		wave.sampleGrid(x - grid.half, z - grid.half, grid.step, grid.side, grid.side, t, params, grid.heights)
	end
end

-- Barycentric height on the exact diagonal used by the fine mesh.
function Rings.interpolate(a: number, b: number, c: number, d: number, u: number, v: number): number
	if u + v <= 1 then
		return a + (b - a) * u + (c - a) * v
	end
	return d + (c - d) * (1 - u) + (b - d) * (1 - v)
end
function Rings.height(grid: Grid, x: number, z: number): number?
	if math.abs(x) > grid.half or math.abs(z) > grid.half then
		return nil
	end
	local u, v = (x + grid.half) / grid.step, (z + grid.half) / grid.step
	local i = math.min(math.floor(u), grid.side - 2)
	local j = math.min(math.floor(v), grid.side - 2)
	local k = j * grid.side + i + 1
	local h = grid.heights
	return Rings.interpolate(h[k], h[k + 1], h[k + grid.side], h[k + grid.side + 1], u - i, v - j)
end
return Rings
