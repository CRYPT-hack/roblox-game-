--!strict
local Types = require("./Types")
local v = require("./Version").CONTRACT_VERSION
local epoch = 1765712400
local port: Types.Vec2 = { x = 0, z = -3214.3 }
local lee: { Types.Vec2 } = { { x = -1931.5, z = 0 }, port }
local order: Types.Order = {
	v = v,
	orderId = "1234567-7",
	shipId = "M08",
	kind = "SetRoute",
	waypoints = lee,
	speed = "Cruise" :: Types.SpeedSetting,
	issuedAt = epoch + 4.012,
}
local result: Types.OrderResult = {
	v = v,
	orderId = "1234567-7",
	shipId = "M08",
	accepted = true,
	code = "OK",
	routeVersion = 2,
	serverTime = epoch + 4.05,
}
local m08: Types.ShipState = {
	id = "M08",
	team = "BLUE",
	class = "SupportM",
	pos = { x = -2.8, z = 3185.9 },
	heading_deg = 359.2,
	speed_sps = 28.57,
	yawRate_dps = -0.9,
	rudder = -0.35,
	throttle = 1.0,
	speedSetting = "Cruise",
	routeVersion = 2,
	wpIndex = 1,
	routeProgress = 0.0038,
	flags = 0,
	cargo = 100,
}

local function idle(id: string, team: Types.Team, class: string, x: number, z: number): Types.ShipState
	return {
		id = id,
		team = team,
		class = class,
		pos = { x = x, z = z },
		heading_deg = 0,
		speed_sps = 0,
		yawRate_dps = 0,
		rudder = 0,
		throttle = 0,
		speedSetting = "Stop",
		routeVersion = 0,
		wpIndex = 0,
		routeProgress = 0,
		flags = 0,
		cargo = 100,
	}
end
local snapshot4: Types.StateSnapshot = {
	v = v,
	seq = 41,
	serverTime = epoch + 4.1,
	ships = {
		m08,
		idle("C02", "BLUE", "Courier", 1200, 3214.3),
		idle("R11", "RED", "Courier", 3800, 3200),
		idle("R14", "RED", "SupportM", 3800, 3200),
	},
}

local function weather(seq: number, t: number, I: number): Types.WeatherState
	return {
		v = v,
		seq = seq,
		serverTime = epoch + t,
		intensity = I,
		windFrom_deg = 90,
		windSpeed_mps = 20 * I,
		rain = I,
		visibility = 1 - 0.8 * I,
		timeline = { { t = 0, I = 0.15 }, { t = 30, I = 0.15 }, { t = 210, I = 1 } },
		straitClosesAt = epoch + 300,
	}
end
local loaded: Types.MissionEvent = {
	v = v,
	seq = 1,
	serverTime = epoch,
	kind = "MissionLoaded",
	data = {
		missionId = "STRAIT_01",
		briefing = "Bring M08 to Halden Port before the strait closes. C02 earns relay points.",
		zones = {
			PORT = { center = port, radius = 250 },
			ALPHA = { center = { x = 2200, z = -800 }, radius = 400 },
			BRAVO = { center = { x = -3200, z = -2000 }, radius = 400 },
		},
		routes = { NARROWS = { port }, LEE = lee },
		straitClosesAt = epoch + 300,
	} :: Types.MissionLoaded,
}
return table.freeze({
	order = order,
	orders = { order },
	orderResult = result,
	shipState = m08,
	snapshot4 = snapshot4,
	calm = weather(1, 0, 0.15),
	storm = weather(2, 210, 1),
	missionLoaded = loaded,
})
