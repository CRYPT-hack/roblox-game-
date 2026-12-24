--!strict
local Expect = require("../_lib/Expect")
local Pose = require("../../../shared/ShipPhysics/Seakeeping")
local hull = require("../../../shared/ShipPhysics/HullProfiles").get("HULL_84")
local Wave = require("../../../shared/Ocean/WaveField")
local Weather = require("../../../shared/Ocean/WeatherWaves")
local Sample = require("../../../shared/Contracts/SampleData")
local Map = require("../../../shared/Config/MapRegions")
local Mission = require("../../../shared/Config/Missions/STRAIT_01")
local Rings = require("../../../client/App/Ocean/Rings")

local function run(cx: number, heading: number)
	local params = Weather.paramsFor(Sample.storm, Map)
	local state = { x = cx, z = 0, heading_deg = heading, u_sps = 0, r_dps = 0, throttle = 0, rudder = 0 }
	local ps = Pose.new(hull)
	local sh, ch = math.sin(math.rad(heading)), math.cos(math.rad(heading))
	local heights = table.create(4, 0)
	local maxGap, maxRoll = 0, 0
	for frame = 1, 300 * 60 do
		local t = frame / 60
		local q = Pose.step(ps, hull, state, t, params, 1 / 60)
		local r, p = math.rad(q.roll_deg), math.rad(q.pitch_deg)
		local sr, cr, sp, cp = math.sin(r), math.cos(r), math.sin(p), math.cos(p)
		maxRoll = math.max(maxRoll, math.abs(q.roll_deg))
		for _, point in hull.samplePoints do
			-- Apply ShipRenderer's keel pivot, roll, pitch and yaw in order.
			local side = point.starboard * cr + hull.draft * sr
			local up = hull.draft * cr - point.starboard * sr
			local fwd = point.forward * cp - up * sp
			local y = q.y + up * cp + point.forward * sp
			local x, z = cx + side * ch + fwd * sh, side * sh - fwd * ch
			-- The fine mesh uses eight-stud cells inside the 192-stud focus.
			local x0, z0 = math.floor(x / 8) * 8, math.floor(z / 8) * 8
			Wave.sampleGrid(x0, z0, 8, 2, 2, t, params, heights)
			local sea = Rings.interpolate(heights[1], heights[2], heights[3], heights[4], (x - x0) / 8, (z - z0) / 8)
			maxGap = math.max(maxGap, math.abs(y - sea))
		end
	end
	print(string.format("V-01b x=%.1f heading=%d roll %.6f deg, max gap %.6f studs", cx, heading, maxRoll, maxGap))
	return maxGap, maxRoll
end

return {
	["V-01b six storm waterline samples for 300 s in open water and Lee"] = function()
		local resets = Pose.stats.resets
		Expect.eq(Sample.storm.intensity, 1)
		Expect.eq(#hull.samplePoints, 6)
		for _, heading in { 0, 45, 90 } do
			local gap, roll = run(0, heading)
			local leeGap, leeRoll = run(Mission.routes.LEE[2].x, heading)
			Expect.truthy(gap < 14 and leeGap < 14)
			Expect.truthy(leeRoll < 6)
			if heading == 0 then
				Expect.truthy(roll >= 12 and roll <= 20)
			end
		end
		Expect.eq(Pose.stats.resets, resets)
	end,
}
