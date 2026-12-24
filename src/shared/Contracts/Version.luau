--!strict
local Version = { CONTRACT_VERSION = "0.2.0" }

function Version.isCompatible(v: unknown): boolean
	if type(v) ~= "string" then
		return false
	end
	local patch = string.match(v, "^0%.2%.(%d+)$")
	return patch ~= nil and (patch == "0" or string.sub(patch, 1, 1) ~= "0")
end

return table.freeze(Version)
