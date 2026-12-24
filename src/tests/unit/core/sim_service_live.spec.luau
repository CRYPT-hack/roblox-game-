local E = require("../_lib/Expect")
local D = require("../../../shared/Sim/Runtime")
local Sim = require("../../../server/Core/SimulationService")
local Sample = require("../../../shared/Contracts/SampleData")
local Store = require("../../../client/Net/ClientStateStore")
local function run(pattern)
	local seq = 0
	local sim = Sim.new(D, 100, {
		emit = function(name, msg)
			if name == "StateSnapshot" then
				E.truthy(msg.seq > seq)
				seq = msg.seq
			end
		end,
	})
	E.truthy(sim:submit(1234567, Sample.order).accepted)
	local ticks = 0
	local i = 0
	while ticks < 120 * 120 do
		local n = math.min(pattern[1 + i % #pattern], 120 * 120 - ticks)
		sim:advance(n / 120)
		ticks += n
		i += 1
	end
	E.eq(sim.tick, 2400)
	E.eq(sim.errors, 0)
	E.eq(seq, 2400)
	local full = sim:full()
	E.eq(full.snapshot.seq, seq)
	E.truthy(full.routes.M08.routeVersion > 0)
	local state = sim.ships.M08
	E.truthy(state.progress > 0)
	E.eq(full.snapshot.ships[2].pos.x, state.planar.x)
	return buffer.tostring(D.snapshot.pack(full.snapshot))
end
return {
	["120 s fixed simulation, catch-up limit and ship fault isolation"] = function()
		local baseline = run({ 2 })
		E.eq(run({ 4 }), baseline)
		E.eq(run({ 1, 5, 2, 7, 6, 3 }), baseline)
		local sim = Sim.new(D, 0, { log = function() end })
		sim.ships.M08.planar = nil
		sim:advance(0.5)
		E.eq(sim.tick, 4)
		E.eq(sim.dropped, 6)
		E.eq(sim.errors, 4)
		E.eq(sim:full().snapshot.ships[2].pos.z, D.mission.spawns.M08.pos.z)
		print("120 s, 2400 ticks. Identical bytes at 60 Hz, 30 Hz and irregular frames.")
	end,
	["G-02 thousand rejected orders and rolling rate"] = function()
		local sim = Sim.new(D, 0)
		local cases = {
			{ "E_BAD_FORMAT", { shipId = 123 } },
			{ "E_BAD_FORMAT", { issuedAt = 0 / 0 } },
			{ "E_BAD_FORMAT", { waypoints = { { x = 0, z = math.huge } } } },
			{ "E_VERSION", { v = "77.3.2" } },
			{ "E_UNKNOWN_SHIP", { shipId = "M99" } },
			{ "E_NOT_OWNER", { shipId = "R14" } },
			{ "E_TOO_MANY_WAYPOINTS", { waypoints = table.create(9, { x = 0, z = 0 }) } },
			{ "E_OUT_OF_BOUNDS", { waypoints = { { x = 6000, z = 0 } } } },
			{ "E_LAND", { waypoints = { { x = -700, z = 0 } } } },
			{ "E_SPEED_NOT_ALLOWED", { speed = "Flank" } },
		}
		for i = 1, 1000 do
			local o = table.clone(Sample.order)
			local c = cases[1 + i % #cases]
			for k, v in c[2] do
				o[k] = v
			end
			o.orderId = tostring(i) .. "-1"
			E.eq(sim:submit(i, o).code, c[1])
		end
		E.eq(sim.ships.M08.version, 0)
		for _ = 1, 5 do
			E.eq(sim:submit(1234567, Sample.order).code, "OK")
		end
		E.eq(sim:submit(1234567, nil).code, "E_RATE_LIMIT")
		sim.time += 1
		E.eq(sim:submit(1234567, nil).code, "E_BAD_FORMAT")
		print("G-02 1000/1000 expected codes, no exceptions")
	end,
	["10 Hz wire, 20 percent loss, jitter, shortest arc and hydration"] = function()
		local sim = Sim.new(D, 0)
		local t = 0
		local store = Store.new(function()
			return t
		end, D.tuning, Sample.calm, D.version)
		local full = sim:full()
		store:hydrate(full)
		local errors = {}
		local nextFrame = 1
		local lost = 0
		for tick = 1, 6000 do
			t = tick / 60
			while nextFrame <= 1000 and nextFrame / 10 + 0.03 * math.sin(nextFrame * 70) <= t do
				local time = nextFrame / 10
				if nextFrame % 5 == 0 then
					lost += 1
				else
					local m = table.clone(Sample.shipState)
					m.pos = { x = 0, z = -28 * time }
					m.speed_sps = 28
					m.heading_deg = if nextFrame % 2 == 0 then 359 else 1
					local b = D.snapshot.pack({
						seq = nextFrame,
						v = D.version,
						serverTime = time,
						ships = table.create(12, m),
					})
					E.truthy(buffer.len(b) < 1000)
					local msg = D.snapshot.unpack(b)
					msg.ships = { msg.ships[1] }
					E.truthy(store:pushSnapshot(msg))
				end
				nextFrame += 1
			end
			if t > 1 then
				local p = store:planarAt("M08", store:renderTime())
				E.truthy(p.heading_deg < 2 or p.heading_deg > 358)
				table.insert(errors, math.sqrt(p.x ^ 2 + (p.z + 28 * (t - 0.2)) ^ 2))
			end
		end
		table.sort(errors)
		local p95 = errors[math.ceil(#errors * 0.95)]
		print("100 s stream, dropped snapshots", lost, "p95 studs", p95)
		E.truthy(p95 <= 2 and lost >= 199)
	end,
}
