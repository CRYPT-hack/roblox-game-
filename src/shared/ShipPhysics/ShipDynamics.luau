--!strict
local Shared = require("../Ocean/Dependencies")
local HullProfiles = require("./HullProfiles")
local Units = Shared.Units
export type PlanarState = Shared.PlanarState
export type Control = Shared.Control & { berth: boolean? }

local ShipDynamics = {}
-- The steady full-rudder solution is u = (1 - loss) * cruise.
local function turnDrag(hull: HullProfiles.HullProfile)
	local cruise = hull.cruise_sps
	local turn = (1 - hull.turnSpeedLoss) * cruise
	return (cruise - turn) * (hull.a + hull.b * (cruise + turn)) / (hull.K * turn * turn)
end

function ShipDynamics.step(
	s: PlanarState,
	c: Control,
	env: Shared.SeaEnv,
	profile: HullProfiles.HullProfile,
	dt: number
): PlanarState
	local target = math.clamp(c.throttleTarget, 0, 1)
	local rudder = math.clamp(c.rudderTarget, -1, 1)
	-- Stop disengages the propeller immediately, even as the engine winds down.
	local throttle = target + (s.throttle - target) * math.exp(-dt / profile.tau_engine)
	local demand = if target == 0 then 0 else profile.maxSpeed_sps * throttle * (1 - env.speedLossFactor)
	local thrust = demand * (profile.a + profile.b * demand)
	local drag = s.u_sps * (profile.a + profile.b * s.u_sps + turnDrag(profile) * math.abs(math.rad(s.r_dps)))
	-- At the final waypoint engage reverse thrust to berth inside the approach
	-- radius. An explicit Stop en route coasts without this assist (P-05).
	local brake = if c.berth then profile.maxSpeed_sps ^ 2 / (2 * profile.arrivalRadius) else 0
	local u = math.max(0, s.u_sps + (thrust - drag - brake) * dt)
	local surge = (s.u_sps + u) / 2
	local desired = math.deg(profile.K * rudder * surge)
	local yaw = desired + (s.r_dps - desired) * math.exp(-dt / profile.tau_r)
	local turn = dt * (yaw + s.r_dps) / 2
	local dx, dz = Units.headingToDir(s.heading_deg + turn / 2)
	return {
		x = s.x + surge * dt * dx,
		z = s.z + surge * dt * dz,
		heading_deg = Units.wrapDeg(s.heading_deg + turn),
		u_sps = u,
		r_dps = yaw,
		throttle = throttle,
		rudder = rudder,
	}
end
return table.freeze(ShipDynamics)
