local Score = require("./ScoringService")
local AI = require("./AIService")
local Mission = {}
function Mission.event(sim, kind, data)
	sim.eventSeq += 1
	sim.emit("MissionEvent", { v = sim.d.version, seq = sim.eventSeq, kind = kind, data = data, serverTime = sim.time })
end
function Mission.begin(sim)
	if sim.mission.started then
		return
	end
	sim.startTick = sim.tick
	sim.deadline = sim.time + sim.config.closesAt_s
	sim.mission.started = { startServerTime = sim.time }
	sim.mission.loaded.straitClosesAt = sim.deadline
	sim:event("MissionStarted", sim.mission.started)
end
function Mission.finish(sim, win, reason)
	if sim.mission.ended then
		return
	end
	sim.mission.ended =
		{ result = if win then "WIN" else "LOSS", reason = reason, score = table.clone(sim.mission.score) }
	sim:event("MissionEnded", sim.mission.ended)
end
function Mission.step(sim)
	if sim.mission.ended or not sim.startTick then
		return
	end
	local tick = sim.tick - sim.startTick
	local hz = sim.d.tuning.SIM_HZ
	if tick > 0 and tick % hz == 0 then
		local left = math.ceil(sim.deadline - sim.time)
		if left == 60 or left == 30 then
			sim:event("StraitClosing", { secondsLeft = left })
		end
		Score.zones(sim)
	end
	if tick % (hz * 5) == 0 or tick == 1 then
		AI.choose(sim, sim.ships.R11)
	end
	local support = sim.ships.M08
	local port = sim.config.zones.PORT
	if
		sim.time <= sim.deadline
		and Score.inside(support.planar, port)
		and support.planar.u_sps < 2 * sim.d.units.M_TO_STUDS
	then
		support.flags = bit32.bor(support.flags, sim.d.flags.Docked)
		sim:event("ShipDocked", { shipId = "M08", missionTime = sim.time - sim.mission.started.startServerTime })
		Score.add(sim, "BLUE", 50, "Docked")
		if Score.inside(sim.ships.C02.planar, { center = support.planar, radius = 600 }) then
			Score.add(sim, "BLUE", 25, "JointArrival")
		end
		local win = sim.mission.score.BLUE >= sim.mission.score.RED
		Mission.finish(sim, win, if win then "Docked" else "Outscored")
	elseif sim.time >= sim.deadline then
		Mission.finish(sim, false, "StraitClosed")
	end
end
return Mission
