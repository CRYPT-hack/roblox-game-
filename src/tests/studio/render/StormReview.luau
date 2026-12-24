-- Optional isolated benchmark. In a disposable VisualLab copy disable
-- Client.Main before Play, then paste into the Studio client Command Bar.
-- Stop Play to discard this local fixture. No server or combat traffic.
local run = game:GetService("RunService")
assert(run:IsStudio() and workspace:GetAttribute("VisualLab"), "VisualLab only")
assert(not workspace:FindFirstChild("ClientShips"), "Start a clean lab with Client.Main disabled")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local app = game:GetService("Players").LocalPlayer.PlayerScripts.Client.App
local renderer = require(app.Ships.ShipRenderer)
local logger = require(app.Perf.FrameLogger)
local stats = require(app.Perf.FrameStats)
local budget = require(app.Render.Budget)
local quality = require(app.Render.Quality)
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
		r_dps = 0,
		rudder = 0,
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
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
camera.FieldOfView = 35
camera.Focus = CFrame.new(center)
camera.CFrame = CFrame.lookAt(center + Vector3.new(0, 0.788, 0.616).Unit * 1200, center)
if workspace:GetAttribute("TidewatchAutoStorm") == true then
	local elapsed, tier, sample = 0, 2, stats.new()
	view.adapt = function()
		budget.beginFrame(tier)
		return tier
	end
	run.RenderStepped:Connect(function(dt)
		if tier == 1 and elapsed >= 70 then
			return
		end
		elapsed += dt
		if elapsed > 10 then
			stats.add(sample, dt)
		end
		if elapsed >= 70 then
			local result = stats.snapshot(sample)
			local mesh = workspace.ClientOcean.SurfaceLight:FindFirstChild("TidewatchRings")
			print(
				string.format(
					"[Storm auto] tier=%s mesh=%s samples=%d median=%.2f ms p95=%.2f ms p99=%.2f ms",
					quality.names[tier],
					tostring(mesh ~= nil),
					result.count,
					result.median * 1000,
					result.p95 * 1000,
					result.p99 * 1000
				)
			)
			if tier == 2 then
				tier, elapsed, sample = 1, 0, stats.new()
			end
		end
	end)
end
run:BindToRenderStep("TidewatchStormReview", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local now = workspace:GetServerTimeNow()
	view:update(ids, now, now, dt)
end)
logger.start()
print("[Storm review] 12 stationary display ships, WeatherWaves I=1, no combat. F8 toggles FrameLogger.")
