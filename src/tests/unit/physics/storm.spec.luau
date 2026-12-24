--!strict
local Expect = require("../_lib/Expect")
local Wave = require("../../../shared/Ocean/WaveField")
local Weather = require("../../../shared/Ocean/WeatherWaves")
local Sample = require("../../../shared/Contracts/SampleData")
local Map = require("../../../shared/Config/MapRegions")
local Units = require("../../../shared/Contracts/Units")

local function storm(): Wave.WaveParams
	return Weather.paramsFor(Sample.storm, Map)
end

-- Independent scalar reference in the exact evaluation order from e622e00.
local function reference(x: number, z: number, t: number, p: Wave.WaveParams): number
	local offset = 0
	for _, w in p.components do
		local k = 2 * math.pi / w.wavelength
		local dx, dz = Units.headingToDir(w.dir_deg)
		local omega = math.sqrt(Units.G_STUDS * k)
		offset += w.amp * math.sin(k * (x * dx + z * dz) - omega * t + w.phase)
	end
	return p.seaLevelY + offset * p.exposureScale(x, z)
end

return {
	["storm spectrum, direction, intensity and measured periods"] = function()
		local p = storm()
		Expect.eq(#p.components, 3)
		Expect.eq(p.version, Wave.FLAT.version)
		Expect.eq(p.seaLevelY, Units.SEA_LEVEL_Y)
		local specs = { { 5, 357.1, 270, 8 }, { 2.14, 214.3, 250, 6.2 }, { 1.25, 142.9, 290, 5.06 } }
		for i, w in p.components do
			local spec = specs[i]
			Expect.eq(w.amp, spec[1])
			Expect.eq(w.wavelength, spec[2])
			Expect.eq(w.dir_deg, spec[3])
			local single = table.clone(p)
			single.components = { w }
			local dx, dz = Units.headingToDir(w.dir_deg)
			Expect.near(Wave.heightAt(dx * w.wavelength / 4, dz * w.wavelength / 4, 0, single), w.amp, 1e-12)
			local lo, hi = 0.8 * spec[4], 1.2 * spec[4]
			for _ = 1, 40 do
				local t = (lo + hi) / 2
				if Wave.heightAt(0, 0, t, single) > 0 then
					lo = t
				else
					hi = t
				end
			end
			local period = (lo + hi) / 2
			Expect.near(period, spec[4], 0.005 * spec[4])
			print(string.format("Storm %d period %.6f s", i, period))
		end
		for _, intensity in { 0, Sample.calm.intensity, 0.5, 1 } do
			local weather = table.clone(Sample.storm)
			weather.intensity = intensity
			local q = Weather.paramsFor(weather, Map)
			for _, x in { 0, -1250, -1931.5 } do
				local t = Sample.storm.serverTime
				Expect.near(Wave.heightAt(x, 5, t, q), Wave.heightAt(x, 5, t, p) * (0.1 + 0.9 * intensity), 1e-12)
			end
		end
		local other = table.clone(Sample.calm)
		other.windFrom_deg = 170
		local rotated = Weather.paramsFor(other, {})
		Expect.eq(rotated.components[3].dir_deg, 10)
		Expect.eq(rotated.exposureScale(-2000, 0), 1)
	end,
	["Lee exposure is continuous over all three edges and corners"] = function()
		local p = storm()
		local lee = Map.leeShelter
		Expect.eq(p.exposureScale(0, 0), 1)
		Expect.eq(p.exposureScale(-1931.5, 0), 0.35)
		Expect.near(p.exposureScale(-1250, 0), 0.675, 1e-12)
		local peak = 0
		for _, w in p.components do
			peak += w.amp
		end
		-- Hold the wave at its maximum possible crest to isolate the height
		-- change from shelter alone. Natural wave slope is independent of it.
		local maxStep = 0
		for _, dir in { { 1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 } } do
			local last = 1
			for d = -1, lee.blend + 1 do
				local x = if dir[1] == 1 then lee.maxX - d else -1900
				local z = dir[2] * (lee.maxAbsZ - d)
				local a = p.exposureScale(x, z)
				local env = Weather.envAt(Sample.storm, Map, x, z, 0, 0)
				Expect.eq(env.exposure, a)
				Expect.eq(env.waveFrom_deg, 90)
				Expect.eq(env.intensity, 1)
				Expect.truthy(a <= last and a >= lee.exposure)
				maxStep = math.max(maxStep, peak * (last - a))
				last = a
			end
			Expect.eq(last, lee.exposure)
		end
		Expect.truthy(maxStep < 0.05)
		print(string.format("Lee worst crest change per stud from exposure %.8f studs", maxStep))
	end,
	["grid and scalar agree bitwise with M0 over time, mutable inputs and mixed shelter"] = function()
		local p = storm()
		local out = table.create(49 * 49 + 1, -100)
		local checked = 0
		for i, t in { 0, 123.1234, Sample.storm.serverTime, Sample.storm.serverTime + 0.051 } do
			if i == 4 then
				p.components[2].dir_deg = 47
				p.components[1].phase = 0.35
				p.components[3].wavelength = 401
				p.seaLevelY = 12
			end
			local x0, z0, step = -1680.3, 2220.15, 17.35
			Wave.sampleGrid(x0, z0, step, 49, 49, t, p, out)
			for row = 0, 48 do
				for col = 0, 48 do
					local x, z = x0 + col * step, z0 + row * step
					local expected = string.pack("d", reference(x, z, t, p))
					Expect.eq(string.pack("d", Wave.heightAt(x, z, t, p)), expected)
					Expect.eq(string.pack("d", out[1 + row * 49 + col]), expected)
					checked += 1
				end
			end
			Expect.eq(out[49 * 49 + 1], -100)
		end
		print(string.format("%d grid and scalar heights bit-identical to M0 formula", checked))
	end,
	["grid preserves per-cell fallback and counts"] = function()
		local p = storm()
		p.seaLevelY = 9
		local out = table.create(6, 0)
		local before = Wave.stats.badInput
		p.exposureScale = function(_x: number, _z: number): number
			error("invalid exposure")
		end
		Wave.sampleGrid(0, 0, 1, 3, 2, 0, p, out)
		for _, h in out do
			Expect.eq(h, 9)
		end
		p.exposureScale = Wave.FLAT.exposureScale
		p.components[2].wavelength = 0
		Wave.sampleGrid(0, 0, 1, 3, 2, 0, p, out)
		for _, h in out do
			Expect.eq(h, 9)
		end
		Expect.eq(Wave.stats.badInput - before, 12)
	end,
}
