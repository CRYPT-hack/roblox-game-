--!strict
local Expect = require("../_lib/Expect")
local FrameStats = require("../../../client/App/Perf/FrameStats")

return {
	["nearest-rank p95 of 1..100 is 95"] = function()
		local sorted = {}
		for n = 1, 100 do
			sorted[n] = n
		end
		Expect.eq(FrameStats.percentile(sorted, 95), 95)
		Expect.eq(FrameStats.percentile(sorted, 50), 50)
		Expect.eq(FrameStats.percentile({ 1, 2, 3 }, 95), 3)
	end,
	["empty window and first frame"] = function()
		local window = FrameStats.new()
		local empty = FrameStats.snapshot(window)
		Expect.eq(empty.count, 0)
		Expect.eq(empty.p99, nil)
		FrameStats.add(window, 1 / 60)
		local first = FrameStats.snapshot(window)
		Expect.eq(first.count, 1)
		Expect.eq(first.median, 1 / 60)
		Expect.eq(first.p95, 1 / 60)
		Expect.eq(first.p99, 1 / 60)
	end,
	["snapshot preserves the oldest-first eviction order at 10000 frames"] = function()
		local window = FrameStats.new()
		for n = 10000, 1, -1 do
			FrameStats.add(window, n)
		end
		local full = FrameStats.snapshot(window)
		Expect.eq(full.count, 10000)
		Expect.eq(full.median, 5000)
		Expect.eq(full.p95, 9500)
		Expect.eq(full.p99, 9900)

		-- The oldest 1,000 samples are the largest. Sorting the ring in place
		-- on the previous read would evict the smallest values instead.
		for _ = 1, 1000 do
			FrameStats.add(window, 0)
		end
		local wrapped = FrameStats.snapshot(window)
		Expect.eq(wrapped.count, 10000)
		Expect.eq(wrapped.median, 4000)
		Expect.eq(wrapped.p95, 8500)
		Expect.eq(wrapped.p99, 8900)
	end,
}
