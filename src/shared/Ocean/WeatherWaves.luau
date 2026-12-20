--!strict
local Shared = require("./Dependencies")
local WaveField = require("./WaveField")
export type SeaEnv = Shared.SeaEnv

local WeatherWaves = {}

-- Weather is descriptive in M0. Only an explicit wave test changes the sea.
function WeatherWaves.paramsFor(_weather: Shared.WeatherState, _mapRegions: any): Shared.WaveParams
	return WaveField.FLAT
end

function WeatherWaves.envAt(
	weather: Shared.WeatherState,
	_mapRegions: any,
	_x: number,
	_z: number,
	_heading_deg: number,
	_t: number
): SeaEnv
	return { speedLossFactor = 0, exposure = 1, waveFrom_deg = weather.windFrom_deg, intensity = weather.intensity }
end

return table.freeze(WeatherWaves)
