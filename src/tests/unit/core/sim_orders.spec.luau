--!strict
local Expect = require("../_lib/Expect")
local Schema = require("../../../shared/Sim/OrderSchema")
local Sample = require("../../../shared/Contracts/SampleData")
local function change(key: string, value: any): any
	local order: any = table.clone(Sample.order)
	order[key] = value
	return order
end
local function rejected(raw: any, code: string)
	local order, actual = Schema.parse(raw)
	Expect.eq(order, nil)
	Expect.eq(actual, code)
end

return {
	["worked orders and optional extensions"] = function()
		for _, raw in Sample.orders do
			local order, code = Schema.parse(raw)
			Expect.eq(code, "OK")
			Expect.truthy(order)
		end
		for _, kind in { "SetSpeed", "Hold", "ClearRoute" } do
			local raw = change("kind", kind)
			raw.waypoints = nil
			if kind ~= "SetSpeed" then
				raw.speed = nil
			end
			raw.v = "0.2.7"
			raw.orderId = "AI-8"
			raw.extension = true
			local order: any, code = Schema.parse(raw)
			Expect.eq(code, "OK")
			Expect.eq(order.kind, kind)
			Expect.eq(order.extension, nil)
		end
		local point = { x = 1, z = 2 }
		local raw = change("waypoints", table.create(8, point))
		local parsed: any = Schema.parse(raw)
		raw.waypoints[1].x = 0
		Expect.eq(parsed.waypoints[1].x, 1)
	end,
	["reject malformed orders (27 cases)"] = function()
		local point = { x = 1, z = 2 }
		local bad: { any } = {
			false,
			1,
			{},
			change("v", nil),
			change("orderId", nil),
			change("orderId", ""),
			change("orderId", string.rep("1", 31) .. "-1"),
			change("shipId", "M8"),
			change("shipId", 7),
			change("kind", "Move"),
			change("kind", nil),
			change("speed", "Fast"),
			change("speed", 2),
			change("speed", nil),
			change("issuedAt", math.huge),
			change("issuedAt", 0 / 0),
			change("issuedAt", nil),
			change("waypoints", nil),
			change("waypoints", {}),
			change("waypoints", ""),
			change("waypoints", { { x = 0 / 0, z = 1 } }),
			change("waypoints", { { x = 1, z = -math.huge } }),
			change("waypoints", { [2] = point }),
			change("waypoints", { [1] = point, ["2"] = point }),
			change("waypoints", { { x = "1", z = 0 } }),
		}
		for _, input in bad do
			rejected(input, "E_BAD_FORMAT")
		end
		rejected(change("waypoints", table.create(9, point)), "E_TOO_MANY_WAYPOINTS")
		rejected(change("v", "0.1.0"), "E_VERSION")
		Expect.eq(#bad + 2, 27)
	end,
}
