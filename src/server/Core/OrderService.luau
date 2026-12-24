local Registry = require("./ShipRegistry")
local Orders = {}
-- Fixed space even if every packet is invalid. Use receipt time only.
function Orders.allow(sim, owner, t)
	local window = sim.limits[owner]
	if not window then
		window = { times = {}, attempts = {}, warned = -math.huge }
		sim.limits[owner] = window
	end
	local times = window.times
	local attempts = window.attempts
	while attempts[1] and attempts[1] <= t - 10 do
		table.remove(attempts, 1)
	end
	if #attempts == 50 then
		if t - window.warned >= 10 then
			sim.log("WARN high order rate", owner)
			window.warned = t
		end
		table.remove(attempts, 1)
	end
	table.insert(attempts, t)
	while times[1] and times[1] <= t - 1 do
		table.remove(times, 1)
	end
	if #times >= sim.d.tuning.ORDERS_PER_S then
		return false
	end
	table.insert(times, t)
	return true
end
local function field(raw, k)
	local v = type(raw) == "table" and raw[k]
	return if type(v) == "string" and #v <= 32 and v:match("^[A-Za-z0-9_-]+$") then v else ""
end
function Orders.result(sim, raw, code)
	local id = field(raw, "shipId")
	local s = sim.ships[id]
	return {
		v = sim.d.version,
		shipId = id,
		orderId = field(raw, "orderId"),
		accepted = code == "OK",
		code = code,
		routeVersion = if s then s.version else 0,
		serverTime = sim.time,
	}
end
function Orders.submit(sim, owner, raw)
	if not Orders.allow(sim, owner, sim.time) then
		return Orders.result(sim, raw, "E_RATE_LIMIT")
	end
	local o, code = sim.d.orders.validate(raw, sim, owner)
	if o then
		local ship = sim.ships[o.shipId]
		Registry.order(ship, o)
		sim:accepted(ship, owner)
		sim.emit("RouteChanged", sim:route(ship))
	end
	return Orders.result(sim, raw, code)
end
return Orders
