--!strict
local Expect = require("../_lib/Expect")
local B = require("../../../shared/Combat/Ballistics")
local Dispersion = require("../../../shared/Combat/Dispersion")
local Rng = require("../../../shared/Combat/Rng")
local Catalog = require("../../../shared/Combat/WeaponCatalog")
local gun = Catalog.Weapons.BREAKER
local ORIGIN = { x = 0, y = 20, z = 0 }

local function packPath(path: { B.V3 }): string
	local parts = table.create(#path)
	for i, p in path do
		parts[i] = string.pack("ddd", p.x, p.y, p.z)
	end
	return table.concat(parts)
end

local function salvoPath(seed: number): string
	local rng = Rng.new(Rng.derive(seed, 1))
	local heading, elev = Dispersion.perturb(30, math.rad(8), 3000, 20000, 60, 30, rng)
	local r = B.simulate(ORIGIN, B.velocityFrom(gun.muzzleSpeed, heading, elev), gun.drag, { record = true })
	return packPath(r.path :: { B.V3 })
end

return {
	["same seed gives a bit-identical shell path"] = function()
		local a, b = salvoPath(0xC0FFEE), salvoPath(0xC0FFEE)
		Expect.truthy(#a > 1000)
		Expect.eq(a, b)
		Expect.truthy(salvoPath(0xC0FFEF) ~= a)
	end,
	["no-drag solver matches the closed form within 0.1 percent"] = function()
		for _, range in { 800, 2000, 3000, 6000 } do
			local low, high = B.noDragElevation(gun.muzzleSpeed, range, -20)
			local sLow = B.solveElevation(gun.muzzleSpeed, range, -20, 0)
			local sHigh = B.solveElevation(gun.muzzleSpeed, range, -20, 0, { high = true })
			assert(low and high and sLow and sHigh)
			Expect.near(sLow.elev, low, math.abs(low) * 1e-3)
			Expect.near(sHigh.elev, high, high * 1e-3)
		end
	end,
	["drag solution lands within one stud of the target"] = function()
		for _, range in { 1000, 2500, 4000, 4500 } do
			for _, heading in { 0, 77, 200 } do
				local s = B.solveElevation(gun.muzzleSpeed, range, -ORIGIN.y, gun.drag)
				assert(s)
				Expect.truthy(s.iterations <= 12)
				local r = B.simulate(ORIGIN, B.velocityFrom(gun.muzzleSpeed, heading, s.elev), gun.drag)
				local dx, dz = B.velocityFrom(1, heading, 0).x * range, B.velocityFrom(1, heading, 0).z * range
				Expect.truthy(r.hit)
				Expect.near(math.sqrt((r.point.x - dx) ^ 2 + (r.point.z - dz) ^ 2), 0, 1)
			end
		end
	end,
	["worked example: 4000 studs needs 11.25 deg and 7.10 s"] = function()
		local s = B.solveElevation(gun.muzzleSpeed, 4000, -20, gun.drag)
		assert(s)
		Expect.near(math.deg(s.elev), 11.252, 0.02)
		Expect.near(s.time, 7.10, 0.02)
		local speed = math.sqrt(s.impactVelocity.x ^ 2 + s.impactVelocity.y ^ 2 + s.impactVelocity.z ^ 2)
		Expect.near(speed, 515, 3)
		local maxRange = B.maxRange(gun.muzzleSpeed, -20, gun.drag)
		Expect.near(maxRange, 8002, 5)
		Expect.eq(B.solveElevation(gun.muzzleSpeed, 9000, -20, gun.drag), nil)
	end,
	["step size changes the impact point by under 0.5 percent"] = function()
		for _, elevDeg in { 2, 8, 20, 40 } do
			local v = B.velocityFrom(gun.muzzleSpeed, 45, math.rad(elevDeg))
			local a = B.simulate(ORIGIN, v, gun.drag, { dt = 1 / 60 })
			local b = B.simulate(ORIGIN, v, gun.drag, { dt = 1 / 120 })
			local da = math.sqrt(a.point.x ^ 2 + a.point.z ^ 2)
			local db = math.sqrt(b.point.x ^ 2 + b.point.z ^ 2)
			Expect.near(da, db, db * 0.005)
			Expect.near(a.time, b.time, b.time * 0.005)
		end
	end,
	["lead puts the shell on a crossing target"] = function()
		local target = { x = 0, y = 0, z = -3000 }
		local vel = { x = 28.571, z = 0 } -- 8 m/s eastward
		local lead = B.lead(ORIGIN, target, vel, gun.muzzleSpeed, gun.drag)
		assert(lead)
		Expect.truthy(lead.iterations <= 8)
		local r = B.simulate(ORIGIN, B.velocityFrom(gun.muzzleSpeed, lead.heading_deg, lead.elev), gun.drag)
		local tx, tz = target.x + vel.x * r.time, target.z + vel.z * r.time
		Expect.near(math.sqrt((r.point.x - tx) ^ 2 + (r.point.z - tz) ^ 2), 0, 2)
	end,
}
