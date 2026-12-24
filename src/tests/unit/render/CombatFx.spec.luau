local E = require("../_lib/Expect")
local Timeline = require("../../../client/App/Fx/Combat/Timeline")
local Shake = require("../../../client/App/Fx/Combat/Shake")
local Textures = require("../../../client/App/Fx/Textures")
local Quality = require("../../../client/App/Render/Quality")
local Budget = require("../../../client/App/Render/Budget")
local Feed = require("./Salvo")
local function setup(tier)
	local painter = { live = 0 }
	function painter:add()
		self.live += 1
	end
	function painter:release()
		self.live -= 1
	end
	function painter:draw() end
	function painter:distance()
		return 500
	end
	local b = Budget.new()
	b.beginFrame(tier)
	local fx = Timeline.new(b, painter, Feed)
	fx:update(0, tier)
	return fx, b
end
return {
	["sample events reproduce 60 Hz seed paths and land on the authoritative point"] = function()
		local fx, b = setup(2)
		local m = Feed.fire
		local replay, reference = Feed.initial(), Feed.initial()
		fx:queue("FireEvent", m, replay)
		fx:queue("ImpactEvent", Feed.hit)
		fx:queue("ImpactEvent", Feed.miss)
		fx:update(19.99, 2)
		E.eq(#fx.live, 0)
		for frame = 0, 419 do
			b.beginFrame(2)
			fx:update(m.t0 + frame / 60, 2)
			for i, p in reference do
				local tip = fx.traces[m.salvoId][i].point
				E.eq(tip.x, p.x)
				E.eq(tip.y, p.y)
				E.eq(tip.z, p.z)
				Feed:step(p, 1 / 60)
			end
		end
		E.eq(replay[1].x, m.origin.x)
		fx:update(27.01, 2)
		E.eq(fx.traces[m.salvoId][1].point, Feed.hit.point)
		E.eq(b.remaining("splash"), 48)
		fx:update(27.12, 2)
		E.eq(fx.traces[m.salvoId][2].point, Feed.miss.point)
		E.eq(b.remaining("splash"), 47)
		fx:update(100, 2)
		E.eq(fx.painter.live, 0)
		E.eq(next(fx.traces), nil)
	end,
	["every tier caps bursts and concurrent big layers, lights, debris and decals"] = function()
		for q = 1, 4 do
			local fx, b = setup(q)
			for _ = 1, 12 do
				fx:spawn("large", Feed.hit.point, 0)
				fx:spawn("sinking", Feed.hit.point, 0)
				b.beginFrame(q)
			end
			E.eq(b.remaining("explosion"), 0)
			E.eq(b.remaining("light"), math.max(0, q * 4 - 12))
			for i = 1, 200 do
				b.beginFrame(q)
				fx:spawn("tracer", Feed.hit.point, 0, i, 1)
				fx:spawn("splash", Feed.hit.point, 0)
			end
			E.eq(b.remaining("tracer"), 0)
			E.eq(b.remaining("splash"), 0)
			if q == 2 then
				E.eq(Quality.budgets[q].tracer, 96)
				E.eq(Quality.budgets[q].splash, 48)
			end
			b.beginFrame(1)
			fx:update(0.1, 1)
			local totals = {}
			for _, item in fx.live do
				local k = item.spec.kind
				totals[k] = (totals[k] or 0) + 1
				E.truthy(totals[k] <= Quality.budgets[1][k])
			end
			fx:destroy()
			for k, n in Quality.budgets[1] do
				E.eq(b.remaining(k), n)
			end
		end
	end,
	["shake is inverse-square, capped, opt-out and disconnectable"] = function()
		local signals = {}
		local disconnect = Shake.on(function(a)
			table.insert(signals, a)
		end)
		for _, d in { 0, 500, 1000 } do
			Shake.emit(1, d)
		end
		E.eq(signals[1], Shake.cap)
		E.eq(signals[2], 4 * signals[3])
		Shake.setEnabled(false)
		Shake.emit(1, 0)
		disconnect()
		Shake.setEnabled(true)
		Shake.emit(1, 0)
		E.eq(#signals, 3)
	end,
	["original 8x8 sheets have distinct evolving frames and transparent edges"] = function()
		for _, name in { "Fireball", "Smoke" } do
			local bytes = Textures.pixels(name, 256)
			E.eq(buffer.len(bytes), 256 * 256 * 4)
			local cells = {}
			for i = 0, 63 do
				local start = 4 * (i % 8 * 32 + math.floor(i / 8) * 32 * 256)
				E.eq(buffer.readu8(bytes, start + 3), 0)
				E.truthy(buffer.readu8(bytes, start + 4 * (16 * 256 + 16) + 3) > 0)
				local row = buffer.readstring(bytes, start + 16 * 256 * 4, 128)
				E.eq(cells[row], nil)
				cells[row] = true
			end
		end
	end,
}
