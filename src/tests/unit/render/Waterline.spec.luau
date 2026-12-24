local Rings = require("../../../client/App/Ocean/Rings")
local Policy = require("../../../client/App/Ships/VisualPolicy")
local wave = require("../../../shared/Ocean/WaveField")
local profiles = require("../../../shared/ShipPhysics/HullProfiles")
local E = require("../_lib/Expect")

-- A constant nonzero offset isolates the exact interpolation of the fade,
-- including non-vertex locations, corner diagonals and both stitched joins.
local raised = {
	sampleGrid = function(_, _, _, nx, nz, _, params, out)
		for i = 1, nx * nz do
			out[i] = params.seaLevelY + 8
		end
	end,
}
local points = {
	{ 0, 0 },
	{ 192, -12 },
	{ 192.125, 42 },
	{ -379, 384.5 },
	{ 600, -700 },
	{ 896, 896 },
	{ -900, 896 },
	{ 904, 911 },
	{ -923, -911 },
	{ 918, -920 },
	{ -908, 912 },
	{ 927, 40 },
	{ 928, -4 },
	{ 932, -923 },
	{ -944, 946 },
	{ 955, 1 },
	{ -959, -958 },
	{ 960, -327 },
	{ 0, -961 },
	{ 2000, 0 },
}
return {
	["twenty fade probes agree with rendered triangle heights at all zooms"] = function()
		local layout = Rings.cameraLayout()
		for _, scale in { 1, 2, 4 } do
			Rings.rescale(layout, scale)
			Rings.sample(layout, 0, 0, 0, { seaLevelY = 5 }, raised)
			for _, point in points do
				local x, z = point[1] * scale, point[2] * scale
				local expected = math.clamp((960 - math.max(math.abs(point[1]), math.abs(point[2]))) / 64, 0, 1)
				E.near(Rings.blendAt(layout, x, z), expected, 1e-10)
				E.near(Rings.renderedHeight(layout, x, z, 5), 5 + 8 * expected, 1e-9)
			end
			for _, tri in layout.triangles do
				local a, b, c = layout.vertices[tri[1]], layout.vertices[tri[2]], layout.vertices[tri[3]]
				local actual = Rings.renderedHeight(layout, (a.x + b.x + c.x) / 3, (a.z + b.z + c.z) / 3, 5)
				E.near(actual, (a.y + b.y + c.y) / 3, 1e-8)
			end
		end
	end,
	["zoom cutoffs rescale in place and preserve indexes"] = function()
		local layout = Rings.cameraLayout()
		local p, tri, heights = layout.vertices[1], layout.triangles[1], layout.grids[1].heights
		for _, pair in
			{
				{ 250, 1 },
				{ 800, 1 },
				{ 800.01, 2 },
				{ 1200, 2 },
				{ 1600, 2 },
				{ 1600.01, 4 },
				{ 3000, 4 },
				{ 8000, 4 },
				{ 799, 1 },
			}
		do
			local scale = Rings.scaleFor(pair[1])
			E.eq(scale, pair[2])
			local before = layout.scale
			E.eq(Rings.rescale(layout, scale), before ~= scale)
			E.eq(Rings.rescale(layout, scale), false)
			E.eq(p, layout.vertices[1])
			E.eq(tri, layout.triangles[1])
			E.eq(heights, layout.grids[1].heights)
			E.eq(p.x, -192 * scale)
			for k, step in { 8, 16, 32 } do
				E.eq(layout.grids[k].step, step * scale)
			end
			E.eq(layout.grids[3].half, 960 * scale)
			E.eq(Rings.blendAt(layout, 2000, 0), if scale == 4 then 1 else 0)
		end
	end,
	["pose blends about resting draft without writing the simulation"] = function()
		local layout = Rings.cameraLayout()
		local pose = table.freeze({ y = -9, pitch_deg = 5, roll_deg = -13 })
		for _, pair in { { 0, 1 }, { 700, 1 }, { 928, 0.5 }, { 960, 0 }, { 2000, 0 } } do
			local fade = Rings.blendAt(layout, pair[1], 0)
			local y, pitch, roll = Policy.drawPose(pose, 2, 16, fade)
			E.eq(y + 14, 5 * pair[2])
			E.eq(pitch, 5 * pair[2])
			E.eq(roll, -13 * pair[2])
		end
	end,
	["six waterline points on a moving broadside swell at three offsets"] = function()
		local layout = Rings.cameraLayout()
		local profile = profiles.get("HULL_84")
		local params = wave.TEST_SINE
		local trials = { { x = 0, errors = {} }, { x = 700, errors = {} }, { x = 2000, errors = {} } }
		-- The C2 flat pose has no storm response yet. This independent curved
		-- wave fixture uses the center height and tangent as a rigid test pose.
		for tick = 0, 599 do
			local t = tick / 10
			Rings.sample(layout, 0, 0, t, params, wave)
			for _, trial in trials do
				local x = trial.x
				local elevation, nx, ny = wave.sample(x, 0, t, params)
				local pose = { y = elevation - profile.draft, roll_deg = math.deg(math.atan2(nx, ny)), pitch_deg = 0 }
				local y, _, roll = Policy.drawPose(pose, 0, profile.draft, Rings.blendAt(layout, x, 0))
				local a = math.rad(roll)
				for _, s in profile.samplePoints do
					local px = x + s.starboard * math.cos(a) + profile.draft * math.sin(a)
					local py = y - s.starboard * math.sin(a) + profile.draft * math.cos(a)
					local sea = Rings.renderedHeight(layout, px, -s.forward, 0)
					table.insert(trial.errors, math.abs(sea - py))
				end
			end
		end
		for _, trial in trials do
			local errors = trial.errors
			table.sort(errors)
			local p95 = errors[math.ceil(#errors * 0.95)]
			print(
				string.format("Fixture waterline x=%d n=%d p95=%.5f max=%.5f", trial.x, #errors, p95, errors[#errors])
			)
			E.eq(#errors, 3600)
			E.truthy(p95 <= 0.5 and errors[#errors] <= 1.5)
		end
	end,
}
