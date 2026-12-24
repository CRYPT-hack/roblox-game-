local app=client.App
local assets=loadModule(app.Ships.ShipAssets)
local adapter=loadModule(app.Ships.StateAdapter)
local fleet=loadModule(app.Ships.Fleet)
local rig=loadModule(app.VFX.Rig)
local total,armed,mu=0,0,0
for id,spec in fleet do
    assert(assets.source(spec,1)=="Embedded",id)
    for lod=1,3 do
        local model,roles,mounts,piece=assets.create(spec,spec,lod)
        local update=rig.build(model,spec,piece,lod)
        assets.paint(roles,"BLUE")
        local v=adapter.read({fires=5,mounts={A={yaw_deg=90,pitch_deg=25}}},spec)
        local cf=rb.CFrame.new(10,-spec.draft,20)
        assets.aim(mounts,v,cf)
        assets.paint(roles,"RED")
        loadModule(app.Render.Budget).beginFrame(4)
        update(v,1,0,0,4)
        if lod==1 then
            total+=1
            local body=model[id]
            assert(body.Hull:IsA("MeshPart") and body.TeamMarker.Color==rb.Color3.fromRGB(255,122,47))
            assert(model.Hull.BOW.Fire.Rate>0 and model.Hull.MID.Fire.Rate==0)
            assert(model.Hull.WakeStern and model.Hull.BowSpray and model:FindFirstChild("FunnelSmoke",true))
            for _,m in spec.mounts do
                armed+=1
                local base=body.Mounts[m.id][m.id.."_Base"]
                local barrel=base:FindFirstChild(m.id.."_Barrels")
                if m.kind=="vls" then assert(not barrel) else
                    assert(barrel and barrel.Muzzle1)
                    mu+=#barrel:GetChildren()
                    if m.id=="A" then
                        assert(barrel.Muzzle3 and barrel.CFrame.LookVector.X>0.9 and barrel.CFrame.LookVector.Y>0.42)
                    end
                end
            end
        elseif lod==2 then
            for _,m in mounts do assert(m.spec.kind~="pd" and not m.spec.kind:find("torpedo")) end
        else
            assert(#model:GetChildren()==2 and #mounts==0)
        end
        model:Destroy()
    end
end
assert(total==6 and armed==22 and stats.ships==14880)
print("PASS mock fleet",total,"classes",armed,"mounts",mu,"muzzles",stats.ships,"triangles, all 3 LODs and both palettes")
assert(ws.ClientShips.M08.AX_LANTERN:GetAttribute("Source")=="Embedded")
assert(ws.ClientShips.C02.AX_COURIER:GetAttribute("Source")=="Embedded")
assert(ws.ClientShips.TidewatchSelected.Enabled)
assert(ws.ClientShips:GetAttribute("RenderTier")=="High")
