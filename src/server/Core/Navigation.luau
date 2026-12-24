local Navigation = {}
function Navigation.new(map)
	local blockers = Instance.new("Folder")
	blockers.Name = "NavBlockers"
	blockers.Parent = workspace
	local ships = Instance.new("Folder")
	ships.Name = "Ships"
	ships.Parent = workspace
	local function part(name, size, cf, parent)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = true
		p.Transparency = 1
		p.Parent = parent
		return p
	end
	for _, island in map.islands do
		local diameter = 2 * island.radius
		local center = island.center
		local block = part(
			island.name,
			Vector3.new(120, diameter, diameter),
			CFrame.new(center.x, 0, center.z) * CFrame.Angles(0, 0, math.pi / 2),
			blockers
		)
		block.Shape = Enum.PartType.Cylinder
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { blockers }
	params.MaxParts = 1
	local hulls = {}
	return function(s)
		local hull = hulls[s.id]
		if not hull then
			local model = Instance.new("Model")
			model.Name = s.id
			model.Parent = ships
			hull = part("CollisionHull", Vector3.new(s.profile.beam, 12, s.profile.length), CFrame.identity, model)
			hulls[s.id] = hull
		end
		local p = s.planar
		hull:PivotTo(CFrame.new(p.x, 0, p.z) * CFrame.Angles(0, -math.rad(p.heading_deg), 0))
		return #workspace:GetPartsInPart(hull, params) > 0
	end
end
return Navigation
