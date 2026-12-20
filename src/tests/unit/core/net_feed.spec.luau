--!strict
local Expect = require("../_lib/Expect")
local Feed = require("../../../client/Net/FakeStateFeed")
local Store = require("../../../client/Net/ClientStateStore")
local Sample = require("../../../shared/Contracts/SampleData")
local d = {
	version = require("../../../shared/Contracts/Version").CONTRACT_VERSION,
	units = require("../../../shared/Contracts/Units"),
	flags = require("../../../shared/Contracts/Types").Flags,
	calm = Sample.calm,
	tuning = require("../../../shared/Config/Tuning"),
	mission = require("../../../shared/Config/Missions/STRAIT_01"),
	classes = require("../../../shared/Config/ShipClasses"),
	map = require("../../../shared/Config/MapRegions"),
	route = require("../../../shared/Sim/RouteMath"),
	schema = require("../../../shared/Sim/OrderSchema"),
}

local epoch = 1765712400
local function create()
	local t = epoch
	local core = Feed.Core.new(d, function()
		return t
	end, 123)
	return core.store, core.orderClient, function(elapsed: number)
		t = epoch + elapsed
		core.advance()
	end
end

return {
	["10 Hz analytic motion and interpolation"] = function()
		local store, _, advance = create()
		Expect.eq(#store:getShipIds(), 2)
		Expect.eq(store:getMission().loaded.missionId, "STRAIT_01")
		Expect.eq(store:getRoute("M08").waypoints[1].x, -1931.5)
		advance(10)
		Expect.eq(store:health().lastSeq, 101)
		Expect.eq(store:getMission().missionTime, 10)
		Expect.near(store:renderTime(), epoch + 9.8, 1e-6)
		local m = store:getLatest("M08")
		local c = store:getLatest("C02")
		local leg = math.sqrt(1931.5 ^ 2 + 3214.3 ^ 2)
		local f = 10 * 8 / 0.28 / leg
		Expect.near(m.pos.x, -1931.5 * f, 0.5)
		Expect.near(m.pos.z, 3214.3 * (1 - f), 0.5)
		Expect.near(m.speed_sps, 28.571, 0.001)
		local a = 10 * 18 / 0.28 / 1200
		Expect.near(c.pos.x, 1200 * math.cos(a), 0.5)
		Expect.near(c.pos.z, 3214.3 + 1200 * math.sin(a), 0.5)
		Expect.near(c.speed_sps, 64.29, 0.01)
		local halfway = assert(store:planarAt("M08", epoch + 9.95))
		Expect.near(halfway.x, -1931.5 * f * 0.995, 1e-5)
		Expect.near(halfway.z, 3214.3 * (1 - f * 0.995), 1e-5)
	end,
	["150 ms echo, copied route and result signals"] = function()
		local store, client, advance = create()
		local events: { string } = {}
		client.OrderPending:Connect(function(id, ship)
			table.insert(events, id .. ship)
		end)
		client.OrderAccepted:Connect(function(id, ship, code)
			table.insert(events, id .. ship .. code)
		end)
		store.RouteChanged:Connect(function(route)
			table.insert(events, route.shipId)
		end)
		local points = { { x = 0, z = -3214.3 } }
		local id = client:setRoute("M08", points, "Cruise")
		points[1].x = 100
		Expect.eq(id, "123-1")
		Expect.eq(events[1], "123-1M08")
		advance(0.149)
		Expect.eq(#events, 1)
		advance(0.150)
		Expect.eq(#events, 3)
		Expect.eq(events[2], "M08")
		Expect.eq(events[3], "123-1M08OK")
		Expect.eq(store:getRoute("M08").waypoints[1].x, 0)
		Expect.near(store:getRoute("M08").serverTime - epoch, 0.15, 1e-6)
		advance(1)
		Expect.eq(store:getLatest("M08").routeVersion, 2)
		Expect.eq(#events, 3)
	end,
	["hold, resume, clear and reject unavailable speed"] = function()
		local store, client, advance = create()
		local failures: { string } = {}
		client.OrderRejected:Connect(function(_, _, code)
			table.insert(failures, code)
		end)
		client:hold("M08")
		advance(1)
		local stopped = store:getLatest("M08")
		Expect.eq(stopped.speed_sps, 0)
		Expect.eq(stopped.flags, 32)
		client:setSpeed("M08", "Half")
		advance(2)
		Expect.near(store:getLatest("M08").speed_sps, 6 / 0.28, 1e-10)
		client:setSpeed("M08", "Flank")
		client:setSpeed("R11", "Stop")
		client:setRoute("M08", { { x = 0, z = 5000 } }, "Slow")
		client:setRoute("M08", { { x = -700, z = 0 } }, "Slow")
		advance(3)
		Expect.eq(failures[1], "E_SPEED_NOT_ALLOWED")
		Expect.eq(failures[2], "E_UNKNOWN_SHIP")
		Expect.eq(failures[3], "E_OUT_OF_BOUNDS")
		Expect.eq(failures[4], "E_LAND")
		Expect.eq(store:getLatest("M08").routeVersion, 3)
		client:clearRoute("M08")
		advance(4)
		Expect.eq(#store:getRoute("M08").waypoints, 0)
		Expect.eq(store:getLatest("M08").wpIndex, 0)
		Expect.eq(store:getLatest("M08").speed_sps, 0)
	end,
	["weather, Lee turn and arrival through 300 s"] = function()
		local store, _, advance = create()
		local updates = 0
		local connection = store.WeatherChanged:Connect(function()
			updates += 1
		end)
		advance(120)
		Expect.eq(updates, 24)
		connection:Disconnect()
		Expect.near(store:getWeather().intensity, 0.575, 1e-9)
		advance(150)
		Expect.eq(store:getLatest("M08").wpIndex, 2)
		advance(300)
		Expect.eq(updates, 24)
		Expect.eq(store:health().lastSeq, 3001)
		Expect.eq(store:getWeather().intensity, 1)
		local m = store:getLatest("M08")
		Expect.near(m.pos.z, -3214.3, 1e-8)
		Expect.eq(m.speed_sps, 0)
		Expect.eq(m.routeProgress, 1)
	end,
	["shortest arc, stale frames, gap and two absences"] = function()
		local t = 0
		local store = Store.new(function()
			return t
		end, d.tuning, d.calm, d.version)
		local events: { string } = {}
		store.ShipAdded:Connect(function(id)
			table.insert(events, "+" .. id)
		end)
		store.ShipRemoved:Connect(function(id)
			table.insert(events, "-" .. id)
		end)
		local function frame(seq: number, heading: number?)
			local state = table.clone(Sample.shipState)
			state.heading_deg = heading or 0
			state.yawRate_dps = 0
			return store:pushSnapshot({
				v = d.version,
				seq = seq,
				serverTime = seq / 10,
				ships = if heading then { state } else {},
			})
		end
		Expect.truthy(frame(1, 359))
		Expect.truthy(frame(2, 1))
		Expect.eq(frame(2, 5), false)
		Expect.eq(frame(1, 10), false)
		Expect.near(assert(store:planarAt("M08", 0.15)).heading_deg, 0, 1e-9)
		t = 0.8
		Expect.truthy(store:health().extrapolating)
		t = 2
		Expect.truthy(store:health().frozen)
		local frozen = assert(store:planarAt("M08", store:renderTime()))
		Expect.eq(frozen.x, assert(store:planarAt("M08", 10)).x)
		Expect.truthy(frame(3, nil))
		Expect.truthy(store:getLatest("M08"))
		Expect.truthy(frame(4, nil))
		Expect.eq(store:getLatest("M08"), nil)
		Expect.eq(table.concat(events, ","), "+M08,-M08")
	end,
}
