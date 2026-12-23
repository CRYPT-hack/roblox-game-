--!strict
-- Damage model: hull HP, modules, armour zones, penetration and
-- ricochet, fires and flooding, list/trim from flood water, sinking.
-- Stylised and original; numbers live in WeaponCatalog.
local Rng = require("./Rng")

export type V3 = { x: number, y: number, z: number }
export type Zone = "BOW" | "MID" | "STERN" | "SUPER"
export type Outcome = "RICOCHET" | "PENETRATE" | "SHATTER"
export type Archetype = {
	id: string,
	hp: number,
	length: number, -- studs
	beam: number,
	freeboard: number, -- waterline to main deck
	superHeight: number, -- top of superstructure above waterline
	displacement_t: number,
	gm: number, -- metacentric height, studs
	gml: number, -- longitudinal metacentric height, studs
	armour: { [string]: number }, -- "BOW_SIDE", "MID_DECK", "SUPER", "TURRET" ... armour units
	modules: { [string]: { hp: number, zone: Zone } },
}
export type Compartment = {
	section: number,
	side: number,
	x: number,
	y: number,
	capacity_t: number,
	water_t: number,
	breach_tps: number,
}
export type ShipCombat = {
	archetype: Archetype,
	hp: number,
	modules: { [string]: { hp: number, maxHp: number, disabledUntil: number?, zone: Zone } },
	fires: { [Zone]: number }, -- seconds left
	compartments: { Compartment },
	dcReadyAt: number, -- damage control cooldown (serverTime)
	pumpsUntil: number,
	sinking: boolean,
	sinkStartedAt: number?,
}

local Damage = {}
Damage.SECTIONS = 6
Damage.COMPARTMENT_FRACTION = 0.05 -- of displacement, per compartment (12 total)
Damage.RESERVE_FRACTION = 0.35 -- flood water above this share of displacement sinks the ship
Damage.RICOCHET_START_DEG = 45
Damage.RICOCHET_ALWAYS_DEG = 60
Damage.SHATTER_FRACTION = 0.25
Damage.FIRE_DPS_FRACTION = 0.003 -- of max HP per second per burning zone
Damage.FIRE_DURATION_S = 40
Damage.FLOOD_DPS_FRACTION = 0.002 -- while any breach is open
Damage.DC_COOLDOWN_S = 60
Damage.PUMP_DURATION_S = 20
Damage.PUMP_RATE_TPS = 3
Damage.MODULE_SHARE = 0.4
Damage.MODULE_REPAIR_S = 25
Damage.SINK_ANIMATION_S = 8

-- Angle between the shell path and the surface normal, degrees (0 = square on).
function Damage.impactAngle(velocity: V3, normal: V3): number
	local vl = math.sqrt(velocity.x ^ 2 + velocity.y ^ 2 + velocity.z ^ 2)
	local nl = math.sqrt(normal.x ^ 2 + normal.y ^ 2 + normal.z ^ 2)
	if vl == 0 or nl == 0 then
		return 90
	end
	local c = math.abs(velocity.x * normal.x + velocity.y * normal.y + velocity.z * normal.z) / (vl * nl)
	return math.deg(math.acos(math.clamp(c, 0, 1)))
end

-- Line-of-sight thickness: t / cos(angle), capped so grazing hits stay finite.
function Damage.effectiveArmour(thickness: number, angle_deg: number): number
	return thickness / math.max(math.cos(math.rad(angle_deg)), 0.05)
end

-- Penetration falls with impact speed (pen0 at the muzzle).
function Damage.penetrationAt(pen0: number, impactSpeed: number, muzzleSpeed: number): number
	return pen0 * (math.max(impactSpeed, 0) / muzzleSpeed) ^ 1.1
end

-- Outcome and the share of the weapon's damage that applies.
function Damage.resolve(pen: number, thickness: number, angle_deg: number, rng: Rng.Rng?): (Outcome, number)
	if angle_deg >= Damage.RICOCHET_ALWAYS_DEG then
		return "RICOCHET", 0
	end
	if angle_deg > Damage.RICOCHET_START_DEG then
		local p = (angle_deg - Damage.RICOCHET_START_DEG) / (Damage.RICOCHET_ALWAYS_DEG - Damage.RICOCHET_START_DEG)
		if rng and Rng.chance(rng, p) then
			return "RICOCHET", 0
		end
	end
	if pen >= Damage.effectiveArmour(thickness, angle_deg) then
		return "PENETRATE", 1
	end
	return "SHATTER", Damage.SHATTER_FRACTION
