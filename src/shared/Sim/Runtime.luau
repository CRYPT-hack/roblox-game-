--!strict
-- Shared dependencies resolve within the same tree in Rojo and Lune.
return table.freeze({
	version = require("../Contracts/Version").CONTRACT_VERSION,
	tuning = require("../Config/Tuning"),
	classes = require("../Config/ShipClasses"),
	map = require("../Config/MapRegions"),
	mission = require("../Config/Missions/STRAIT_01"),
	units = require("../Contracts/Units"),
	flags = require("../Contracts/Types").Flags,
	hulls = require("../ShipPhysics/HullProfiles"),
	waves = require("../Ocean/WeatherWaves"),
	pose = require("../ShipPhysics/Seakeeping"),
	pilot = require("../ShipPhysics/Autopilot"),
	dynamics = require("../ShipPhysics/ShipDynamics"),
	routes = require("./RouteMath"),
	orders = require("./OrderRules"),
	snapshot = require("./Snapshot"),
})
