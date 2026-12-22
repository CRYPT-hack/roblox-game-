local PlaceholderHull = {}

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
	local hull = block(model, "Hull", Vector3.new(beam, height, length), Vector3.zero, Color3.fromRGB(119, 133, 141))
	hull.PivotOffset = CFrame.new(0, -height / 2, 0)
	model.PrimaryPart = hull
	block(
		model,
		"Bridge",
		Vector3.new(beam * 0.72, height * 0.85, length * 0.18),
		Vector3.new(0, height * 0.925, length * 0.19),
		Color3.fromRGB(201, 211, 213)
	)
	block(
		model,
		"Bow",
		Vector3.new(beam * 0.88, 2, length * 0.045),
		Vector3.new(0, height * 0.5 + 1, -length * 0.465),
		Color3.fromRGB(218, 62, 48)
	)
	return model, length
end

PlaceholderHull.block = block
return PlaceholderHull
