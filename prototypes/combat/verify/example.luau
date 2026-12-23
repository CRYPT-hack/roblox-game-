local B = require("../src/shared/Combat/Ballistics")
local C = require("../src/shared/Combat/WeaponCatalog").Weapons.BREAKER
local s = B.solveElevation(C.muzzleSpeed, 4000, -20, C.drag)
local v = s.impactVelocity
print(string.format("R4000 elev %.3f tof %.3f impact %.1f fall %.2f iters %d", math.deg(s.elev), s.time, math.sqrt(v.x^2+v.y^2+v.z^2), math.deg(math.atan2(-v.y, math.abs(v.x))), s.iterations))
local h = B.solveElevation(C.muzzleSpeed, 4000, -20, C.drag, {high=true})
print(string.format("R4000 high elev %.3f tof %.3f", math.deg(h.elev), h.time))
local lo, hi = B.noDragElevation(C.muzzleSpeed, 4000, -20)
print(string.format("nodrag %.3f %.3f", math.deg(lo), math.deg(hi)))
local mr, me = B.maxRange(C.muzzleSpeed, -20, C.drag)
print(string.format("maxRange %.1f at %.2f", mr, math.deg(me)))
local l = B.lead({x=0,y=20,z=0},{x=0,y=0,z=-3000},{x=28.571,z=0},C.muzzleSpeed,C.drag)
print(string.format("lead aim x %.1f z %.1f heading %.3f elev %.3f tof %.3f iters %d", l.aim.x, l.aim.z, l.heading_deg, math.deg(l.elev), l.time, l.iterations))
local D = require("../src/shared/Combat/Damage"); local A = require("../src/shared/Combat/WeaponCatalog").Archetypes.DESTROYER
print("pen at 4000", D.penetrationAt(90, 515.4, 650), "eff mid side at 30deg", D.effectiveArmour(35, 30))
