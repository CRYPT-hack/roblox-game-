-- Roblox Trails retain the transom's world-space history through a turn.
-- Set the final half-width using the 19.47° Kelvin half-angle.
local Wake = {}
function Wake.shape(beam, speed, power)
	local life = 0.55 + 1.4 * power
	local start = beam * 0.45
	local finish = start + math.abs(speed) * life / math.sqrt(8)
	return life, start / finish, finish
end

function Wake.update(budget, rig, speed, power, q)
	local active = power > 0.02
	local trail = rig.trail
	local previous = trail.Enabled
	budget.enable("wake", trail, active)
	if previous and not trail.Enabled then
		trail:Clear()
	end
	if trail.Enabled and (not rig.power or math.abs(power - rig.power) > 0.02) then
		local life, ratio, width = Wake.shape(rig.beam, speed, power)
		trail.Lifetime = life
		trail.WidthScale = NumberSequence.new(ratio, 1)
		local v = Vector3.new(width, rig.line + 0.6, rig.length * 0.5)
		trail.Attachment0.Position = Vector3.new(-v.X, v.Y, v.Z)
		trail.Attachment1.Position = v
		trail.Transparency = NumberSequence.new(0.72 - 0.48 * power, 1)
		rig.power = power
	end
	budget.rate(rig.spray, if active then power ^ 2 * q * 7 else 0)
	budget.rate(rig.wash, if trail.Enabled then power * q * 5 else 0)
end
return Wake