end

-- Zone from a hit point in hull-local studs: forward along the keel from
-- midships, up from the waterline. Superstructure is above the deck and
-- inside the middle 40% of the hull. Bow and stern are the outer quarters.
function Damage.zoneAt(forward: number, up: number, a: Archetype): Zone
	if up > a.freeboard and math.abs(forward) < 0.2 * a.length then
		return "SUPER"
	end
	-- Bow and stern are the outer quarter of the hull at each end.
	if forward > 0.25 * a.length then
		return "BOW"
	elseif forward < -0.25 * a.length then
		return "STERN"
	end
	return "MID"
end

-- Armour key for a zone and surface: deck if the normal points mostly up.
function Damage.armourKey(zone: Zone, normal: V3): string
	if zone == "SUPER" then
		return "SUPER"
	end
	return zone .. (if math.abs(normal.y) > 0.7 then "_DECK" else "_SIDE")
end

function Damage.newShip(a: Archetype): ShipCombat
	local modules = {}
	for name, m in a.modules do
		modules[name] = { hp = m.hp, maxHp = m.hp, disabledUntil = nil, zone = m.zone }
	end
	local compartments: { Compartment } = {}
	for section = 1, Damage.SECTIONS do
		for _, side in { -1, 1 } do
			table.insert(compartments, {
				section = section,
				side = side,
				x = a.length * ((section - 0.5) / Damage.SECTIONS - 0.5), -- forward, studs
				y = side * a.beam / 4, -- starboard positive
				capacity_t = a.displacement_t * Damage.COMPARTMENT_FRACTION,
				water_t = 0,
				breach_tps = 0,
			})
		end
	end
	return {
		archetype = a,
		hp = a.hp,
		modules = modules,
		fires = {},
		compartments = compartments,
		dcReadyAt = 0,
		pumpsUntil = 0,
		sinking = false,
		sinkStartedAt = nil,
	}
end

-- Compartment index for a hull-local hit (section from forward, side from starboard).
function Damage.compartmentAt(s: ShipCombat, forward: number, starboard: number): number
	local a = s.archetype
	local section = math.clamp(math.floor((forward / a.length + 0.5) * Damage.SECTIONS) + 1, 1, Damage.SECTIONS)
	local sideIndex = if starboard >= 0 then 2 else 1
	return (section - 1) * 2 + sideIndex
end

export type HitSpec = { damage: number, fireChance: number?, breach_tps: number?, compartment: number? }
export type Event = { kind: string, zone: Zone?, module: string?, amount: number? }

