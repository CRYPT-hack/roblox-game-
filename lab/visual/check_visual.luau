-- Run from the project root with lune run lab/visual/check_visual after a local Rojo build.
-- This exercises the lab's own scripts with simulated input and time. It does not
-- render pixels, update physical parts, measure performance or replace a Studio playtest.
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local dm = rb.deserializePlace(fs.readFile("build/VisualLab.rbxl"))
local ws = dm.Workspace
local client = dm.StarterPlayer.StarterPlayerScripts.Client
local start = 1765712400
local now = start
local seen, logs = {}, {}
local frames = {}
local function event()
	local slots = {}
	return {
		Connect = function(_, fn)
			slots[fn] = true
			return {
				Disconnect = function()
					slots[fn] = nil
				end,
			}
		end,
		fire = function(...)
			for f in slots do
				f(...)
			end
		end,
	}
end
local render, key
local mouse = rb.Vector2.new(640, 360)
local keys = {
	InputBegan = event(),
	InputChanged = event(),
	InputEnded = event(),
	WindowFocusReleased = event(),
	GetFocusedTextBox = function()
		return nil
	end,
	MouseBehavior = rb.Enum.MouseBehavior.Default,
	GetMouseLocation = function()
		return mouse
	end,
}
local run = {
	RenderStepped = event(),
	Heartbeat = event(),
	BindToRenderStep = function(_, _, _, fn)
		render = fn
	end,
	UnbindFromRenderStep = function()
		render = nil
	end,
}
local playerGui = rb.Instance.new("PlayerGui")
local players = {
	LocalPlayer = {
		UserId = 77,
		WaitForChild = function(_, name)
			assert(name == "PlayerGui", "Unexpected player dependency")
			return playerGui
		end,
	},
}
local enabled = true
local starterGui = {
	GetCoreGuiEnabled = function()
		return enabled
	end,
	SetCoreGuiEnabled = function(_, _, value)
		enabled = value
	end,
}
local services = {
	Lighting = rb.Instance.new("Lighting"),
	SoundService = rb.Instance.new("SoundService"),
	TweenService = {
		GetValue = function(_, k)
			return 0.5 - 0.5 * math.cos(k * math.pi)
		end,
	},
	StarterGui = starterGui,
	Players = players,
	ReplicatedStorage = dm.ReplicatedStorage,
	UserInputService = keys,
	RunService = run,
	ContextActionService = {
		BindActionAtPriority = function(_, _, fn)
			key = fn
		end,
		UnbindAction = function()
			key = nil
		end,
	},
}
services.Lighting.ClockTime = 12
local game = {
	GetService = function(_, k)
		return assert(services[k], k)
	end,
}
local camera = rb.Instance.new("Camera")
camera.FieldOfView = 70
camera.Parent = ws
ws.CurrentCamera = camera
rb.implementMethod("Instance", "WaitForChild", function(obj, name)
	return assert(obj:FindFirstChild(name), name)
end)
rb.implementMethod("Workspace", "GetServerTimeNow", function()
	return now
end)
rb.implementMethod("Model", "PivotTo", function(model, cf)
	frames[model.Name] = cf
end)
-- Resolve relative Luau dependencies inside this place, including the original
-- Main.client and the shared feed. No replacement route or wave simulation.
local function loadModule(module)
	local path = module:GetFullName()
	if seen[path] then
		return seen[path]
	end
	local env = {
		script = module,
		game = game,
		workspace = ws,
		warn = function(...)
			error(table.concat({ ... }, " "))
		end,
		print = function(s)
			print(s)
			table.insert(logs, s)
		end,
		UserSettings = function()
			return {
				GetService = function()
					return { SavedQualityLevel = { Name = "Automatic" } }
				end,
			}
		end,
		require = function(target)
			if type(target) == "string" then
				local item = module.Parent
				for piece in target:gmatch("[^/]+") do
					if piece == ".." then
						item = item.Parent
					elseif piece ~= "." then
						item = item[piece]
					end
				end
				target = item
			end
			return loadModule(target)
		end,
	}
	for _, name in
		{
			"NumberSequence",
			"NumberSequenceKeypoint",
			"ColorSequence",
			"NumberRange",
			"Instance",
			"Color3",
			"UDim2",
			"UDim",
			"Vector3",
			"Vector2",
			"CFrame",
			"Enum",
		}
	do
		env[name] = rb[name]
	end
	local chunk = luau.load(module.Source, { debugName = path, environment = env })
	local res = chunk()
	seen[path] = res
	return res
