--!strict
local storage = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local runService = game:GetService("RunService")
local root = script.Parent
local net = root:WaitForChild("Net")
local shared = storage:WaitForChild("Shared")
local declarations = shared:WaitForChild("Contracts")
local config = shared:WaitForChild("Config")
local sim = shared:WaitForChild("Sim")
local contracts = {
	Version = require(declarations:WaitForChild("Version")),
	Types = require(declarations:WaitForChild("Types")),
	Units = require(declarations:WaitForChild("Units")),
	Errors = require(declarations:WaitForChild("Errors")),
	Remotes = require(declarations:WaitForChild("Remotes")),
	SampleData = require(declarations:WaitForChild("SampleData")),
}
local tuning = require(config:WaitForChild("Tuning"))
local version = contracts.Version.CONTRACT_VERSION
local function now(): number
	return workspace:GetServerTimeNow()
end

local function startNet()
	local userId = players.LocalPlayer.UserId
	if root:GetAttribute("UseFakeFeed") ~= false then
		local feed = require(net:WaitForChild("FakeStateFeed"))
		local store, orders, advance = feed.new({
			version = version,
			tuning = tuning,
			units = contracts.Units,
			flags = contracts.Types.Flags,
			calm = contracts.SampleData.calm,
			mission = require(config:WaitForChild("Missions"):WaitForChild("STRAIT_01")),
			classes = require(config:WaitForChild("ShipClasses")),
			map = require(config:WaitForChild("MapRegions")),
			route = require(sim:WaitForChild("RouteMath")),
			schema = require(sim:WaitForChild("OrderSchema")),
		}, now, userId)
		runService.Heartbeat:Connect(advance)
		print("TideWatch client v" .. version .. " (FakeStateFeed)")
		return store, orders
	end

	local snapshot = require(sim:WaitForChild("Snapshot"))
	local store = require(net:WaitForChild("ClientStateStore")).new(now, tuning, contracts.SampleData.calm, version)
	local remotes = storage:WaitForChild("Remotes")
	local order = remotes:WaitForChild("Order") :: RemoteEvent
	local orders = require(net:WaitForChild("OrderClient")).new(version, now, userId, function(message)
		order:FireServer(message)
	end)
	local function listen(name: string, handler: (any) -> ())
		local remote = remotes:WaitForChild(name) :: RemoteEvent | UnreliableRemoteEvent
		remote.OnClientEvent:Connect(handler)
	end
	listen("StateSnapshot", function(data)
		store:pushSnapshot(snapshot.unpack(data))
	end)
	listen("RouteChanged", function(data)
		store:pushRoute(data)
	end)
	listen("WeatherChanged", function(data)
		store:pushWeather(data)
	end)
	listen("MissionEvent", function(data)
		store:pushMission(data)
	end)
	listen("OrderResult", function(data)
		orders:receive(data)
	end)
	local full = remotes:WaitForChild("GetFullState") :: RemoteFunction
	task.spawn(function()
		for _ = 1, 3 do
			local ok, state = pcall(function()
				return full:InvokeServer()
			end)
			if ok and state then
				store:hydrate(state)
				return
			end
			task.wait(1.1)
		end
		warn("WARN TideWatch initial sync failed")
	end)
	print("TideWatch client v" .. version .. " (authoritative simulation)")
	return store, orders
end

local store, orderClient = startNet()
local deps = { store = store, orderClient = orderClient, contracts = contracts }
local function startOptional(label: string, module: Instance?)
	if not module or not module:IsA("ModuleScript") then
		warn("WARN TideWatch missing " .. label)
		return
	end
	local ok, err = pcall(function()
		require(module).start(deps)
	end)
	if not ok then
		warn("WARN TideWatch " .. label .. " failed: " .. tostring(err))
	end
end

for _, pair in
	{
		{ "Ocean", "WaveField" },
		{ "Ocean", "WeatherWaves" },
		{ "ShipPhysics", "ShipDynamics" },
		{ "ShipPhysics", "Autopilot" },
		{ "ShipPhysics", "Seakeeping" },
		{ "ShipPhysics", "HullProfiles" },
	}
do
	local folder = shared:FindFirstChild(pair[1])
	if not folder or not folder:FindFirstChild(pair[2]) then
		warn("WARN TideWatch missing " .. pair[1] .. "." .. pair[2])
	end
end
local app = root:FindFirstChild("App")
startOptional("App.ClientApp", app and app:FindFirstChild("ClientApp"))
if root:GetAttribute("DebugPhysics") == true then
	local debugModule = root:FindFirstChild("PhysicsDebug")
	if debugModule and debugModule:IsA("Folder") then
		debugModule = debugModule:FindFirstChild("PhysicsDebug")
	end
	startOptional("PhysicsDebug", debugModule)
end
