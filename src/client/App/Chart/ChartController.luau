-- Read-only chart. Its only inputs are the same store time, IDs and selection as the camera.
local UserInputService = game:GetService("UserInputService")
local ChartProjection = require(script.Parent.ChartProjection)
local ChartController = {}
ChartController.__index = ChartController

local rgb = Color3.fromRGB
local ink, sea, grid = rgb(9, 26, 39), rgb(15, 48, 65), rgb(31, 70, 86)
local paper, muted, accent = rgb(239, 247, 245), rgb(154, 192, 202), rgb(255, 192, 102)
local waterline, land, routeColor = rgb(109, 162, 161), rgb(67, 111, 106), rgb(90, 204, 197)
local center = Vector2.new(0.5, 0.5)
local controlsHeight = 44
local pixels = UDim2.fromOffset

local function frame(parent, name, color, layer)
	local f = Instance.new(if name == "FleetChart" then "CanvasGroup" else "Frame")
	f.Name, f.AnchorPoint = name, center
	f.BackgroundColor3, f.BorderSizePixel = color, 0
	f.ZIndex, f.Parent = layer, parent
	return f
end

local function label(parent, text, size, color)
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.Text = text
	l.Font = Enum.Font.GothamMedium
	l.TextColor3, l.TextSize = color, size
	l.BackgroundTransparency = 1
	l.AnchorPoint, l.Position = center, UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(1, 1)
	l.ZIndex, l.Parent = 2, parent
	return l
end

local function round(f)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
end

local function addLandmark(self, point, island)
	local mark = frame(self.canvas, point.name, if island then land else waterline, 3)
	round(mark)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = waterline, 1.5
	stroke.Parent = mark
	if not island and point.radius then
		mark.BackgroundTransparency = 0.84
	end
	local l = label(mark, point.name, 13, paper)
	l.Size = pixels(132, 18)
	l.TextStrokeColor3, l.TextStrokeTransparency = ink, 0.3
	table.insert(self.marks, { part = mark, point = point, label = l })
end

local function layout(self)
	local view, bounds = self.view, self.map.bounds
	view.centerX = math.clamp(view.centerX, bounds.minX, bounds.maxX)
	view.centerZ = math.clamp(view.centerZ, bounds.minZ, bounds.maxZ)
	local x, z = view:worldToChart((bounds.minX + bounds.maxX) / 2, (bounds.minZ + bounds.maxZ) / 2)
	self.water.Position = pixels(x, z)
	self.water.Size = pixels(self.map.width * view.zoom, self.map.depth * view.zoom)
	for _, m in ipairs(self.marks) do
		local p = m.point
		local px, py = view:worldToChart(p.center.x, p.center.z)
		local radius = if p.radius then math.max(4, p.radius * view.zoom) else 3
		m.part.Position, m.part.Size = pixels(px, py), pixels(2 * radius, 2 * radius)
		m.label.Position = UDim2.new(0.5, 0, 1, 13)
	end
end

local function fit(self)
	local size, view = self.canvas.AbsoluteSize, self.view
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	view:resize(size.X, size.Y)
	-- Leave room for the footer and an equal margin to the north. The courier
	-- reaches the south edge of the chart during its circuit of Fork Buoy.
	local height = math.max(1, size.Y - 2 * (controlsHeight + 12))
	self.minZoom = math.min(size.X * 0.94 / self.map.width, height / self.map.depth)
	view:setZoom(self.minZoom)
	view.centerX, view.centerZ = 0, 0
	layout(self)
end

local function attachInput(self)
	local drag
	local function cancel()
		drag = nil
	end
	self.cancelDrag = cancel
	self.connections = {
		UserInputService.InputBegan:Connect(function(event, used)
			if used or not self.canvas.Visible then
				return
			end
			if event.UserInputType == Enum.UserInputType.MouseButton1 then
				drag = UserInputService:GetMouseLocation()
			elseif event.KeyCode == Enum.KeyCode.Home and not UserInputService:GetFocusedTextBox() then
				fit(self)
			end
		end),
		UserInputService.InputEnded:Connect(function(event)
			if event.UserInputType == Enum.UserInputType.MouseButton1 then
				cancel()
			end
		end),
		UserInputService.WindowFocusReleased:Connect(cancel),
		UserInputService.InputChanged:Connect(function(event, used)
			if not self.canvas.Visible or not self.minZoom then
				return
			end
			local view = self.view
			if event.UserInputType == Enum.UserInputType.MouseWheel and not used then
				local mouse = UserInputService:GetMouseLocation() - self.canvas.AbsolutePosition
				local zoom = math.clamp(view.zoom * 1.25 ^ event.Position.Z, self.minZoom, math.max(1, self.minZoom))
				view:setZoom(zoom, mouse.X, mouse.Y)
				layout(self)
			elseif drag and event.UserInputType == Enum.UserInputType.MouseMovement then
				local mouse = UserInputService:GetMouseLocation()
				local delta = mouse - drag
				drag = mouse
				view:pan(delta.X, delta.Y)
				layout(self)
			end
		end),
	}
