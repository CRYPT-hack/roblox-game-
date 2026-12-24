--!strict
local Shared = require("../Ocean/Dependencies")
local HullProfiles = require("./HullProfiles")
local Units = Shared.Units
local Autopilot = {}
local function distance(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

-- Project onto the active leg. Extend the lookahead around bends instead
-- of waiting until the bow reaches the next waypoint before steering.
local function aim(s: Shared.PlanarState, route: { Shared.Vec2 }, index: number, look: number): (number, number)
	local prev, goal = route[index - 1], route[index]
	local dx, dz = goal.x - s.x, goal.z - s.z
	local left = distance(dx, dz)
	if prev then
		local a, b = goal.x - prev.x, goal.z - prev.z
		local length = distance(a, b)
		if length > 0 then
			left = math.clamp((dx * a + dz * b) / length, 0, length)
			if left >= look then
				return dx - a * (left - look) / length, dz - b * (left - look) / length
			end
		end
	end
	local nextPoint = route[index + 1]
	if nextPoint and left < look then
		local a, b = nextPoint.x - goal.x, nextPoint.z - goal.z
		local fraction = math.min(1, (look - left) / math.max(distance(a, b), 1e-6))
		return dx + fraction * a, dz + fraction * b
	end
	return dx, dz
end

function Autopilot.step(
	s: Shared.PlanarState,
	waypoints: { Shared.Vec2 },
	wpIndex: number,
	speedSetting: Shared.SpeedSetting,
	profile: HullProfiles.HullProfile
): (Shared.Control & { berth: boolean? }, number)
	local speed = profile.speeds_sps[speedSetting] or 0
	while wpIndex >= 1 and wpIndex <= #waypoints do
		local point = waypoints[wpIndex]
		local range = distance(point.x - s.x, point.z - s.z)
		if range > profile.arrivalRadius then
			local look = math.max(2 * profile.length, 3 * s.u_sps)
			local dx, dz = aim(s, waypoints, wpIndex, look)
			local angle = math.rad((Units.dirToHeading(dx, dz) - s.heading_deg + 180) % 360 - 180)

			-- Pure pursuit curvature, with yaw-rate feedback to damp the lag.
			local steer = 1.4 * 2 * math.sin(math.clamp(angle, -math.pi / 2, math.pi / 2)) / (profile.K * look)
			local feedback = 0.4 * math.rad(s.r_dps) * profile.tau_r / (profile.K * look)
			local command = math.clamp(steer - feedback, -1, 1)
			return {
				throttleTarget = speed / profile.maxSpeed_sps,
				rudderTarget = if speed == 0 or math.abs(command) < 0.001 then 0 else command,
			},
				wpIndex
		end
		wpIndex += 1
	end
	return { throttleTarget = 0, rudderTarget = 0, berth = #waypoints > 0 }, 0
end
return table.freeze(Autopilot)
