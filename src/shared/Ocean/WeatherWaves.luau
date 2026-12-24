--!optimize 2
--!strict
local Shared = require("./Dependencies")
local Units = Shared.Units
export type SeaEnv = Shared.SeaEnv
local WeatherWaves = {}

-- Fade inside the Lee boundary. Use the nearest edge at corners so the
-- maximum slope is bounded by 1.5 * (1 - exposure) / blend everywhere.
local function exposureAt(lee: any, x: number, z: number): number
	if not lee or x >= lee.maxX or math.abs(z) >= lee.maxAbsZ then
		return 1
	end
	local depth = math.min(lee.maxX - x, lee.maxAbsZ - math.abs(z))
	if depth >= lee.blend then
		return lee.exposure
	end
	local a = depth / lee.blend
	return 1 - (1 - lee.exposure) * a * a * (3 - 2 * a)
end

-- Rebuild only on weather changes. Phase is fixed in server time, so
-- changing intensity scales the existing wave train without restarting it.
function WeatherWaves.paramsFor(weather: Shared.WeatherState, mapRegions: any): Shared.WaveParams
	local scale = 0.1 + 0.9 * weather.intensity
	local travel = weather.windFrom_deg + 180
	local lee = mapRegions and mapRegions.leeShelter
	local function wave(amp: number, wavelength: number, spread: number): Shared.WaveComponent
		return { amp = amp * scale, wavelength = wavelength, dir_deg = Units.wrapDeg(travel + spread), phase = 0 }
	end
	return {
		version = Shared.version,
		seaLevelY = Units.SEA_LEVEL_Y,
		components = { wave(5, 357.1, 0), wave(2.14, 214.3, -20), wave(1.25, 142.9, 20) },
		exposureScale = function(x: number, z: number): number
			return exposureAt(lee, x, z)
		end,
	}
end

function WeatherWaves.envAt(
	weather: Shared.WeatherState,
	mapRegions: any,
	x: number,
	z: number,
	heading_deg: number,
	_t: number
): SeaEnv
	local exposure = exposureAt(mapRegions and mapRegions.leeShelter, x, z)
	local facing = math.cos(math.rad(heading_deg - weather.windFrom_deg))
	-- M2-C2-04 calibration. Wave resistance rises with wave energy.
	-- Quartering encounters are less costly than pure beam or end-on seas.
	-- sin(2a)^2 vanishes at all three reference headings.
	local c2 = facing * facing
	local maximum = 0.30 * weather.intensity * (1 - 0.75 * 4 * c2 * (1 - c2))
	local factor = 1 + facing * (if facing >= 0 then 0.2 else 0.4)
	return {
		speedLossFactor = maximum * weather.intensity * exposure * factor,
		exposure = exposure,
		waveFrom_deg = weather.windFrom_deg,
		intensity = weather.intensity,
	}
end

return table.freeze(WeatherWaves)
