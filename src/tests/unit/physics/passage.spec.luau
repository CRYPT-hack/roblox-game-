--!strict
local E = require("../_lib/Expect")
local Hulls = require("../../../shared/ShipPhysics/HullProfiles")
local Dynamics = require("../../../shared/ShipPhysics/ShipDynamics")
local Pose = require("../../../shared/ShipPhysics/Seakeeping")
local W = require("../../../shared/Ocean/WeatherWaves")
local Mission = require("../../../shared/Config/Missions/STRAIT_01")
local Sample = require("../../../shared/Contracts/SampleData")
local Map = require("../../../shared/Config/MapRegions")
local Units = require("../../../shared/Contracts/Units")
local hull = Hulls.get("HULL_84")
local dt = require("../../../shared/Config/Tuning").SIM_DT_S
local function arrival(route, departure)
	local weather = table.clone(Sample.storm)
	local time = departure
	for i = 2, #route do
		local a, b = route[i - 1], route[i]
		local x, z = b.x - a.x, b.z - a.z
		local course = Units.dirToHeading(x, z)
		local length = math.sqrt(x * x + z * z)
		local along = 0
		while along < length do
			local timeline = Mission.weather.timeline
			local low, high = timeline[2], timeline[3]
			weather.intensity = low.I + (high.I - low.I) * math.clamp((time - low.t) / (high.t - low.t), 0, 1)
			local env = W.envAt(weather, Map, a.x + x * along / length, a.z + z * along / length, course, time)
			along += dt * hull.cruise_sps * (1 - env.speedLossFactor)
			time += dt
		end
	end
	return time
end
return {
	["P-07 beam seas, head seas, following and sheltered water"] = function()
		local p = { x = 0, z = 0, u_sps = hull.cruise_sps, r_dps = 0, rudder = 0, throttle = 1, heading_deg = 0 }
		local beam = W.envAt(Sample.storm, Map, 0, 0, 0, 0)
		local lee = W.envAt(Sample.storm, Map, Mission.routes.LEE[2].x, 0, 0, 0)
		local head = W.envAt(Sample.storm, Map, 0, 0, 90, 0)
		local following = W.envAt(Sample.storm, Map, 0, 0, 270, 0)
		E.near(head.speedLossFactor, 0.36, 0.0036)
		E.near(beam.speedLossFactor, 0.30, 0.003)
		E.near(following.speedLossFactor, 0.18, 0.0018)
		E.near(lee.speedLossFactor, 0.105, 0.00105)
		for _ = 1, 240 / dt do
			p = Dynamics.step(p, { throttleTarget = 1, rudderTarget = 0 }, beam, hull, dt)
		end
		local openRoll = Pose.rollEnvelope(hull, beam, 0)
		local sheltered = Pose.rollEnvelope(hull, lee, 0)
		print("P-07 beam m/s", p.u_sps * Units.STUDS_TO_M, "roll open and Lee", openRoll, sheltered)
		E.near(p.u_sps * Units.STUDS_TO_M, 5.6, 0.056)
		E.truthy(openRoll > 12 and sheltered < 6)
		E.near(Pose.rollEnvelope(hull, head, 90), 0, 1e-8)
	end,
	["M2-C2-04 underway speed-loss-only table"] = function()
		local largest = 0
		for _, row in { { 0, 260.8, 276.9 }, { 20, 289.4, 299.2 }, { 40, 317.8, 321.5 } } do
			local shortcut, lee = arrival(Mission.routes.NARROWS, row[1]), arrival(Mission.routes.LEE, row[1])
			print(string.format("M2-C2-04 departure %d shortcut %.2f Lee %.2f", row[1], shortcut, lee))
			largest = math.max(largest, math.abs(1 - shortcut / row[2]), math.abs(1 - lee / row[3]))
		end
		E.truthy(largest <= 0.03)
	end,
}
