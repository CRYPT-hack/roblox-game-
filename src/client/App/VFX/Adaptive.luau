-- P-003 main has no adaptive FrameLogger hook. Keep the four-second
-- controller in C4, independent of whether C3 is recording a sample.
local Quality = require("../Render/Quality")
local Budget = require("../Render/Budget")
local Adaptive = {}
local function setting()
	local ok, name = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Name
	end)
	return if ok and name ~= "Automatic" then name else "QualityLevel5"
end
function Adaptive.new()
	local controller = Quality.new(Quality.startLevel(setting()))
	local last
	return function(dt, folder)
		local q = controller:step(dt, setting)
		if q ~= last then
			folder:SetAttribute("RenderTier", Quality.names[q])
			last = q
		end
		Budget.beginFrame(q)
		return q
	end
end
return Adaptive
