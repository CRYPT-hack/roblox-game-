local E = require("../_lib/Expect")
local D = require("../../../shared/Sim/Runtime")
local Sim = require("../../../server/Core/SimulationService")
local Eta = require("../../../shared/Sim/Eta")
local Mission = require("../../../server/Core/MissionService")
local Score = require("../../../server/Core/ScoringService")
local Setbacks = require("../../../server/Core/SetbackService")
local function order(sim, id, points)
	local msg = {
		v = D.version,
		shipId = id,
		orderId = "12-1",
		issuedAt = sim.time,
		kind = "SetRoute",
		waypoints = points,
		speed = if id == "C02" then "Flank" else "Cruise",
	}
	E.eq(sim:submit(12, msg).code, "OK")
end
local function play(name, intensity)
	local config = table.clone(D.mission)
	config.weather = { windFrom_deg = 90, timeline = { { t = 0, I = intensity } } }
	local sim = Sim.new(D, 0, { config = config })
	local points = table.clone(config.routes[name])
	table.remove(points, 1)
	local s = sim.ships.M08
	local eta = Eta.seconds(D, s.planar, s.profile, points, "Cruise", sim.weather)
	order(sim, "M08", points)
	order(sim, "C02", { config.zones.ALPHA.center })
	for _ = 1, 6000 do
		sim:step()
		if sim.mission.ended then
			break
		end
	end
	local outcome = sim.mission.ended
	print("G-01", name, intensity, eta, sim.time, outcome.result, outcome.reason, outcome.score.BLUE, outcome.score.RED)
	E.eq(sim.errors, 0)
	E.truthy(math.abs(sim.time - eta) / sim.time <= 0.03)
	E.eq(bit32.band(s.flags, 1), 1)
	return sim
end
return {
	["both routes and weather extremes have measured ETA and outcome"] = function()
		for _, name in { "LEE", "NARROWS" } do
			for _, i in { 0.15, 1 } do
				local s = play(name, i)
				E.truthy(s.time <= 300)
				E.eq(s.mission.ended.result, "WIN")
			end
		end
	end,
	["brief, warnings, 5 s weather, deterministic AI and 300 s loss"] = function()
		local function run()
			local count, warnings = 0, {}
			local sim = Sim.new(D, 100, {
				emit = function(kind, p)
					if kind == "WeatherChanged" then
						count += 1
						E.near(p.serverTime, 100 + count * 5, 1e-7)
						E.near(p.intensity, 0.15 + 0.85 * math.clamp((p.serverTime - 150) / 180, 0, 1), 0.01)
					elseif p.kind == "StraitClosing" then
						table.insert(warnings, p.data.secondsLeft)
					end
				end,
			})
			for _ = 1, 6400 do
				sim:step()
			end
			E.eq(sim.mission.started.startServerTime, 120)
			E.eq(sim.mission.ended.reason, "StraitClosed")
			E.eq(sim.mission.ended.result, "LOSS")
			E.eq(count, 64)
			E.eq(table.concat(warnings, ","), "60,30")
			E.truthy(#sim.decisions > 0)
			local last = -100
			local summary = {}
			for _, v in sim.decisions do
				E.truthy(v.t - last >= 15 and v.t <= sim.deadline and v.arrival >= v.t and v.arrival <= sim.deadline)
				last = v.t
				table.insert(summary, tostring(v.t) .. v.target)
			end
			E.eq(sim.errors, 0)
			return table.concat(summary, ",")
		end
		local first = run()
		E.eq(first, run())
		print("AI-01", first)
	end,
	["AI-01 rejects both zones when only one tick remains"] = function()
		local sim = Sim.new(D, 0)
		sim:begin()
		sim.deadline = sim.time + 0.05
		require("../../../server/Core/AIService").choose(sim, sim.ships.R11)
		E.eq(#sim.decisions, 0)
		E.eq(sim.ships.R11.version, 0)
	end,
	["relay, joint docking, setback cooldown, grounding, loss when outscored"] = function()
		local sim = Sim.new(D, 0)
		sim:begin()
		local s = sim.ships.M08
		local c = sim.ships.C02
		c.planar.x, c.planar.z = 2200, -800
		Score.zones(sim)
		E.eq(sim.mission.score.BLUE, 1)
		local env = { exposure = 0.7 }
		s.speed = "Cruise"
		s.pose.roll_deg = 13
		E.eq(Setbacks.update(sim, s, env), "Slow")
		sim.time = 21
		E.eq(Setbacks.update(sim, s, env), "Cruise")
		E.eq(sim.mission.score.BLUE, -9)
		sim.time = 60
		E.eq(Setbacks.update(sim, s, env), "Slow")
		s.overlap = true
		E.eq(Setbacks.update(sim, s, env), "Stop")
		E.eq(sim.mission.score.BLUE, -29)
		sim.time = 89
		E.eq(Setbacks.update(sim, s, env), "Stop")
		sim.time = 90
		E.eq(Setbacks.update(sim, s, env), "Cruise")
		E.eq(sim.mission.score.BLUE, -29)
		s.planar.x, s.planar.z = 0, -3214
		c.planar.x, c.planar.z = 300, -3214
		s.planar.u_sps = 2 * D.units.M_TO_STUDS
		Mission.step(sim)
		E.eq(sim.mission.ended, nil)
		s.planar.u_sps = 0
		Mission.step(sim)
		E.eq(sim.mission.score.BLUE, 46)
		E.eq(sim.mission.ended.result, "WIN")
		local late = Sim.new(D, 0)
		late:begin()
		late.mission.score.RED = 51
		late.ships.M08.planar.z = -3214
		Mission.step(late)
		E.eq(late.mission.ended.reason, "Outscored")
	end,
}
