--!strict
-- Same weather, timestamps and preallocated output buffers on both revisions.
-- To reproduce M0 timing, restore only WaveField.luau from e622e00 in a scratch checkout.
local Wave = require("../../../shared/Ocean/WaveField")
local Weather = require("../../../shared/Ocean/WeatherWaves")
local Sample = require("../../../shared/Contracts/SampleData")
local Map = require("../../../shared/Config/MapRegions")
local params = Weather.paramsFor(Sample.storm, Map)
local startTime = Sample.storm.serverTime
local inner, middle, outer = table.create(49 * 49, 0), table.create(49 * 49, 0), table.create(61 * 61, 0)
local function frame(i: number): number
	local t = startTime + i / 60
	-- Centre on the blend so the timed loop includes open water, Lee and transition.
	Wave.sampleGrid(-1440, -192, 8, 49, 49, t, params, inner)
	Wave.sampleGrid(-1632, -384, 16, 49, 49, t, params, middle)
	Wave.sampleGrid(-2208, -960, 32, 61, 61, t, params, outer)
	return inner[1] + middle[1201] + outer[3721]
end

local function verify(grid: { number }, n: number, step: number)
	local half = (n - 1) / 2
	for i = 1, n * n do
		local x = -1248 + ((i - 1) % n - half) * step
		local z = (math.floor((i - 1) / n) - half) * step
		local reference = Wave.heightAt(x, z, startTime, params)
		assert(string.pack("d", grid[i]) == string.pack("d", reference), "grid/scalar mismatch")
	end
end

local before = Wave.stats.badInput
frame(0)
verify(inner, 49, 8)
verify(middle, 49, 16)
verify(outer, 61, 32)
local rounds, frames = 7, 20
local costs = table.create(rounds, 0)
local checksum = 0
for i = 1, 10 do
	frame(i)
end
for r = 1, rounds do
	local sum = 0
	local start = os.clock()
	for i = 1, frames do
		sum += frame(i)
	end
	costs[r] = (os.clock() - start) * 1000 / frames
	assert(r == 1 or checksum == sum, "non-repeatable grid")
	checksum = sum
end
assert(#params.components == 3 and Wave.stats.badInput == before and checksum ~= 0, "invalid fixture")
print(
	string.format(
		"sampleGrid | %d points bit-identical | %d x %d frames | checksum %.12f",
		#inner + #middle + #outer,
		rounds,
		frames,
		checksum
	)
)
print("ms/frame", table.concat(costs, ", "))
table.sort(costs)
print(string.format("median %.6f ms/frame", costs[math.ceil(rounds / 2)]))
