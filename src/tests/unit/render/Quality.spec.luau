local Q = require("../../../client/App/Render/Quality")
local Budget = require("../../../client/App/Render/Budget")
local Pool = require("../../../client/App/Render/Pool")
local E = require("../_lib/Expect")
return {
	["quality cap and full non-overlapping windows"] = function()
		for i, tier in { 1, 1, 2, 2, 2, 3, 3, 3, 4, 4 } do
			E.eq(Q.limit("QualityLevel" .. i), tier)
		end
		local controller = Q.new("Automatic")
		local function ultra()
			return "QualityLevel10"
		end
		for _ = 1, 127 do
			E.eq(controller:step(1 / 32, ultra), 3)
		end
		E.eq(controller:step(1 / 32, ultra), 2)
		for _ = 1, 256 do
			controller:step(1 / 64, ultra)
		end
		E.eq(controller.tier, 3)
		E.eq(controller.elapsed, 0)
		E.eq(controller.count, 0)
	end,
	["hysteresis at four-second window boundaries"] = function()
		E.eq(Q.window, 4)
		for _, mean in { 0.017, 0.019, 0.020 } do
			E.eq(Q.adapt(3, 4, mean), 3)
		end
		E.eq(Q.adapt(3, 4, 0.020001), 2)
		E.eq(Q.adapt(3, 4, 0.016999), 4)
		E.eq(Q.adapt(4, 1, 0.021), 1)
		E.eq(Q.adapt(1, 4, 0.042), 1)
	end,
	["limits reject overflow and duplicate release"] = function()
		for tier = 1, 4 do
			local b = Budget.new()
			b.beginFrame(tier)
			E.eq(b.remaining("light"), tier * 4)
			E.eq(b.remaining("explosion"), tier)
			for name, n in Q.budgets[tier] do
				local h = b.request(name, n)
				E.truthy(h)
				E.eq(b.request(name), nil)
				h:release()
				local replacement = b.request(name)
				h:release()
				E.eq(b.remaining(name), n - 1)
				replacement:release()
			end
			E.eq(b.request("unknown"), nil)
			E.eq(b.request("explosion", 0.5), nil)
		end
	end,
	["degradation and frame renewal preserve active leases"] = function()
		local b = Budget.new()
		b.beginFrame(4)
		local big = b.request("explosion", 4)
		local old = b.request("particles", 20)
		E.eq(b.take("light", 40), 16)
		b.beginFrame(1)
		E.eq(b.remaining("light"), 4)
		E.eq(b.request("explosion"), nil)
		big:release()
		E.eq(b.remaining("explosion"), 1)
		E.eq(b.take("particles", 400), 32)
		old:release()
		E.eq(b.remaining("particles"), 0)
		local e = {}
		b.rate(e, 400)
		E.eq(e.Rate, 100)
		b.rate(e, 400)
		E.eq(e.Rate, 50)
	end,
	["bounded pool resets, reuses and disposes once"] = function()
		local disposed = 0
		local pool = Pool.new(function()
			return { n = 0 }
		end, function(obj)
			obj.n = 0
		end, function()
			disposed += 1
		end, 1)
		local a, b = pool:acquire(), pool:acquire()
		a.n = 42
		pool:release(a)
		pool:release(a)
		pool:release(b)
		E.eq(disposed, 1)
		E.eq(pool:acquire(), a)
		E.eq(a.n, 0)
		pool:destroy()
		E.eq(disposed, 2)
	end,
}
