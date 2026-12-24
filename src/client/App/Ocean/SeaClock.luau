-- Keep a single server timestamp for all vertices and hulls. A late frame
-- moves the deadline forward once, never issuing catch-up render jobs.
local SeaClock = {}
function SeaClock.sample(clock, t, tier)
	local period = 1 / (if tier == 1 then 20 else 30)
	if clock.period ~= period or not clock.time or t < clock.time or t + 1e-6 >= clock.deadline then
		local late = if clock.period == period and t >= clock.time
			then math.clamp(t - clock.deadline, 0, period / 2)
			else 0
		clock.time = t
		clock.deadline = t + period - late
		clock.period = period
	end
	return clock.time
end
return SeaClock
