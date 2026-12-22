--!strict
-- Selection survives camera changes and never depends on a rendered model.
local Signal = require("../../Net/Signal")

local function new(store: any)
	local changed = Signal.new()
	local selection = {
		selectedShipId = nil :: string?,
		Changed = {
			Connect = function(_, callback: (string?) -> ())
				return changed:Connect(callback)
			end,
		},
	}
	local function set(id: string?)
		if id ~= selection.selectedShipId then
			selection.selectedShipId = id
			changed:Fire(id)
		end
	end
	function selection:selectIndex(index: number)
		local id = store:getShipIds()[index]
		if id then
			set(id)
		end
	end
	function selection:refresh(ids: { string })
		local current = selection.selectedShipId
		if not current or not table.find(ids, current) then
			-- Follow the support ship on initial entry, preserving store order for keys.
			set(if table.find(ids, "M08") then "M08" else ids[1])
		end
	end
	selection:refresh(store:getShipIds())
	return selection
end

return { new = new }
