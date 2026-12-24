--!strict
local fork = { x = 0, z = 3214.3 }
local port = { x = 0, z = -3214.3 }
return table.freeze({
	missionId = "STRAIT_01",
	briefing = "Bring M08 to Halden Port before the strait closes in five minutes. Choose the exposed Narrows or the sheltered Lee passage. Send C02 to the relays to earn points.",
	closesAt_s = 300,
	spawns = {
		M08 = { team = "BLUE", class = "SupportM", pos = fork, heading_deg = 0 },
		-- The live courier departs north alongside M08. FakeStateFeed owns the M0 circle.
		C02 = { team = "BLUE", class = "Courier", pos = { x = 1200, z = fork.z }, heading_deg = 0 },
		R11 = { team = "RED", class = "Courier", pos = { x = 3800, z = 3200 }, heading_deg = 0 },
		R14 = { team = "RED", class = "SupportM", pos = { x = 3800, z = 3200 }, heading_deg = 0 },
	},
	zones = {
		PORT = { center = port, radius = 250 },
		ALPHA = { center = { x = 2200, z = -800 }, radius = 400 },
		BRAVO = { center = { x = -3200, z = -2000 }, radius = 400 },
	},
	-- Full polylines for chart geometry. Omit vertex 1 when issuing an order.
	routes = { NARROWS = { fork, port }, LEE = { fork, { x = -1931.5, z = 0 }, port } },
	weather = {
		windFrom_deg = 90,
		timeline = { { t = 0, I = 0.15 }, { t = 30, I = 0.15 }, { t = 210, I = 1 } },
	},
})
