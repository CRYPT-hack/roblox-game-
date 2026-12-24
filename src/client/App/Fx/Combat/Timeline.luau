local Library = require("./Recipes")
local Shake = require("./Shake")
local Quality = require("../../Render/Quality")
local Timeline = {}
Timeline.__index = Timeline

-- renderTime is the delayed planar clock. A feed supplies initial state
-- and the same 60 Hz step as the server. Never cast or infer an impact.
function Timeline.new(budget, painter, feed)
	return setmetatable(
		{ budget = budget, painter = painter, feed = feed, live = {}, events = {}, traces = {}, tier = 2 },
		Timeline
	)
end
function Timeline:queue(name, message, projectiles)
	if #self.events >= 512 then
		return
	end
	table.insert(
		self.events,
		{ name = name, msg = message, at = message.t0 or message.t or 0, projectiles = projectiles }
	)
end

function Timeline:spawn(name, point, time, key, index)
	local recipe = Library.recipes[name]
	local big
	if recipe.big then
		big = self.budget.request("explosion")
		if not big then
			recipe = Library.recipes.small
		end
	end
	local scale = recipe.scale or 1
	local last
	for _, label in recipe.layers do
		local spec = Library.layers[label]
		local repeats = if label == "shard" then self.tier + 1 else 1
		for n = 1, repeats do
			local lease = self.budget.request(spec.kind)
			if not lease then
				break
			end
			local count
			if spec.particles then
				count = self.budget.take(
					"particles",
					math.max(1, math.floor(spec.particles * 0.32 * self.tier * math.min(1, scale)))
				)
				if count == 0 then
					lease:release()
					break
				end
			end
			local item = {
				label = label,
				spec = spec,
				point = point,
				start = time,
				scale = scale,
				lease = lease,
				count = count,
				index = n,
			}
			if spec.kind == "tracer" then
				item.key, item.i = key, index
				self.traces[key] = self.traces[key] or {}
				self.traces[key][index] = item
			end
			if label == "fireball" then
				item.big = big
				big = nil
			end
			self.painter:add(item, self.tier)
			table.insert(self.live, item)
			last = item
		end
	end
	if big then
		big:release()
	end
	if recipe.shake then
		Shake.emit(recipe.shake, self.painter:distance(point), point)
	end
	return last
end

function Timeline:play(event, now)
	local m = event.msg
	if event.name == "FireEvent" then
		self:spawn("muzzle", m.origin, now)
		for i, initial in event.projectiles or {} do
			local p = table.clone(initial)
			local label = if m.weaponId == "WASP" then "pointDefence" else "tracer"
			local item = self:spawn(label, p, m.t0, m.salvoId, i)
			if item then
				item.steps = 0
			end
		end
	elseif event.name == "ImpactEvent" then
		local salvo = self.traces[m.salvoId]
		local item = salvo and salvo[m.i]
		if item then
			item.point = m.point
			item.ended = true
		end
		if m.kind == "SPLASH" then
			self:spawn("splash", m.point, now)
		else
			self:spawn("hullHit", m.point, now)
			if m.kind == "HIT" or m.kind == "ISLAND" then
				self:spawn(if m.outcome == "PENETRATE" then "large" else "small", m.point, now)
			end
		end
	end
end

function Timeline:remove(i)
	local item = self.live[i]
	self.painter:release(item)
	item.lease:release()
	if item.big then
		item.big:release()
	end
	if item.key then
		local salvo = self.traces[item.key]
		if salvo[item.i] == item then
			salvo[item.i] = nil
		end
		if not next(salvo) then
			self.traces[item.key] = nil
		end
	end
	self.live[i] = self.live[#self.live]
	self.live[#self.live] = nil
end

function Timeline:update(now, tier)
	self.tier = tier
	local pending = 0
	for _, event in self.events do
		if event.at <= now then
			self:play(event, now)
		else
			pending += 1
			self.events[pending] = event
		end
	end
	for i = #self.events, pending + 1, -1 do
		self.events[i] = nil
	end
	local limits = Quality.budgets[tier]
	local seen = {}
	for i = #self.live, 1, -1 do
		local item = self.live[i]
		local age = now - item.start
		local kind = item.spec.kind
		seen[kind] = (seen[kind] or 0) + 1
		if item.big then
			seen.explosion = (seen.explosion or 0) + 1
		end
		if
			age >= item.spec.life
			or item.retire
			or seen[kind] > limits[kind]
			or (item.big and seen.explosion > limits.explosion)
		then
			self:remove(i)
		else
			if item.steps and not item.ended then
				local target = math.floor(age * 60 + 0.00002)
				while item.steps < target do
					self.feed:step(item.point, 1 / 60)
					item.steps += 1
				end
			end
			self.painter:draw(item, age)
			item.retire = item.ended
		end
	end
end

function Timeline:destroy()
	for i = #self.live, 1, -1 do
		self:remove(i)
	end
	table.clear(self.events)
end
return Timeline
