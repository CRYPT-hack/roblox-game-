--!strict
-- Square rings in world studs. Midpoints on the inner edge are reused from
-- the finer layer, so there are no cracks or one-sided boundary vertices.
local Rings = {}
export type Vertex = { x: number, z: number, layer: number, sample: number, y: number }
export type Grid = {
	step: number,
	half: number,
	side: number,
	heights: { number },
	scratch: { number },
	faces: { [number]: { { number } } },
}
export type Layout = { vertices: { Vertex }, triangles: { { number } }, grids: { Grid }, scale: number }
function Rings.scaleFor(distance: number): number
	return if distance <= 800 then 1 elseif distance <= 1600 then 2 else 4
end

-- Keep topology, vertex indices, height buffers and lookup tables across zooms.
function Rings.rescale(layout: Layout, scale: number): boolean
	if layout.scale == scale then
		return false
	end
	assert(scale == 1 or scale == 2 or scale == 4, "Expected 1x, 2x or 4x")
	local ratio = scale / layout.scale
	for _, grid in layout.grids do
		grid.step *= ratio
		grid.half *= ratio
	end
	for _, v in layout.vertices do
		v.x *= ratio
		v.z *= ratio
	end
	layout.scale = scale
	return true
end

-- Square distance, measured from the very same snapped origin as the vertices.
function Rings.blendAt(layout: Layout, x: number, z: number): number
	local outer = layout.grids[3]
	local remaining = outer.half - math.max(math.abs(x), math.abs(z))
	return math.clamp(remaining / (2 * outer.step), 0, 1)
end

function Rings.new(core: number, margin: number?): Layout
	local cells = core
	assert(cells % 4 == 0 and cells >= 8, "Expected a multiple of four")
	local vertices: { Vertex } = {}
	local triangles: { { number } } = {}
	local grids: { Grid } = {}
	local ids: { [number]: number } = {}
	local function key(x: number, z: number): number
		return z * 8192 + x
	end
	local cell: { { number } } = {}
	local function face(a: number, b: number, c: number)
		local triangle = { a, b, c }
		table.insert(triangles, triangle)
		table.insert(cell, triangle)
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
		if layer == 3 then
			cells = core + 2 * (margin or 0)
		end
		local step = 8 * 2 ^ (layer - 1)
		local half = cells * step / 2
		local side = cells + 1
		table.insert(
			grids,
			{ step = step, half = half, side = side, heights = table.create(side ^ 2, 0), scratch = {}, faces = {} }
		)
		local inner = if layer == 1 then 0 else grids[layer - 1].half
		for j = 0, cells do
			local z = j * step - half
			for i = 0, cells do
				local x = i * step - half
				if math.max(math.abs(x), math.abs(z)) >= inner and not ids[key(x, z)] then
					table.insert(vertices, { x = x, z = z, layer = layer, sample = 1 + j * side + i, y = 0 })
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
					cell = {}
					grids[layer].faces[1 + j * cells + i] = cell
					-- Align the two same-sign corners with the square fade's
					-- crease. The opposite corners already use the right diagonal.
					if layer == 3 and x == z and math.abs(x + step / 2) > half - 2 * step then
						tri(a, c, d)
						tri(a, d, b)
					else
						tri(a, c, b)
						tri(b, c, d)
					end
				end
			end
		end
	end
	return { vertices = vertices, triangles = triangles, grids = grids, scale = 1 }
end

-- Keep both ends of a 300-stud ship clear of the fade at a focus
-- offset of 700 studs, even with a 16-stud center snap. Only the
-- coarse grid grows. Its last two cells still meet the flat plane.
function Rings.cameraLayout(): Layout
	return Rings.new(48, 6)
end

function Rings.sample(layout: Layout, x: number, z: number, t: number, params: any, wave: any)
	for layer, grid in layout.grids do
		local side, step = grid.side, grid.step
		local x0, z0 = x - grid.half, z - grid.half
		if layer == 1 then
			wave.sampleGrid(x0, z0, step, side, side, t, params, grid.heights)
			continue
		end
		-- Keep one coincident seam for the slope stencil. The interior
		-- belongs to the finer ring and never contributes a vertex here.
		local width = (grid.half - layout.grids[layer - 1].half) / step + 1
		local function strip(i: number, j: number, nx: number, nz: number)
			wave.sampleGrid(x0 + i * step, z0 + j * step, step, nx, nz, t, params, grid.scratch)
			for row = 0, nz - 1 do
				table.move(grid.scratch, row * nx + 1, (row + 1) * nx, (j + row) * side + i + 1, grid.heights)
			end
		end
		strip(0, 0, side, width)
		strip(0, side - width, side, width)
		strip(0, width, width, side - 2 * width)
		strip(side - width, width, width, side - 2 * width)
	end
	local level = params.seaLevelY
	for _, p in layout.vertices do
		local raw = layout.grids[p.layer].heights[p.sample]
		p.y = level + (raw - level) * Rings.blendAt(layout, p.x, p.z)
	end
end

-- Inspect rendered triangles in all bands, including split cells along the
-- joins. The public renderer handles map bounds and the static plane.
function Rings.renderedHeight(layout: Layout, x: number, z: number, level: number): number
	for _, grid in layout.grids do
		if math.max(math.abs(x), math.abs(z)) > grid.half then
			continue
		end
		local cells = grid.side - 1
		local i = math.clamp(math.floor((x + grid.half) / grid.step), 0, cells - 1)
		local j = math.clamp(math.floor((z + grid.half) / grid.step), 0, cells - 1)
		local faces = grid.faces[1 + j * cells + i]
		for _, tri in faces do
			local a, b, c = layout.vertices[tri[1]], layout.vertices[tri[2]], layout.vertices[tri[3]]
			local bx, bz, cx, cz = b.x - a.x, b.z - a.z, c.x - a.x, c.z - a.z
			local dx, dz = x - a.x, z - a.z
			local det = bx * cz - bz * cx
			local u, v = (dx * cz - dz * cx) / det, (bx * dz - bz * dx) / det
			if u >= -1e-8 and v >= -1e-8 and u + v <= 1.00000001 then
				return a.y + u * (b.y - a.y) + v * (c.y - a.y)
			end
		end
		error("Uncovered ocean cell")
	end
	return level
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
