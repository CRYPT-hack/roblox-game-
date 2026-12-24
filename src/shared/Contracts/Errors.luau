--!strict
local text = table.freeze({
	OK = "Order accepted.",
	E_VERSION = "Update required. Rejoin to continue.",
	E_BAD_FORMAT = "Check your order and try again.",
	E_UNKNOWN_SHIP = "That ship is unavailable.",
	E_NOT_OWNER = "Choose a ship on your team.",
	E_MISSION_STATE = "Orders are closed for now.",
	E_TOO_MANY_WAYPOINTS = "Use up to eight waypoints.",
	E_OUT_OF_BOUNDS = "Keep all waypoints inside the chart.",
	E_LAND = "Move the route clear of land.",
	E_SPEED_NOT_ALLOWED = "Choose a speed available to this ship.",
	E_RATE_LIMIT = "Wait a moment before giving another order.",
	E_RELOADING = "Wait for reload.",
	E_OUT_OF_RANGE = "Target outside weapon range.",
	E_NO_ARC = "Turn to bring the mount to bear.",
	E_NO_LOS = "An island blocks the missile path.",
	E_MODULE_DOWN = "Weapon unavailable.",
	E_INTERNAL = "Could not apply the order. Try again.",
})
local Errors = { text = text }
for code in text :: { [string]: string } do
	(Errors :: any)[code] = code
end

return table.freeze(Errors)
