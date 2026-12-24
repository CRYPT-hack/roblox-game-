local E = require("../_lib/Expect")
local Pattern = require("../../../client/App/Fx/WeatherPattern")
local Wake = require("../../../client/App/Fx/Wake")
local Textures = require("../../../client/App/Fx/Textures")
local Budget = require("../../../client/App/Render/Budget")
local Quality = require("../../../client/App/Render/Quality")
return {
	["V-03 stern origin, Kelvin half-angle and turn memory 0.5 to 2 seconds"] = function()
		for _, power in { 0, 0.05, 0.25, 0.55, 0.8, 1 } do
			local speed = 50 * power
			local life, fraction, width = Wake.shape(50, speed, power)
			E.truthy(life >= 0.5 and life <= 2)
			E.near(fraction * width, 22.5, 1e-6)
			if speed > 0 then
				local angle = math.deg(math.atan((width - 22.5) / (speed * life)))
				E.near(angle, 19.47, 0.01)
			end
		end
		local bytes = Textures.pixels("Wake", 64)
		local function sum(row)
			local alpha = 0
			for i = 0, 63 do
				alpha += buffer.readu8(bytes, 4 * (row * 64 + i) + 3)
			end
			return alpha
		end
		for _, row in { 6, 32, 57 } do
			E.truthy(sum(row) > sum(18))
		end
	end,
	["V-03 wake slots renew by tier across 12 ships"] = function()
		local b = Budget.new()
		for _, q in { 4, 3, 2, 1, 3 } do
			b.beginFrame(q)
			local count = 0
			for _ = 1, 12 do
				local rig = { trail = {}, wash = {}, spray = {}, power = 1 }
				Wake.update(b, rig, 50, 1, q)
				if rig.trail.Enabled then
					count += 1
				else
					E.eq(rig.wash.Rate, 0)
				end
			end
			E.eq(count, math.min(Quality.budgets[q].wake, 12))
		end
	end,
	["storm pulse, splash distance, clear weather and mobile rates"] = function()
		for q = 1, 4 do
			local rain, splash, fog, light = Pattern.values({ intensity = 0 }, 23, q, 250)
			E.eq(rain + splash + fog + light, 0)
			local storm = table.freeze({ intensity = 1, rain = 1, visibility = 0.2 })
			rain, splash, fog, light = Pattern.values(storm, 46, q, 250)
			E.truthy(rain > 0 and rain <= 100 and splash > 0 and fog > 0)
			E.eq(light, 1)
			local _, far, _, night = Pattern.values(storm, 46.4, q, 3000)
			E.eq(far + night, 0)
		end
	end,
}
