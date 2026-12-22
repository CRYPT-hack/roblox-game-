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

-- All paths, including the synthetic benchmark, use this one height function.
-- Phase increases along the travel direction. No per-sample tables or closures.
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
		if
			type(wave) ~= "table"
			or not finite(wave.wavelength)
			or wave.wavelength <= 0
			or not finite(wave.amp)
			or not finite(wave.dir_deg)
			or not finite(wave.phase)
		then
			return fallback(level)
		end
		local k = 2 * math.pi / wave.wavelength
		local dx, dz = Units.headingToDir(wave.dir_deg)
		local omega = math.sqrt(Units.G_STUDS * k)
		offset += wave.amp * math.sin(k * (x * dx + z * dz) - omega * t + wave.phase)
	end
	local ok, scale = pcall(p.exposureScale, x, z)
	if not ok or not finite(scale) then
		return fallback(level)
	end
	local height = level + offset * scale
	if not finite(height) then
		return fallback(level)
	end
	return height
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
	for row = 0, nz - 1 do
		local z = z0 + row * step
		for col = 0, nx - 1 do
			out[index] = WaveField.heightAt(x0 + col * step, z, t, p)
			index += 1
		end
	end
end

return table.freeze(WaveField)
