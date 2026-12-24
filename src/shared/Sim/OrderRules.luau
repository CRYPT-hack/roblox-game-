--!strict
local Schema = require("./OrderSchema")
local Math = require("./RouteMath")
local Rules = {}
function Rules.validate(raw: any, gameState: any, owner: any): (any, string)
	local order, code = Schema.parse(raw)
	if not order then
		return nil, code
	end
	local ship = gameState.ships[order.shipId]
	if not ship or ship.destroyed then
		return nil, "E_UNKNOWN_SHIP"
	end
	if not gameState:controls(owner, ship) then
		return nil, "E_NOT_OWNER"
	end
	if not gameState:canOrder(ship) then
		return nil, "E_MISSION_STATE"
	end
	if order.kind == "SetRoute" then
		local b = gameState.d.map.bounds
		for _, p in order.waypoints do
			if p.x < b.minX or p.x > b.maxX or p.z < b.minZ or p.z > b.maxZ then
				return nil, "E_OUT_OF_BOUNDS"
			end
		end
		local last = ship.planar
		for _, p in order.waypoints do
			if not Math.legClear(last, p, gameState.d.map, ship.profile.beam / 2) then
				return nil, "E_LAND"
			end
			last = p
		end
	end
	if (order.kind == "SetRoute" or order.kind == "SetSpeed") and not ship.profile.speeds_sps[order.speed] then
		return nil, "E_SPEED_NOT_ALLOWED"
	end
	return order, "OK"
end
return table.freeze(Rules)
