--!strict
local Types = require("../Contracts/Types")
local Version = require("../Contracts/Version")
local OrderSchema = {}
local speeds: { [string]: boolean } = { Stop = true, Slow = true, Half = true, Cruise = true, Flank = true }
local function finite(n: any): boolean
	return type(n) == "number" and math.abs(n) < math.huge
end
local function validId(id: any): boolean
	return type(id) == "string"
		and #id <= 32
		and (string.match(id, "^AI%-%d+$") ~= nil or string.match(id, "^%-?%d+%-%d+$") ~= nil)
end

-- Copy the known fields and drop unknown extensions. Bounds, class, team and
-- mission checks require authoritative state and belong to OrderService.
function OrderSchema.parse(raw: any): (Types.Order?, Types.ErrorCode)
	if
		type(raw) ~= "table"
		or type(raw.v) ~= "string"
		or not validId(raw.orderId)
		or type(raw.shipId) ~= "string"
		or not string.match(raw.shipId, "^[A-Z]%d%d$")
		or not finite(raw.issuedAt)
	then
		return nil, "E_BAD_FORMAT"
	end
	local kind = raw.kind
	local order: any = { v = raw.v, orderId = raw.orderId, shipId = raw.shipId, kind = kind, issuedAt = raw.issuedAt }
	if kind == "SetRoute" or kind == "SetSpeed" then
		if type(raw.speed) ~= "string" or not speeds[raw.speed] then
			return nil, "E_BAD_FORMAT"
		end
		order.speed = raw.speed
	elseif kind ~= "Hold" and kind ~= "ClearRoute" then
		return nil, "E_BAD_FORMAT"
	end
	if kind == "SetRoute" then
		local input = raw.waypoints
		if type(input) ~= "table" then
			return nil, "E_BAD_FORMAT"
		end
		local points: { Types.Vec2 } = {}
		local count, highest = 0, 0
		for index, p in input do
			if not finite(index) or index < 1 or index % 1 ~= 0 then
				return nil, "E_BAD_FORMAT"
			end
			if index > 8 then
				return nil, "E_TOO_MANY_WAYPOINTS"
			end
			if type(p) ~= "table" or not finite(p.x) or not finite(p.z) then
				return nil, "E_BAD_FORMAT"
			end
			count += 1
			highest = math.max(highest, index)
			points[index] = { x = p.x, z = p.z }
		end
		if count == 0 or count ~= highest then
			return nil, "E_BAD_FORMAT"
		end
		order.waypoints = points
	end
	if not Version.isCompatible(raw.v) then
		return nil, "E_VERSION"
	end
	return order, "OK"
end

return table.freeze(OrderSchema)
