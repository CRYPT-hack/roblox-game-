--!strict
local Shared = require("../Ocean/Dependencies")
local HullProfiles = require("./HullProfiles")
local Units = Shared.Units
export type PlanarState = Shared.PlanarState
export type Control = Shared.Control

local ShipDynamics = {}
local MAX_YAW_DPS = 3

-- M0 kinematics only. Throttle is the fraction of this hull's maximum speed.
function ShipDynamics.step(
	s: PlanarState,
	c: Control,
	_env: Shared.SeaEnv,
	profile: HullProfiles.HullProfile,
	dt: number
): PlanarState
	local throttle = math.clamp(c.throttleTarget, 0, 1)
	local rudder = math.clamp(c.rudderTarget, -1, 1)
	local u = throttle * profile.maxSpeed_sps
	local r = if u > 0 then MAX_YAW_DPS * rudder else 0
	local heading = Units.wrapDeg(s.heading_deg + r * dt)
	local dx, dz = Units.headingToDir(heading)
	return {
		x = s.x + u * dt * dx,
		z = s.z + u * dt * dz,
		heading_deg = heading,
		u_sps = u,
		r_dps = r,
		throttle = throttle,
		rudder = rudder,
	}
end
return table.freeze(ShipDynamics)
