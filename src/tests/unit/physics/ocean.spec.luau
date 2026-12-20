--!strict
local Expect = require("../_lib/Expect")
local Wave = require("../../../shared/Ocean/WaveField")
local Weather = require("../../../shared/Ocean/WeatherWaves")
local Sample = require("../../../shared/Contracts/SampleData")
local Map = require("../../../shared/Config/MapRegions")
local sine = Wave.TEST_SINE

return {
	["flat sea and weather stub"] = function()
		for _, weather in { Sample.calm, Sample.storm } do
			Expect.eq(Weather.paramsFor(weather, Map), Wave.FLAT)
			local env = Weather.envAt(weather, Map, -1900, 0, 330, weather.serverTime)
			Expect.eq(env.speedLossFactor, 0)
			Expect.eq(env.intensity, weather.intensity)
			Expect.eq(env.exposure, 1)
			Expect.eq(env.waveFrom_deg, 90)
			local h, x, y, z = Wave.sample(5357, -4643, weather.serverTime, Wave.FLAT)
			Expect.eq(h, 0)
			Expect.eq(x, 0)
			Expect.eq(y, 1)
			Expect.eq(z, 0)
		end
	end,
	["1000 random samples repeat bit for bit"] = function()
		math.randomseed(8417)
		for _ = 1, 1000 do
			local x, z, t = math.random() * 10714 - 5357, math.random() * 9286 - 4643, 1765712400 + math.random() * 300
			Expect.eq(Wave.heightAt(x, z, t, Wave.FLAT), 0)
			local a = Wave.heightAt(x, z, t, sine)
			local h, nx, ny, nz = Wave.sample(x, z, t, sine)
			Expect.eq(string.pack("d", a), string.pack("d", h))
			Expect.near(nx * nx + ny * ny + nz * nz, 1, 1e-12)
			Expect.truthy(ny > 0)
			local again = string.pack("dddd", Wave.sample(x, z, t, sine))
			Expect.eq(string.pack("dddd", h, nx, ny, nz), again)
		end
	end,
	["sine travels west with an eight second period"] = function()
		local c = sine.components[1]
		Expect.eq(#sine.components, 1)
		Expect.eq(c.amp, 2)
		Expect.eq(c.wavelength, 357.1)
		Expect.eq(c.dir_deg, 270)
		local lo, hi = 7, 9
		for _ = 1, 40 do
			local t = (lo + hi) / 2
			if Wave.heightAt(0, 0, t, sine) > 0 then
				lo = t
			else
				hi = t
			end
		end
		local period = (lo + hi) / 2
		Expect.near(period, 8, 0.01)
		Expect.near(Wave.heightAt(-357.1 / 4, 0, 0, sine), 2, 1e-10)
		Expect.near(Wave.heightAt(-357.1 / 2, 0, period / 4, sine), 2, 1e-10)
		local _, nx, ny, nz = Wave.sample(0, 0, 0, sine)
		Expect.near(nx / ny, 2 * 2 * math.pi / 357.1, 1e-8)
		Expect.near(nz, 0, 1e-10)
		print(string.format("measured test sine period %.9f s", period))
	end,
	["grid matches scalar samples in row-major order"] = function()
		local out = table.create(16, -123)
		Wave.sampleGrid(2, 4, 0.75, 5, 3, 0.2, sine, out)
		for row = 0, 2 do
			for col = 0, 4 do
				Expect.eq(out[row * 5 + col + 1], Wave.heightAt(2 + col * 0.75, 4 + row * 0.75, 0.2, sine))
			end
		end
		Expect.eq(out[16], -123)
	end,
	["bad input returns the configured level and increments once per call"] = function()
		local p = table.clone(sine)
		p.seaLevelY = 7
		local before = Wave.stats.badInput
		for _, bad in { 0 / 0, math.huge, -math.huge } do
			Expect.eq(Wave.heightAt(bad, 0, 0, p), 7)
			Expect.eq(Wave.heightAt(0, bad, 0, p), 7)
			Expect.eq(Wave.heightAt(0, 0, bad, p), 7)
		end
		Expect.eq(Wave.heightAt(0, 0, math.huge, Wave.FLAT), 0)
		p.exposureScale = function(_x: number, _z: number): number
			error("bad exposure")
		end
		Expect.eq(Wave.heightAt(0, 0, 0, p), 7)
		p.components = { { amp = 2, wavelength = 0, dir_deg = 0, phase = 0 } }
		Expect.eq(Wave.heightAt(0, 0, 0, p), 7)
		Expect.eq(Wave.stats.badInput - before, 12)
	end,
}
