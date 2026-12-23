--!strict
-- Projectile flight with gravity and quadratic drag, fixed-step Heun (RK2).
-- a(v) = -k |v| v - g * up.  k is one tuning coefficient per shell (1/stud),
-- standing in for 0.5 * rho * Cd * A / m. Pure: plain {x, y, z} tables only.
local Units = require("../Contracts/Units")

export type V3 = { x: number, y: number, z: number }
export type Options = { g: number?, dt: number?, groundY: number?, maxT: number?, record: boolean? }
export type Result = {
	hit: boolean,
	point: V3,
	time: number,
	velocity: V3,
	steps: number,
	path: { V3 }?,
}

local Ballistics = {}
Ballistics.DT = 1 / 60
Ballistics.G = Units.G_STUDS

-- One allocation-free step. Returns the new position and velocity.
function Ballistics.step(
	px: number,
	py: number,
	pz: number,
	vx: number,
	vy: number,
	vz: number,
	k: number,
	g: number,
	dt: number
): (number, number, number, number, number, number)
	local s1 = math.sqrt(vx * vx + vy * vy + vz * vz)
	local ax1, ay1, az1 = -k * s1 * vx, -k * s1 * vy - g, -k * s1 * vz
	local qx, qy, qz = vx + ax1 * dt, vy + ay1 * dt, vz + az1 * dt
	local s2 = math.sqrt(qx * qx + qy * qy + qz * qz)
	local ax2, ay2, az2 = -k * s2 * qx, -k * s2 * qy - g, -k * s2 * qz
	local nvx = vx + 0.5 * (ax1 + ax2) * dt
	local nvy = vy + 0.5 * (ay1 + ay2) * dt
	local nvz = vz + 0.5 * (az1 + az2) * dt
	return px + 0.5 * (vx + nvx) * dt, py + 0.5 * (vy + nvy) * dt, pz + 0.5 * (vz + nvz) * dt, nvx, nvy, nvz
end

-- Fly until the shell descends through groundY (default sea level) or maxT.
-- The crossing point is interpolated linearly inside the last step.
function Ballistics.simulate(origin: V3, velocity: V3, k: number, opts: Options?): Result
	local o = opts or {}
	local g = o.g or Ballistics.G
	local dt = o.dt or Ballistics.DT
	local groundY = o.groundY or Units.SEA_LEVEL_Y
	local maxT = o.maxT or 60
	local path: { V3 }? = if o.record then { { x = origin.x, y = origin.y, z = origin.z } } else nil
	local px, py, pz = origin.x, origin.y, origin.z
	local vx, vy, vz = velocity.x, velocity.y, velocity.z
	local t, steps = 0, 0
	while t < maxT do
		local nx, ny, nz, nvx, nvy, nvz = Ballistics.step(px, py, pz, vx, vy, vz, k, g, dt)
		steps += 1
		if ny <= groundY and nvy < 0 then
			local f = if py ~= ny then (py - groundY) / (py - ny) else 1
			f = math.clamp(f, 0, 1)
			local point = { x = px + (nx - px) * f, y = groundY, z = pz + (nz - pz) * f }
			if path then
				table.insert(path, point)
			end
			return {
				hit = true,
				point = point,
				time = t + f * dt,
				velocity = { x = vx + (nvx - vx) * f, y = vy + (nvy - vy) * f, z = vz + (nvz - vz) * f },
				steps = steps,
				path = path,
			}
		end
		px, py, pz, vx, vy, vz = nx, ny, nz, nvx, nvy, nvz
		t += dt
		if path then
			table.insert(path, { x = px, y = py, z = pz })
		end
	end
	return {
		hit = false,
		point = { x = px, y = py, z = pz },
		time = t,
		velocity = { x = vx, y = vy, z = vz },
		steps = steps,
		path = path,
	}
end

-- Muzzle velocity from speed, compass heading (0 = north = -Z) and elevation.
function Ballistics.velocityFrom(speed: number, heading_deg: number, elev_rad: number): V3
	local h = math.rad(heading_deg)
	local horizontal = speed * math.cos(elev_rad)
	return { x = horizontal * math.sin(h), y = speed * math.sin(elev_rad), z = -horizontal * math.cos(h) }
end

-- Closed form without drag. dy = targetY - originY. Returns (low, high) in
-- radians, or nil when the range is out of reach.
function Ballistics.noDragElevation(speed: number, range: number, dy: number, g: number?): (number?, number?)
	local gg = g or Ballistics.G
	if range <= 0 then
		return nil, nil
	end
	local v2 = speed * speed
	local disc = v2 * v2 - gg * (gg * range * range + 2 * dy * v2)
	if disc < 0 then
		return nil, nil
	end
	local root = math.sqrt(disc)
	return math.atan((v2 - root) / (gg * range)), math.atan((v2 + root) / (gg * range))
end

-- Horizontal distance flown before descending to dy (relative), with time and impact velocity.
function Ballistics.rangeFor(
	speed: number,
	elev: number,
	dy: number,
	k: number,
	opts: Options?
): (number, number, V3, boolean)
	local o = opts or {}
	local r = Ballistics.simulate(
		{ x = 0, y = 0, z = 0 },
		{ x = speed * math.cos(elev), y = speed * math.sin(elev), z = 0 },
		k,
		{
			g = o.g,
			dt = o.dt,
			groundY = dy,
			maxT = o.maxT or 120,
		}
	)
	return r.point.x, r.time, r.velocity, r.hit
