--!strict
local Expect = require("../_lib/Expect")
local Wave = require("../../../shared/Ocean/WaveField")
local Weather = require("../../../shared/Ocean/WeatherWaves")
local Pilot = require("../../../shared/ShipPhysics/Autopilot")
local Dynamics = require("../../../shared/ShipPhysics/ShipDynamics")
local Hulls = require("../../../shared/ShipPhysics/HullProfiles")
local Pose = require("../../../shared/ShipPhysics/Seakeeping")
local Mission = require("../../../shared/Config/Missions/STRAIT_01")
local dt = require("../../../shared/Config/Tuning").SIM_DT_S
local Types = require("../../../shared/Contracts/Types")

local support = Hulls.get("HULL_84")
local courier = Hulls.get("HULL_40")
local calm = { intensity = 0, exposure = 1, speedLossFactor = 0, waveFrom_deg = 90 }
local function start(): Types.PlanarState
	local m = Mission.spawns.M08
	return { x = m.pos.x, z = m.pos.z, heading_deg = m.heading_deg, u_sps = 0, r_dps = 0, throttle = 0, rudder = 0 }
end

local function packed(s: Types.PlanarState)
	return string.pack("ddddddd", s.x, s.z, s.heading_deg, s.u_sps, s.r_dps, s.throttle, s.rudder)
end

