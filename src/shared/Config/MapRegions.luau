--!strict
return table.freeze({
	bounds = { minX = -5357, maxX = 5357, minZ = -4643, maxZ = 4643 },
	islands = {
		{ name = "Gull Rock", center = { x = -700, z = 0 }, radius = 450 },
		{ name = "Kessel Isle", center = { x = 900, z = 200 }, radius = 600 },
	},
	-- Inside when x < maxX and abs(z) < maxAbsZ. Distances in studs.
	leeShelter = { maxX = -1100, maxAbsZ = 2600, blend = 300, exposure = 0.35 },
})
