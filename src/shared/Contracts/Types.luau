--!strict
-- Interface 0.2.0. Angles in degrees except wave phase. Lengths in studs.
export type Vec2 = { x: number, z: number }
export type ShipId = string
export type Team = "BLUE" | "RED"
export type ShipClassId = string
export type HullProfileId = string
export type OrderId = string
export type ZoneId = string
export type SpeedSetting = "Stop" | "Slow" | "Half" | "Cruise" | "Flank"
export type OrderKind = "SetRoute" | "SetSpeed" | "Hold" | "ClearRoute"
export type ErrorCode =
	"OK"
	| "E_VERSION"
	| "E_BAD_FORMAT"
	| "E_UNKNOWN_SHIP"
	| "E_NOT_OWNER"
	| "E_MISSION_STATE"
	| "E_TOO_MANY_WAYPOINTS"
	| "E_OUT_OF_BOUNDS"
	| "E_LAND"
	| "E_SPEED_NOT_ALLOWED"
	| "E_RATE_LIMIT"
	| "E_RELOADING"
	| "E_OUT_OF_RANGE"
	| "E_NO_ARC"
	| "E_NO_LOS"
	| "E_MODULE_DOWN"
	| "E_INTERNAL"
export type Order = {
	v: string,
	orderId: OrderId,
	shipId: ShipId,
	issuedAt: number,
} & (
	{ kind: "SetRoute", waypoints: { Vec2 }, speed: SpeedSetting }
	| { kind: "SetSpeed", speed: SpeedSetting }
	| { kind: "Hold" }
	| { kind: "ClearRoute" }
)
export type OrderResult = {
	v: string,
	orderId: OrderId,
	shipId: ShipId,
	accepted: boolean,
	code: ErrorCode,
	routeVersion: number,
	serverTime: number,
}
export type ShipState = {
	id: ShipId,
	team: Team,
	class: ShipClassId,
	pos: Vec2,
	heading_deg: number,
	speed_sps: number,
	yawRate_dps: number,
	rudder: number,
	throttle: number,
	speedSetting: SpeedSetting,
	routeVersion: number,
	wpIndex: number,
	routeProgress: number,
	flags: number,
	cargo: number,
	hp: number?,
	fires: number?,
	roll_bias_deg: number?,
	pitch_bias_deg: number?,
	dcReadyAt: number?,
	aim: Vec2?,
}
export type Missile = { id: number, x: number, z: number, heading_deg: number }
export type Point3 = { x: number, y: number, z: number }
export type FireOrder = {
	v: string,
	orderId: string,
	shipId: string,
	weapon: "MAIN" | "TORP" | "MISSILE" | "DC",
	mode: "single" | "hold" | "auto",
	target: ({ kind: "ship", id: string } | { kind: "point", x: number, z: number, clickRenderTime: number })?,
}
export type FireEvent = {
	v: string,
	salvoId: number,
	shipId: string,
	mount: string,
	weaponId: string,
	seed: number,
	t0: number,
	origin: Point3,
	vel: Point3,
	n: number,
	dRdTheta: number,
	range: number,
}
export type ImpactEvent = {
	v: string,
	salvoId: number,
	i: number,
	t: number,
	point: Point3,
	kind: "SPLASH" | "HIT" | "RICOCHET" | "ISLAND",
	shipId: string?,
	zone: string?,
	outcome: string?,
}
export type DamageEvent = { v: string, shipId: string, hp: number, events: { { kind: string, [string]: any } } }
export type ShipDestroyed = { v: string, shipId: string, t: number, cause: string }
export type StateSnapshot = { v: string, seq: number, serverTime: number, ships: { ShipState }, missiles: { Missile }? }
export type RouteChanged = {
	v: string,
	shipId: ShipId,
	routeVersion: number,
	waypoints: { Vec2 },
	speed: SpeedSetting,
	serverTime: number,
}
export type WeatherState = {
	v: string,
	seq: number,
	serverTime: number,
	intensity: number,
	windFrom_deg: number,
	windSpeed_mps: number,
	rain: number,
	visibility: number,
	timeline: { { t: number, I: number } },
	straitClosesAt: number,
}
export type WaveComponent = { amp: number, wavelength: number, dir_deg: number, phase: number }
export type WaveParams = {
	version: string,
	seaLevelY: number,
	components: { WaveComponent },
	exposureScale: (number, number) -> number,
}
export type SeaEnv = { speedLossFactor: number, exposure: number, waveFrom_deg: number, intensity: number }
export type PlanarState = {
	roll_bias_deg: number?,
	pitch_bias_deg: number?,
	x: number,
	z: number,
	heading_deg: number,
	u_sps: number,
	r_dps: number,
	throttle: number,
	rudder: number,
}
export type Control = { throttleTarget: number, rudderTarget: number }
export type PoseState = {
	heave: number,
	heaveVel: number,
	pitch_deg: number,
	pitchVel: number,
	roll_deg: number,
	rollVel: number,
	acc: number,
}
export type Pose = { y: number, pitch_deg: number, roll_deg: number }

