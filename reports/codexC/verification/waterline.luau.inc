-- Inject deterministic test inputs into the offline loader only. This exercises
-- the actual ShipRenderer and captured EditableMesh calls without editing C2.
local shared=dm.ReplicatedStorage.Shared
local wave=loadModule(shared.Ocean.WaveField)
local profile=loadModule(shared.ShipPhysics.HullProfiles).get("HULL_84")
local params=table.clone(wave.FLAT)
-- An almost constant 8-stud displacement at t=0 isolates the fade.
params.components={{amp=8,wavelength=1e15,phase=math.pi/2,dir_deg=270}}
seen[shared.Ocean.WeatherWaves:GetFullName()]={paramsFor=function() return params end}
local pose=table.freeze({y=8-profile.draft,pitch_deg=4,roll_deg=-6})
local original=table.freeze({heave=8,pitch_deg=4,roll_deg=-6})
seen[shared.ShipPhysics.Seakeeping:GetFullName()]={
    new=function() return original end,
    step=function(state) assert(state==original) return pose end,
}
local renderer=loadModule(client.App.Ships.ShipRenderer)
local sea=loadModule(client.App.Ocean.OceanRenderer)
local weather={intensity=1,windFrom_deg=270}
local store={
    getWeather=function() return weather end,
    getLatest=function() return {class="SupportM",team="BLUE"} end,
    planarAt=function(_,id) return {x=tonumber(id),z=0,heading_deg=0,u_sps=0,throttle=0} end,
}
local ids={"0","700","928","2000"}
local function near(a,b)
    assert(math.abs(a-b)<1e-4,tostring(a).." != "..tostring(b))
end
local function poses(view)
    for _,id in ids do
        local drawn,raw=renderer.getVisualPose(id)
        local k=sea.blendAt(tonumber(id),0)
        near(drawn.Position.Y+profile.draft,k*8)
        near(view.ships[id].roll,-6*k)
        near(view.ships[id].pitch,4*k)
        near(drawn.LookVector.Y,math.sin(math.rad(4*k)))
        near(drawn.RightVector.Y,math.cos(math.rad(4*k))*math.sin(math.rad(6*k)))
        assert(raw.heave==8 and raw.roll_deg==-6 and raw.pitch_deg==4)
    end
end
local view=renderer.new(store)
local function frame(distance,cx,cz)
    camera.Focus=rb.CFrame.new(cx,0,cz)
    camera.CFrame=rb.CFrame.new(cx,distance,cz)
    view:update(ids,0,0,1/60)
    poses(view)
end
local probes={{0,0},{192,0},{384,0},{700,0},{896,0},{898,5},{909,-32},{920,32},{928,0},{932,928},
    {-951,-952},{953,924},{957,-943},{-959,945},{-938,959},{0,-960},{960,960},{-961,0},{0,970},{1040,12}}
for _,sample in {{800,1},{1200,2},{3000,4},{3000,4},{250,1}} do
    local scale=sample[2]
    frame(sample[1],0,0)
    local rings=ws.ClientOcean.SurfaceLight.TidewatchRings
    assert(#stats.tiles==16 and #rings:GetChildren()==16 and rings:GetAttribute("Scale")==scale)
    for _,point in probes do
        local x,z=point[1]*scale,point[2]*scale
        local fade=math.clamp((960-math.max(math.abs(point[1]),math.abs(point[2])))/64,0,1)
        near(sea.blendAt(x,z),fade)
        near(sea.getRenderedHeight(x,z),8*fade)
    end
    -- Validate all writes in world space, including each copy of a border.
    for _,mesh in stats.tiles do
        local part=mesh.part
        near(part.Size.X,480*scale)
        near(part.Size.Z,480*scale)
        assert(#mesh.positions==mesh.n)
        for _,p in mesh.positions do
            local x,z=part.CFrame.Position.X+p.X*scale,part.CFrame.Position.Z+p.Z*scale
            near(p.Y,sea.blendAt(x,z)*8)
            near(p.Y,sea.getRenderedHeight(x,z))
        end
    end
    local area=0
    for _,p in ws.ClientOcean.SurfaceLight:GetChildren() do
        if p.Name=="Sea" then
            area+=p.Size.X*p.Size.Z
            assert(math.abs(p.CFrame.Position.X)-p.Size.X/2>=960*scale-0.01
                or math.abs(p.CFrame.Position.Z)-p.Size.Z/2>=960*scale-0.01)
        end
    end
    near(area/(10714*9286),1-(1920*scale)^2/(10714*9286))
    if scale==1 then
        near(sea.blendAt(928,0),0.5)
        near(sea.blendAt(2000,0),0)
    elseif scale==4 then near(sea.blendAt(2000,0),1) end
end
frame(250,1089,2)
near(sea.blendAt(2000,0),0.75)
view:destroy()
near(sea.blendAt(0,0),0)
ws:SetAttribute("TidewatchStaticSea",true)
view=renderer.new(store)
frame(3000,0,0)
for _,id in ids do
    near(sea.blendAt(tonumber(id),0),0)
    near(sea.getRenderedHeight(tonumber(id),0),0)
end
view:destroy()
print("PASS public blendAt vs 20 probes and all mesh writes per zoom, unchanged 16 meshes, planar coverage and same-frame recenter")
print("PASS drawn heave, pitch and roll at 0/700/928/2000, raw pose preserved, static fallback flat at 4x")
