--!strict
local Shared = require("../Ocean/Dependencies")
local WaveField = require("../Ocean/WaveField")
local HullProfiles = require("./HullProfiles")
export type PoseState = Shared.PoseState
export type Pose = Shared.Pose

local STEP = 1 / 60
local Seakeeping = { stats = { resets = 0 } }

function Seakeeping.new(_profile: HullProfiles.HullProfile): PoseState
	return { heave = 0, heaveVel = 0, pitch_deg = 0, pitchVel = 0, roll_deg = 0, rollVel = 0, acc = 0 }
end

local function stable(ps: PoseState): boolean
	return math.abs(ps.roll_deg) <= 60
		and math.abs(ps.heave) < math.huge
		and math.abs(ps.heaveVel) < math.huge
		and math.abs(ps.pitch_deg) < math.huge
		and math.abs(ps.pitchVel) < math.huge
		and math.abs(ps.rollVel) < math.huge
		and ps.acc >= 0
		and ps.acc < STEP
end

local function reset(ps: PoseState)
	ps.heave, ps.heaveVel, ps.pitch_deg, ps.pitchVel, ps.roll_deg, ps.rollVel, ps.acc = 0, 0, 0, 0, 0, 0, 0
	Seakeeping.stats.resets += 1
	if Seakeeping.stats.resets == 1 then
		print("WARN TideWatch reset unstable pose")
	end
end

-- For the centred, mirror-symmetric hull samples, sum(starboard),
-- sum(forward) and sum(starboard * forward) vanish. The normal matrix
-- for eta = heave + starboard * a + forward * b is therefore diagonal.
local function fitPlane(
	profile: HullProfiles.HullProfile,
	s: Shared.PlanarState,
	dx: number,
	dz: number,
	t: number,
	p: Shared.WaveParams
): (number, number, number)
	local sum, sideMoment, bowMoment, sideSquared, bowSquared = 0, 0, 0, 0, 0
	for _, point in profile.samplePoints do
		local side, bow = point.starboard, point.forward
		local x = s.x + bow * dx - side * dz
		local z = s.z + bow * dz + side * dx
		local eta = WaveField.heightAt(x, z, t, p) - p.seaLevelY
		sum += eta
		sideMoment += side * eta
		bowMoment += bow * eta
		sideSquared += side * side
		bowSquared += bow * bow
	end
	-- Pitch is bow up. Positive roll lowers the starboard side.
	return sum / #profile.samplePoints,
		math.deg(math.atan(bowMoment / bowSquared)),
		-math.deg(math.atan(sideMoment / sideSquared))
end

local function spring(
	position: number,
	velocity: number,
	target: number,
	omega: number,
	damping: number
): (number, number)
	local acceleration = omega * omega * (target - position) - 2 * damping * omega * velocity
	velocity += STEP * acceleration
	return position + STEP * velocity, velocity
end

function Seakeeping.step(
	ps: PoseState,
	profile: HullProfiles.HullProfile,
	s: Shared.PlanarState,
	t: number,
	p: Shared.WaveParams,
	dt: number
): Pose
	local level = if math.abs(p.seaLevelY) < math.huge then p.seaLevelY else Shared.Units.SEA_LEVEL_Y
	if not stable(ps) or not (dt >= 0 and dt < math.huge and math.abs(t) < math.huge and level == p.seaLevelY) then
		reset(ps)
	else
		-- t is the end of the caller's frame. Keep only the fractional time
		-- in PoseState so each substep samples its own server timestamp.
		local elapsed = ps.acc + dt
		local steps = math.floor(elapsed / STEP + 1e-10)
		ps.acc = math.max(0, elapsed - steps * STEP)
		if steps > 0 then
			local dx, dz = Shared.Units.headingToDir(s.heading_deg)
			local heaveOmega = 2 * math.pi / profile.heavePeriod_s
			local pitchOmega = 2 * math.pi / profile.pitchPeriod_s
			local rollOmega = 2 * math.pi / profile.rollPeriod_s
			-- r = K * u at steady full rudder. Normalise u*r by its cruise value.
			local heel = -profile.cruiseHeel_deg * s.u_sps * math.rad(s.r_dps) / (profile.K * profile.cruise_sps ^ 2)
			local endTime = t - ps.acc
			for remaining = steps - 1, 0, -1 do
				local heave, pitch, roll = fitPlane(profile, s, dx, dz, endTime - remaining * STEP, p)
				ps.heave, ps.heaveVel = spring(ps.heave, ps.heaveVel, heave, heaveOmega, profile.heaveDamping)
				ps.pitch_deg, ps.pitchVel = spring(ps.pitch_deg, ps.pitchVel, pitch, pitchOmega, profile.pitchDamping)
				ps.roll_deg, ps.rollVel =
					spring(ps.roll_deg, ps.rollVel, roll * profile.rollGain + heel, rollOmega, profile.rollDamping)
				if not stable(ps) then
					reset(ps)
					break
				end
			end
		end
	end
	return { y = level - profile.draft + ps.heave, pitch_deg = ps.pitch_deg, roll_deg = ps.roll_deg }
end

-- Beam response of the dominant wave through the damped roll spring.
-- This envelope is a forecast. The server also has the instantaneous pose.
function Seakeeping.rollEnvelope(profile: HullProfiles.HullProfile, env: Shared.SeaEnv, heading: number): number
	local k = 2 * math.pi / 357.1
	local ratio = math.sqrt(Shared.Units.G_STUDS * k) * profile.rollPeriod_s / (2 * math.pi)
	local response = profile.rollGain / math.sqrt((1 - ratio ^ 2) ^ 2 + (2 * profile.rollDamping * ratio) ^ 2)
	local across = math.abs(math.sin(math.rad(heading - env.waveFrom_deg)))
	return response * math.deg(math.atan(k * 5 * across * (0.1 + 0.9 * env.intensity) * env.exposure))
end

return table.freeze(Seakeeping)
