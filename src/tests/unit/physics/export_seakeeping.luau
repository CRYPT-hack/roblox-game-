--!strict
-- Redirect stdout to CSV. Calm samples at 1 Hz, moving traces at 10 Hz.
local Runs = require("./SeakeepingRuns")
print("test,heading_deg,t_s,eta_center_studs,heave_studs,pitch_deg,roll_deg,y_studs")
local function emit(id: "P-01" | "P-02" | "P-03", heading: number)
	local stride = if id == "P-01" then 60 else 6
	Runs.run(id, heading, function(i, t, eta, ps, y)
		if i % stride == 0 then
			print(
				string.format(
					"%s,%d,%.1f,%.7f,%.7f,%.7f,%.7f,%.7f",
					id,
					heading,
					t,
					eta,
					ps.heave,
					ps.pitch_deg,
					ps.roll_deg,
					y
				)
			)
		end
	end)
end
emit("P-01", 0)
emit("P-02", 45)
emit("P-02", 0)
emit("P-02", 90)
emit("P-03", 0)
