--!strict
-- P-003 proposes hp, fires and pose biases. No combat dependency in 0.1.
-- Keep tentative bit ordering and per-mount aim here until C1 publishes them.
local Adapter = {}
local bits = { BOW = 1, MID = 2, STERN = 4, SUPER = 8 }
local function finite(n: any, otherwise: number): number
	return if type(n) == "number" and math.abs(n) < math.huge then n else otherwise
end

function Adapter.read(state: any, spec: any)
	local v = if type(state.visual) == "table" then state.visual else state
	local mask = finite(v.fires or state.fires, 0)
	local hp = finite(v.hp or state.hp, spec.hp)
	local mounts = v.mounts or state.mounts
	return {
		mounts = if type(mounts) == "table" then mounts else nil,
		damage = 1 - math.clamp(hp / spec.hp, 0, 1),
		fires = if mask >= 0 and mask <= 15 and mask % 1 == 0 then mask else 0,
		roll_bias_deg = finite(v.roll_bias_deg or state.roll_bias_deg, 0),
		pitch_bias_deg = finite(v.pitch_bias_deg or state.pitch_bias_deg, 0),
	}
end
function Adapter.burning(visual: any, section: string): boolean
	return bit32.band(visual.fires, bits[section] or 0) ~= 0
end
function Adapter.angles(visual: any, spec: any): (number, number)
	local target = visual.mounts and visual.mounts[spec.id]
	if type(target) ~= "table" then
		target = {}
	end
	local rest = spec.restYaw_deg
	local raw = finite(target.yaw_deg, rest)
	local center = (spec.arc[1] + spec.arc[2]) * 0.5
	local wrapped = center + ((raw - center + 180) % 360) - 180
	return math.clamp(wrapped, spec.arc[1], spec.arc[2]),
		math.clamp(finite(target.pitch_deg, 0), spec.elev[1], spec.elev[2])
end
-- ShipPhysics owns pose biases. Passing them through on a private copy
-- avoids mutating a store entry or rolling the visual a second time.
function Adapter.planar(planar: any, visual: any)
	if visual.roll_bias_deg == 0 and visual.pitch_bias_deg == 0 then
		return planar
	end
	local input = table.clone(planar)
	input.roll_bias_deg = visual.roll_bias_deg
	input.pitch_bias_deg = visual.pitch_bias_deg
	return input
end
function Adapter.stripe(team: string, config: any, default: any)
	local colors = config and config.stripeColors
	return if type(colors) == "table" and colors[team] then colors[team] else default
end
return table.freeze(Adapter)
