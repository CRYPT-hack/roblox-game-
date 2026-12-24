--!strict
local Policy = {}
function Policy.lod(current: number?, distance: number): number
	if not current then
		return if distance < 600 then 1 elseif distance < 1500 then 2 else 3
	end
	if distance < 560 or (current == 1 and distance < 640) then
		return 1
	end
	if distance >= 1580 or (current == 3 and distance >= 1420) then
		return 3
	end
	return 2
end
-- Scale only the displayed displacement from the resting keel.
function Policy.drawPose(
	pose: { y: number, pitch_deg: number, roll_deg: number },
	level: number,
	draft: number,
	blend: number
): (number, number, number)
	local rest = level - draft
	return rest + (pose.y - rest) * blend, pose.pitch_deg * blend, pose.roll_deg * blend
end
return Policy
