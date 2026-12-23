--!strict
-- Straight-running torpedo: constant speed on a fixed heading, armed after
-- armingDistance, gone after maxRun. Fully determined by its launch, so
-- clients draw it (and its wake) from one launch event.
local Units = require("../Contracts/Units")

export type Spec = { speed: number, armingDistance: number, maxRun: number }
export type Torpedo = { x0: number, z0: number, dx: number, dz: number, t0: number, spec: Spec }
export type Hull = { x: number, z: number, heading_deg: number, length: number, beam: number }

local Torpedo = {}

function Torpedo.launch(x: number, z: number, heading_deg: number, spec: Spec, t0: number): Torpedo
	local dx, dz = Units.headingToDir(heading_deg)
	return { x0 = x, z0 = z, dx = dx, dz = dz, t0 = t0, spec = spec }
end

-- Distance run at serverTime t, clamped to [0, maxRun].
function Torpedo.distanceAt(tp: Torpedo, t: number): number
	return math.clamp((t - tp.t0) * tp.spec.speed, 0, tp.spec.maxRun)
end

function Torpedo.positionAt(tp: Torpedo, t: number): (number, number)
	local d = Torpedo.distanceAt(tp, t)
	return tp.x0 + tp.dx * d, tp.z0 + tp.dz * d
end

function Torpedo.isArmed(tp: Torpedo, t: number): boolean
	return Torpedo.distanceAt(tp, t) >= tp.spec.armingDistance
end

function Torpedo.isExpired(tp: Torpedo, t: number): boolean
	return (t - tp.t0) * tp.spec.speed >= tp.spec.maxRun
end

-- Heading that meets a target moving at constant velocity, by solving
-- |r + v t| = s t for the smallest positive t. Returns heading, time or nil.
function Torpedo.interceptHeading(
	sx: number,
	sz: number,
	tx: number,
	tz: number,
	tvx: number,
	tvz: number,
	speed: number
): (number?, number?)
	local rx, rz = tx - sx, tz - sz
	local a = tvx * tvx + tvz * tvz - speed * speed
	local b = 2 * (rx * tvx + rz * tvz)
	local c = rx * rx + rz * rz
	local t: number?
	if math.abs(a) < 1e-9 then
		if b < 0 then
			t = -c / b
		end
	else
		local disc = b * b - 4 * a * c
		if disc >= 0 then
			local root = math.sqrt(disc)
			local t1, t2 = (-b - root) / (2 * a), (-b + root) / (2 * a)
			local best = math.huge
			for _, cand in { t1, t2 } do
				if cand > 0 and cand < best then
					best = cand
				end
			end
			if best < math.huge then
				t = best
			end
		end
	end
	if not t then
		return nil, nil
	end
	return Units.dirToHeading(rx + tvx * t, rz + tvz * t), t
end

-- Segment a->b (world x-z) against the hull rectangle. Returns the fraction
-- along the segment where it first enters the hull, and the hit point in
-- hull-local (forward, starboard) studs; nil if no hit.
function Torpedo.segmentHitsHull(
	ax: number,
	az: number,
	bx: number,
	bz: number,
	hull: Hull
): (number?, number?, number?)
	local fx, fz = Units.headingToDir(hull.heading_deg) -- forward
	local sx, sz = -fz, fx -- starboard (right of forward when north is -Z)
	local function toLocal(x: number, z: number): (number, number)
		local px, pz = x - hull.x, z - hull.z
		return px * fx + pz * fz, px * sx + pz * sz
	end
	local af, as = toLocal(ax, az)
	local bf, bs = toLocal(bx, bz)
	local df, ds = bf - af, bs - as
	local hl, hb = hull.length / 2, hull.beam / 2
	local t0, t1 = 0, 1
	for _, slab in { { af, df, hl }, { as, ds, hb } } do
		local p, d, h = slab[1], slab[2], slab[3]
		if math.abs(d) < 1e-12 then
			if math.abs(p) > h then
				return nil, nil, nil
			end
		else
			local e1, e2 = (-h - p) / d, (h - p) / d
			if e1 > e2 then
				e1, e2 = e2, e1
			end
			t0, t1 = math.max(t0, e1), math.min(t1, e2)
			if t0 > t1 then
				return nil, nil, nil
			end
		end
	end
	return t0, af + df * t0, as + ds * t0
end

return table.freeze(Torpedo)
