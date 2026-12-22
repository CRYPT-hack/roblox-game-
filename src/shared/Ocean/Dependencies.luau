--!strict
-- The only C1 import boundary for the shared physics stubs.
local Types = require("../Contracts/Types")
export type Vec2 = Types.Vec2
export type WaveComponent = Types.WaveComponent
export type WaveParams = Types.WaveParams
export type WeatherState = Types.WeatherState
export type SeaEnv = Types.SeaEnv
export type PlanarState = Types.PlanarState
export type Control = Types.Control
export type PoseState = Types.PoseState
export type Pose = Types.Pose
export type SpeedSetting = Types.SpeedSetting
export type HullProfileId = Types.HullProfileId

return table.freeze({
	Units = require("../Contracts/Units"),
	version = require("../Contracts/Version").CONTRACT_VERSION,
	classes = require("../Config/ShipClasses"),
})
