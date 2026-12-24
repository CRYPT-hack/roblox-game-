--!strict
local Expect = require("../_lib/Expect")
local Runs = require("./SeakeepingRuns")
local Pose = require("../../../shared/ShipPhysics/Seakeeping")
local Hulls = require("../../../shared/ShipPhysics/HullProfiles")
local Wave = require("../../../shared/Ocean/WaveField")
local Weather = require("../../../shared/Ocean/WeatherWaves")
local Sample = require("../../../shared/Contracts/SampleData")
local Map = require("../../../shared/Config/MapRegions")
local Types = require("../../../shared/Contracts/Types")
local hull = Hulls.get("HULL_84")
local function rest(): Types.PlanarState
	return { x = 0, z = 0, heading_deg = 0, u_sps = 0, r_dps = 0, throttle = 0, rudder = 0 }
end

-- Fit A*cos(wt) + B*sin(wt) after the first 40 s of the 120 s run.
-- Solving both normal equations avoids bias from fractional cycles.
local function response(heading: number): (number, number)
	local cc, cs, ss, hc, hs = 0, 0, 0, 0, 0
	Runs.run("P-02", heading, function(_, t, eta, ps)
		if t >= 40 then
			local c, s = math.cos(Runs.omega * t), math.sin(Runs.omega * t)
			Expect.near(eta, 4 * c, 1e-12)
			cc += c * c
			cs += c * s
			ss += s * s
			hc += ps.heave * c
			hs += ps.heave * s
		end
	end)
	local det = cc * ss - cs * cs
	local a, b = (hc * ss - hs * cs) / det, (hs * cc - hc * cs) / det
	local ratio, lag = math.sqrt(a * a + b * b) / 4, math.atan2(b, a) / Runs.omega
	print(string.format("P-02 heading %d deg, heave/eta %.6f, phase lag %.6f s", heading, ratio, lag))
	return ratio, lag
end

