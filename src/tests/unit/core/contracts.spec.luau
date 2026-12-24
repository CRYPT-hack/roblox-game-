--!strict
local Expect = require("../_lib/Expect")
local Units = require("../../../shared/Contracts/Units")
local Version = require("../../../shared/Contracts/Version")
local SampleData = require("../../../shared/Contracts/SampleData")
local Remotes = require("../../../shared/Contracts/Remotes")
local Errors = require("../../../shared/Contracts/Errors")

return {
	["stud scale and compass"] = function()
		Expect.near(Units.M_TO_STUDS * 0.28, 1, 1e-12)
		Expect.near(Units.G_STUDS * Units.STUDS_TO_M, 9.81, 1e-12)
		local x, z = Units.headingToDir(0)
		Expect.eq(x, 0)
		Expect.eq(z, -1)
		x, z = Units.headingToDir(90)
		Expect.near(x, 1, 1e-12)
		Expect.near(z, 0, 1e-12)
		for deg = 0, 359 do
			Expect.near(Units.dirToHeading(Units.headingToDir(deg)), deg, 1e-9)
		end
		Expect.eq(Units.wrapDeg(-721), 359)
	end,
	["compatible patch only"] = function()
		Expect.eq(Version.CONTRACT_VERSION, "0.2.0")
		Expect.truthy(Version.isCompatible("0.2.7"))
		for _, v in { "0.1.0", "1.1.0", "0.2", "0.2.foo", "0.2.0-pre", true } do
			Expect.eq(Version.isCompatible(v), false)
		end
	end,
	["fixtures and wire names"] = function()
		Expect.eq(#SampleData.snapshot4.ships, 4)
		Expect.eq(SampleData.order.orderId, SampleData.orderResult.orderId)
		Expect.eq(SampleData.missionLoaded.kind, "MissionLoaded")
		Expect.eq(SampleData.storm.intensity, 1)
		Expect.eq(Remotes.StateSnapshot, "UnreliableRemoteEvent")
		Expect.eq(Remotes.GetFullState, "RemoteFunction")
		local count = 0
		for _, class in Remotes :: { [string]: string } do
			if class == "RemoteEvent" then
				count += 1
			end
		end
		Expect.eq(count, 10)
		count = 0
		for _, msg in Errors.text :: { [string]: string } do
			Expect.truthy(#msg > 0)
			count += 1
		end
		Expect.eq(count, 17)
	end,
}
