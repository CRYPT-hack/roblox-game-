--!strict
local Expect = require("../_lib/Expect")
local Route = require("../../../shared/Sim/RouteMath")
local a, w, b = { x = 0, z = 3214.3 }, { x = -1931.5, z = 0 }, { x = 0, z = -3214.3 }
local gull = { center = { x = -700, z = 0 }, radius = 450 }
local map = { islands = { gull, { center = { x = 900, z = 200 }, radius = 600 } } }

return {
	["Lee midpoint and bounded progress"] = function()
		local lee = { a, w, b }
		Expect.near(Route.progress(w, lee, 2), 0.5, 0.001)
		Expect.near(Route.progress(w, lee, 3), 0.5, 0.001)
		Expect.near(Route.progress({ x = 0, z = 0 }, { a, b }, 2), 0.5, 0.001)
		Expect.eq(Route.progress(a, { a, a }, 2), 0)
		Expect.eq(Route.progress({ x = 0, z = -9000 }, { a, b }, 2), 1)
		Expect.eq(Route.progress({ x = 0, z = 9000 }, { a, b }, 2), 0)
	end,
	["segments respect Gull Rock and Kessel Isle"] = function()
		Expect.eq(Route.legClear(w, { x = 0, z = 0 }, map, 150), false)
		Expect.eq(Route.legClear(gull.center, gull.center, map, 0), false)
		Expect.truthy(Route.legClear(a, a, map, 150))
		Expect.truthy(Route.legClear(a, b, map, 150))
		Expect.truthy(Route.legClear(a, w, map, 150))
		Expect.truthy(Route.legClear(w, b, map, 150))
		Expect.eq(Route.legClear(a, b, map, 251), false)
	end,
}
