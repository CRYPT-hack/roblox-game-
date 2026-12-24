-- Optional camera handoff. No writes to the camera or its ocean focus.
local Shake = { cap = 0.85 }
local enabled = true
local listeners = {}
function Shake.setEnabled(value)
	enabled = value == true
end
function Shake.on(listener)
	listeners[listener] = true
	return function()
		listeners[listener] = nil
	end
end
function Shake.emit(strength, distance, point)
	if not enabled then
		return
	end
	local amplitude = math.min(Shake.cap, strength * 250 ^ 2 / math.max(distance ^ 2, 1))
	for callback in listeners do
		callback(amplitude, point)
	end
end
return Shake
