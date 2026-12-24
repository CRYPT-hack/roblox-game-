local Quality = require("./Quality")
local function new()
	local used = {}
	local drawn = {}
	local limits = Quality.budgets[2]
	local frame = 0
	local api = {}
	function api.beginFrame(tier)
		frame += 1
		table.clear(drawn)
		limits = Quality.budgets[math.clamp(math.floor(tier), 1, 4)]
		used.particleRate, used.particles = 0, 0
	end
	function api.remaining(kind)
		return math.max(0, (limits[kind] or 0) - (used[kind] or 0) - (drawn[kind] or 0))
	end
	-- A downgrade blocks new persistent grants until existing leases retire.
	-- Continuous effects renew each frame so the newest cap applies immediately.
	function api.request(kind, amount)
		local n = amount or 1
		if
			type(n) ~= "number"
			or not (n > 0 and n <= api.remaining(kind))
			or (kind ~= "particleRate" and n % 1 ~= 0)
		then
			return nil
		end
		used[kind] = (used[kind] or 0) + n
		local stamp = frame
		local handle = { active = true }
		function handle:release()
			if not self.active then
				return
			end
			self.active = false
			if kind == "particles" or kind == "particleRate" then
				if stamp ~= frame then
					return
				end
			end
			used[kind] = math.max(0, used[kind] - n)
		end
		return handle
	end
	-- Draw calls consume the frame allowance without allocating lease objects.
	function api.take(kind, amount)
		local granted = math.min(math.max(amount, 0), api.remaining(kind))
		drawn[kind] = (drawn[kind] or 0) + granted
		return granted
	end
	function api.enable(kind, object, wanted)
		object.Enabled = wanted and api.take(kind, 1) == 1
	end
	function api.rate(emitter, desired)
		emitter.Rate = api.take("particleRate", math.min(100, desired))
	end
	return api
end
local Budget = new()
Budget.new = new
return Budget
