from pathlib import Path
import subprocess as sp,sys
task=sys.argv[1]
s=Path('lab/visual/check_visual.luau').read_text()
def edit(x,y):
    global s
    assert x in s,x
    s=s.replace(x,y,1)
edit('local services = {','local services = {\nLighting=rb.Instance.new("Lighting"),')
edit('local game = {','services.Lighting.ClockTime=12\nlocal game = {')
edit('{ "Instance", "Color3"', '{ "NumberSequence","NumberSequenceKeypoint","ColorSequence","NumberRange","Instance", "Color3"')
edit('if i == 0 then','''if i == 0 then
assert(services.Lighting:FindFirstChildOfClass("Atmosphere"))
assert(services.Lighting.TidewatchBloomEffect.Threshold>1)
assert(not services.Lighting.TidewatchDepthOfFieldEffect.Enabled)
print("C4 lighting present, bloom gated, tilt-shift off")''')
def run(name):
    Path('build/'+name+'.luau').write_text(s)
    sp.run(['lune','run','build/'+name],check=True)
if task=="G-04":
    edit('if i == 0 then','if i == 0 then\nassert(ws.ClientOcean.SurfaceLight and not ws:FindFirstChild("SurfaceLight"))')
run("render_check")
if task in ("G-03","G-04"):
    edit("local game = {",Path(__file__).with_name("mockservice.luau.inc").read_text()+"\nlocal game = {")
    edit("script = module,", "script = module,task=scheduler,Content=content,")
    s=s.split("for i = 0, 3600 do")[0]+"""
for i=0,12 do
    now=start+i/60
    run.Heartbeat.fire(1/60)
    render(1/60)
    run.RenderStepped.fire(1/60)
end
"""+Path(__file__).with_name("mockships.luau.inc").read_text()
    if task=="G-04":
        s+="""
assert(stats.sea==14304 and #stats.tiles==16 and stats.normal)
assert(ws.ClientOcean.SurfaceLight.TidewatchRings)
print("PASS mock ocean, 16 reusable sections, 14304 faces, 128x128 normal map")
"""
    run("mesh_check")
    if task=="G-04":
        harness=s.split("loadModule(client.Main)")[0]
        for name in ("waterline","studio_helpers"):
            s=harness+Path(__file__).with_name(name+".luau.inc").read_text()
            run(name+"_check")