end
assert(client:GetAttribute("UseFakeFeed") and ws:GetAttribute("VisualLab"), "Lab attributes missing")
for _, obj in dm:GetDescendants() do
	if obj:IsA("BaseScript") then
		assert(obj == client.Main and obj:IsA("LocalScript"), "Expected Main as the only running script")
	end
end
loadModule(client.Main)
assert(render and key and not enabled, "Input or rendering did not initialize")
local canvas = playerGui.TidewatchViews.FleetChart
canvas.AbsoluteSize = rb.Vector2.new(1280, 720)
canvas.AbsolutePosition = rb.Vector2.zero
local function mouseEvent(name, delta)
	return {
		UserInputType = rb.Enum.UserInputType[name],
		KeyCode = nil,
		Position = rb.Vector3.new(0, 0, delta or 0),
		Delta = rb.Vector3.new(3, -2, 0),
	}
end
local function press(k)
	local arg = { UserInputType = rb.Enum.UserInputType.Keyboard, KeyCode = rb.Enum.KeyCode[k] }
	if k == "Tab" or k == "One" or k == "Two" then
		key(nil, rb.Enum.UserInputState.Begin, arg)
	end
	keys.InputBegan.fire(arg, false)
end
local original, detached
local detail = playerGui.TidewatchViews.Selection.ShipProgress
local cyMax = 0
for i = 0, 3600 do
	now = start + i / 60
	run.Heartbeat.fire(1 / 60)
	if i == 80 then
		keys.InputBegan.fire(mouseEvent("MouseButton2"), false)
	end
	if i >= 80 and i < 90 then
		keys.InputChanged.fire(mouseEvent("MouseMovement"), false)
	end
	if i == 90 then
		keys.InputEnded.fire(mouseEvent("MouseButton2"), false)
	end
	if i == 100 or i == 180 or i == 2900 then
		press("Tab")
	end
	if i == 210 then
		original = canvas.ChartBounds.Size.X.Offset
		keys.InputChanged.fire(mouseEvent("MouseWheel", 2), false)
		assert(canvas.ChartBounds.Size.X.Offset > original, "Wheel did not zoom")
	end
	if i == 220 then
		keys.InputBegan.fire(mouseEvent("MouseButton1"), false)
		mouse = rb.Vector2.new(689, 380)
		keys.InputChanged.fire(mouseEvent("MouseMovement"), false)
		keys.InputEnded.fire(mouseEvent("MouseButton1"), false)
		assert(math.abs(canvas.ChartBounds.Position.X.Offset - 689) < 2, "Pan did not follow pointer")
	end
	if i == 230 then
		press("Home")
		assert(canvas.ChartBounds.Size.X.Offset == original, "Home did not reset the fitted view")
	end
	if i == 255 then
		press("One")
	end
	if i == 2600 then
		press("Two")
	end
	if i == 500 then
		detached = ws.ClientShips
		detached.Parent = nil
	end
	if i == 900 then
		assert(
			not ws:FindFirstChild("ClientShips") and canvas.C02.ZIndex == 8,
			"C02 selection failed without the model folder"
		)
		detached.Parent = ws
	end
	if i == 2800 then
		canvas.AbsoluteSize = rb.Vector2.new(1024, 576)
	end
	if i == 2850 then
		assert(canvas.C02.Position.Y.Offset < 576 - 44 - 12, "Courier covered by controls after resize")
		canvas.AbsoluteSize = rb.Vector2.new(1280, 720)
	end
	if i == 2700 then
		ws.ClientShips.M08:Destroy()
	end
	render(1 / 60)
	run.RenderStepped.fire(1 / 60)
	if i == 0 then
		assert(services.Lighting:FindFirstChildOfClass("Atmosphere"))
		assert(ws.ClientShips.M08.Hull:FindFirstChildOfClass("Trail").Enabled)
		assert(ws.ClientShips.M08:FindFirstChild("Exhaust", true).Rate > 0)
		assert(ws.ClientShips.M08:FindFirstChild("Spray", true).Rate > 0)
		assert(ws.ClientShips.M08:FindFirstChild("Pennant"))
		assert(#ws.SurfaceLight:GetChildren() > 128)
		assert(ws.ClientShips.M08.Hull.Size == rb.Vector3.new(50, 30, 300), "M08 hull dimensions")
		assert(ws.ClientShips.C02.Hull.Size == rb.Vector3.new(24, 14, 143), "C02 hull dimensions")
		assert(#ws.World:GetChildren() == 32, "Expected 30 sea tiles and two islands")
		for _, part in ws.ClientShips:GetDescendants() do
			if part:IsA("BasePart") then
				assert(part.Anchored and not part.CanCollide, "Client parts must be anchored and non-colliding")
			end
		end
		assert(math.abs(frames.M08.Position.Z - 3214.3) < 0.01, "M08 must start at Fork Buoy")
		print("M08 at launch", frames.M08.Position, "camera", camera.CFrame.Position)
	end
	if i == 179 then
		assert(camera.CFrame.Position.Y > 1600, "Overhead camera did not rise")
	end
	if i == 181 then
		assert(canvas.Visible and canvas.M08.ZIndex == 8 and canvas.C02.ZIndex == 6, "Opening chart lost selection")
		assert(
			canvas["Halden Port"].Position.Y.Offset < canvas["Fork Buoy"].Position.Y.Offset,
			"North-up chart is inverted"
		)
		local legs = 0
		for _, element in canvas:GetChildren() do
			if element.Name == "Route" and element.Visible then
				legs += 1
			end
		end
		assert(legs == 2, "Expected two remaining legs to port")
		print("Chart, M08", canvas.M08.Position)
	end
	if i == 256 then
		assert(
			canvas.C02.ZIndex == 8 and detail.Text:find("C02") and detail.Text:find("No route"),
			"Key 1 should select C02 with no route"
		)
	end
	if i >= 252 and i < 2600 then
		cyMax = math.max(cyMax, canvas.C02.Position.Y.Offset)
		assert(canvas.C02.Position.Y.Offset < 720 - 44 - 12, "courier clipped")
	end
	if i == 2701 then
		assert(
			canvas.M08.ZIndex == 8 and detail.Text:find("M08") and detail.Text:find("Route"),
			"M08 selection did not survive model replacement"
		)
	end
	if i == 3000 then
		assert(not canvas.Visible and camera.CFrame.Position.Y < 200, "Return to ship view failed")
	end
end
print("C02 southernmost pixel at 1280 x 720", cyMax)
assert(cyMax > 640, "Courier did not complete the southern arc")
assert(
	math.abs(frames.M08.Position.X + 880) < 5 and math.abs(frames.M08.Position.Z - 1750) < 5,
	"Unexpected M08 position at 60 seconds"
)
press("F8")
assert(
	logs[#logs]:find("tier=High") and logs[#logs]:find("samples=3601") and logs[#logs]:find("p95=16.67 ms"),
	"First F8 snapshot does not match injected deltas"
)
press("F8")
for _ = 1, 15 do
	run.RenderStepped.fire(1 / 30)
end
press("F8")
assert(logs[#logs]:find("samples=15 ") and logs[#logs]:find("p95=33.33 ms"), "F8 did not reset the recording window")
print("PASS 60 seconds of simulated input. Final M08 keel", frames.M08.Position)
