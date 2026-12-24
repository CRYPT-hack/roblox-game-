local Score = require("./ScoringService")
local Setbacks = {}
local function penalty(sim, s, kind, duration)
	sim:event("Setback", { shipId = s.id, kind = kind, duration_s = duration })
	Score.add(sim, s.team, -10, kind)
end
function Setbacks.update(sim, s, env)
	local now = sim.time
	local flags = sim.d.flags
	if s.overlap and not s.grounded then
		s.delayUntil = now + 30
		penalty(sim, s, "Grounded", 30)
	end
	s.grounded = s.overlap == true
	if s.id == "M08" and math.abs(s.pose.roll_deg) > 12 and env.exposure > 0.6 and now >= (s.nextCargo or 0) then
		s.slowUntil = now + 20
		s.nextCargo = now + 60
		penalty(sim, s, "CargoShifted", 20)
	end
	local delayed = now < (s.delayUntil or 0)
	local shifted = now < (s.slowUntil or 0)
	s.flags = bit32.band(s.flags, bit32.bnot(bit32.bor(flags.Grounded, flags.Delayed, flags.CargoShifted)))
	if s.grounded then
		s.flags = bit32.bor(s.flags, flags.Grounded)
	end
	if delayed then
		s.flags = bit32.bor(s.flags, flags.Delayed)
		return "Stop", true
	end
	if shifted then
		s.flags = bit32.bor(s.flags, flags.CargoShifted)
		if s.speed ~= "Stop" then
			return "Slow", false
		end
	end
	return s.speed, false
end
return Setbacks
