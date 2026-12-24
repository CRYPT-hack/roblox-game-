-- Optional Studio client Command Bar test. Stop Play to exit early.
-- Runs after the normal camera. No controller source changes.
local run = game:GetService("RunService")
local app = game:GetService("Players").LocalPlayer.PlayerScripts.Client.App
local ships = require(app.Ships.ShipRenderer)
local camera = workspace.CurrentCamera
local fov = camera.FieldOfView
local original = workspace:GetAttribute("TidewatchLook")
local key = "TidewatchReview"
local slot = 0
local start = workspace:GetServerTimeNow()
local presets = { "Dawn", "Overcast", "Storm", "Night" }
local distances = { 250, 1200, 3000 }
local dir = Vector3.new(0.4353, 0.7880, 0.4353).Unit
run:UnbindFromRenderStep(key)
run:BindToRenderStep(key, Enum.RenderPriority.Last.Value - 1, function()
	local index = math.floor((workspace:GetServerTimeNow() - start) / 8) + 1
	if index > 12 then
		run:UnbindFromRenderStep(key)
		camera.FieldOfView = fov
		workspace:SetAttribute("TidewatchLook", original)
		print("[Review] Finished 12 views")
		return
	end
	local cf = ships.getVisualPose("M08")
	if not cf then
		return
	end
	local zoom = distances[1 + (index - 1) % 3]
	if slot ~= index then
		slot = index
		local preset = presets[math.ceil(slot / 3)]
		workspace:SetAttribute("TidewatchLook", preset)
		print("[Review]", slot, preset, zoom)
	end
	local center = cf.Position + Vector3.new(0, 16, 0)
	camera.FieldOfView = 35
	camera.CFrame = CFrame.lookAt(center + dir * zoom, center)
	camera.Focus = CFrame.new(center)
end)
