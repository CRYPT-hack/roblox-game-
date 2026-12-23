--!strict
-- Shot scatter. Each shell lands on an ellipse around the aim point:
-- sigmaAlong (down-range) > sigmaCross, both growing linearly with range.
-- Applied as angular perturbations of the muzzle so the shell still flies
-- through Ballistics and the hit is found by the normal impact test.
local Rng = require("./Rng")

export type Spread = { along0: number, alongPerStud: number, cross0: number, crossPerStud: number }
export type Modifiers = {
	ownSpeedFrac: number?, -- |u| / max speed, 0..1
	turnFrac: number?, -- |yaw rate| / max yaw rate, 0..1
	crew: number?, -- 1 normal, 1.3 bridge disabled
	rangingSalvos: number?, -- consecutive salvos at the same target
}

local Dispersion = {}

-- Multiplier on both sigmas. Moving and turning spoil the aim; repeated
-- salvos at one target "range in" down to 0.7x after three salvos.
function Dispersion.modifier(m: Modifiers?): number
	local mm = m or {}
	local speed = math.clamp(mm.ownSpeedFrac or 0, 0, 1)
	local turn = math.clamp(mm.turnFrac or 0, 0, 1)
	local ranging = math.clamp(mm.rangingSalvos or 0, 0, 3)
	return (1 + 0.6 * speed) * (1 + 0.8 * turn) * (mm.crew or 1) * (1 - 0.1 * ranging)
end

function Dispersion.sigmas(spread: Spread, range: number, m: Modifiers?): (number, number)
	local k = Dispersion.modifier(m)
	return (spread.along0 + spread.alongPerStud * range) * k, (spread.cross0 + spread.crossPerStud * range) * k
end

-- Ground-plane offsets (studs) for one shell: along, cross.
function Dispersion.sample(rng: Rng.Rng, sigmaAlong: number, sigmaCross: number): (number, number)
	return Rng.gaussian(rng) * sigmaAlong, Rng.gaussian(rng) * sigmaCross
end

-- Turn ground offsets into muzzle changes. dRangeDElev is the slope of
-- range against elevation (studs per radian) from the firing solution.
function Dispersion.perturb(
	heading_deg: number,
	elev: number,
	range: number,
	dRangeDElev: number,
	sigmaAlong: number,
	sigmaCross: number,
	rng: Rng.Rng
): (number, number)
	local along, cross = Dispersion.sample(rng, sigmaAlong, sigmaCross)
	local dElev = if dRangeDElev ~= 0 then along / dRangeDElev else 0
	local dHeading = math.deg(math.atan(cross / math.max(range, 1)))
	return (heading_deg + dHeading) % 360, elev + dElev
end

-- erf by Abramowitz & Stegun 7.1.26 (|error| < 1.5e-7). Luau has no math.erf.
function Dispersion.erf(x: number): number
	local s = if x < 0 then -1 else 1
	local ax = math.abs(x)
	local t = 1 / (1 + 0.3275911 * ax)
	local y = 1
		- (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592)
			* t
			* math.exp(-ax * ax)
	return s * y
end

local function phi(x: number): number
	return 0.5 * (1 + Dispersion.erf(x / math.sqrt(2)))
end

-- Probability that one shell hits a stationary hull, aiming at the centre of
-- the vulnerable window. The window along the line of fire includes the
-- "danger space": a falling shell meets the near side up to
-- freeboard / tan(fall angle) beyond the near edge.
-- aspect: "broadside" (hull length across the line of fire) or "bow".
function Dispersion.hitProbability(
	length: number,
	beam: number,
	freeboard: number,
	fall_deg: number,
	sigmaAlong: number,
	sigmaCross: number,
	aspect: "broadside" | "bow"
): number
	local across, depth = length, beam
	if aspect == "bow" then
		across, depth = beam, length
	end
	local danger = freeboard / math.tan(math.rad(math.max(fall_deg, 0.5)))
	local lo, hi = -depth / 2, math.max(depth / 2, -depth / 2 + danger)
	local c = (lo + hi) / 2
	local pCross = 2 * phi(across / 2 / sigmaCross) - 1
	local pAlong = phi((hi - c) / sigmaAlong) - phi((lo - c) / sigmaAlong)
	return pCross * pAlong
end

return table.freeze(Dispersion)
