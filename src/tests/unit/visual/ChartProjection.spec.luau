--!strict
local ChartProjection = require("../../../client/App/Chart/ChartProjection")
local Map = require("../../../shared/Config/MapRegions")
local Mission = require("../../../shared/Config/Missions/STRAIT_01")

local zooms = { 0.05, 0.2, 1 }
local fork = Mission.spawns.M08.pos
local port = Mission.zones.PORT.center

local function checkPoint(x: number, z: number, expectedX: number, expectedZ: number)
	local dx, dz = x - expectedX, z - expectedZ
	assert(
		math.sqrt(dx * dx + dz * dz) < 1e-6,
		string.format("expected (%.12f, %.12f), got (%.12f, %.12f)", expectedX, expectedZ, x, z)
	)
end

return {
	["map corners, landmarks and Lee route round-trip within 1e-6 studs"] = function()
		local bounds = Map.bounds
		local points = {
			{ x = bounds.minX, z = bounds.minZ },
			{ x = bounds.maxX, z = bounds.minZ },
			{ x = bounds.minX, z = bounds.maxZ },
			{ x = bounds.maxX, z = bounds.maxZ },
			{ x = 0, z = 0 },
			{ x = bounds.maxX + 643.125, z = bounds.minZ - 457.875 }, -- off-map, never clipped
		}
		for _, island in Map.islands do
			table.insert(points, island.center)
		end
		for _, zone in Mission.zones do
			table.insert(points, zone.center)
		end
		for _, point in Mission.routes.LEE do
			table.insert(points, point)
		end
		for _, zoom in zooms do
			local view = ChartProjection.new(1281, 721, zoom, -114.75, 27.5)
			for _, point in points do
				local px, py = view:worldToChart(point.x, point.z)
				local x, z = view:chartToWorld(px, py)
				checkPoint(x, z, point.x, point.z)
			end
		end
	end,
	["Halden Port is above Fork Buoy and east points right"] = function()
		for _, zoom in zooms do
			local view = ChartProjection.new(1281, 721, zoom, -114.75, 27.5)
			local portX, portY = view:worldToChart(port.x, port.z)
			local forkX, forkY = view:worldToChart(fork.x, fork.z)
			assert(portY < forkY and portX == forkX, "Halden Port must be directly above Fork Buoy")
			local eastX, eastY = view:worldToChart(fork.x + 100, fork.z)
			checkPoint(eastX, eastY, forkX + 100 * zoom, forkY)
		end
	end,
	["drag, anchored zoom, center zoom and resize preserve the intended point"] = function()
		for _, zoom in zooms do
			local view = ChartProjection.new(1281, 721, zoom, -114.75, 27.5)
			local forkX, forkY = view:worldToChart(fork.x, fork.z)
			view:pan(21.75, -19.25)
			local px, py = view:worldToChart(fork.x, fork.z)
			checkPoint(px, py, forkX + 21.75, forkY - 19.25)
			local anchorX, anchorZ = view:chartToWorld(0, 317.25)
			view:setZoom(zoom * 2, 0, 317.25)
			local ax, ay = view:worldToChart(anchorX, anchorZ)
			checkPoint(ax, ay, 0, 317.25)
			local cx, cz = view:chartToWorld(640.5, 360.5)
			view:setZoom(zoom)
			view:resize(900, 650)
			local nx, ny = view:worldToChart(cx, cz)
			checkPoint(nx, ny, 450, 325)
		end
	end,
	["a zero-size viewport can resize and invalid updates leave the view unchanged"] = function()
		local initial = ChartProjection.new(0, 0, 1)
		initial:resize(800, 600)
		for _, invalid in { 0, -0.2, math.huge, 0 / 0 } do
			assert(not pcall(ChartProjection.new, 800, 600, invalid), "invalid initial zoom accepted")
			assert(not pcall(initial.setZoom, initial, invalid, 42, 32), "invalid zoom accepted")
		end
		assert(not pcall(initial.resize, initial, -1, 600), "negative size accepted")
		local x, z = initial:chartToWorld(410, 320)
		checkPoint(x, z, 10, 20)
	end,
}
