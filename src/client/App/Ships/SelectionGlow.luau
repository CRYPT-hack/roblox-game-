local Pool = require("../Render/Pool")
local Budget = require("../Render/Budget")
local Glow = {}
local selected, hovered, owner
local function make(name, color)
	local rim, pool = Pool.instance("Highlight", name)
	rim.Name = name
	rim.Enabled = false
	rim.FillTransparency = 1
	rim.OutlineColor = color
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Parent = owner.folder
	return { rim = rim, pool = pool }
end
function Glow.start(renderer)
	owner = renderer
	selected = make("TidewatchSelected", Color3.fromRGB(253, 246, 190))
	hovered = make("TidewatchHovered", Color3.fromRGB(161, 226, 253))
end
local function bind(slot, model)
	local rim = slot.rim
	if rim.Adornee ~= model then
		rim.Adornee = model
	end
	Budget.enable("highlight", rim, model ~= nil)
end
function Glow.update(ship)
	if not owner then
		return
	end
	local hover = owner.ships[owner.hoveredId or workspace:GetAttribute("TidewatchHover") or ""]
	bind(selected, ship and ship.model)
	bind(hovered, if hover and hover ~= ship then hover.model else nil)
end
function Glow.stop()
	if owner then
		selected.pool:release(selected.rim)
		hovered.pool:release(hovered.rim)
		owner = nil
	end
end
return Glow
