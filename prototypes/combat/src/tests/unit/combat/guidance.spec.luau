--!strict
local Expect = require("../_lib/Expect")
local Guidance = require("../../../shared/Combat/Guidance")
local Torpedo = require("../../../shared/Combat/Torpedo")
local Catalog = require("../../../shared/Combat/WeaponCatalog")
local spec = Catalog.Weapons.SKYLARK

local function fly(launchHeading: number): (string?, number)
	local m = Guidance.launch(0, 0, launchHeading)
	local target = { x = 2500, z = -3000, vx = -25, vz = 10 }
	local dt = 1 / 60
	for _ = 1, math.ceil(spec.maxFlight_s / dt) + 1 do
		local result = Guidance.step(m, target, spec, dt)
		target.x += target.vx * dt
		target.z += target.vz * dt
		if result then
			return result, m.t
		end
	end
	return nil, m.t
end

return {
	["proportional navigation hits a moving target in time"] = function()
		for _, heading in { 0, 90, 180, 270 } do
			local result, t = fly(heading)
			Expect.eq(result, "HIT")
			Expect.truthy(t < spec.maxFlight_s)
		end
		local result, t = fly(40)
		Expect.eq(result, "HIT")
		Expect.near(t, 21, 3)
	end,
	["missile flight is deterministic"] = function()
		local _, a = fly(10)
		local _, b = fly(10)
		Expect.eq(string.pack("d", a), string.pack("d", b))
	end,
	["point defence survival matches the hazard integral"] = function()
		Expect.near(Guidance.pdSurvival(900, 0.6, 180), math.exp(-1.5), 1e-12)
		local survive, dt = 1, 1 / 60
		local r = 900
		while r > 0 do
			survive *= 1 - Guidance.pdKillChance(r, 900, 0.6, dt)
			r -= 180 * dt
		end
		Expect.near(survive, math.exp(-1.5), 0.005)
		Expect.eq(Guidance.pdHazard(950, 900, 0.6), 0)
	end,
	["torpedo arms at 150 studs and stops at max run"] = function()
		local w = Catalog.Weapons.LONGFIN
		local tp = Torpedo.launch(0, 0, 90, w, 100)
		Expect.eq(Torpedo.isArmed(tp, 100 + 3.2), false)
		Expect.eq(Torpedo.isArmed(tp, 100 + 3.4), true)
		Expect.eq(Torpedo.isExpired(tp, 100 + 79.9), false)
		Expect.eq(Torpedo.isExpired(tp, 100 + 80), true)
		local x, z = Torpedo.positionAt(tp, 100 + 500)
		Expect.near(x, 3600, 1e-9)
		Expect.near(z, 0, 1e-9)
	end,
	["torpedo intercept heading meets a crossing ship"] = function()
		local heading, t = Torpedo.interceptHeading(0, 0, 1500, -2000, -28.57, 0, 45)
		assert(heading and t)
		Expect.near(heading, 6.345, 0.01)
		Expect.near(t, 44.718, 0.01)
		local tp = Torpedo.launch(0, 0, heading, Catalog.Weapons.LONGFIN, 0)
		local hull = { x = 1500 - 28.57 * t, z = -2000, heading_deg = 270, length = 428.6, beam = 50 }
		local ax, az = Torpedo.positionAt(tp, t - 1)
		local bx, bz = Torpedo.positionAt(tp, t + 1)
		local frac, forward, starboard = Torpedo.segmentHitsHull(ax, az, bx, bz, hull)
		assert(frac and forward and starboard)
		Expect.truthy(math.abs(forward) <= 214.3 and math.abs(starboard) <= 25.0001)
		Expect.eq(Torpedo.segmentHitsHull(ax + 1000, az, bx + 1000, bz, hull), nil)
	end,
}
