local Look = require("../../../client/App/VFX/Look")
return {
	["glints fade across quality boundaries"] = function()
		local p, off = Look.glint(0, 33, 1)
		local _, faint = Look.glint(0, 33, 1 + 1 / 64)
		local _, full = Look.glint(0, 33, 2)
		assert(p >= 0 and p < 1 and off == 0 and faint == full * 0.5 and full > 0 and full <= 1)
	end,
	["quality caps and hysteresis"] = function()
		for i, n in { 1, 1, 2, 2, 2, 3, 3, 3, 4, 4 } do
			assert(Look.limit("QualityLevel" .. i) == n)
		end
		assert(Look.limit("Automatic") == 3 and Look.limit("unavailable") == 3)
		assert(Look.adapt(4, 4, 0.025) == 3 and Look.adapt(1, 4, 0.1) == 1)
		assert(Look.adapt(2, 4, 0.018) == 2 and Look.adapt(2, 4, 0.016) == 3 and Look.adapt(3, 1, 0.016) == 1)
	end,
	["coast, crests and grazing angle"] = function()
		local deep, calm = Look.water(0, 0, 500, 0)
		local coast, surf = Look.water(0, 0, 0, 1)
		local trough, crest = Look.water(-20, 4, 500, 1)
		assert(deep == 0 and calm == 0 and coast > deep and surf == 1 and trough > deep and crest == 1)
		assert(Look.water(-100, 0, 0, 1) == 1 and Look.water(100, 0, 0, 1) == 0)
	end,
	["stable fleet paint and bounded propulsion"] = function()
		assert(Look.finish("M08") == Look.finish("M08") and Look.finish("M08") ~= Look.finish("C02"))
		assert(Look.power(-5, 10) == 0.5 and Look.power(0, 10) == 0 and Look.power(40, 10) == 1)
	end,
}
