-- Smoke-test the Command Bar entry points with simulated services. Time
-- skips here test callback scheduling only, never frame rates or storm accuracy.
players.LocalPlayer.PlayerScripts=client.Parent
function run:IsStudio() return true end
local callbacks,results={},{}
function run:BindToRenderStep(name,_,fn) callbacks[name]=fn end
function run:UnbindFromRenderStep(name) callbacks[name]=nil end
local function helper(name)
    local text=fs.readFile("src/tests/studio/render/"..name..".luau")
    luau.load(text,{debugName=name,environment={
        workspace=ws,game=game,require=loadModule,task=scheduler,
        Vector3=rb.Vector3,CFrame=rb.CFrame,Enum=rb.Enum,
        print=function(message) table.insert(results,message) end,
    }})()
end
local app=client.App
local renderer=loadModule(app.Ships.ShipRenderer)
local weather={intensity=0,windFrom_deg=270}
local view=renderer.new({
    getWeather=function() return weather end,
    getLatest=function() return {class="SupportM",team="BLUE"} end,
    planarAt=function() return {x=0,z=0,heading_deg=0,u_sps=0,throttle=0} end,
})
local function draw()
    view:update({"M08"},now,now,1/60)
end
draw()
helper("WaterlineProbe")
for _,distance in {0,700,2000} do
    for _,delta in {3,60} do
        now+=delta
        callbacks.TidewatchWaterlineProbeFocus()
        draw()
        callbacks.TidewatchWaterlineProbe()
    end
    local line=results[#results]
    assert(line:find("offset="..distance.." ") and line:find("missing=0"),line)
    assert(line:find(if distance==2000 then "OUTER PLANE" else "FLAT ONLY"),line)
end
assert(not next(callbacks))
view:destroy()
helper("StormReview")
callbacks.TidewatchStormReview(1/60)
local count=0
for _,obj in ws.ClientShips:GetChildren() do
    if obj:IsA("Model") then count+=1 end
end
assert(count==12 and ws.ClientOcean.SurfaceLight.TidewatchRings:GetAttribute("Scale")==2)
print("PASS mock Studio helpers, three probe phases, 12-ship storm setup at 2x. No device measurements.")
