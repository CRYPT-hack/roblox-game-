--!strict
-- The assertions and the CSV export observe the same fixed-step runs.
local Hulls = require("../../../shared/ShipPhysics/HullProfiles")
local Pose = require("../../../shared/ShipPhysics/Seakeeping")
local Wave = require("../../../shared/Ocean/WaveField")
local Units = require("../../../shared/Contracts/Units")
local Types = require("../../../shared/Contracts/Types")
local hull = Hulls.get("HULL_84")
local longWave = table.clone(Wave.FLAT)
longWave.components = { { amp = 4, wavelength = 500, dir_deg = 270, phase = math.pi / 2 } }

local Runs = {
	omega = math.sqrt(Units.G_STUDS * (2 * math.pi / 500)),
}
type Visitor = (number, number, number, Pose.PoseState, number) -> ()
type TestId = "P-01" | "P-02" | "P-03"

function Runs.run(id: TestId, heading: number, visit: Visitor)
	local s: Types.PlanarState = { x = 0, z = 0, heading_deg = heading, u_sps = 0, r_dps = 0, throttle = 0, rudder = 0 }
	local ps = Pose.new(hull)
	local p = if id == "P-02" then longWave else Wave.FLAT
	local duration = if id == "P-01" then 600 elseif id == "P-02" then 120 else 55
	if id == "P-03" then
		ps.roll_deg = 10
	end
	local before = Pose.stats.resets
	visit(0, 0, Wave.heightAt(s.x, s.z, 0, p), ps, -hull.draft)
	for i = 1, duration * 60 do
		local t = i / 60
		local q = Pose.step(ps, hull, s, t, p, 1 / 60)
		assert(
			q.pitch_deg == ps.pitch_deg and q.roll_deg == ps.roll_deg and q.y == ps.heave - hull.draft,
			"pose/state mismatch"
		)
		visit(i, t, Wave.heightAt(s.x, s.z, t, p), ps, q.y)
	end
	assert(Pose.stats.resets == before, "unexpected pose reset")
end

return Runs
