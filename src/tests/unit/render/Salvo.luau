-- Recorded fixture in the approved wire format. Rebuild the feed boundary
-- with the actual prototype implementation, injecting its Units dependency.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local B = luau.load(fs.readFile("prototypes/combat/src/shared/Combat/Ballistics.luau"), {
	environment = {
		require = function(path)
			assert(path == "../Contracts/Units", "Unexpected prototype dependency")
			return require("../../../shared/Contracts/Units")
		end,
	},
})()
local Rng = require("../../../../prototypes/combat/src/shared/Combat/Rng")
local D = require("../../../../prototypes/combat/src/shared/Combat/Dispersion")
local m = {
	v = "0.2.0",
	salvoId = "fixture01",
	shipId = "B1",
	mount = "G1",
	weaponId = "BREAKER",
	seed = 54,
	t0 = 20,
	origin = { x = 12, y = 20, z = 0 },
	vel = B.velocityFrom(650, 0, math.rad(11.252)),
	n = 2,
	dRdTheta = 14000,
	range = 4000,
}
local Feed = {
	fire = m,
	hit = {
		v = m.v,
		salvoId = m.salvoId,
		i = 1,
		t = 27,
		kind = "HIT",
		outcome = "PENETRATE",
		shipId = "R1",
		zone = "BOW",
		point = { x = 27, y = 12, z = -3990 },
	},
	miss = { v = m.v, salvoId = m.salvoId, i = 2, t = 27.12, kind = "SPLASH", point = { x = -6, y = 0, z = -3997 } },
}
function Feed.initial()
	local out = {}
	for i = 1, m.n do
		local stream = Rng.new(Rng.derive(m.seed, i))
		local heading, elevation = D.perturb(0, math.asin(m.vel.y / 650), m.range, m.dRdTheta, 95, 38, stream)
		local v = B.velocityFrom(650, heading, elevation)
		out[i] =
			{ x = m.origin.x, y = m.origin.y, z = m.origin.z, vx = v.x, vy = v.y, vz = v.z, drag = 6e-5, gravity = B.G }
	end
	return out
end
function Feed:step(p, dt)
	p.x, p.y, p.z, p.vx, p.vy, p.vz = B.step(p.x, p.y, p.z, p.vx, p.vy, p.vz, p.drag, p.gravity, dt)
end
return Feed
