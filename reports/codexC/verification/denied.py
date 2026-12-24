from pathlib import Path
s=Path('build/mesh_check.luau').read_text().split('local app=client.App')[0]
assert 'services.AssetService=service' in s
s=s.replace('services.AssetService=service','''services.AssetService={CreateEditableMesh=function() return nil end}
local warnings=0''')
s=s.replace('error(table.concat({ ... }, " "))','''local msg=table.concat({...}," ")
assert(msg:find("mesh budget unavailable") or msg:find("Mesh budget unavailable"),msg)
warnings+=1''')
s=s.replace('loadModule(client.Main)','''local renderer=loadModule(client.App.Ships.ShipRenderer)
local active
local create=renderer.new
renderer.new=function(store)
    active=create(store)
    return active
end
loadModule(client.Main)''')
s+='''
assert(warnings==3,tostring(warnings))
assert(ws.ClientShips.M08.AX_LANTERN:GetAttribute("Source")=="Proxy")
assert(ws.ClientShips.C02.AX_COURIER:GetAttribute("Source")=="Proxy")
assert(not ws.ClientOcean.SurfaceLight:FindFirstChild("TidewatchRings"))
assert(ws.ClientOcean.SurfaceLight:FindFirstChild("Sea"))
local sea=loadModule(client.App.Ocean.OceanRenderer)
assert(sea.blendAt(0,0)==0 and sea.blendAt(2000,0)==0)
assert(sea.getRenderedHeight(0,0)==0 and sea.getRenderedHeight(100000,100000)==nil)
local folder=ws.ClientShips
local rim=folder.TidewatchSelected
assert(rim.Enabled and rim.Adornee==folder.M08)
renderer.setHovered("C02")
render(1/60)
assert(folder.TidewatchHovered.Enabled and folder.TidewatchHovered.Adornee==folder.C02)
renderer.setSelected("C02")
render(1/60)
assert(not folder.TidewatchHovered.Enabled and rim.Adornee==folder.C02)
local store=active.store
active:destroy()
assert(not ws:FindFirstChild("ClientOcean") and not ws:FindFirstChild("ClientShips"))
assert(sea.getRenderedHeight(0,0)==nil)
assert(not services.Lighting:FindFirstChild("TidewatchBloomEffect"))
assert(ws.World.Sea.Transparency<0.15)
local again=create(store)
assert(ws.ClientShips==folder and ws.ClientShips.TidewatchSelected==rim)
again:update(store:getShipIds(),store:renderTime(),now,1/60)
assert(ws.ClientShips.M08)
again:destroy()
assert(not ws:FindFirstChild("ClientOcean"))
print("PASS injected mesh denial, both proxies, static plane, selected and hovered rims, teardown, reuse and restart")
'''
Path("build/denial_check.luau").write_text(s)
