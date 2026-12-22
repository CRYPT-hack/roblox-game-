--!strict
local M_TO_STUDS = 1 / 0.28
local Units = {
	M_TO_STUDS = M_TO_STUDS,
	STUDS_TO_M = 0.28,
	G_STUDS = 9.81 * M_TO_STUDS,
	SEA_LEVEL_Y = 0,
}

function Units.wrapDeg(deg: number): number
	local wrapped = deg % 360
	return if wrapped == 360 then 0 else wrapped
end

function Units.headingToDir(deg: number): (number, number)
	local radians = math.rad(deg)
	return math.sin(radians), -math.cos(radians)
end

function Units.dirToHeading(dx: number, dz: number): number
	if dx == 0 and dz == 0 then
		return 0
	end
	return Units.wrapDeg(math.deg(math.atan2(dx, -dz)))
end

return table.freeze(Units)