end

local function icon(canvas, id)
	local body = frame(canvas, id, paper, 6)
	body.Size = pixels(10, 19)
	local bow = frame(body, "Bow", paper, 1)
	bow.Size, bow.Position, bow.Rotation = pixels(7, 7), UDim2.fromScale(0.5, 0), 45
	local bridge = frame(body, "Bridge", ink, 2)
	bridge.Size, bridge.Position = pixels(6, 4), UDim2.fromScale(0.5, 0.62)
	local tag = frame(canvas, id .. " ID", ink, 7)
	tag.Size = pixels(50, 21)
	local glow = Instance.new("UIStroke")
	glow.Color = accent
	glow.Thickness = 3
	glow.Parent = tag
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = tag
	local name = label(tag, id, 13, paper)
	return { glow = glow, body = body, bow = bow, tag = tag, name = name, segments = {} }
end

local function drawRoute(self, marker, route, state, x, y, selected)
	-- getRoute() excludes the origin. Start the remaining route at the interpolated ship,
	-- skipping passed waypoints and stale route versions, including the arrival sentinel 0.
	local count = 0
	if route and route.routeVersion == state.routeVersion and state.wpIndex > 0 then
		for i = state.wpIndex, #route.waypoints do
			local point = route.waypoints[i]
			local u, v = self.view:worldToChart(point.x, point.z)
			local dx, dy = u - x, v - y
			count += 1
			local line = marker.segments[count]
			if not line then
				line = frame(self.canvas, "Route", routeColor, 4)
				marker.segments[count] = line
			end
			line.Visible = true
			line.Position = pixels((x + u) / 2, (y + v) / 2)
			line.Size = pixels(math.sqrt(dx * dx + dy * dy), if selected then 3 else 2)
			line.Rotation = math.deg(math.atan2(dy, dx))
			line.BackgroundColor3 = if selected then accent else routeColor
			x, y = u, v
		end
	end
	for i = count + 1, #marker.segments do
		marker.segments[i].Visible = false
	end
end

local function drawShip(self, id, state, planar, selected)
	local marker = self.icons[id]
	if not marker then
		marker = icon(self.canvas, id)
		self.icons[id] = marker
	end
	local x, y = self.view:worldToChart(planar.x, planar.z)
	drawRoute(self, marker, self.store:getRoute(id), state, x, y, selected)
	local color = if selected then accent else paper
	marker.body.Position, marker.body.Rotation = pixels(x, y), planar.heading_deg
	marker.body.BackgroundColor3, marker.bow.BackgroundColor3 = color, color
	-- Label ships on opposite sides of the chart away from one another.
	local left = x <= self.view.width / 2
	if x < 70 then
		left = false
	elseif x > self.view.width - 70 then
		left = true
	end
	marker.tag.Position = pixels(x + (if left then -44 else 44), y)
	marker.glow.Transparency = if selected then 0.52 + 0.29 * math.sin(self.clock * 3) else 1
	marker.tag.BackgroundColor3 = if selected then accent else ink
	marker.name.TextColor3 = if selected then ink else paper
	marker.body.ZIndex, marker.tag.ZIndex = if selected then 8 else 6, if selected then 9 else 7
	marker.drawn = true
end