return {
	["contract 0.1.0 function arities"] = function()
		local function arity<A..., R...>(fn: (A...) -> R..., count: number)
			local n, variadic = debug.info(fn, "a")
			Expect.eq(n, count)
			Expect.eq(variadic, false)
		end
		arity(Wave.heightAt, 4)
		arity(Wave.sample, 4)
		arity(Wave.sampleGrid, 8)
		arity(Weather.paramsFor, 2)
		arity(Weather.envAt, 6)
		arity(Dynamics.step, 5)
		arity(Pilot.step, 5)
		arity(Hulls.get, 1)
		arity(Pose.new, 1)
		arity(Pose.step, 6)
	end,
	["hull scale, inverse lengths and sample offsets"] = function()
		Expect.near(support.length, 300, 1e-10)
		Expect.eq(support.beam, 50)
		Expect.near(support.draft, 4.5 / 0.28, 1e-10)
		Expect.near(support.mass_t, 3000, 1e-9)
		Expect.near(support.b, 0.00112, 1e-12)
		Expect.near(2 / support.K, 1200, 1e-8)
		Expect.near(2 / courier.K, 571, 0.5)
		Expect.near(courier.length, 143, 0.2)
		Expect.eq(courier.beam, 24)
		local offsets = { { 0, 135 }, { -22, 70 }, { 22, 70 }, { -22, -70 }, { 22, -70 }, { 0, -135 } }
		for i, point in offsets do
			Expect.near(support.samplePoints[i].starboard, point[1], 1e-9)
			Expect.near(support.samplePoints[i].forward, point[2], 1e-9)
		end
		for _, p in { support, courier } do
			Expect.eq(#p.samplePoints, 6)
			Expect.eq(p.a, 0.02)
			Expect.eq(p.tau_engine, 8)
			Expect.eq(p.tau_r, 6)
			Expect.eq(p.rollGain, 1.6)
			Expect.eq(p.rollPeriod_s, 10)
			Expect.eq(p.rollDamping, 0.1)
			Expect.eq(p.heavePeriod_s, 3)
			Expect.eq(p.pitchPeriod_s, 3)
			Expect.eq(p.heaveDamping, 0.7)
			Expect.eq(p.pitchDamping, 0.7)
		end
		Expect.errors(function()
			Hulls.get("UNKNOWN")
		end)
	end,
	["level poses and recovery"] = function()
		local resets = Pose.stats.resets
		for _, p in { support, courier } do
			local ps = Pose.new(p)
			local q = Pose.step(ps, p, start(), 4, Wave.FLAT, 1 / 60)
			Expect.eq(q.y, -p.draft)
			Expect.eq(q.pitch_deg, 0)
			Expect.eq(q.roll_deg, 0)
			ps.roll_deg, ps.heave = if p == support then 61 else 0, if p == support then 1 else 0 / 0
			Pose.step(ps, p, start(), 5, Wave.FLAT, dt)
			Expect.eq(ps.roll_deg, 0)
			Expect.eq(ps.heave, 0)
		end
		Expect.eq(Pose.stats.resets - resets, 2)
	end,
	["1000 repeatable steps without input mutation"] = function()
		math.randomseed(40084)
		for i = 1, 1000 do
			local s = start()
			s.x, s.z = math.random(-5000, 5000), math.random(-4000, 4000)
			s.heading_deg = math.random() * 360
			local p = if i % 2 == 0 then support else courier
			local original = packed(s)
			local c, index = Pilot.step(s, Mission.routes.LEE, 2, "Cruise", p)
			local a = Dynamics.step(s, c, calm, p, dt)
			local again, j = Pilot.step(s, Mission.routes.LEE, 2, "Cruise", p)
			Expect.eq(index, j)
			Expect.eq(packed(a), packed(Dynamics.step(s, again, calm, p, dt)))
			Expect.eq(packed(s), original)
			local demanded = p.cruise_sps * (1 - math.exp(-dt / p.tau_engine))
			Expect.near(a.u_sps, dt * demanded * (p.a + p.b * demanded), 1e-9)
			Expect.truthy(math.abs(a.r_dps) <= 3 and a.heading_deg >= 0 and a.heading_deg < 360)
		end
	end,
	["north wrap, speed settings, arrival and idle"] = function()
		local s = start()
		s.heading_deg = 359.99
		local east = { { x = 500, z = s.z } }
		local c = Pilot.step(s, east, 1, "Cruise", courier)
		local a = Dynamics.step(s, c, calm, courier, dt)
		Expect.truthy(a.r_dps > 0 and a.heading_deg >= 359.99)
		Expect.near(a.heading_deg, 359.99 + 0.5 * dt * a.r_dps, 1e-9)
		Expect.near(c.throttleTarget * courier.maxSpeed_sps, 18 / 0.28, 1e-9)
		local fast = Pilot.step(s, east, 1, "Flank", courier)
		Expect.near(fast.throttleTarget * courier.maxSpeed_sps, 22 / 0.28, 1e-9)
		local idle, index = Pilot.step(s, { { x = 150, z = s.z } }, 1, "Cruise", support)
		Expect.eq(index, 0)
		Expect.eq(idle.throttleTarget, 0)
		local after = Pilot.step(s, east, 0, "Cruise", support)
		Expect.eq(after.throttleTarget, 0)
	end,
	["M08 finishes Lee before the strait closes"] = function()
		local s = start()
		local route = { Mission.routes.LEE[2], Mission.routes.LEE[3] }
		local port = Mission.zones.PORT.center
		local index, turnTime, peak = 1, 0, 0
		for tick = 0, math.floor(Mission.closesAt_s / dt) - 1 do
			local c, nextIndex = Pilot.step(s, route, index, "Cruise", support)
			if index == 1 and nextIndex == 2 then
				turnTime = tick * dt
			end
			if nextIndex == 0 then
				local dist = math.sqrt((s.x - port.x) ^ 2 + (s.z - port.z) ^ 2)
				Expect.truthy(turnTime > 0 and dist <= 150)
				Expect.eq(c.throttleTarget, 0)
				print(
					string.format(
						"LEE W %.2f s, Port %.2f s, remaining %.3f studs, peak yaw %.3f deg/s",
						turnTime,
						tick * dt,
						dist,
						peak
					)
				)
				return
			end
			index = nextIndex
			local nextState = Dynamics.step(s, c, calm, support, dt)
			local turn = math.abs((nextState.heading_deg - s.heading_deg + 180) % 360 - 180)
			Expect.truthy(turn <= 3 * dt + 1e-10)
			peak = math.max(peak, math.abs(nextState.r_dps))
			Expect.truthy(nextState.u_sps <= support.cruise_sps + 1e-9)
			s = nextState
		end
		error("M08 still sailing at 300 s")
	end,
}
