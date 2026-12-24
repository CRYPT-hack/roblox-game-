--!strict
local Types = require("../Contracts/Types")

local function identity(snapshot: Types.StateSnapshot): Types.StateSnapshot
	return snapshot
end

-- Fixed dictionary for the live wire. Keep encode/decode identity for
-- full-state and local consumers. No field name repetition in unreliable packets.
local classes = { "SupportM", "Courier", "PC_SKERRY", "FF_WREN", "DD_HARROW", "CG_BASTION", "AX_LANTERN", "AX_COURIER" }
local speeds = { "Stop", "Slow", "Half", "Cruise", "Flank" }
local format = "<c3BBffffffffIBBBf"
local function pack(s: any): buffer
	local bytes = { string.pack("<s1IdB", s.v, s.seq, s.serverTime, #s.ships) }
	for i, h in s.ships do
		bytes[i + 1] = string.pack(
			format,
			h.id,
			if h.team == "BLUE" then 1 else 2,
			assert(table.find(classes, h.class), "unknown class"),
			h.pos.x,
			h.pos.z,
			h.heading_deg,
			h.speed_sps,
			h.yawRate_dps,
			h.rudder,
			h.throttle,
			h.routeProgress,
			h.routeVersion,
			h.wpIndex,
			h.flags,
			assert(table.find(speeds, h.speedSetting), "unknown speed"),
			h.cargo
		)
	end
	return buffer.fromstring(table.concat(bytes))
end
local function unpackSnapshot(packet: buffer)
	local b = buffer.tostring(packet)
	local v, seq, t, n, cursor = string.unpack("<s1IdB", b)
	local ships = {}
	for i = 1, n do
		local id, team, class, x, z, h, u, r, rudder, throttle, progress, version, index, flags, speed, cargo, nextCursor =
			string.unpack(format, b, cursor)
		cursor = nextCursor
		ships[i] = {
			id = id,
			team = if team == 1 then "BLUE" else "RED",
			class = classes[class],
			pos = { x = x, z = z },
			heading_deg = h,
			speed_sps = u,
			yawRate_dps = r,
			rudder = rudder,
			throttle = throttle,
			routeProgress = progress,
			routeVersion = version,
			wpIndex = index,
			flags = flags,
			speedSetting = speeds[speed],
			cargo = cargo,
		}
	end
	return { v = v, seq = seq, serverTime = t, ships = ships }
end
return table.freeze({ encode = identity, decode = identity, pack = pack, unpack = unpackSnapshot })