function Damage.applyHit(s: ShipCombat, zone: Zone, hit: HitSpec, now: number, rng: Rng.Rng): { Event }
	local events: { Event } = {}
	if s.sinking then
		return events
	end
	local amount = hit.damage
	-- Part of the damage lands on one module in the zone, if any.
	local candidates = {}
	for name, m in s.modules do
		if m.zone == zone and m.hp > 0 then
			table.insert(candidates, name)
		end
	end
	table.sort(candidates)
	if #candidates > 0 then
		local name = candidates[1 + math.floor(Rng.next(rng) * #candidates)]
		local m = s.modules[name]
		m.hp = math.max(0, m.hp - amount * Damage.MODULE_SHARE)
		if m.hp == 0 and not m.disabledUntil then
			m.disabledUntil = now + Damage.MODULE_REPAIR_S
			table.insert(events, { kind = "ModuleDisabled", module = name, zone = zone })
		end
	end
	s.hp = math.max(0, s.hp - amount)
	table.insert(events, { kind = "Damage", zone = zone, amount = amount })
	local fireChance = hit.fireChance
	if fireChance and fireChance > 0 then
		if not s.fires[zone] and Rng.chance(rng, fireChance) then
			s.fires[zone] = Damage.FIRE_DURATION_S
			table.insert(events, { kind = "FireStarted", zone = zone })
		end
	end
	if hit.breach_tps and hit.compartment then
		local c = s.compartments[hit.compartment]
		c.breach_tps += hit.breach_tps
		table.insert(events, { kind = "Breach", zone = zone, amount = hit.breach_tps })
	end
	if s.hp <= 0 then
		s.sinking = true
		s.sinkStartedAt = now
		table.insert(events, { kind = "Sinking" })
	end
	return events
end

function Damage.floodWater(s: ShipCombat): number
	local total = 0
	for _, c in s.compartments do
		total += c.water_t
	end
	return total
end

-- Advance fires, flooding, pumps and module repairs by dt seconds.
function Damage.tick(s: ShipCombat, now: number, dt: number): { Event }
	local events: { Event } = {}
	if s.sinking then
		return events
	end
	local a = s.archetype
	for zone, left in s.fires do
		s.hp = math.max(0, s.hp - a.hp * Damage.FIRE_DPS_FRACTION * dt)
		local remaining = left - dt
		if remaining <= 0 then
			s.fires[zone] = nil
			table.insert(events, { kind = "FireOut", zone = zone })
		else
			s.fires[zone] = remaining
		end
	end
	local pumping = now < s.pumpsUntil
	local breached = false
	for _, c in s.compartments do
		if c.breach_tps > 0 then
			breached = true
			c.water_t = math.min(c.capacity_t, c.water_t + c.breach_tps * dt)
		end
		if pumping and c.water_t > 0 then
			c.water_t = math.max(0, c.water_t - Damage.PUMP_RATE_TPS * dt)
		end
	end
	if breached then
		s.hp = math.max(0, s.hp - a.hp * Damage.FLOOD_DPS_FRACTION * dt)
	end
	for name, m in s.modules do
		if m.disabledUntil and now >= m.disabledUntil then
			m.disabledUntil = nil
			m.hp = m.maxHp * 0.5
			table.insert(events, { kind = "ModuleRestored", module = name })
		end
	end
	if s.hp <= 0 or Damage.floodWater(s) > a.displacement_t * Damage.RESERVE_FRACTION then
		s.sinking = true
		s.sinkStartedAt = now
		table.insert(events, { kind = "Sinking" })
	end
	return events
end

-- Damage control: puts out fires, seals breaches and runs pumps. Cooldown.
function Damage.startDamageControl(s: ShipCombat, now: number): boolean
	if now < s.dcReadyAt or s.sinking then
		return false
	end
	for zone in s.fires do
		s.fires[zone] = nil
	end
	for _, c in s.compartments do
		c.breach_tps = 0
	end
	s.pumpsUntil = now + Damage.PUMP_DURATION_S
	s.dcReadyAt = now + Damage.DC_COOLDOWN_S
	return true
end

-- Static heel and trim from flood water (small-angle hydrostatics):
--   roll  = atan( sum(m_i * y_i) / ((D + W) * GM) ),  starboard down positive
--   pitch = -atan( sum(m_i * x_i) / ((D + W) * GML) ), bow up positive
-- D = displacement, W = total flood water. These become extra targets for
-- the Seakeeping roll/pitch springs. Sinking adds a scripted settle.
function Damage.listTrim(s: ShipCombat): (number, number)
	local a = s.archetype
	local my, mx, w = 0, 0, 0
	for _, c in s.compartments do
		my += c.water_t * c.y
		mx += c.water_t * c.x
		w += c.water_t
	end
	local d = a.displacement_t + w
	return math.deg(math.atan(my / (d * a.gm))), -math.deg(math.atan(mx / (d * a.gml)))
end

-- Scripted sinking: 0..1 progress over SINK_ANIMATION_S, extra list and depth.
function Damage.sinkPose(s: ShipCombat, now: number): (number, number, number)
	if not s.sinking or not s.sinkStartedAt then
		return 0, 0, 0
	end
	local p = math.clamp((now - s.sinkStartedAt) / Damage.SINK_ANIMATION_S, 0, 1)
	local roll, pitch = Damage.listTrim(s)
	local side = if roll >= 0 then 1 else -1
	local eased = p * p * (3 - 2 * p)
	local a = s.archetype
	return roll + side * 35 * eased, pitch - 8 * eased, -(a.freeboard + a.superHeight) * eased
end

return table.freeze(Damage)
