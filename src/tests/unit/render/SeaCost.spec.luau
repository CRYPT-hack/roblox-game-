local R = require("../../../client/App/Ocean/Rings")
local Q = require("../../../client/App/Render/Quality")
local Clock = require("../../../client/App/Ocean/SeaClock")
local W = require("../../../shared/Ocean/WaveField")
local E = require("../_lib/Expect")
return {
	["default Medium respects manual Low"] = function()
		E.eq(Q.limit(Q.startLevel("Automatic")), 2)
		E.eq(Q.limit(Q.startLevel("QualityLevel1")), 1)
	end,
	["rendered sea timestamps held between 30 Hz and 20 Hz draws"] = function()
		for _, q in { 1, 2, 3, 4 } do
			local clock, changes = {}, 0
			for i = 0, 599 do
				local before = clock.time
				local t = 1789000000 + i / 60
				local now = Clock.sample(clock, t, q)
				if before ~= now then
					changes += 1
				end
				E.truthy(t - now < 1 / (if q == 1 then 20 else 30))
			end
			E.eq(changes, if q == 1 then 200 else 300)
		end
	end,
	["skip obscured grid points and retain exact samples even on reduced outer ring"] = function()
		for _, margin in { 6, 0 } do
			local layout = R.new(48, margin)
			local n = 0
			R.sample(layout, 32, -32, 6, W.TEST_SINE, {
				sampleGrid = function(x, z, s, w, h, ...)
					n += w * h
					W.sampleGrid(x, z, s, w, h, ...)
				end,
			})
			for _, v in layout.vertices do
				E.eq(layout.grids[v.layer].heights[v.sample], W.heightAt(32 + v.x, -32 + v.z, 6, W.TEST_SINE))
			end
			E.eq(n, 2 * 49 ^ 2 + (49 + 2 * margin) ^ 2 - 2 * 23 ^ 2)
			print("sea sample count", margin, n)
		end
	end,
}
