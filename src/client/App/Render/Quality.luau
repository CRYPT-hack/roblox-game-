--!strict
local Quality = {}
-- docs/15 section 4: start on Medium until storm measurements are available.
function Quality.startLevel(setting: string): string
	return if Quality.limit(setting) <= 2 then setting else "QualityLevel5"
end
Quality.names = table.freeze({ "Low", "Medium", "High", "Ultra" })
-- The adaptive controller samples one non-overlapping 4 second window at a time.
Quality.window = 4
function Quality.limit(name: string): number
	local n = tonumber(string.match(name, "%d+$")) or 6
	return if n <= 2 then 1 elseif n <= 5 then 2 elseif n <= 8 then 3 else 4
end
function Quality.adapt(tier: number, cap: number, mean: number): number
	local step = if mean > 0.020 then -1 elseif mean < 0.017 then 1 else 0
	return math.clamp(tier + step, 1, cap)
end
function Quality.new(initial: string)
	local state = { tier = Quality.limit(initial), elapsed = 0, count = 0 }
	function state:step(dt: number, readLevel: () -> string): number
		self.elapsed += dt
		self.count += 1
		if self.elapsed >= Quality.window then
			self.tier = Quality.adapt(self.tier, Quality.limit(readLevel()), self.elapsed / self.count)
			self.elapsed, self.count = 0, 0
		end
		return self.tier
	end
	return state
end
-- particleRate is the aggregate particles/s assigned each frame. particles
-- is the separate per-frame allowance for one-shot emission.
local function limits(
	big: number,
	rate: number,
	burst: number,
	lights: number,
	wakes: number,
	decals: number,
	debris: number
)
	return table.freeze({
		explosion = big,
		particleRate = rate,
		particles = burst,
		light = lights,
		wake = wakes,
		decal = decals,
		debris = debris,
		highlight = 2,
		tracer = math.min(128, 48 * big),
		splash = 24 * big,
		burst = 32 * big,
		ring = 24 * big,
	})
end
Quality.budgets = table.freeze({
	limits(1, 150, 32, 4, 3, 12, 16),
	limits(2, 320, 64, 8, 6, 24, 32),
	limits(3, 600, 112, 12, 12, 48, 64),
	limits(4, 900, 160, 16, 16, 72, 96),
})
return table.freeze(Quality)
