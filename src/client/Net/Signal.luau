--!strict
-- Small synchronous signals for both Lune and the client. A listener may
-- disconnect itself. Listeners added during dispatch wait for the next event.
local Signal = {}
function Signal.new()
	local slots: { [{}]: (...any) -> () } = {}
	local signal = {}
	function signal:Connect(fn: (...any) -> ())
		local key = {}
		slots[key] = fn
		return {
			Disconnect = function(_self)
				slots[key] = nil
			end,
		}
	end
	function signal:Fire(...: any)
		for key, fn in table.clone(slots) do
			if slots[key] then
				local ok, message = pcall(fn, ...)
				if not ok then
					print("WARN TideWatch listener", message)
				end
			end
		end
	end
	return signal
end
return Signal
