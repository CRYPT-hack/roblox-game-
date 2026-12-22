--!strict
local Expect = require("../_lib/Expect")
local Clock = require("../../../shared/Sim/Clock")
local Snapshot = require("../../../shared/Sim/Snapshot")
local sample = require("../../../shared/Contracts/SampleData")

return {
	["fixed ticks at epoch boundaries"] = function()
		local epoch = 1765712400
		local t = epoch
		local clock = Clock.new(function()
			return t
		end, epoch)
		Expect.eq(clock:serverTime(), epoch)
		for n = 1, 6000 do
			t = epoch + n * 0.05
			Expect.eq(clock:tickTime(n), t)
			Expect.eq(clock:tickIndex(), n)
			t -= 0.00001
			Expect.eq(clock:tickIndex(), n - 1)
		end
		t = epoch + 300
		Expect.eq(clock:missionTime(), 300)
		Expect.errors(function()
			Clock.new(function()
				return t
			end, epoch, 0)
		end)
	end,
	["snapshot identity preserves all four ships"] = function()
		local original = sample.snapshot4
		Expect.eq(Snapshot.decode(Snapshot.encode(original)), original)
		Expect.eq(#original.ships, 4)
	end,
}
