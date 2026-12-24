-- Optional client Command Bar inspection during VisualLab Play.
-- Poses are static display fixtures. No ships are inserted into the store.
local run = game:GetService("RunService")
local app = game:GetService("Players").LocalPlayer.PlayerScripts.Client.App
local assets = require(app.Ships.ShipAssets)
local adapter = require(app.Ships.StateAdapter)
local camera = workspace.CurrentCamera
local fov = camera.FieldOfView
local center = Vector3.new(2500, 0, 2500)
local key = "TidewatchFleetReview"
local parent = workspace.ClientShips
assert(not parent:FindFirstChild(key), "Fleet preview already running")
local folder = Instance.new("Folder")
folder.Name = key
folder.Parent = parent
local distance = 900
run:BindToRenderStep(key, Enum.RenderPriority.Last.Value - 1, function()
	camera.FieldOfView = 35
	camera.Focus = CFrame.new(center)
	camera.CFrame = CFrame.lookAt(center + Vector3.new(0.4353, 0.788, 0.4353).Unit * distance, center)
end)
local ok, why = pcall(function()
	for _, id in { "AX_COURIER", "PC_SKERRY", "AX_LANTERN", "FF_WREN", "DD_HARROW", "CG_BASTION" } do
		local spec = assets.spec(id)
		distance = spec.length * 2.1
		local untilTime = os.clock() + 12
		repeat
			task.wait(0.1)
		until assets.source(spec, 1) ~= "Proxy" or os.clock() >= untilTime
		print("[Fleet review]", id, assets.source(spec, 1))
		for index, team in { "BLUE", "RED" } do
			local model, items, mounts = assets.create(spec, spec, 1)
			local cf = CFrame.new(center + Vector3.new((index - 1.5) * spec.beam * 3.4, -spec.draft, 0))
			model:PivotTo(cf)
			assets.paint(items, team)
			local aim = {}
			if index == 2 then
				for _, m in spec.mounts do
					aim[m.id] = { yaw_deg = m.restYaw_deg - 20, pitch_deg = 15 }
				end
			end
			assets.aim(mounts, adapter.read({ mounts = aim }, spec), cf)
			model.Name = id .. "_" .. team
			model.Parent = folder
		end
		task.wait(8)
		folder:ClearAllChildren()
	end
end)
run:UnbindFromRenderStep(key)
camera.FieldOfView = fov
folder:Destroy()
if not ok then
	error(why)
end
