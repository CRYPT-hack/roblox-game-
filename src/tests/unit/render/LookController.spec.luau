--!strict
local P = require("../../../client/App/Render/Presets")
local E = require("../_lib/Expect")
return {
	["weather and clock select the grade"] = function()
		E.eq(P.choose(0.15, nil, nil), "Overcast")
		E.eq(P.choose(0.64, 6, nil), "Dawn")
		E.eq(P.choose(0.65, 6, nil), "Storm")
		E.eq(P.choose(0.95, 22, nil), "Night")
		E.eq(P.choose(0.95, 22, "Overcast"), "Overcast")
		E.eq(P.choose(0.95, nil, "bogus"), "Storm")
		E.eq(P.clockDelta(23, 1), 2)
		E.eq(P.clockDelta(1, 23), -2)
	end,
}
