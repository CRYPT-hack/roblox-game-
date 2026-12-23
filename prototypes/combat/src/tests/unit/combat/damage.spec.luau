--!strict
local Expect = require("../_lib/Expect")
local Damage = require("../../../shared/Combat/Damage")
local Rng = require("../../../shared/Combat/Rng")
local Catalog = require("../../../shared/Combat/WeaponCatalog")
local DD = Catalog.Archetypes.DESTROYER

return {
	["penetration, shatter and ricochet"] = function()
		Expect.near(Damage.effectiveArmour(35, 60), 70, 1e-9)
		Expect.near(Damage.impactAngle({ x = 0, y = 0, z = -10 }, { x = 0, y = 0, z = 1 }), 0, 1e-9)
		Expect.near(Damage.impactAngle({ x = 1, y = 0, z = -1 }, { x = 0, y = 0, z = 1 }), 45, 1e-9)
		local o, f = Damage.resolve(90, 35, 0)
		Expect.eq(o, "PENETRATE")
		Expect.eq(f, 1)
		o, f = Damage.resolve(20, 35, 0)
		Expect.eq(o, "SHATTER")
		Expect.eq(f, 0.25)
		o, f = Damage.resolve(500, 35, 65)
		Expect.eq(o, "RICOCHET")
		Expect.eq(f, 0)
		-- 50 deg: ricochet chance (50 - 45) / 15 = 1/3
		local rng, bounces = Rng.new(99), 0
		for _ = 1, 3000 do
			if Damage.resolve(500, 35, 50, rng) == "RICOCHET" then
				bounces += 1
			end
		end
		Expect.near(bounces / 3000, 1 / 3, 0.03)
		Expect.near(Damage.penetrationAt(90, 515, 650), 90 * (515 / 650) ^ 1.1, 1e-9)
	end,
	["zones and armour keys"] = function()
		Expect.eq(Damage.zoneAt(150, 5, DD), "BOW")
		Expect.eq(Damage.zoneAt(-150, 5, DD), "STERN")
		Expect.eq(Damage.zoneAt(0, 5, DD), "MID")
		Expect.eq(Damage.zoneAt(20, 40, DD), "SUPER")
		Expect.eq(Damage.armourKey("MID", { x = 1, y = 0, z = 0 }), "MID_SIDE")
		Expect.eq(Damage.armourKey("BOW", { x = 0, y = 1, z = 0 }), "BOW_DECK")
	end,
	["starboard flooding lists to starboard, bow flooding trims by the bow"] = function()
		local s = Damage.newShip(DD)
		local i = Damage.compartmentAt(s, 0, 10) -- midships, starboard
		Damage.applyHit(s, "MID", { damage = 4200, breach_tps = 12, compartment = i }, 0, Rng.new(1))
		for t = 1, 400 do
			Damage.tick(s, t * 0.05, 0.05)
		end
		Expect.near(s.compartments[i].water_t, 175, 1e-6) -- full: 5% of 3500 t
		local roll, pitch = Damage.listTrim(s)
		Expect.near(roll, 6.34, 0.05)
		Expect.truthy(math.abs(pitch) < 2)
		local bow = Damage.newShip(DD)
		bow.compartments[Damage.compartmentAt(bow, 200, -5)].water_t = 175
		bow.compartments[Damage.compartmentAt(bow, 200, 5)].water_t = 175
		local r2, p2 = Damage.listTrim(bow)
		Expect.near(r2, 0, 1e-9)
		Expect.truthy(p2 < -0.5)
	end,
	["too much flood water sinks the ship"] = function()
		local s = Damage.newShip(DD)
		for n = 1, 8 do
			s.compartments[n].water_t = s.compartments[n].capacity_t -- 8 x 5% = 40% > 35% reserve
		end
		local events = Damage.tick(s, 10, 0.05)
		Expect.truthy(s.sinking)
		Expect.eq(events[#events].kind, "Sinking")
		local roll, _, y = Damage.sinkPose(s, 10 + Damage.SINK_ANIMATION_S)
		Expect.truthy(math.abs(roll) >= 35 and y < 0)
	end,
	["fires burn for 40 s and damage control resets with a cooldown"] = function()
		local s = Damage.newShip(DD)
		s.fires.MID = Damage.FIRE_DURATION_S
		local out = false
		for n = 1, 820 do
			for _, e in Damage.tick(s, n * 0.05, 0.05) do
				out = out or e.kind == "FireOut"
			end
		end
		Expect.truthy(out)
		Expect.near(s.hp, DD.hp * (1 - Damage.FIRE_DPS_FRACTION * Damage.FIRE_DURATION_S), 2)
		s.fires.BOW = 10
		Expect.truthy(Damage.startDamageControl(s, 50))
		Expect.eq(s.fires.BOW, nil)
		Expect.eq(Damage.startDamageControl(s, 60), false)
		Expect.truthy(Damage.startDamageControl(s, 110))
	end,
	["module hits disable and restore after repair"] = function()
		local s = Damage.newShip(DD)
		local events = Damage.applyHit(s, "SUPER", { damage = 3000 }, 0, Rng.new(5))
		Expect.eq(events[1].kind, "ModuleDisabled")
		Expect.eq(events[1].module, "bridge")
		Expect.eq(s.hp, DD.hp - 3000)
		local restored = false
		for _, e in Damage.tick(s, Damage.MODULE_REPAIR_S, 0.05) do
			restored = restored or e.kind == "ModuleRestored"
		end
		Expect.truthy(restored)
		Expect.eq(s.modules.bridge.hp, 500)
	end,
}
