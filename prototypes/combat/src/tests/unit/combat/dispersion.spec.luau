--!strict
local Expect = require("../_lib/Expect")
local Dispersion = require("../../../shared/Combat/Dispersion")
local Rng = require("../../../shared/Combat/Rng")
local Catalog = require("../../../shared/Combat/WeaponCatalog")
local gun = Catalog.Weapons.BREAKER

return {
	["rng streams repeat and look uniform"] = function()
		local a, b = Rng.new(42), Rng.new(42)
		local sum = 0
		for _ = 1, 20000 do
			local x = Rng.next(a)
			Expect.eq(x, Rng.next(b))
			Expect.truthy(x >= 0 and x < 1)
			sum += x
		end
		Expect.near(sum / 20000, 0.5, 0.01)
		Expect.truthy(Rng.derive(42, 1) ~= Rng.derive(42, 2))
		Expect.truthy(Rng.new(0).s[1] ~= 0)
	end,
	["sample sigma is within 5 percent over 20k shells"] = function()
		local sa, sc = Dispersion.sigmas(gun.spread, 4000)
		Expect.near(sa, 95, 1e-9)
		Expect.near(sc, 38, 1e-9)
		local rng = Rng.new(2026)
		local n = 20000
		local s1a, s2a, s1c, s2c = 0, 0, 0, 0
		for _ = 1, n do
			local a, c = Dispersion.sample(rng, sa, sc)
			s1a += a
			s2a += a * a
			s1c += c
			s2c += c * c
		end
		local ma, mc = s1a / n, s1c / n
		Expect.near(math.sqrt(s2a / n - ma * ma), sa, sa * 0.05)
		Expect.near(math.sqrt(s2c / n - mc * mc), sc, sc * 0.05)
		Expect.near(ma, 0, sa * 0.03)
	end,
	["hit probability table matches the design"] = function()
		local sa, sc = Dispersion.sigmas(gun.spread, 4000)
		Expect.near(Dispersion.hitProbability(428.6, 50, 20, 13.7, sa, sc, "broadside"), 0.33, 0.01)
		Expect.near(Dispersion.hitProbability(428.6, 50, 20, 13.7, sa, sc, "bow"), 0.48, 0.01)
		local sa2, sc2 = Dispersion.sigmas(gun.spread, 2000)
		Expect.near(Dispersion.hitProbability(214.3, 32, 14, 6.2, sa2, sc2, "broadside"), 0.76, 0.01)
		Expect.near(Dispersion.erf(1), 0.8427007929, 2e-7)
	end,
	["modifiers widen moving fire and tighten ranging"] = function()
		Expect.near(Dispersion.modifier(nil), 1, 1e-12)
		Expect.near(Dispersion.modifier({ ownSpeedFrac = 1, turnFrac = 1 }), 1.6 * 1.8, 1e-12)
		Expect.near(Dispersion.modifier({ rangingSalvos = 9 }), 0.7, 1e-12)
		Expect.near(Dispersion.modifier({ crew = 1.3 }), 1.3, 1e-12)
	end,
	["perturbation is deterministic per seed"] = function()
		local h1, e1 = Dispersion.perturb(10, 0.1, 3000, 20000, 60, 30, Rng.new(7))
		local h2, e2 = Dispersion.perturb(10, 0.1, 3000, 20000, 60, 30, Rng.new(7))
		Expect.eq(string.pack("dd", h1, e1), string.pack("dd", h2, e2))
	end,
}
