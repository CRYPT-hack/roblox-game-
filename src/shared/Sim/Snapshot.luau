--!strict
local Types = require("../Contracts/Types")

local function identity(snapshot: Types.StateSnapshot): Types.StateSnapshot
	return snapshot
end

return table.freeze({ encode = identity, decode = identity })
