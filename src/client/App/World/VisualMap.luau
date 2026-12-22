--!strict
-- Convert only display labels and geometry. Keep the mission and regions read-only.
return function(regions: any, mission: any)
	local b = regions.bounds
	return {
		bounds = b,
		width = b.maxX - b.minX,
		depth = b.maxZ - b.minZ,
		islands = regions.islands,
		places = {
			{ name = "Fork Buoy", center = mission.spawns.M08.pos },
			{ name = "Lee", center = mission.routes.LEE[2] },
			{ name = "Halden Port", center = mission.zones.PORT.center, radius = mission.zones.PORT.radius },
			{ name = "Relay Alpha", center = mission.zones.ALPHA.center, radius = mission.zones.ALPHA.radius },
			{ name = "Relay Bravo", center = mission.zones.BRAVO.center, radius = mission.zones.BRAVO.radius },
		},
	}
end
