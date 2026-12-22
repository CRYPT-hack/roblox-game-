--!strict
local Expect = require("../_lib/Expect")
local Feed = require("../../../client/Net/FakeStateFeed")
local Projection = require("../../../client/App/Chart/ChartProjection")
local Selection = require("../../../client/App/Selection/Selection")

local deps = {
	version = require("../../../shared/Contracts/Version").CONTRACT_VERSION,
	units = require("../../../shared/Contracts/Units"),
	flags = require("../../../shared/Contracts/Types").Flags,
	calm = require("../../../shared/Contracts/SampleData").calm,
	tuning = require("../../../shared/Config/Tuning"),
	mission = require("../../../shared/Config/Missions/STRAIT_01"),
	classes = require("../../../shared/Config/ShipClasses"),
	map = require("../../../shared/Config/MapRegions"),
	route = require("../../../shared/Sim/RouteMath"),
	schema = require("../../../shared/Sim/OrderSchema"),
}

return {
	["60 s of feed positions stay on Fork to Lee at render time across model-free selection changes"] = function()
		local now = 0
		local store, _, advance = Feed.new(deps, function()
			return now
		end, 123)
		local selection = Selection.new(store)
		local view = Projection.new(1280, 720, 0.05)
		local fork, lee = deps.mission.spawns.M08.pos, deps.mission.routes.LEE[2]
		local startX, startY = view:worldToChart(fork.x, fork.z)
		local endX, endY = view:worldToChart(lee.x, lee.z)
		local duration = deps.route.length({ fork, lee }) / deps.classes.SupportM.speeds_sps.Cruise
		local fps = 60
		for frame = 0, 60 * fps do
			now = frame / fps
			advance()
			if frame == 10 * fps then
				selection:selectIndex(1)
			elseif frame == 40 * fps then
				selection:selectIndex(2)
			end
			selection:refresh(store:getShipIds())
			Expect.eq(selection.selectedShipId, if now >= 10 and now < 40 then "C02" else "M08")

			-- The chart consumes delayed, interpolated positions even between 10 Hz snapshots.
			local planar = assert(store:planarAt("M08", store:renderTime()))
			local x, y = view:worldToChart(planar.x, planar.z)
			local fraction = math.max(0, now - deps.tuning.INTERP_DELAY_S) / duration
			Expect.near(x, startX + (endX - startX) * fraction, 1e-6)
			Expect.near(y, startY + (endY - startY) * fraction, 1e-6)
		end
	end,
}
