--!optimize 2
--!native
--!strict
local Shared = require("./Dependencies")
local Units = Shared.Units
export type WaveComponent = Shared.WaveComponent
export type WaveParams = Shared.WaveParams

local function openSea(_x: number, _z: number): number
	return 1
end

local function preset(components: { WaveComponent }): WaveParams
	for _, wave in components do
		table.freeze(wave)
	end
	table.freeze(components)
	local params: WaveParams = {
		version = Shared.version,
		seaLevelY = Units.SEA_LEVEL_Y,
		components = components,
		exposureScale = openSea,
	}
	return table.freeze(params) :: WaveParams
end

local stats = { badInput = 0 }
local WaveField = {
	stats = stats,
	FLAT = preset({}),
	TEST_SINE = preset({ { amp = 2, wavelength = 357.1, dir_deg = 270, phase = 0 } }),
}

local function finite(n: number): boolean
	return type(n) == "number" and math.abs(n) < math.huge
end

local function fallback(level: number): number
	stats.badInput += 1
	return level
end

local function validWave(wave: WaveComponent): boolean
	return type(wave) == "table"
		and finite(wave.wavelength)
		and wave.wavelength > 0
		and finite(wave.amp)
		and finite(wave.dir_deg)
		and finite(wave.phase)
end

-- Keep the exact arithmetic order, even for large server timestamps.
-- Splitting the product or folding phase into omega*t changes the low bits.
local function constants(wave: WaveComponent, t: number): (number, number, number, number)
	local k = 2 * math.pi / wave.wavelength
	local dx, dz = Units.headingToDir(wave.dir_deg)
	return k, dx, dz, math.sqrt(Units.G_STUDS * k) * t
end

local function contribution(amp: number, k: number, xDir: number, zDir: number, wt: number, phase: number): number
	return amp * math.sin(k * (xDir + zDir) - wt + phase)
end

local function exposedHeight(
	x: number,
	z: number,
	level: number,
	offset: number,
	exposure: (number, number) -> number
): number
	local ok, scale = pcall(exposure, x, z)
	if not ok or not finite(scale) then
		return fallback(level)
	end
	local height = level + offset * scale
	if not finite(height) then
		return fallback(level)
	end
	return height
end

function WaveField.heightAt(x: number, z: number, t: number, p: WaveParams): number
	if type(p) ~= "table" or not finite(p.seaLevelY) then
		return fallback(Units.SEA_LEVEL_Y)
	end
	local level = p.seaLevelY
	if not finite(x) or not finite(z) or not finite(t) or type(p.components) ~= "table" then
		return fallback(level)
	end
	if #p.components == 0 then
		return level
	end

	local offset = 0
	for i = 1, #p.components do
		local wave = p.components[i]
		if not validWave(wave) then
			return fallback(level)
		end
		local k, dx, dz, wt = constants(wave, t)
		offset += contribution(wave.amp, k, x * dx, z * dz, wt, wave.phase)
	end
	return exposedHeight(x, z, level, offset, p.exposureScale)
end

function WaveField.sample(x: number, z: number, t: number, p: WaveParams): (number, number, number, number)
	local before = stats.badInput
	local h = WaveField.heightAt(x, z, t, p)
	if stats.badInput ~= before or #p.components == 0 then
		return h, 0, 1, 0
	end
	-- Central differences include the slope of a supplied exposure function.
	local e = 0.01
	local nx = (WaveField.heightAt(x - e, z, t, p) - WaveField.heightAt(x + e, z, t, p)) / (2 * e)
	local nz = (WaveField.heightAt(x, z - e, t, p) - WaveField.heightAt(x, z + e, t, p)) / (2 * e)
	local length = math.sqrt(nx * nx + nz * nz + 1)
	if not finite(length) then
		return h, 0, 1, 0
	end
	return h, nx / length, 1 / length, nz / length
end

function WaveField.sampleGrid(
	x0: number,
	z0: number,
	step: number,
	nx: number,
	nz: number,
	t: number,
	p: WaveParams,
	out: { number }
): ()
	local index = 1
	-- The production grid shares validation, dispersion and direction across
	-- thousands of samples. Keep scalars local so mutable params never go stale.
	if
		type(p) == "table"
		and type(p.components) == "table"
		and #p.components == 3
		and finite(p.seaLevelY)
		and finite(x0)
		and finite(z0)
		and finite(step)
		and finite(t)
		and validWave(p.components[1])
		and validWave(p.components[2])
		and validWave(p.components[3])
	then
		local a, b, c = p.components[1], p.components[2], p.components[3]
		local ka, ax, az, at = constants(a, t)
		local kb, bx, bz, bt = constants(b, t)
		local kc, cx, cz, ct = constants(c, t)
		local aa, ba, ca = a.amp, b.amp, c.amp
		local ap, bp, cp = a.phase, b.phase, c.phase
		local level, exposure = p.seaLevelY, p.exposureScale
		for row = 0, nz - 1 do
			local z = z0 + row * step
			local za, zb, zc = z * az, z * bz, z * cz
			for col = 0, nx - 1 do
				local x = x0 + col * step
				local offset = contribution(aa, ka, x * ax, za, at, ap)
					+ contribution(ba, kb, x * bx, zb, bt, bp)
					+ contribution(ca, kc, x * cx, zc, ct, cp)
				out[index] = exposedHeight(x, z, level, offset, exposure)
				index += 1
			end
		end
		return
	end

	-- Custom wave counts, FLAT, and invalid input keep scalar semantics.
	for row = 0, nz - 1 do
		local z = z0 + row * step
		for col = 0, nx - 1 do
			out[index] = WaveField.heightAt(x0 + col * step, z, t, p)
			index += 1
		end
	end
end

return table.freeze(WaveField)
