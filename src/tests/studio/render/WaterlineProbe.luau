-- Studio only. Paste the entire file in the client Command Bar during Play.
-- Run on M08 in ship view at <=400 studs. A flat run is a smoke test only.
local players = game:GetService("Players")
local run = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage").Shared
local app = players.LocalPlayer.PlayerScripts.Client.App
local ocean = require(app.Ocean.OceanRenderer)
local ships = require(app.Ships.ShipRenderer)
local hull = require(shared.ShipPhysics.HullProfiles).get("HULL_84")
local errors = {}
local missed, frames, moving = 0, 0, 0
local started = workspace:GetServerTimeNow()
local key = "TidewatchWaterlineProbe"
run:UnbindFromRenderStep(key)
run:BindToRenderStep(key, Enum.RenderPriority.Last.Value, function()
	local cf = ships.getVisualPose("M08")
	local camera = workspace.CurrentCamera
	frames += 1
	if cf and camera and (camera.CFrame.Position - cf.Position).Magnitude <= 400 then
		for _, sample in hull.samplePoints do
			local p = cf:PointToWorldSpace(Vector3.new(sample.starboard, hull.draft, -sample.forward))
			local y = ocean.getRenderedHeight(p.X, p.Z)
			if y then
				if math.abs(y) > 0.001 then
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
	if workspace:GetServerTimeNow() - started >= 60 then
		run:UnbindFromRenderStep(key)
		table.sort(errors)
		local n = #errors
		local p95 = errors[math.ceil(0.95 * n)] or math.huge
		local maximum = errors[n] or math.huge
		local label = if missed > 0 then "INCOMPLETE" elseif moving == 0 then "FLAT ONLY" else "VERIFY STORM INPUT"
		print(
			string.format(
				"[Waterline] %s frames=%d samples=%d missing=%d p95=%.4f max=%.4f studs",
				label,
				frames,
				n,
				missed,
				p95,
				maximum
			)
		)
	end
end)
