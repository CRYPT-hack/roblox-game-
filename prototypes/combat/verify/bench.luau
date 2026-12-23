local B = require("../src/shared/Combat/Ballistics")
local G = require("../src/shared/Combat/Guidance")
local Cat = require("../src/shared/Combat/WeaponCatalog")
local gun = Cat.Weapons.BREAKER
local t = os.clock(); local n = 0
for i = 1, 20 do local s = B.solveElevation(gun.muzzleSpeed, 1000 + i * 150, -20, gun.drag); n += 1 end
print(string.format("solveElevation: %.2f ms each", (os.clock() - t) * 1000 / n))
t = os.clock()
for i = 1, 10 do B.lead({x=0,y=20,z=0}, {x=0,y=0,z=-1500 - i*200}, {x=28.6,z=0}, gun.muzzleSpeed, gun.drag) end
print(string.format("lead: %.2f ms each", (os.clock() - t) * 100))
t = os.clock(); local px,py,pz,vx,vy,vz = 0,20,0,300,100,-500
for i = 1, 1000000 do px,py,pz,vx,vy,vz = B.step(px,py,pz,vx,vy,vz,gun.drag,35.036,1/60) end
print(string.format("step: %.3f us", (os.clock() - t)))
local m = G.launch(0,0,0); local tg = {x=2500,z=-3000,vx=-25,vz=10}; t = os.clock()
for i = 1, 100000 do m.alive = true; m.t = 0; G.step(m, tg, Cat.Weapons.SKYLARK, 1/60) end
print(string.format("missile step: %.3f us", (os.clock() - t) * 10))
