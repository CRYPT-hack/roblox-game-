--!strict
local Shared = require("../Ocean/Dependencies")
local Units = Shared.Units
local classes = Shared.classes

local function point(starboard: number, forward: number)
	return table.freeze({ starboard = starboard, forward = forward })
end

-- Distances are studs. Both b and K are inverse lengths, so multiply the
-- per-metre coefficients by metres per stud, not studs per metre.
local function profile(
	id: string,
	length: number,
	beam: number,
	radius_m: number,
	speeds: { read [string]: number },
	draft: number?,
	mass: number?
)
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
		draft = draft or 4.5 * Units.M_TO_STUDS * lengthRatio,
		mass_t = mass or 3000 * lengthRatio ^ 2 * beamRatio,
		speeds_sps = speeds,
		cruise_sps = speeds.Cruise,
		maxSpeed_sps = speeds.Flank or speeds.Cruise,
		a = 0.02,
		b = 0.004 * Units.STUDS_TO_M,
		tau_engine = 8,
		arrivalRadius = 150,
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

-- Dimensions and performance from ShipClassesV2. Only navigation uses
-- this mass. Combat holds its own flooding displacement under F-05.
local function combatHull(
	id: string,
	length: number,
	beam: number,
	draft: number,
	mass: number,
	turnDiameter: number,
	cruise: number,
	flank: number
)
	return profile(
		id,
		length,
		beam,
		turnDiameter / 2 * Units.STUDS_TO_M,
		table.freeze({
			Stop = 0,
			Slow = cruise * 0.5,
			Half = cruise * 0.75,
			Cruise = cruise,
			Flank = flank,
		}),
		draft,
		mass
	)
end

export type HullProfile = typeof(profile("", 0, 0, 1, { Cruise = 0 }))
local profiles: { [string]: HullProfile } = {
	HULL_58 = combatHull("HULL_58", 207.1, 30.36, 9.29, 650, 621.4, 42.86, 71.43),
	HULL_96 = combatHull("HULL_96", 342.9, 42.86, 13.57, 3300, 1303, 32.14, 51.79),
	HULL_118 = combatHull("HULL_118", 421.4, 46.43, 15, 4600, 1475, 32.14, 53.57),
	HULL_172 = combatHull("HULL_172", 614.3, 67.86, 23.21, 11500, 2580, 28.57, 46.43),
	HULL_84 = profile(classes.SupportM.hull, classes.SupportM.length, 50, 168, classes.SupportM.speeds_sps),
	HULL_40 = profile(classes.Courier.hull, classes.Courier.length, 24, 80, classes.Courier.speeds_sps),
}

local function get(id: Shared.HullProfileId): HullProfile
	local hull = profiles[id]
	assert(hull, "Unknown hull profile: " .. tostring(id))
	return hull
end

return table.freeze({ get = get })
