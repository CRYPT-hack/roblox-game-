--!strict
local storage = game:GetService("ReplicatedStorage")
local contracts = storage:WaitForChild("Shared"):WaitForChild("Contracts")
local definitions = require(contracts:WaitForChild("Remotes"))
local version = require(contracts:WaitForChild("Version"))

-- Publish the complete folder together. There is no simulation or order
-- processing on this server in M0.
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for name, className in definitions do
	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = storage
print("TideWatch server v" .. version.CONTRACT_VERSION)
