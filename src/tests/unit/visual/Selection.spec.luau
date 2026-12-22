--!strict
local Selection = require("../../../client/App/Selection/Selection")
local Expect = require("../_lib/Expect")

return {
	["store order selects C02 then M08 independently of models"] = function()
		local ids = { "C02", "M08" }
		local selection = Selection.new({
			getShipIds = function()
				return ids
			end,
		})
		Expect.eq(selection.selectedShipId, "M08")
		local seen = {}
		local connection = selection.Changed:Connect(function(id)
			table.insert(seen, id)
		end)
		selection:selectIndex(1)
		selection:selectIndex(1)
		selection:selectIndex(9)
		selection:refresh(ids)
		Expect.eq(selection.selectedShipId, "C02")
		Expect.eq(#seen, 1)
		selection:selectIndex(2)
		Expect.eq(seen[2], "M08")
		connection:Disconnect()
		selection:refresh({ "C02" })
		Expect.eq(selection.selectedShipId, "C02")
		Expect.eq(#seen, 2)
		selection:refresh({})
		Expect.eq(selection.selectedShipId, nil)
	end,
}