export type Zone = { center: Vec2, radius: number }
export type Score = { BLUE: number, RED: number }
export type MissionLoaded = {
	missionId: string,
	briefing: string,
	zones: { [ZoneId]: Zone },
	routes: { [string]: { Vec2 } },
	straitClosesAt: number,
}
export type MissionStarted = { startServerTime: number }
export type ZoneState = { zoneId: ZoneId, holder: Team?, contested: boolean, progress: number }
export type Setback = { shipId: ShipId, kind: "CargoShifted" | "Grounded" | "Delayed", duration_s: number }
export type ShipDocked = { shipId: ShipId, missionTime: number }
export type StraitClosing = { secondsLeft: number }
export type MissionEnded = { result: "WIN" | "LOSS", reason: string, score: Score }
export type MissionEvent = { v: string, seq: number, serverTime: number } & (
	{ kind: "MissionLoaded", data: MissionLoaded }
	| { kind: "MissionStarted", data: MissionStarted }
	| { kind: "ZoneState", data: ZoneState }
	| { kind: "Score", data: Score & { reason: string, delta: number, team: Team } }
	| { kind: "Setback", data: Setback }
	| { kind: "ShipDocked", data: ShipDocked }
	| { kind: "StraitClosing", data: StraitClosing }
	| { kind: "MissionEnded", data: MissionEnded }
)
export type Mission = {
	loaded: MissionLoaded?,
	started: MissionStarted?,
	ended: MissionEnded?,
	zones: { [ZoneId]: ZoneState },
	score: Score,
	controlledTeam: Team,
}
export type GetFullState = {
	v: string,
	snapshot: StateSnapshot,
	routes: { [ShipId]: RouteChanged },
	weather: WeatherState,
	mission: Mission,
}
export type Signal<T...> = { Connect: (self: any, callback: (T...) -> ()) -> { Disconnect: (self: any) -> () } }
export type Health = { lastSeq: number, gap_s: number, extrapolating: boolean, frozen: boolean }
export type ClientStateStore = {
	getShipIds: (self: any) -> { ShipId },
	getLatest: (self: any, id: ShipId) -> ShipState?,
	planarAt: (self: any, id: ShipId, t: number) -> PlanarState?,
	getRoute: (self: any, id: ShipId) -> RouteChanged?,
	getWeather: (self: any) -> WeatherState,
	getMission: (self: any) -> Mission & { missionTime: number },
	renderTime: (self: any) -> number,
	health: (self: any) -> Health,
	ShipAdded: Signal<ShipId>,
	ShipRemoved: Signal<ShipId>,
	RouteChanged: Signal<RouteChanged>,
	WeatherChanged: Signal<WeatherState>,
	MissionEvent: Signal<MissionEvent>,
}
export type OrderSignal = Signal<OrderId, ShipId, ErrorCode?>
export type OrderClient = {
	setRoute: (self: any, id: ShipId, waypoints: { Vec2 }, speed: SpeedSetting) -> OrderId,
	setSpeed: (self: any, id: ShipId, speed: SpeedSetting) -> OrderId,
	hold: (self: any, id: ShipId) -> OrderId,
	clearRoute: (self: any, id: ShipId) -> OrderId,
	OrderPending: OrderSignal,
	OrderAccepted: OrderSignal,
	OrderRejected: OrderSignal,
}

return table.freeze({
	Flags = table.freeze({ Docked = 1, Grounded = 2, Delayed = 4, CargoShifted = 8, InZone = 16, Holding = 32 }),
})
