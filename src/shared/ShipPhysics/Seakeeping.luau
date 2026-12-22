--!strict
local Shared = require("../Ocean/Dependencies")
local HullProfiles = require("./HullProfiles")
export type PoseState = Shared.PoseState
export type Pose = Shared.Pose

local Seakeeping = { stats = { resets = 0 } }
local function reset(ps: PoseState)
	ps.heave, ps.heaveVel, ps.pitch_deg, ps.pitchVel, ps.roll_deg, ps.rollVel, ps.acc = 0, 0, 0, 0, 0, 0, 0
end

function Seakeeping.new(_profile: HullProfiles.HullProfile): PoseState
	return { heave = 0, heaveVel = 0, pitch_deg = 0, pitchVel = 0, roll_deg = 0, rollVel = 0, acc = 0 }
end

-- The flat M0 pose deliberately ignores the optional sampling test sine.
function Seakeeping.step(
	ps: PoseState,
	profile: HullProfiles.HullProfile,
	_s: Shared.PlanarState,
	_t: number,
	_p: Shared.WaveParams,
	_dt: number
): Pose
	local valid = math.abs(ps.roll_deg) <= 60
		and math.abs(ps.heave) < math.huge
		and math.abs(ps.heaveVel) < math.huge
		and math.abs(ps.pitch_deg) < math.huge
		and math.abs(ps.pitchVel) < math.huge
		and math.abs(ps.rollVel) < math.huge
		and math.abs(ps.acc) < math.huge
	if not valid then
		reset(ps)
		Seakeeping.stats.resets += 1
		if Seakeeping.stats.resets == 1 then
			print("WARN TideWatch reset unstable pose")
		end
	end
	return { y = Shared.Units.SEA_LEVEL_Y - profile.draft, pitch_deg = 0, roll_deg = 0 }
end
return table.freeze(Seakeeping)
