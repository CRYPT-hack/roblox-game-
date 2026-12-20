--!strict
-- Supply the same epoch and fixed step to all readers of this clock.
local Clock = {}

function Clock.new(now: () -> number, epoch: number, dt: number?)
	local step = dt or 0.05
	assert(step > 0 and step < math.huge, "invalid clock step")
	return {
		serverTime = function(_)
			return now()
		end,
		missionTime = function(_)
			return now() - epoch
		end,
		tickTime = function(_, index: number)
			return epoch + index * step
		end,
		tickIndex = function(_)
			local t = now()
			-- Compare absolute timestamps to avoid losing a tick at large epochs.
			local n = math.round((t - epoch) / step)
			return math.max(0, if t < epoch + n * step then n - 1 else n)
		end,
	}
end

return table.freeze(Clock)
