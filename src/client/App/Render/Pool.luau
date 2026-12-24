-- Reuse complete rigs as well as individual effects. A key is a factory
-- identity, so dissimilar Parts or emitters never exchange stale properties.
local Pool = {}
function Pool.new(make, reset, dispose, capacity)
	local pool = { free = {}, live = {} }
	function pool:acquire()
		local object = table.remove(self.free) or make()
		self.live[object] = true
		return object
	end
	function pool:release(object, discard)
		if not self.live[object] then
			return
		end
		self.live[object] = nil
		if discard or #self.free >= capacity then
			dispose(object)
		else
			reset(object)
			table.insert(self.free, object)
		end
	end
	function pool:destroy()
		for item in self.live do
			dispose(item)
		end
		for _, item in self.free do
			dispose(item)
		end
		table.clear(self.live)
		table.clear(self.free)
	end
	return pool
end

local buckets = {}
function Pool.checkout(key, make, reset, capacity)
	local pool = buckets[key]
	if not pool then
		pool = Pool.new(make, reset, function(o)
			o:Destroy()
		end, capacity)
		buckets[key] = pool
	end
	return pool:acquire(), pool
end
function Pool.instance(class, key, capacity)
	return Pool.checkout(class .. "/" .. key, function()
		return Instance.new(class)
	end, function(o)
		o.Parent = nil
		if o:IsA("Highlight") then
			o.Enabled = false
			o.Adornee = nil
		end
		if o:IsA("ParticleEmitter") or o:IsA("Trail") then
			o.Enabled = false
			o:Clear()
		end
		if o:IsA("Sound") then
			o:Stop()
		end
	end, capacity or 1)
end
return Pool
