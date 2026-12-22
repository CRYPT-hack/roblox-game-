--!strict
local Signal = require("./Signal")
local OrderClient = {}
-- send(order) can be a local queue or a reliable remote.
function OrderClient.new(version: string, now: () -> number, userId: number, send: (any) -> ())
	local client = {
		OrderPending = Signal.new(),
		OrderAccepted = Signal.new(),
		OrderRejected = Signal.new(),
	}
	local seq = 0
	local pending: { [string]: string } = {}
	local function issue(shipId: string, kind: string, points: any?, speed: string?): string
		seq += 1
		local id = tostring(userId) .. "-" .. tostring(seq)
		local order = {
			v = version,
			orderId = id,
			shipId = shipId,
			kind = kind,
			waypoints = points,
			speed = speed,
			issuedAt = now(),
		}
		pending[id] = shipId
		client.OrderPending:Fire(id, shipId)
		send(order)
		return id
	end
	function client:receive(result: any)
		if not pending[result.orderId] or pending[result.orderId] ~= result.shipId then
			return
		end
		pending[result.orderId] = nil
		local signal = if result.accepted then client.OrderAccepted else client.OrderRejected
		signal:Fire(result.orderId, result.shipId, result.code)
	end
	function client:setRoute(id: string, points: any, speed: string)
		return issue(id, "SetRoute", points, speed)
	end
	function client:setSpeed(id: string, speed: string)
		return issue(id, "SetSpeed", nil, speed)
	end
	function client:hold(id: string)
		return issue(id, "Hold", nil, nil)
	end
	function client:clearRoute(id: string)
		return issue(id, "ClearRoute", nil, nil)
	end
	return client
end
return OrderClient
