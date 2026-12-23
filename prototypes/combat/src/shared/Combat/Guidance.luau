--!strict
-- Missile guidance (play abstraction) in the horizontal plane (the missile holds a fixed
-- cruise height). Proportional navigation: lateral accel a = N * Vc * dLambda/dt,
-- turn rate = a / V, capped. A pursuit phase turns the missile toward the
-- line of sight first when it starts pointing well away from it.
-- Angles inside are standard math angles in the x-z plane; the public
-- heading uses the project convention (0 = north = -Z).
local Units = require("../Contracts/Units")

export type Spec = {
	speed: number, -- studs/s
	navGain: number, -- N
	turnCap_dps: number,
	maxFlight_s: number,
	hitRadius: number,
	pursuitAngle_deg: number?, -- use pursuit while |LOS error| exceeds this (default 60)
}
export type Missile = { x: number, z: number, psi: number, t: number, alive: boolean }
export type Target = { x: number, z: number, vx: number, vz: number }

local Guidance = {}

function Guidance.launch(x: number, z: number, heading_deg: number): Missile
	local dx, dz = Units.headingToDir(heading_deg)
	return { x = x, z = z, psi = math.atan2(dz, dx), t = 0, alive = true }
end

function Guidance.heading(m: Missile): number
	return Units.dirToHeading(math.cos(m.psi), math.sin(m.psi))
end

local function wrapPi(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- One step. Returns "HIT", "EXPIRED" or nil. Hit test uses the closest
-- approach inside the step so fast missiles cannot tunnel through.
function Guidance.step(m: Missile, target: Target, spec: Spec, dt: number): string?
	if not m.alive then
		return nil
	end
	local v = spec.speed
	local vx, vz = v * math.cos(m.psi), v * math.sin(m.psi)
	local rx, rz = target.x - m.x, target.z - m.z
	local r2 = rx * rx + rz * rz
	local cap = math.rad(spec.turnCap_dps)
	local omega
	local losError = wrapPi(math.atan2(rz, rx) - m.psi)
	if math.abs(losError) > math.rad(spec.pursuitAngle_deg or 60) then
		omega = if losError > 0 then cap else -cap
	else
		local rvx, rvz = target.vx - vx, target.vz - vz
		local lambdaDot = (rx * rvz - rz * rvx) / math.max(r2, 1e-6)
		local closing = -(rx * rvx + rz * rvz) / math.max(math.sqrt(r2), 1e-6)
		omega = math.clamp(spec.navGain * closing * lambdaDot / v, -cap, cap)
	end
	m.psi = wrapPi(m.psi + omega * dt)
	vx, vz = v * math.cos(m.psi), v * math.sin(m.psi)
	-- Relative motion over the step: closest approach of missile to target.
	local wx, wz = vx - target.vx, vz - target.vz
	local w2 = wx * wx + wz * wz
	local s = if w2 > 0 then math.clamp((rx * wx + rz * wz) / w2, 0, dt) else 0
	local cx, cz = rx - wx * s, rz - wz * s
	m.x += vx * dt
	m.z += vz * dt
	m.t += dt
	if cx * cx + cz * cz <= spec.hitRadius * spec.hitRadius then
		m.alive = false
		return "HIT"
	end
	if m.t >= spec.maxFlight_s then
		m.alive = false
		return "EXPIRED"
	end
	return nil
end

-- Point defence as a hazard rate: inside radius R the missile is destroyed at
-- lambda(r) = lambda0 * (1 - r / R) per second. Per-tick kill chance is
-- 1 - exp(-lambda * dt). Survival flying straight in from R at speed V is
-- exp(-lambda0 * R / (2 V)).
function Guidance.pdHazard(r: number, radius: number, lambda0: number): number
	if r >= radius then
		return 0
	end
	return lambda0 * (1 - r / radius)
end

function Guidance.pdKillChance(r: number, radius: number, lambda0: number, dt: number): number
	return 1 - math.exp(-Guidance.pdHazard(r, radius, lambda0) * dt)
end

function Guidance.pdSurvival(radius: number, lambda0: number, speed: number): number
	return math.exp(-lambda0 * radius / (2 * speed))
end

return table.freeze(Guidance)
