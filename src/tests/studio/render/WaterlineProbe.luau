-- Studio client Command Bar, during normal VisualLab Play. The first
-- 60 seconds exercise V-01 geometry. The other two runs test coverage.
local run = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage").Shared
local app = game:GetService("Players").LocalPlayer.PlayerScripts.Client.App
local ocean = require(app.Ocean.OceanRenderer)
local ships = require(app.Ships.ShipRenderer)
local hull = require(shared.ShipPhysics.HullProfiles).get("HULL_84")
local level = require(shared.Contracts.Units).SEA_LEVEL_Y
local key = "TidewatchWaterlineProbe"
local offsets = { 0, 700, 2000 }
local stage = 1
local errors = {}
local missed, frames, moving, flatFrames = 0, 0, 0, 0
local started = workspace:GetServerTimeNow() + 2
local direction = Vector3.new(0.4353, 0.788, 0.4353).Unit
local function frame()
	local cf = ships.getVisualPose("M08")
	if not cf then
		return
	end
	local camera = workspace.CurrentCamera
	local center = Vector3.new(cf.Position.X - offsets[stage], level, cf.Position.Z)
	camera.CFrame = CFrame.lookAt(center + direction * 250, cf.Position)
	camera.Focus = CFrame.new(center)
end
run:UnbindFromRenderStep(key)
run:UnbindFromRenderStep(key .. "Focus")
-- ClientApp updates ships at Camera+1. Set the requested focus before it
-- samples the ocean, then keep the same view for the displayed frame.
run:BindToRenderStep(key .. "Focus", Enum.RenderPriority.Camera.Value, frame)
run:BindToRenderStep(key, Enum.RenderPriority.Last.Value, function()
	frame()
	local elapsed = workspace:GetServerTimeNow() - started
	if elapsed < 0 then
		return
	end
	local cf = ships.getVisualPose("M08")
	local camera = workspace.CurrentCamera
	local offset = offsets[stage]
	local folder = workspace:FindFirstChild("ClientOcean")
	local surface = folder and folder:FindFirstChild("SurfaceLight")
	local rings = surface and surface:FindFirstChild("TidewatchRings")
	frames += 1
	if not rings then
		flatFrames += 1
	end
	local valid = cf and (offset > 0 or (camera.CFrame.Position - cf.Position).Magnitude <= 400)
	if valid and rings then
		local dx = cf.Position.X - rings:GetAttribute("CenterX")
		local dz = cf.Position.Z - rings:GetAttribute("CenterZ")
		valid = rings:GetAttribute("Scale") == 1 and math.abs(dx - offset) <= 20 and math.abs(dz) <= 20
	end
	if valid then
		for _, sample in hull.samplePoints do
			local p = cf:PointToWorldSpace(Vector3.new(sample.starboard, hull.draft, -sample.forward))
			local y = ocean.getRenderedHeight(p.X, p.Z)
			if y then
				if math.abs(y - level) > 0.001 then
					moving += 1
				end
				table.insert(errors, math.abs(y - p.Y))
			else
				missed += 1
			end
		end
	else
		missed += 6
	end
	if elapsed < 60 then
		return
	end
	table.sort(errors)
	local n = #errors
	local p95 = errors[math.ceil(0.95 * n)] or math.huge
	local maximum = errors[n] or math.huge
	local label = if missed > 0
		then "INCOMPLETE"
		elseif p95 > 0.5 or maximum > 1.5 then "OVER LIMIT"
		elseif flatFrames > 0 then "STATIC FALLBACK"
		elseif offset == 2000 then "OUTER PLANE"
		elseif moving == 0 then "FLAT ONLY"
		else "VERIFY STORM INPUT"
	print(
		string.format(
			"[Waterline] offset=%d %s frames=%d samples=%d missing=%d p95=%.4f max=%.4f studs",
			offset,
			label,
			frames,
			n,
			missed,
			p95,
			maximum
		)
	)
	stage += 1
	if stage > #offsets then
		run:UnbindFromRenderStep(key .. "Focus")
		run:UnbindFromRenderStep(key)
		return
	end
	table.clear(errors)
	missed, frames, moving, flatFrames = 0, 0, 0, 0
	started = workspace:GetServerTimeNow() + 2
end)
