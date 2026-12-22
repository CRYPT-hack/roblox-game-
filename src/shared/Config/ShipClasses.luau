--!strict
local Units = require("../Contracts/Units")

local function class(hull: string, length_m: number, speeds_mps: { [string]: number })
	local speeds_sps: { [string]: number } = {}
	for setting, speed in speeds_mps do
		speeds_sps[setting] = speed * Units.M_TO_STUDS
	end
	return table.freeze({ hull = hull, length = length_m * Units.M_TO_STUDS, speeds_sps = table.freeze(speeds_sps) })
end

return table.freeze({
	SupportM = class("HULL_84", 84, { Stop = 0, Slow = 4, Half = 6, Cruise = 8 }),
	Courier = class("HULL_40", 40, { Stop = 0, Slow = 6, Half = 12, Cruise = 18, Flank = 22 }),
})
