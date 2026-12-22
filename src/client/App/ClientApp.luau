-- Interface 0.1.0. Main.client owns feed startup, transport and the game clock.
local actions = game:GetService("ContextActionService")
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local root = script.Parent
local CameraController = require(root.Camera.CameraController)
local ChartController = require(root.Chart.ChartController)
local FrameLogger = require(root.Perf.FrameLogger)
local Selection = require(root.Selection.Selection)
local ShipRenderer = require(root.Ships.ShipRenderer)
local PlaceholderWorld = require(root.World.PlaceholderWorld)
local VisualMap = require(root.World.VisualMap)
local Environment = require(root.VFX.Environment)
local Surface = require(root.VFX.Surface)
local ClientApp = {}
local digits = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
	Enum.KeyCode.Eight,
	Enum.KeyCode.Nine,
}
local actionName = "TidewatchViews"
local renderName = "TidewatchVisualFrame"
local active

function ClientApp.start(deps)
	if active then
		active()
	end
	local store = deps.store
	local map = VisualMap(require(shared.Config.MapRegions), require(shared.Config.Missions.STRAIT_01))
	local selection = Selection.new(store)
	local world
	local restorePlayerList
	if workspace:GetAttribute("VisualLab") == true then
		world = PlaceholderWorld.create(map, deps.contracts.Units.SEA_LEVEL_Y)
		-- The standard player list also binds Tab. Free the key only in this lab.
		local gui = game:GetService("StarterGui")
		local list = Enum.CoreGuiType.PlayerList
		if gui:GetCoreGuiEnabled(list) then
			gui:SetCoreGuiEnabled(list, false)
			restorePlayerList = function()
				gui:SetCoreGuiEnabled(list, true)
			end
		end
	end
	local env = Environment.new()
	local surface = Surface.new(map, world, deps.contracts.Units.SEA_LEVEL_Y)
	local quality = FrameLogger.tier()
	local ships = ShipRenderer.new(store)
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local chart = ChartController.new(playerGui, store, map)
	local camera = CameraController.new()
	local stopLogger = FrameLogger.start()

	local function key(_, state, event)
		if input:GetFocusedTextBox() then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin then
			if event.KeyCode == Enum.KeyCode.Tab then
				camera:cycle()
			else
				local index = table.find(digits, event.KeyCode)
				if index then
					selection:selectIndex(index)
				end
			end
		end
		return Enum.ContextActionResult.Sink
	end
	actions:BindActionAtPriority(
		actionName,
		key,
		false,
		Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.Tab,
		table.unpack(digits)
	)
	run:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local ids = store:getShipIds()
		selection:refresh(ids)
		local planarTime = store:renderTime()
		local now = workspace:GetServerTimeNow()
		quality += (FrameLogger.tier() - quality) * math.min(1, dt * 1.8)
		ships:update(ids, planarTime, now, dt, quality, camera.mode == "Overhead")
		camera:update(ships.ships[selection.selectedShipId], dt)
		env:update(camera, ships.ships[selection.selectedShipId], store:getWeather(), quality, dt)
		surface:update(ships.waves, now, quality, dt)
		chart:update(camera.mode, ids, selection.selectedShipId, planarTime, dt)
	end)
	local function stop()
		if active ~= stop then
			return
		end
		active = nil
		run:UnbindFromRenderStep(renderName)
		actions:UnbindAction(actionName)
		stopLogger()
		chart:destroy()
		camera:destroy()
		ships:destroy()
		surface:destroy()
		env:destroy()
		if restorePlayerList then
			restorePlayerList()
		end
		if world then
			world:Destroy()
		end
	end
	active = stop
	return stop
end

return ClientApp
