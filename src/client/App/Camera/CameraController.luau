local tween = game:GetService("TweenService")
local input = game:GetService("UserInputService")
local CameraController = {}
CameraController.__index = CameraController
local nextMode = { Ship = "Overhead", Overhead = "Chart", Chart = "Ship" }

function CameraController.new()
	local self = setmetatable({
		mode = "Ship",
		yaw = math.rad(38),
		elevation = math.rad(14),
		distance = 0.78,
		connections = {},
	}, CameraController)

	local function release()
		if self.mouseMode then
			input.MouseBehavior = self.mouseMode
			self.mouseMode = nil
		end
	end
	self.release = release
	self.connections = {
		input.InputBegan:Connect(function(event, used)
			if used or self.mode ~= "Ship" then
				return
			end
			if event.UserInputType == Enum.UserInputType.MouseButton2 then
				self.mouseMode = input.MouseBehavior
				input.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
		end),
		input.InputChanged:Connect(function(event, used)
			if self.mode ~= "Ship" then
				return
			end
			if event.UserInputType == Enum.UserInputType.MouseMovement and self.mouseMode then
				self.yaw -= event.Delta.X * 0.007
				self.elevation = math.clamp(self.elevation + event.Delta.Y * 0.005, math.rad(5), math.rad(70))
			elseif event.UserInputType == Enum.UserInputType.MouseWheel and not used then
				self.distance = math.clamp(self.distance * 0.86 ^ event.Position.Z, 0.46, 2.5)
			end
		end),
		input.InputEnded:Connect(function(event)
			if event.UserInputType == Enum.UserInputType.MouseButton2 then
				release()
			end
		end),
		input.WindowFocusReleased:Connect(release),
	}
	return self
end

function CameraController:cycle()
	self.release()
	self.mode = nextMode[self.mode]
end

local function targetFrame(self, ship)
	local cf = ship.transform
	-- Keep tracking the selection behind the chart so returning never starts miles away.
	if self.mode ~= "Ship" then
		local center = cf.Position + Vector3.new(11 * math.sin(self.time * 0.18), 0, 8 * math.cos(self.time * 0.17))
		return CFrame.lookAt(center + Vector3.new(0, 1700, 0), center, Vector3.new(0, 0, -1)), center
	end
	-- Orbit the bow with the horizon level. Starboard is the positive local X axis.
	local length = ship.length
	local bow = cf:PointToWorldSpace(Vector3.new(0, length * 0.10, -length * 0.30))
	local direction = cf.LookVector
	local heading = math.atan2(-direction.X, -direction.Z)
	-- Keep the lens above the bridge when orbiting around the stern at close range.
	local aft = math.clamp((-math.cos(self.yaw) - 0.85) / 0.15, 0, 1)
	local elevation = math.max(self.elevation, aft * math.rad(15))
	local orbit = CFrame.Angles(0, heading + self.yaw, 0) * CFrame.Angles(elevation, 0, 0)
	local eye = bow + orbit:VectorToWorldSpace(Vector3.new(0, 0, -length * self.distance))
	return CFrame.lookAt(eye, bow) * CFrame.Angles(math.rad(ship.pitch or 0) * 0.07, 0, math.rad(ship.roll or 0) * 0.11),
		bow
end

function CameraController:update(ship, dt)
	local camera = workspace.CurrentCamera
	if not camera or not ship then
		return
	end
	if camera ~= self.camera then
		self.camera = camera
		self.previousFov = camera.FieldOfView
		self.previousType = camera.CameraType
		self.previousCFrame = camera.CFrame
		self.previousFocus = camera.Focus
		self.lastMode = nil
	end
	camera.CameraType = Enum.CameraType.Scriptable
	self.time = (self.time or 0) + dt
	local fov = self.previousFov + (if self.mode == "Ship" then math.clamp(ship.throttle or 0, 0, 1) * 6 else 0)
	camera.FieldOfView += (fov - camera.FieldOfView) * math.min(1, dt * 3)
	local goal, focus = targetFrame(self, ship)
	if self.lastMode and (self.lastMode ~= self.mode or self.lastShip ~= ship) then
		self.fromChart = self.lastMode == "Chart"
		self.transition = camera.CFrame
		self.elapsed = 0
	end
	self.lastMode, self.lastShip = self.mode, ship
	if self.transition then
		self.elapsed += dt
		local k = math.min(self.elapsed / 0.45, 1)
		goal = self.transition:Lerp(goal, tween:GetValue(k, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		if k == 1 then
			self.transition = nil
		end
	end
	camera.CFrame = goal
	camera.Focus = CFrame.new(focus)
end

function CameraController:destroy()
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	self.release()
	if self.camera and self.camera == workspace.CurrentCamera then
		self.camera.CFrame = self.previousCFrame
		self.camera.Focus = self.previousFocus
		self.camera.FieldOfView = self.previousFov
		self.camera.CameraType = self.previousType
	end
end

return CameraController
