local PlaceholderHull = {}

-- Tidewatch M0 placeholder palette: navy #1E2F4A hull, white bridge, amber bow marker.
local HULL_NAVY = Color3.fromRGB(30, 47, 74)
local BRIDGE_WHITE = Color3.fromRGB(255, 255, 255)
local BOW_AMBER = Color3.fromRGB(245, 166, 35)

local function block(model, name, size, offset, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = CFrame.new(offset)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Parent = model
	return part
end

function PlaceholderHull.create(id, profile)
	local courier = profile.id == "HULL_40"
	local length, beam, height = math.round(profile.length), profile.beam, if courier then 14 else 30
	local model = Instance.new("Model")
	model.Name = tostring(id)
	-- Seakeeping supplies the keel height. Rotate and translate about the keel.
	local hull = block(model, "Hull", Vector3.new(beam, height, length), Vector3.zero, HULL_NAVY)
	hull.PivotOffset = CFrame.new(0, -height / 2, 0)
	model.PrimaryPart = hull
	block(
		model,
		"Bridge",
		Vector3.new(beam * 0.72, height * 0.85, length * 0.18),
		Vector3.new(0, height * 0.925, length * 0.19),
		BRIDGE_WHITE
	)
	block(
		model,
		"Bow",
		Vector3.new(beam * 0.88, 2, length * 0.045),
		Vector3.new(0, height * 0.5 + 1, -length * 0.465),
		BOW_AMBER
	)
	return model, length
end

return PlaceholderHull
