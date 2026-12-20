--!strict
-- A fixed north-up lab view. Leave room for both gates even after resizing.
local players = game:GetService("Players")
local center = Vector3.new(0, 0, -1750)
local up = Vector3.new(0, 0, -1)
local resize: RBXScriptConnection? = nil

local function attach()
	if resize then
		resize:Disconnect()
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 70
	local function frame()
		local size = camera.ViewportSize
		local aspect = math.max(1, size.X) / math.max(1, size.Y)
		local halfHeight = math.max(2200, 900 / aspect)
		local height = halfHeight / math.tan(math.rad(35))
		camera.CFrame = CFrame.lookAt(center + Vector3.new(0, height, 0), center, up)
		camera.Focus = CFrame.new(center)
	end
	frame()
	resize = camera:GetPropertyChangedSignal("ViewportSize"):Connect(frame)
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(attach)
attach()

local gui = Instance.new("ScreenGui")
gui.Name = "CourseKey"
gui.ResetOnSpawn = false
gui.Parent = players.LocalPlayer:WaitForChild("PlayerGui")

local function label(row: number, text: string, color: Color3)
	local item = Instance.new("TextLabel")
	item.Name = "Line" .. row
	item.Position = UDim2.fromOffset(24, 24 + row * 24)
	item.Size = UDim2.fromOffset(216, 22)
	item.BackgroundTransparency = 1
	item.Font = if row == 0 then Enum.Font.GothamBold else Enum.Font.Code
	item.TextSize = if row == 0 then 18 else 14
	item.TextColor3 = color
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Text = text
	item.Parent = gui
end
label(0, "TIDEWATCH   /   LAB", Color3.fromRGB(236, 248, 255))
label(1, "NORTH UP    500 STUD GRID", Color3.fromRGB(146, 190, 210))
label(3, "02   START GATE", Color3.fromRGB(60, 232, 154))
label(4, "05   STRAIGHT", Color3.fromRGB(228, 245, 255))
label(5, "08   TURN CIRCLE", Color3.fromRGB(255, 192, 70))
label(6, "02   STOP LINE", Color3.fromRGB(255, 97, 94))
