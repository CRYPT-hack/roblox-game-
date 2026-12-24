local storage = game:GetService("ReplicatedStorage")
local remotes = storage:WaitForChild("Remotes")
local mission = require(storage.Shared.Config.Missions.STRAIT_01)
local v = require(storage.Shared.Contracts.Version).CONTRACT_VERSION
local pending = {}
local seq = 100000
local function now()
	return workspace:GetServerTimeNow()
end
game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local route = if input.KeyCode == Enum.KeyCode.F6
		then mission.routes.NARROWS
		elseif input.KeyCode == Enum.KeyCode.F7 then mission.routes.LEE
		else nil
	if input.KeyCode == Enum.KeyCode.F4 then
		seq += 1
		remotes.Order:FireServer({
			v = v,
			orderId = tostring(game:GetService("Players").LocalPlayer.UserId) .. "-" .. tostring(seq),
			shipId = "C02",
			issuedAt = now(),
			kind = "SetRoute",
			speed = "Flank",
			waypoints = { mission.zones.ALPHA.center },
		})
	end
	if not route then
		return
	end
	local points = table.clone(route)
	table.remove(points, 1)
	seq += 1
	local id = tostring(game:GetService("Players").LocalPlayer.UserId) .. "-" .. tostring(seq)
	pending[id] = now()
	remotes.Order:FireServer({
		v = v,
		orderId = id,
		shipId = "M08",
		issuedAt = now(),
		kind = "SetRoute",
		speed = "Cruise",
		waypoints = points,
	})
end)
remotes.OrderResult.OnClientEvent:Connect(function(r)
	if pending[r.orderId] then
		print("[RouteTrace] result", r.code, now() - pending[r.orderId], r.routeVersion)
		pending[r.orderId] = nil
	end
end)
remotes.MissionEvent.OnClientEvent:Connect(function(msg)
	if msg.kind == "MissionEnded" then
		print("[Mission]", msg.data.result, msg.data.reason, msg.data.score.BLUE, msg.data.score.RED)
	elseif msg.kind == "StraitClosing" then
		print("[Closing]", msg.data.secondsLeft)
	end
end)
local codec = require(storage.Shared.Sim.Snapshot)
local lastProgress = -1
remotes.StateSnapshot.OnClientEvent:Connect(function(bytes)
	for _, s in codec.unpack(bytes).ships do
		if s.id == "M08" and math.floor(s.routeProgress * 20) > lastProgress then
			lastProgress = math.floor(s.routeProgress * 20)
			print("[RouteTrace] M08", s.routeVersion, s.heading_deg, s.routeProgress)
		end
	end
end)
local echo = storage:WaitForChild("ClockProbe")
local offsets = {}
for i = 1, 21 do
	local start = now()
	local server = echo:InvokeServer()
	offsets[i] = math.abs(server - (start + now()) / 2) * 1000
	task.wait(0.2)
end
table.sort(offsets)
print("[T-01] median absolute clock offset ms", offsets[11])
