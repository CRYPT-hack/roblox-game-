--!strict
-- M0 cost baseline. Three distinct inputs exercise the same scalar sine loop.
-- No mission weather model is selected by this fixture.
local Wave = require("../../../shared/Ocean/WaveField")
local p: Wave.WaveParams = {
	version = Wave.FLAT.version,
	seaLevelY = 0,
	components = {
		{ amp = 2, wavelength = 357.1, dir_deg = 270, phase = 0 },
		{ amp = 1, wavelength = 214.3, dir_deg = 250, phase = 0.5 },
		{ amp = 0.5, wavelength = 142.9, dir_deg = 290, phase = 1.25 },
	},
	exposureScale = Wave.FLAT.exposureScale,
}
local heightAt = Wave.heightAt
local function run(count: number): number
	local sum = 0
	for i = 0, count - 1 do
		sum += heightAt((i % 1000) - 500, math.floor(i / 1000) - 500, 125.5, p)
	end
	return sum
end

local calls = 1000000
local before = Wave.stats.badInput
run(10000)
local start = os.clock()
local checksum = run(calls)
local elapsed = os.clock() - start
assert(
	Wave.stats.badInput == before and math.abs(checksum) > 0 and math.abs(checksum) < math.huge,
	"Benchmark must sample finite waves without fallback"
)
print(
	string.format(
		"heightAt | %d calls | %d components | %.6f s | %.2f ns/call | checksum %.9f",
		calls,
		#p.components,
		elapsed,
		elapsed * 1e9 / calls,
		checksum
	)
)