end

-- Golden-section search for the elevation of maximum range (unimodal on [0, 60 deg]).
-- Results are memoised per (speed, k, dy rounded to 1 stud, g, dt): the
-- search costs ~40 flights, so firing solutions reuse it.
local maxRangeCache: { [string]: { number } } = {}
local maxRangeCacheSize = 0

function Ballistics.maxRange(speed: number, dy: number, k: number, opts: Options?): (number, number)
	local o = opts or {}
	local key =
		string.format("%.6g|%.6g|%d|%.6g|%.6g", speed, k, math.round(dy), o.g or Ballistics.G, o.dt or Ballistics.DT)
	local hit = maxRangeCache[key]
	if hit then
		return hit[1], hit[2]
	end
	local range, elev = Ballistics.searchMaxRange(speed, math.round(dy), k, opts)
	if maxRangeCacheSize >= 512 then
		table.clear(maxRangeCache)
		maxRangeCacheSize = 0
	end
	maxRangeCache[key] = { range, elev }
	maxRangeCacheSize += 1
	return range, elev
end

function Ballistics.searchMaxRange(speed: number, dy: number, k: number, opts: Options?): (number, number)
	local a, b = 0, math.rad(60)
	local phi = (math.sqrt(5) - 1) / 2
	local c, d = b - phi * (b - a), a + phi * (b - a)
	local fc, fd = Ballistics.rangeFor(speed, c, dy, k, opts), Ballistics.rangeFor(speed, d, dy, k, opts)
	for _ = 1, 40 do
		if fc > fd then
			b, d, fd = d, c, fc
			c = b - phi * (b - a)
			fc = Ballistics.rangeFor(speed, c, dy, k, opts)
		else
			a, c, fc = c, d, fd
			d = a + phi * (b - a)
			fd = Ballistics.rangeFor(speed, d, dy, k, opts)
		end
	end
	local best = (a + b) / 2
	return Ballistics.rangeFor(speed, best, dy, k, opts), best
end

export type Solution = { elev: number, time: number, range: number, iterations: number, impactVelocity: V3 }

-- Firing solution with drag: Illinois (modified regula falsi) on range(elev) - target.
-- Low arc searches [-10 deg, elev(maxRange)], high arc [elev(maxRange), 89 deg].
-- Converged when |range error| <= tol (default 0.25 stud). nil = out of range.
function Ballistics.solveElevation(
	speed: number,
	range: number,
	dy: number,
	k: number,
	opts: (Options & { high: boolean?, tol: number?, maxIter: number? })?
): Solution?
	local o: any = opts or {}
	local tol = o.tol or 0.25
	local maxR, peak = Ballistics.maxRange(speed, dy, k, o)
	if range > maxR then
		return nil
	end
	local a, b
	if o.high then
		a, b = math.rad(89), peak
	else
		a, b = math.rad(-10), peak
	end
	local function f(e: number): number
		local x = Ballistics.rangeFor(speed, e, dy, k, o)
		return x - range
	end
	local fa, fb = f(a), f(b)
	if fa > 0 then
		-- Even the flattest shot overshoots (target far below): accept the bound.
		local x, t, v = Ballistics.rangeFor(speed, a, dy, k, o)
		return { elev = a, time = t, range = x, iterations = 0, impactVelocity = v }
	end
	local side = 0
	local e, fe = b, fb
	local iterations = 0
	for i = 1, o.maxIter or 60 do
		iterations = i
		e = (a * fb - b * fa) / (fb - fa)
		fe = f(e)
		if math.abs(fe) <= tol then
			break
		end
		if (fe < 0) == (fa < 0) then
			a, fa = e, fe
			if side == -1 then
				fb /= 2
			end
			side = -1
		else
			b, fb = e, fe
			if side == 1 then
				fa /= 2
			end
			side = 1
		end
	end
	local x, t, v = Ballistics.rangeFor(speed, e, dy, k, o)
	return { elev = e, time = t, range = x, iterations = iterations, impactVelocity = v }
end

function Ballistics.timeOfFlight(speed: number, range: number, dy: number, k: number, opts: Options?): number?
	local s = Ballistics.solveElevation(speed, range, dy, k, opts :: any)
	return if s then s.time else nil
end

export type Lead = { aim: V3, heading_deg: number, elev: number, time: number, iterations: number }

-- Lead for a target moving at constant horizontal velocity (studs/s).
-- Fixed-point iteration on the intercept time until it changes < 1 ms.
function Ballistics.lead(
	shooter: V3,
	target: V3,
	targetVel: { x: number, z: number },
	speed: number,
	k: number,
	opts: Options?
): Lead?
	local tof = 0
	local aim = { x = target.x, y = target.y, z = target.z }
	for i = 1, 12 do
		aim = { x = target.x + targetVel.x * tof, y = target.y, z = target.z + targetVel.z * tof }
		local dx, dz = aim.x - shooter.x, aim.z - shooter.z
		local s = Ballistics.solveElevation(speed, math.sqrt(dx * dx + dz * dz), aim.y - shooter.y, k, opts :: any)
		if not s then
			return nil
		end
		local done = math.abs(s.time - tof) < 1e-3
		tof = s.time
		if done then
			return { aim = aim, heading_deg = Units.dirToHeading(dx, dz), elev = s.elev, time = tof, iterations = i }
		end
	end
	return nil
end

return table.freeze(Ballistics)
