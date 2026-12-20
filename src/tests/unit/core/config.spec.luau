--!strict
local Expect = require("../_lib/Expect")
local Ships = require("../../../shared/Config/ShipClasses")
local Map = require("../../../shared/Config/MapRegions")
local Mission = require("../../../shared/Config/Missions/STRAIT_01")
local Tuning = require("../../../shared/Config/Tuning")
local Route = require("../../../shared/Sim/RouteMath")

local function checkRoute(points: { { x: number, z: number } }, length: number, gull: number, kessel: number?)
	Expect.near(Route.length(points), length, 0.5)
	local minimum = { math.huge, math.huge }
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		Expect.truthy(Route.legClear(a, b, Map, 150))
		for j, island in Map.islands do
			minimum[j] = math.min(minimum[j], Route.clearance(a, b, island.center, island.radius))
		end
	end
	Expect.near(minimum[1], gull, 0.1)
	if kessel then
		Expect.near(minimum[2], kessel, 0.1)
	end
	print(
		string.format(
			"length %.3f, edge gaps Gull %.3f, Kessel %.3f studs",
			Route.length(points),
			minimum[1],
			minimum[2]
		)
	)
end

return {
	["Narrows geometry"] = function()
		checkRoute(Mission.routes.NARROWS, 6428.6, 250, 300)
	end,
	["Lee geometry"] = function()
		checkRoute(Mission.routes.LEE, 7500, 605.6, nil)
	end,
	["class speeds and hull scale"] = function()
		Expect.near(Ships.SupportM.length, 300, 1e-9)
		Expect.eq(Ships.SupportM.speeds_sps.Flank, nil)
		for name, speed in { Stop = 0, Slow = 4, Half = 6, Cruise = 8 } :: { [string]: number } do
			Expect.near(Ships.SupportM.speeds_sps[name], speed / 0.28, 1e-10)
		end
		for name, speed in { Stop = 0, Slow = 6, Half = 12, Cruise = 18, Flank = 22 } :: { [string]: number } do
			Expect.near(Ships.Courier.speeds_sps[name], speed / 0.28, 1e-10)
		end
	end,
	["storm and cadence"] = function()
		Expect.eq(Mission.closesAt_s, 300)
		Expect.eq(Mission.weather.timeline[2].t, 30)
		Expect.eq(Mission.weather.timeline[3].t, 210)
		Expect.eq(Map.leeShelter.blend, 300)
		Expect.eq(Tuning.INTERP_DELAY_S, 0.2)
		Expect.eq(Tuning.SIM_DT_S, 0.05)
		Expect.eq(Tuning.SNAPSHOT_HZ, 10)
	end,
}
