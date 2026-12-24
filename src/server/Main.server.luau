--!strict
local storage = game:GetService("ReplicatedStorage")
local contracts = storage:WaitForChild("Shared"):WaitForChild("Contracts")
local definitions = require(contracts:WaitForChild("Remotes"))
local version = require(contracts:WaitForChild("Version"))

-- Bind all handlers before publishing the folder.
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for name, className in definitions do
	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = remotes
end
if script.Parent:GetAttribute("RunSimulation") then
	require(script.Parent.Core.Server).start(storage, remotes)
end
remotes.Parent = storage
print("TideWatch server v" .. version.CONTRACT_VERSION)
