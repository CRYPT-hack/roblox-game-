--!strict
-- The ring stores RenderStepped deltas in seconds. Only a snapshot allocates or sorts.
local FrameStats = {}
local CAPACITY = 10000

export type Window = {
	samples: { number },
	nextIndex: number,
}

function FrameStats.new(): Window
	return { samples = table.create(CAPACITY), nextIndex = 1 }
end

function FrameStats.add(window: Window, dt: number)
	window.samples[window.nextIndex] = dt
	window.nextIndex = window.nextIndex % CAPACITY + 1
end

-- Expects ascending samples. Nearest rank uses the lower middle for an even count.
function FrameStats.percentile(sorted: { number }, percent: number): number?
	assert(percent > 0 and percent <= 100, "Expected a percentile in (0, 100]")
	if #sorted == 0 then
		return nil
	end
	return sorted[math.ceil(#sorted * percent / 100)]
end

function FrameStats.snapshot(window: Window)
	local sorted = table.clone(window.samples)
	table.sort(sorted)
	return {
		count = #sorted,
		median = FrameStats.percentile(sorted, 50),
		p95 = FrameStats.percentile(sorted, 95),
		p99 = FrameStats.percentile(sorted, 99),
	}
end

return FrameStats