return {
	["P-01 flat rest for 600 seconds"] = function()
		local drift, pitch, roll = 0, 0, 0
		Runs.run("P-01", 0, function(_i, _t, _eta, ps, y)
			drift = math.max(drift, math.abs(y + hull.draft))
			pitch = math.max(pitch, math.abs(ps.pitch_deg))
			roll = math.max(roll, math.abs(ps.roll_deg))
		end)
		print(string.format("P-01 max drift %.9f studs, pitch %.9f deg, roll %.9f deg", drift, pitch, roll))
		Expect.truthy(drift < 0.05 and pitch < 0.05 and roll < 0.05)
	end,
	["P-02 long wave 500 studs at beam-on"] = function()
		local ratio, lag = response(0)
		Expect.truthy(ratio >= 0.8 and ratio <= 1.05)
		Expect.truthy(lag >= 0 and lag < 1)
	end,
	["P-02 direction sensitivity matches six point averaging and spring response"] = function()
		-- A 300-stud hull spans different fractions of the same wave along
		-- its length and beam. Check both principal axes against the model.
		local k = 2 * math.pi / 500
		local beam, beamLag = response(0)
		response(45)
		local head, headLag = response(90)
		local r = Runs.omega * hull.heavePeriod_s / (2 * math.pi)
		local gain = 1 / math.sqrt((1 - r * r) ^ 2 + (2 * hull.heaveDamping * r) ^ 2)
		local function predicted(axis: string)
			local sum = 0
			for _, pt in hull.samplePoints do
				sum += math.cos(pt[axis] * k)
			end
			return gain * sum / #hull.samplePoints
		end
		Expect.near(beam, predicted("starboard"), 0.01)
		Expect.near(head, predicted("forward"), 0.01)
		Expect.near(beamLag, headLag, 1e-6)
	end,
	["P-03 same-sign roll peaks after a 10 degree release"] = function()
		local lastTime, lastPeak = 0, 10
		local previous, velocity = 10, 0
		local count = 0
		local at50 = 0
		Runs.run("P-03", 0, function(i, t, _, ps)
			if velocity > 0 and ps.rollVel <= 0 then
				local period, ratio = t - 1 / 60 - lastTime, previous / lastPeak
				count += 1
				print(
					string.format(
						"P-03 cycle %d, peak %.6f deg, ratio %.6f, period %.6f s",
						count,
						previous,
						ratio,
						period
					)
				)
				Expect.truthy(ratio >= 0.45 and ratio <= 0.62)
				Expect.near(period, 10, 0.5)
				lastTime, lastPeak = t - 1 / 60, previous
			end
			if i == 50 * 60 then
				at50 = math.abs(ps.roll_deg)
			end
			previous, velocity = ps.roll_deg, ps.rollVel
		end)
		print(string.format("P-03 roll magnitude at 50 s %.6f deg", at50))
		Expect.eq(count, 5)
		Expect.truthy(at50 < 1 and lastPeak < 1)
	end,
	["fixed substeps match at 15 to 240 Hz and irregular frame intervals"] = function()
		local s = rest()
		s.x, s.z, s.heading_deg = -1234, 85, 25
		local p = Weather.paramsFor(Sample.storm, Map)
		local before = Pose.stats.resets
		local function run(pattern: { number }): Pose.PoseState
			local ps = Pose.new(hull)
			local elapsed, i = 0, 1
			while elapsed < 60 * 240 do
				local ticks = math.min(pattern[i], 60 * 240 - elapsed)
				elapsed += ticks
				Pose.step(ps, hull, s, Sample.storm.serverTime + elapsed / 240, p, ticks / 240)
				i = i % #pattern + 1
			end
			return ps
		end
		local baseline = run({ 4 })
		local largest = 0
		for _, pattern in { { 1 }, { 2 }, { 8 }, { 12 }, { 16 }, { 1, 13, 4, 9, 2, 16, 7 } } do
			local result = run(pattern)
			largest = math.max(
				largest,
				math.abs(result.heave - baseline.heave),
				math.abs(result.heaveVel - baseline.heaveVel),
				math.abs(result.pitch_deg - baseline.pitch_deg),
				math.abs(result.pitchVel - baseline.pitchVel),
				math.abs(result.roll_deg - baseline.roll_deg),
				math.abs(result.rollVel - baseline.rollVel),
				math.abs(result.acc - baseline.acc)
			)
		end
		print(string.format("Storm 60 s, max final state difference %.9g across timesteps", largest))
		Expect.truthy(math.abs(baseline.heave) > 0.01 and math.abs(baseline.roll_deg) > 0.01)
		Expect.truthy(largest < 1e-5)
		Expect.eq(Pose.stats.resets, before)
	end,
	["plane fit rotates hull samples, applies draft once and preserves input"] = function()
		local s = rest()
		s.x, s.z, s.heading_deg = 100, -25, 90
		local p = table.clone(Wave.TEST_SINE)
		p.seaLevelY = 7
		local count = 0
		-- At 90 degrees the bow points east and starboard points south.
		-- Cancel the sine to prescribe eta = 3 + 0.01*bow - 0.02*side.
		p.exposureScale = function(x, z)
			count += 1
			local h = Wave.heightAt(x, z, 1 / 60, Wave.TEST_SINE)
			return (3 + 0.01 * (x - s.x) - 0.02 * (z - s.z)) / h
		end
		local ps = Pose.new(hull)
		local frozen = table.freeze(s) :: Types.PlanarState
		local q = Pose.step(ps, hull, frozen, 1 / 60, p, 1 / 60)
		Expect.eq(count, 6)
		Expect.near(q.y, 7 - hull.draft + 3 * (2 * math.pi / hull.heavePeriod_s / 60) ^ 2, 1e-12)
		Expect.near(q.pitch_deg, math.deg(math.atan(0.01)) * (2 * math.pi / hull.pitchPeriod_s / 60) ^ 2, 1e-12)
		Expect.near(
			q.roll_deg,
			math.deg(math.atan(0.02)) * hull.rollGain * (2 * math.pi / hull.rollPeriod_s / 60) ^ 2,
			1e-12
		)
	end,
	["turn heel is outward and proportional to speed times yaw"] = function()
		local s = rest()
		s.u_sps = hull.cruise_sps
		for _, sign in { -1, 1 } do
			s.r_dps = sign * math.deg(hull.K * hull.cruise_sps)
			local ps = Pose.new(hull)
			local q = Pose.step(ps, hull, s, 1 / 60, Wave.FLAT, 1 / 60)
			Expect.near(q.roll_deg, -sign * hull.cruiseHeel_deg * (2 * math.pi / hull.rollPeriod_s / 60) ^ 2, 1e-12)
			Expect.eq(q.pitch_deg, 0)
			Expect.eq(q.y, -hull.draft)
		end
	end,
	["substep instability and nonfinite time reset the full pose"] = function()
		local before = Pose.stats.resets
		local ps = Pose.new(hull)
		ps.roll_deg, ps.rollVel = 59, 200
		Pose.step(ps, hull, rest(), 1, Wave.FLAT, 1 / 15)
		Expect.eq(ps.roll_deg, 0)
		Expect.eq(ps.rollVel, 0)
		ps.acc, ps.heave = 1 / 240, 1
		Pose.step(ps, hull, rest(), 1, Wave.FLAT, math.huge)
		Expect.eq(ps.acc, 0)
		Expect.eq(ps.heave, 0)
		Expect.eq(Pose.stats.resets - before, 2)
	end,
}
