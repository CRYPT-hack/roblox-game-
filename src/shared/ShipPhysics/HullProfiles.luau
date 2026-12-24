--!strict
local Shared = require("../Ocean/Dependencies")
local Units = Shared.Units
local classes = Shared.classes

local function point(starboard: number, forward: number)
	return table.freeze({ starboard = starboard, forward = forward })
end

-- Distances are studs. Both b and K are inverse lengths, so multiply the
-- per-metre coefficients by metres per stud, not studs per metre.
local function profile(id: string, length: number, beam: number, radius_m: number, speeds: { read [string]: number })
	local lengthRatio, beamRatio = length / 300, beam / 50
	local side, mid, endOffset = 22 * beamRatio, 70 * lengthRatio, 135 * lengthRatio
	local points = {
		point(0, endOffset),
		point(-side, mid),
		point(side, mid),
		point(-side, -mid),
		point(side, -mid),
		point(0, -endOffset),
	}
	-- The courier has provisional draft proportional to length, mass
	-- proportional to displaced volume, and the same response data as M08.
	return table.freeze({
		id = id,
		length = length,
		beam = beam,
		draft = 4.5 * Units.M_TO_STUDS * lengthRatio,
		mass_t = 3000 * lengthRatio ^ 2 * beamRatio,
		speeds_sps = speeds,
		cruise_sps = speeds.Cruise,
		maxSpeed_sps = speeds.Flank or speeds.Cruise,
		a = 0.02,
		b = 0.004 * Units.STUDS_TO_M,
		tau_engine = 8,
		K = Units.STUDS_TO_M / radius_m,
		tau_r = 6,
		turnSpeedLoss = 0.15,
		cruiseHeel_deg = 3,
		heavePeriod_s = 3,
		heaveDamping = 0.70,
		pitchPeriod_s = 3,
		pitchDamping = 0.70,
		rollPeriod_s = 10,
		rollDamping = 0.10,
		rollGain = 1.6,
		samplePoints = table.freeze(points),
	})
end

export type HullProfile = typeof(profile("", 0, 0, 1, { Cruise = 0 }))
local profiles: { [string]: HullProfile } = {
	HULL_84 = profile(classes.SupportM.hull, classes.SupportM.length, 50, 168, classes.SupportM.speeds_sps),
	HULL_40 = profile(classes.Courier.hull, classes.Courier.length, 24, 80, classes.Courier.speeds_sps),
}

local function get(id: Shared.HullProfileId): HullProfile
	local hull = profiles[id]
	assert(hull, "Unknown hull profile: " .. tostring(id))
	return hull
end

return table.freeze({ get = get })
