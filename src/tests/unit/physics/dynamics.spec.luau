--!strict
local E = require("../_lib/Expect")
local Pilot = require("../../../shared/ShipPhysics/Autopilot")
local Dynamics = require("../../../shared/ShipPhysics/ShipDynamics")
local Hulls = require("../../../shared/ShipPhysics/HullProfiles")
local Pose = require("../../../shared/ShipPhysics/Seakeeping")
local Mission = require("../../../shared/Config/Missions/STRAIT_01")
local Wave = require("../../../shared/Ocean/WaveField")
local Units = require("../../../shared/Contracts/Units")
local DT = require("../../../shared/Config/Tuning").SIM_DT_S
local support = Hulls.get("HULL_84")
local calm = { speedLossFactor = 0, waveFrom_deg = 90, exposure = 1, intensity = 0 }
local route = Mission.routes.LEE
local function cruise(hull)
	return {
		x = route[1].x,
		z = route[1].z,
		heading_deg = 0,
		r_dps = 0,
		u_sps = hull.cruise_sps,
		rudder = 0,
		throttle = hull.cruise_sps / hull.maxSpeed_sps,
	}
end

local function distance(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

local function crossTrack(s, a, b)
	local dx, dz = b.x - a.x, b.z - a.z
	local f = math.clamp(((s.x - a.x) * dx + (s.z - a.z) * dz) / (dx * dx + dz * dz), 0, 1)
	return distance(s, { x = a.x + f * dx, z = a.z + f * dz })
end

local function diameter(hull)
	local s = cruise(hull)
	local c = { throttleTarget = s.throttle, rudderTarget = 1 }
	local maxD = 0
	local first
	for i = 1, 400 / DT do
		s = Dynamics.step(s, c, calm, hull, DT)
		if i * DT >= 200 then
			first = first or s
			maxD = math.max(maxD, distance(first, s))
		end
	end
	print(string.format("P-04 %s diameter %.6f studs, steady speed %.6f", hull.id, maxD, s.u_sps))
	E.near(s.u_sps, hull.cruise_sps * (1 - hull.turnSpeedLoss), 0.01)
	return maxD
end

local function simulate(dt, frame)
	local s = cruise(support)
	local ps = Pose.new(support)
	local index, length, renderTime = 2, 0, 0
	for step = 1, math.ceil(120 / dt) do
		local c, i = Pilot.step(s, route, index, "Cruise", support)
		local nextState = Dynamics.step(s, c, calm, support, math.min(dt, 120 - (step - 1) * dt))
		length += distance(s, nextState)
		s, index = nextState, i
		if frame then
			while renderTime + frame <= step * dt + 1e-10 do
				renderTime += frame
				local q = Pose.step(ps, support, s, renderTime, Wave.TEST_SINE, frame)
				E.truthy(math.abs(q.y) + math.abs(q.roll_deg) + math.abs(q.pitch_deg) < math.huge)
			end
		end
	end
	return s, length
end

return {
	["ShipClassesV2 navigation profiles and six-point hulls"] = function()
		local expected = {
			HULL_58 = { 207.1, 30.36, 9.29, 650, 621.4, 42.86, 71.43 },
			HULL_96 = { 342.9, 42.86, 13.57, 3300, 1303, 32.14, 51.79 },
			HULL_118 = { 421.4, 46.43, 15, 4600, 1475, 32.14, 53.57 },
			HULL_172 = { 614.3, 67.86, 23.21, 11500, 2580, 28.57, 46.43 },
		}
		for id, values in expected do
			local h = Hulls.get(id)
			for i, actual in { h.length, h.beam, h.draft, h.mass_t, 2 / h.K, h.cruise_sps, h.maxSpeed_sps } do
				E.near(actual, values[i], 1e-7)
			end
			E.eq(h.rollPeriod_s, 10)
			E.eq(h.rollDamping, 0.1)
			E.eq(h.rollGain, 1.6)
			local state = Pose.new(h)
			state.roll_deg = 10
			local previous = 0
			local peakTime = 0
			local planar = cruise(h)
			for i = 1, 11 * 60 do
				Pose.step(state, h, planar, i / 60, Wave.FLAT, 1 / 60)
				if previous > 0 and state.rollVel <= 0 then
					peakTime = (i - 1) / 60
					break
				end
				previous = state.rollVel
			end
			E.near(peakTime, h.rollPeriod_s, 0.5)
			E.eq(#h.samplePoints, 6)
			for _, pt in h.samplePoints do
				E.truthy(math.abs(pt.forward) < h.length / 2 and math.abs(pt.starboard) < h.beam / 2)
			end
			E.near(diameter(h), values[5], 1)
		end
	end,
	["First-order engine and yaw time constants"] = function()
		local s = cruise(support)
		s.throttle, s.u_sps = 0, 0
		for _ = 1, support.tau_engine / DT do
			s = Dynamics.step(s, { throttleTarget = 1, rudderTarget = 0 }, calm, support, DT)
		end
		E.near(s.throttle, 1 - math.exp(-1), 1e-9)
		s = cruise(support)
		s.heading_deg = 359.99
		local a = Dynamics.step(s, { throttleTarget = 1, rudderTarget = 1 }, calm, support, DT)
		E.near(a.r_dps, math.deg(support.K * s.u_sps) * (1 - math.exp(-DT / support.tau_r)), 1e-10)
		for _ = 1, 5 do
			a = Dynamics.step(a, { throttleTarget = 1, rudderTarget = 1 }, calm, support, DT)
		end
		E.truthy(a.heading_deg < 1)
	end,
	["P-04 400 s steady full rudder"] = function()
		E.near(diameter(support), 1200, 60)
		E.near(diameter(Hulls.get("HULL_40")), 571, 30)
	end,
	["P-05 coast until speed drops below 0.25 m/s"] = function()
		local s = cruise(support)
		local initial = s
		for i = 1, 200 / DT do
			s = Dynamics.step(s, { throttleTarget = 0, rudderTarget = 0 }, calm, support, DT)
			if s.u_sps < 0.25 * Units.M_TO_STUDS then
				print("P-05 coast", distance(s, initial), "studs in", i * DT, "s")
				E.near(distance(s, initial), 809.6, 40)
				E.near(i * DT, 128, 6)
				return
			end
		end
		error("did not coast to stop")
	end,
	["P-06 fixed route independent of sim and render rates"] = function()
		local baseline, length = simulate(0.05)
		local maxError = 0
		local before = Pose.stats.resets
		for _, dt in { 0.05, 0.025, 0.0167 } do
			for _, fps in { 15, 30, 60, 120, 240 } do
				local s = simulate(dt, 1 / fps)
				maxError = math.max(maxError, distance(s, baseline) / length)
			end
		end
		print("P-06 largest fraction of distance", maxError)
		E.truthy(maxError < 0.005)
		E.eq(Pose.stats.resets, before)
	end,
	["LEE cross-track p95 and minimum interval between rudder reversals"] = function()
		local s = cruise(support)
		-- Measure tracking along the full route including the W turn, starting
		-- on the first leg. ship.spec also tests departure from rest facing north.
		s.heading_deg = Units.dirToHeading(route[2].x - s.x, route[2].z - s.z)
		local index, lastSign, lastTime, interval = 2, 0, -math.huge, math.huge
		local errors = {}
		for i = 1, 300 / DT do
			local c, j = Pilot.step(s, route, index, "Cruise", support)
			local sign = math.sign(c.rudderTarget)
			if sign ~= 0 and sign ~= lastSign then
				interval = math.min(interval, i * DT - lastTime)
				lastTime, lastSign = i * DT, sign
			end
			table.insert(errors, math.min(crossTrack(s, route[1], route[2]), crossTrack(s, route[2], route[3])))
			s, index = Dynamics.step(s, c, calm, support, DT), j
			if index == 0 then
				break
			end
		end
		table.sort(errors)
		local p95 = errors[math.ceil(#errors * 0.95)]
		print(
			"LEE cross-track",
			p95,
			"studs p95",
			errors[#errors],
			"max, min flip interval",
			interval,
			"s, elapsed",
			#errors * DT
		)
		E.eq(index, 0)
		E.truthy(p95 <= 60 and interval >= 4)
	end,
}
