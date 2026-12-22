--!strict
local Types = require("../Contracts/Types")
type Vec2 = Types.Vec2
type Map = { read islands: { read [number]: { read center: Vec2, read radius: number } } }
local RouteMath = {}

local function distance(a: Vec2, b: Vec2): number
	local x, z = b.x - a.x, b.z - a.z
	return math.sqrt(x * x + z * z)
end
local function fraction(p: Vec2, a: Vec2, b: Vec2): number
	local x, z = b.x - a.x, b.z - a.z
	local squared = x * x + z * z
	if squared == 0 then
		return 0
	end
	return math.clamp(((p.x - a.x) * x + (p.z - a.z) * z) / squared, 0, 1)
end

-- Geometry uses full polylines, including the origin at index 1.
function RouteMath.length(wps: { Vec2 }): number
	local total = 0
	for i = 2, #wps do
		total += distance(wps[i - 1], wps[i])
	end
	return total
end

-- wpIndex points to the next vertex in the polyline. For a wire route,
-- prepend its start and add one to the nonzero wire wpIndex.
function RouteMath.progress(pos: Vec2, wps: { Vec2 }, wpIndex: number): number
	if wpIndex <= 1 then
		return 0
	end
	local total = RouteMath.length(wps)
	if total == 0 then
		return 0
	end
	if wpIndex > #wps then
		return 1
	end
	local travelled = 0
	for i = 2, wpIndex do
		local a, b = wps[i - 1], wps[i]
		local portion = if i == wpIndex then fraction(pos, a, b) else 1
		travelled += distance(a, b) * portion
	end
	return math.clamp(travelled / total, 0, 1)
end

function RouteMath.clearance(a: Vec2, b: Vec2, center: Vec2, radius: number): number
	local t = fraction(center, a, b)
	return distance(center, { x = a.x + t * (b.x - a.x), z = a.z + t * (b.z - a.z) }) - radius
end

function RouteMath.legClear(a: Vec2, b: Vec2, mapRegions: Map, margin: number): boolean
	for _, island in mapRegions.islands do
		if RouteMath.clearance(a, b, island.center, island.radius) < margin then
			return false
		end
	end
	return true
end

return table.freeze(RouteMath)