function ChartController.new(playerGui, store, map)
	local gui = Instance.new("ScreenGui")
	gui.Name = "TidewatchViews"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local canvas = frame(gui, "FleetChart", ink, 1)
	canvas.Size, canvas.Position = UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5)
	canvas.Visible = false
	local water = frame(canvas, "ChartBounds", sea, 1)
	local outline = Instance.new("UIStroke")
	outline.Color, outline.Parent = waterline, water
	for i = 1, 9 do
		local vertical = frame(water, "Grid", grid, 1)
		vertical.Position, vertical.Size = UDim2.fromScale(i / 10, 0.5), UDim2.new(0, 1, 1, 0)
		local horizontal = frame(water, "Grid", grid, 1)
		horizontal.Position, horizontal.Size = UDim2.fromScale(0.5, i / 10), UDim2.new(1, 0, 0, 1)
	end
	local info = frame(gui, "Selection", ink, 10)
	info.AnchorPoint, info.Position, info.Size = Vector2.new(0, 0), pixels(18, 64), pixels(226, 56)
	local status = label(info, "", 15, paper)
	status.Position = UDim2.fromScale(0.5, 0.32)
	local detail = label(info, "", 12, accent)
	detail.Name = "ShipProgress"
	detail.Position = UDim2.fromScale(0.5, 0.72)
	local bar = frame(gui, "Controls", ink, 10)
	bar.Position, bar.Size = UDim2.new(0.5, 0, 1, -controlsHeight / 2), UDim2.new(1, 0, 0, controlsHeight)
	for _, panel in { water, info, bar } do
		local grad = Instance.new("UIGradient")
		grad.Rotation = 67
		grad.Color = ColorSequence.new(rgb(255, 255, 255), rgb(147, 194, 215))
		grad.Parent = panel
	end
	for i = 1, 90 do
		local fiber = frame(water, "Paper", paper, 1)
		fiber.BackgroundTransparency = 0.968
		fiber.Size = UDim2.new(0.03 + (i % 6) * 0.01, 0, 0, 1)
		fiber.Position = UDim2.fromScale(0.07 + (i * 37 % 89) / 104, (i * 23 % 91) / 91)
	end
	local edge = Instance.new("UIStroke")
	edge.Color = waterline
	edge.Parent = info
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = info
	status.Font = Enum.Font.GothamBold
	detail.Font = Enum.Font.Code
	local controls = label(bar, "", 13, muted)
	controls.TextWrapped = true
	local self = setmetatable({
		gui = gui,
		canvas = canvas,
		water = water,
		status = status,
		detail = detail,
		controls = controls,
		store = store,
		map = map,
		view = ChartProjection.new(0, 0, 1),
		icons = {},
		marks = {},
	}, ChartController)
	for _, point in ipairs(map.islands) do
		addLandmark(self, point, true)
	end
	for _, point in ipairs(map.places) do
		addLandmark(self, point, false)
	end
	attachInput(self)
	gui.Parent = playerGui
	return self
end

local hints = {
	Ship = "Right drag  Orbit     /     Wheel  Distance",
	Overhead = "North up",
	Chart = "North up     /     Drag  Pan     /     Wheel  Zoom     /     Home  Fit",
}

function ChartController:update(mode, ids, selected, planarTime, dt)
	self.clock = (self.clock or 0) + (dt or 0)
	local target = if mode == "Chart" then 0 else 1
	self.canvas.GroupTransparency =
		math.clamp((self.opacity or 1) + (if target == 0 then -1 else 1) * (dt or 1) * 4, 0, 1)
	self.opacity = self.canvas.GroupTransparency
	self.canvas.Visible = self.opacity < 1
	local state = selected and self.store:getLatest(selected)
	self.status.Text = "TIDEWATCH   /   " .. string.upper(mode)
	local route = state and self.store:getRoute(selected)
	local progress = if route
			and #route.waypoints > 0
			and route.routeVersion == state.routeVersion
		then string.format("Route  %.1f%%", 100 * state.routeProgress)
		else "No route"
	self.detail.Text = if state then selected .. "     /     " .. progress else "Waiting for ships"
	if self.mode ~= mode then
		self.mode = mode

		self.cancelDrag()
		self.controls.Text = "Tab  View     /     1-9  Ship     /     " .. hints[mode]
	end
	if mode ~= "Chart" then
		return
	end
	local size = self.canvas.AbsoluteSize
	if size.X ~= self.view.width or size.Y ~= self.view.height then
		fit(self)
	end
	for _, marker in pairs(self.icons) do
		marker.drawn = false
	end
	for _, id in ipairs(ids) do
		local latest = self.store:getLatest(id)
		local planar = self.store:planarAt(id, planarTime)
		if latest and planar then
			drawShip(self, id, latest, planar, id == selected)
		end
	end
	for id, marker in pairs(self.icons) do
		if not marker.drawn then
			marker.body:Destroy()
			marker.tag:Destroy()
			for _, line in ipairs(marker.segments) do
				line:Destroy()
			end
			self.icons[id] = nil
		end
	end
end

function ChartController:destroy()
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	self.gui:Destroy()
end

return ChartController
