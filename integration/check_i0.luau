-- I0 smoke test. Run after building build/TideWatch.rbxl. Reuse only the
-- VisualLab service doubles and loader, then exercise the actual default place.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local fixture = fs.readFile("lab/visual/check_visual.luau")
local boundary = assert(fixture:find('assert(client:GetAttribute("UseFakeFeed")', 1, true), "VisualLab fixture changed")
local setup = fixture:sub(1, boundary - 1)
local source, replacements = setup:gsub("build/VisualLab%.rbxl", "build/TideWatch.rbxl")
assert(replacements == 1, "Expected exactly one VisualLab place input")
local boot = luau.load(source .. [[
services.Lighting = dm:GetService("Lighting")
-- Lune omits ClockTime on a deserialized Lighting service.
services.Lighting.ClockTime = 12
return {
    place = dm, load = loadModule, client = client, frames = frames, gui = playerGui,
    step = function(i)
        now = start + i/60
        run.Heartbeat.fire(1/60)
        render(1/60)
        run.RenderStepped.fire(1/60)
    end,
    press = function(code) key(nil, rb.Enum.UserInputState.Begin, {KeyCode = code}) end,
}
]], { debugName = "I0 service doubles" })
local f = boot()
local dm, client = f.place, f.client
local lighting = dm:GetService("Lighting")
assert(lighting.LightingStyle == rb.Enum.LightingStyle.Realistic, "Expected Realistic")
assert(lighting.PrioritizeLightingQuality == false, "PrioritizeLightingQuality must be false")
assert(dm.Workspace:GetAttribute("VisualLab") ~= true, "Unexpected lab flag")
-- Live places opt in to server simulation. This isolated regression still
-- drives the deterministic feed and has no network or physics engine.
assert(
	client:GetAttribute("UseFakeFeed") == false and dm.ServerScriptService.Server:GetAttribute("RunSimulation"),
	"live mode missing"
)
client:SetAttribute("UseFakeFeed", true)
dm.ServerScriptService.Server:SetAttribute("RunSimulation", false)

f.load(dm.ServerScriptService.Server.Main)
local remotes = dm.ReplicatedStorage.Remotes
assert(#remotes:GetChildren() == 12, "Expected twelve v0.2 remotes")
for name, class in f.load(dm.ReplicatedStorage.Shared.Contracts.Remotes) do
	assert(remotes[name].ClassName == class, name)
end
f.load(client.Main)
local chart = f.gui.TidewatchViews.FleetChart
chart.AbsoluteSize = rb.Vector2.new(1280, 720)
chart.AbsolutePosition = rb.Vector2.zero
f.step(0)
local ships = dm.Workspace.ClientShips
local renderer = f.load(client.App.Ships.ShipRenderer)
local cf, pose = renderer.getVisualPose("M08")
assert(cf == f.frames.M08 and math.abs(cf.Position.Z - 3214.3) < 0.01, "M08 launch pose")
local heave = pose.heave
assert(math.abs(heave) < math.huge, "Expected finite pose")
local shared = dm.ReplicatedStorage.Shared
local waves = f.load(shared.Ocean.WeatherWaves)
	.paramsFor(f.load(shared.Contracts.SampleData).storm, f.load(shared.Config.MapRegions))
local field = f.load(shared.Ocean.WaveField)
assert(#waves.components == 3 and math.abs(field.heightAt(0, 0, 1, waves)) > 0.01, "production waves missing")
pose.heave = 999
local _, copy = renderer.getVisualPose("M08")
assert(copy.heave == heave, "getVisualPose exposed mutable state")

-- G-04 uses class-specific models. Keep old palette checks on C3's
-- actual placeholder, separately from checks on the live ship models.
local support = f.load(dm.ReplicatedStorage.Shared.ShipPhysics.HullProfiles).get("HULL_84")
local placeholder = f.load(client.App.Ships.PlaceholderHull).create("M08", support)
assert(placeholder.Hull.Color == rb.Color3.fromRGB(30, 47, 74), "Placeholder hull")
assert(placeholder.Bridge.Color == rb.Color3.fromRGB(255, 255, 255), "Placeholder bridge")
assert(placeholder.Bow.Color == rb.Color3.fromRGB(245, 166, 35), "Placeholder bow")
placeholder:Destroy()

local body = ships.M08.AX_LANTERN
assert(body.Hull.Color == rb.Color3.fromRGB(30, 47, 74), "Lantern hull")
assert(body.BridgeGlass.Color == rb.Color3.fromRGB(24, 34, 44), "Lantern bridge glass")
assert(body.Superstructure and body.Deck and ships.C02.AX_COURIER.Hull, "C4 models")
assert(dm.Workspace.ClientOcean.SurfaceLight, "Missing ocean")
for i = 1, 240 do
	if i == 5 or i == 90 then
		f.press(rb.Enum.KeyCode.Tab)
	elseif i == 120 then
		f.press(rb.Enum.KeyCode.One)
	elseif i == 150 then
		f.press(rb.Enum.KeyCode.Two)
	end
	f.step(i)
	if i == 110 or i == 170 then
		assert(chart.Visible and chart.M08.ZIndex == 8, "M08 selection")
	elseif i == 140 then
		assert(chart.C02.ZIndex == 8, "C02 selection")
	end
end
local moved = renderer.getVisualPose("M08")
assert(moved.Position.X < cf.Position.X and moved.Position.Z < cf.Position.Z, "M08 must move northwest")
print(
	"PASS default place lighting, server remotes, fake feed, C3 palette, C4 ships, ocean, pose isolation and chart keys"
)
