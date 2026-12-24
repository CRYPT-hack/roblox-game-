-- Optional isolated benchmark. In a disposable VisualLab copy disable
-- Client.Main before Play, then paste into the Studio client Command Bar.
-- Stop Play to discard this local fixture. No server or combat traffic.
local run = game:GetService("RunService")
assert(run:IsStudio() and workspace:GetAttribute("VisualLab"), "VisualLab only")
assert(not workspace:FindFirstChild("ClientShips"), "Start a clean lab with Client.Main disabled")
local shared = game:GetService("ReplicatedStorage").Shared
local app = game:GetService("Players").LocalPlayer.PlayerScripts.Client.App
local renderer = require(app.Ships.ShipRenderer)
local logger = require(app.Perf.FrameLogger)
local waves = require(shared.Ocean.WaveField)
local weather = { intensity = 1, windFrom_deg = 270 }
local ids, states, planars = {}, {}, {}
local center = Vector3.new(2500, 0, 2200)
for i = 1, 12 do
	local id = "Review" .. i
	local column = (i - 1) % 4
	local row = math.floor((i - 1) / 4)
	ids[i] = id
	states[id] = { class = if i % 2 == 1 then "SupportM" else "Courier", team = if column < 2 then "BLUE" else "RED" }
	planars[id] = {
		x = center.X + (column - 1.5) * 195,
		z = center.Z + (row - 1) * 350,
		heading_deg = 0,
		u_sps = 0,
		throttle = 0,
	}
end
local view = renderer.new({
	getWeather = function()
		return weather
	end,
	getLatest = function(_, id)
		return states[id]
	end,
	planarAt = function(_, id)
		return planars[id]
	end,
})
-- Only this disposable renderer receives synthetic wave parameters. C2's
-- production WeatherWaves and Seakeeping modules are left untouched.
view.weather = weather
view.waves = table.clone(waves.FLAT)
view.waves.components = {
	{ amp = 5, wavelength = 357.1, dir_deg = 270, phase = 0 },
	{ amp = 2.14, wavelength = 214.3, dir_deg = 250, phase = 0.2 },
	{ amp = 1.25, wavelength = 142.9, dir_deg = 290, phase = 0.8 },
}
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
camera.FieldOfView = 35
camera.Focus = CFrame.new(center)
camera.CFrame = CFrame.lookAt(center + Vector3.new(0, 0.788, 0.616).Unit * 1200, center)
run:BindToRenderStep("TidewatchStormReview", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local now = workspace:GetServerTimeNow()
	view:update(ids, now, now, dt)
end)
logger.start()
print(
	"[Storm review] 12 stationary display ships, synthetic 3-component sea, M0 hull pose, no combat. F8 toggles FrameLogger."
)
