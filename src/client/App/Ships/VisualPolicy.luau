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
return Policy
