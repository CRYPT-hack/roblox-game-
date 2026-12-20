--!strict
local Shared = require("../Ocean/Dependencies")
local HullProfiles = require("./HullProfiles")
local Units = Shared.Units
local Autopilot = {}
local ARRIVAL_SQUARED = 150 ^ 2

function Autopilot.step(
	s: Shared.PlanarState,
	waypoints: { Shared.Vec2 },
	wpIndex: number,
	speedSetting: Shared.SpeedSetting,
	profile: HullProfiles.HullProfile
): (Shared.Control, number)
	-- Wire indices are one-based. Zero stays idle, even on the next tick.
	while wpIndex >= 1 and wpIndex <= #waypoints do
		local point = waypoints[wpIndex]
		local dx, dz = point.x - s.x, point.z - s.z
		if dx * dx + dz * dz > ARRIVAL_SQUARED then
			local heading = Units.dirToHeading(dx, dz)
			local delta = (heading - s.heading_deg + 180) % 360 - 180
			local speed = profile.speeds_sps[speedSetting] or 0
			return {
				throttleTarget = speed / profile.maxSpeed_sps,
				rudderTarget = if speed > 0 then math.clamp(delta / 3, -1, 1) else 0,
			},
				wpIndex
		end
		wpIndex += 1
	end
	return { throttleTarget = 0, rudderTarget = 0 }, 0
end

return table.freeze(Autopilot)
