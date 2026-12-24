local Adapter = require("../../../client/App/Ships/StateAdapter")
local Fleet = require("../../../client/App/Ships/Fleet")
local Palette = require("../../../client/App/Ships/Palette")
local E = require("../_lib/Expect")
local Policy = require("../../../client/App/Ships/VisualPolicy")
return {
	["distance bands resist threshold chatter"] = function()
		E.eq(Policy.lod(nil, 599), 1)
		E.eq(Policy.lod(nil, 600), 2)
		E.eq(Policy.lod(nil, 1500), 3)
		local current = 1
		for _, d in { 600, 599, 630, 580 } do
			current = Policy.lod(current, d)
			E.eq(current, 1)
		end
		E.eq(Policy.lod(1, 640), 2)
		E.eq(Policy.lod(2, 570), 2)
		E.eq(Policy.lod(2, 559), 1)
		E.eq(Policy.lod(2, 1570), 2)
		E.eq(Policy.lod(2, 1580), 3)
		E.eq(Policy.lod(3, 1450), 3)
		E.eq(Policy.lod(3, 1419), 2)
		E.eq(Policy.lod(3, 250), 1)
		E.eq(Policy.lod(1, 3000), 3)
	end,
	["all 22 mounts fall back to P-003 rest angles and no damage"] = function()
		local n = 0
		for _, spec in Fleet do
			local old = table.freeze({ cargo = 10, flags = 8 })
			local v = Adapter.read(old, spec)
			E.eq(v.damage, 0)
			E.eq(v.fires, 0)
			E.eq(Adapter.burning(v, "BOW"), false)
			for _, mount in spec.mounts do
				local yaw, pitch = Adapter.angles(v, mount)
				E.eq(yaw, mount.restYaw_deg)
				E.eq(pitch, math.clamp(0, mount.elev[1], mount.elev[2]))
				n += 1
			end
		end
		E.eq(n, 22)
	end,
	["optional hp and fires remain separate from ship pose"] = function()
		local spec = Fleet.DD_HARROW
		local v = Adapter.read({ fires = 5, hp = spec.hp / 4, roll_bias_deg = 4, pitch_bias_deg = -2 }, spec)
		E.eq(v.damage, 0.75)
		E.eq(Adapter.burning(v, "BOW"), true)
		E.eq(Adapter.burning(v, "MID"), false)
		E.eq(Adapter.burning(v, "STERN"), true)
		E.eq(Adapter.burning(v, "SUPER"), false)
		local src = table.freeze({ heading_deg = 98 })
		local dst = Adapter.planar(src, v)
		E.eq(dst.roll_bias_deg, 4)
		E.eq(dst.pitch_bias_deg, -2)
		E.eq(src.roll_bias_deg, nil)
	end,
	["arc wrapping, invalid aims and faction paint"] = function()
		local dd = Fleet.DD_HARROW
		local angles = Adapter.read(
			{ mounts = { G1 = { yaw_deg = 350, pitch_deg = 90 }, G2 = { yaw_deg = -90, pitch_deg = -10 } } },
			dd
		)
		local fore, a = Adapter.angles(angles, dd.mounts[1])
		local aft, b = Adapter.angles(angles, dd.mounts[2])
		E.eq(fore, -10)
		E.eq(a, 60)
		E.eq(aft, 270)
		E.eq(b, -5)
		local invalid = Adapter.read({ fires = 64, hp = 0 / 0, mounts = { G2 = { yaw_deg = math.huge } } }, dd)
		E.eq(Adapter.angles(invalid, dd.mounts[2]), 180)
		E.eq(invalid.fires, 0)
		E.eq(invalid.damage, 0)
		E.eq(Adapter.stripe("BLUE", nil, Palette.BLUE.team), 0x3FD0FF)
		E.eq(Adapter.stripe("RED", {}, Palette.RED.team), 0xFF7A2F)
		E.eq(Adapter.stripe("RED", { stripeColors = { RED = 72 } }, Palette.RED.team), 72)
	end,
}
