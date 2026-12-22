--!strict
-- Static calibration course. One child of TestCourse per surveyed position.
game:GetService("Players").CharacterAutoLoads = false

local course = Instance.new("Folder")
course.Name = "TestCourse"
local board = Instance.new("Folder")
board.Name = "CourseGrid"

local function part(name: string, size: Vector3, frame: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = frame
	return p
end

-- Tiled chart background, independent of the sea and of the buoy count.
local deep = Color3.fromRGB(14, 41, 57)
local grid = Color3.fromRGB(27, 68, 84)
for col = -2, 2 do
	for row = -1, 1 do
		part("Tile", Vector3.new(2000, 2, 2000), CFrame.new(col * 2000, -31, row * 2000 - 1750), deep).Parent = board
	end
end
for i = -6, 6 do
	for row = -1, 1 do
		part("Meridian", Vector3.new(3, 1, 2000), CFrame.new(i * 500, -29, row * 2000 - 1750), grid).Parent = board
	end
end
for i = -8, 1 do
	for col = -1, 1 do
		part("Parallel", Vector3.new(2000, 1, 3), CFrame.new(col * 2000, -28, i * 500), grid).Parent = board
	end
end
board.Parent = workspace

local function buoy(name: string, x: number, z: number, color: Color3)
	local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, 0, math.pi / 2)
	local body = part(name, Vector3.new(36, 68, 68), frame, color)
	body.Shape = Enum.PartType.Cylinder
	body.Material = Enum.Material.Neon
	local cap = part("Cap", Vector3.new(4, 28, 28), frame * CFrame.new(20, 0, 0), deep)
	cap.Shape = Enum.PartType.Cylinder
	cap.Parent = body
	body.Parent = course
end

local function gate(name: string, z: number, color: Color3)
	buoy(name .. "_W", -120, z, color)
	buoy(name .. "_E", 120, z, color)
end

gate("Start", 0, Color3.fromRGB(60, 232, 154))
for i = 0, 4 do
	buoy("Straight_" .. tostring(500 * i), 0, -500 * i, Color3.fromRGB(228, 245, 255))
end
-- A half-step offset keeps the ring clear of Straight_2000 at its south edge.
for i = 0, 7 do
	local angle = math.rad(22.5 + 45 * i)
	buoy("Turn_" .. tostring(i + 1), 600 * math.sin(angle), -2600 - 600 * math.cos(angle), Color3.fromRGB(255, 192, 70))
end
gate("Stop", -3500, Color3.fromRGB(255, 97, 94))

assert(#course:GetChildren() == 17, "Unexpected TestCourse size")
course.Parent = workspace
print("TideWatch PhysicsLab | TestCourse | 17 buoys")
