--!strict
-- Fictional weapons and combat archetypes. All numbers are play tuning in
-- studs, seconds and abstract armour units (AU); none describes a real system.
local Units = require("../Contracts/Units")

local M = Units.M_TO_STUDS

local Weapons = {
	-- Main battery: ballistic shells, the backbone of every fight.
	BREAKER = table.freeze({
		id = "BREAKER",
		family = "GUN",
		displayName = "Breaker main battery",
		muzzleSpeed = 650, -- studs/s
		drag = 6e-5, -- k, 1/stud
		maxRange = 4500,
		minRange = 250,
		reload_s = 6,
		shellsPerMount = 2,
		traverse_dps = 18,
		elevationMax_deg = 30,
		pen0 = 90, -- AU at the muzzle
		damage = 850,
		fireChance = 0.10,
		spread = table.freeze({ along0 = 15, alongPerStud = 0.02, cross0 = 6, crossPerStud = 0.008 }),
	}),
	-- Rapid-fire point defence: kills missiles and peppers small craft.
	WASP = table.freeze({
		id = "WASP",
		family = "PD",
		displayName = "Wasp point-defence gun",
		muzzleSpeed = 900,
		drag = 3e-4,
		maxRange = 900,
		roundsPerSecond = 8,
		damage = 30,
		pen0 = 8,
		pdLambda0 = 0.6, -- missile kill hazard per second at point blank
		spread = table.freeze({ along0 = 4, alongPerStud = 0.01, cross0 = 3, crossPerStud = 0.008 }),
	}),
	-- Straight-running torpedo with a visible wake. Slow, lethal, dodgeable.
	LONGFIN = table.freeze({
		id = "LONGFIN",
		family = "TORPEDO",
		displayName = "Longfin torpedo",
		speed = 45, -- studs/s
		armingDistance = 150,
		maxRun = 3600,
		reload_s = 40,
		tubes = 2,
		spread_deg = 4,
		damage = 4200,
		breach_tps = 12, -- flood water per second into the hit compartment
	}),
	-- Guided missile (play abstraction): sea-skimming, PN guidance, interceptable.
	SKYLARK = table.freeze({
		id = "SKYLARK",
		family = "MISSILE",
		displayName = "Skylark guided missile",
		speed = 180,
		navGain = 4,
		turnCap_dps = 20,
		maxFlight_s = 30,
		hitRadius = 15,
		cruiseHeight = 12,
		reload_s = 25,
		damage = 2200,
		fireChance = 0.35,
	}),
	-- Optional area weapon against small craft: lobbed canister, delayed burst.
	THUMPER = table.freeze({
		id = "THUMPER",
		family = "AREA",
		displayName = "Thumper canister",
		throwRange = 300,
		radius = 45,
		fuse_s = 2.5,
		reload_s = 15,
		damage = 900,
	}),
}

local function armour(bowSide, midSide, sternSide, deck, super, turret)
	return table.freeze({
		BOW_SIDE = bowSide,
		MID_SIDE = midSide,
		STERN_SIDE = sternSide,
		BOW_DECK = deck,
		MID_DECK = deck,
		STERN_DECK = deck,
		SUPER = super,
		TURRET = turret,
	})
end

local function archetype(id, hp, length_m, beam_m, freeboard_m, super_m, displacement_t, armourTable, modules)
	return table.freeze({
		id = id,
		hp = hp,
		length = length_m * M,
		beam = beam_m * M,
		freeboard = freeboard_m * M,
		superHeight = super_m * M,
		displacement_t = displacement_t,
		gm = 1.5 * M,
		gml = length_m * M,
		armour = armourTable,
		modules = modules,
	})
end

local function mod(hp, zone)
	return table.freeze({ hp = hp, zone = zone })
end

local Archetypes = {
	CORVETTE = archetype(
		"CORVETTE",
		4500,
		60,
		9,
		4,
		8,
		900,
		armour(10, 15, 10, 6, 5, 20),
		table.freeze({
			gun1 = mod(800, "BOW"),
			engine = mod(1000, "STERN"),
			rudder = mod(600, "STERN"),
			bridge = mod(700, "SUPER"),
		})
	),
	FRIGATE = archetype(
		"FRIGATE",
		7500,
		95,
		12,
		5,
		10,
		2200,
		armour(15, 25, 15, 10, 8, 30),
		table.freeze({
			gun1 = mod(1000, "BOW"),
			launcher = mod(900, "MID"),
			engine = mod(1300, "STERN"),
			rudder = mod(800, "STERN"),
			bridge = mod(900, "SUPER"),
		})
	),
	DESTROYER = archetype(
		"DESTROYER",
		10000,
		120,
		14,
		5.6,
		12,
		3500,
		armour(20, 35, 20, 12, 10, 45),
		table.freeze({
			gun1 = mod(1200, "BOW"),
			gun2 = mod(1200, "STERN"),
			tubes = mod(900, "MID"),
			engine = mod(1500, "MID"),
			rudder = mod(1000, "STERN"),
			bridge = mod(1000, "SUPER"),
		})
	),
	CRUISER = archetype(
		"CRUISER",
		16000,
		165,
		18,
		7,
		16,
		9000,
		armour(30, 60, 30, 25, 15, 70),
		table.freeze({
			gun1 = mod(1600, "BOW"),
			gun2 = mod(1600, "BOW"),
			gun3 = mod(1600, "STERN"),
			engine = mod(2200, "MID"),
			rudder = mod(1400, "STERN"),
			bridge = mod(1400, "SUPER"),
		})
	),
	SUPPORT = archetype(
		"SUPPORT",
		8000,
		84,
		14,
		5,
		11,
		3000,
		armour(10, 15, 10, 8, 6, 20),
		table.freeze({
			engine = mod(1500, "MID"),
			rudder = mod(900, "STERN"),
			bridge = mod(900, "SUPER"),
		})
	),
}

return table.freeze({ Weapons = table.freeze(Weapons), Archetypes = table.freeze(Archetypes) })
