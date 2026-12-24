-- Test place only. Midpoint echo estimates offset without treating client time as authoritative.
local storage = game:GetService("ReplicatedStorage")
local echo = Instance.new("RemoteFunction")
echo.Name = "ClockProbe"
echo.OnServerInvoke = function()
	return workspace:GetServerTimeNow()
end
echo.Parent = storage
