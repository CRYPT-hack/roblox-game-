--!strict
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local FrameStats = require(script.Parent.FrameStats)

local Look = require(script.Parent.Parent.VFX.Look)
local FrameLogger = {}

local function qualityLevel(): string
	local ok, name = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Name
	end)
	return if ok then name else "unavailable"
end

local function milliseconds(seconds: number?): string
	return if seconds then string.format("%.2f ms", seconds * 1000) else "n/a"
end

-- Start recording on launch so the first F8 already has a useful sample.
local tier = Look.limit(qualityLevel())
function FrameLogger.tier()
	return tier
end
function FrameLogger.start(): () -> ()
	local elapsed, count = 0, 0
	local window = FrameStats.new()
	local recording = true
	local renderConnection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		count += 1
		if elapsed >= 4 then
			tier = Look.adapt(tier, Look.limit(qualityLevel()), elapsed / count)
			elapsed, count = 0, 0
		end
		if recording then
			FrameStats.add(window, dt)
		end
	end)
	local keyConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.F8 then
			return
		end

		recording = not recording
		if recording then
			window = FrameStats.new()
		end
		local stats = FrameStats.snapshot(window)
		print(
			string.format(
				"[FrameLogger] %s samples=%d median=%s p95=%s p99=%s graphics=%s tier=%s",
				if recording then "recording" else "paused",
				stats.count,
				milliseconds(stats.median),
				milliseconds(stats.p95),
				milliseconds(stats.p99),
				qualityLevel(),
				Look.names[tier]
			)
		)
	end)

	return function()
		keyConnection:Disconnect()
		renderConnection:Disconnect()
	end
end

return FrameLogger
