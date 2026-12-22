--!strict
-- Chart pixels are local to the viewport. North (-Z) is up (-pixel Y).
-- Keep the arithmetic in Luau numbers so a round trip retains sub-stud precision.
local ChartProjection = {}
ChartProjection.__index = ChartProjection

type View = {
	width: number,
	height: number,
	zoom: number,
	centerX: number,
	centerZ: number,
}
export type Projection = typeof(setmetatable({} :: View, ChartProjection))

local function checkZoom(zoom: number)
	assert(zoom > 0 and zoom < math.huge, "zoom must be finite and positive (pixels per stud)")
end

local function checkSize(width: number, height: number)
	-- A new GUI can still have a zero-size viewport before its first layout.
	assert(width >= 0 and width < math.huge and height >= 0 and height < math.huge, "invalid viewport size")
end

function ChartProjection.new(
	width: number,
	height: number,
	zoom: number,
	centerX: number?,
	centerZ: number?
): Projection
	checkSize(width, height)
	checkZoom(zoom)
	return setmetatable({
		width = width,
		height = height,
		zoom = zoom,
		centerX = centerX or 0,
		centerZ = centerZ or 0,
	}, ChartProjection)
end

function ChartProjection.worldToChart(self: Projection, x: number, z: number): (number, number)
	return self.width * 0.5 + (x - self.centerX) * self.zoom, self.height * 0.5 + (z - self.centerZ) * self.zoom
end

function ChartProjection.chartToWorld(self: Projection, px: number, py: number): (number, number)
	return self.centerX + (px - self.width * 0.5) / self.zoom, self.centerZ + (py - self.height * 0.5) / self.zoom
end

function ChartProjection.setZoom(self: Projection, zoom: number, anchorPX: number?, anchorPY: number?)
	checkZoom(zoom)
	-- Keep the world point under the cursor fixed. Without an anchor, zoom around center.
	local delta = 1 / self.zoom - 1 / zoom
	self.centerX += ((anchorPX or self.width * 0.5) - self.width * 0.5) * delta
	self.centerZ += ((anchorPY or self.height * 0.5) - self.height * 0.5) * delta
	self.zoom = zoom
end

function ChartProjection.pan(self: Projection, dx: number, dy: number)
	-- Dragging right moves the displayed content right, so the viewport center moves west.
	self.centerX -= dx / self.zoom
	self.centerZ -= dy / self.zoom
end

function ChartProjection.resize(self: Projection, width: number, height: number)
	checkSize(width, height)
	self.width = width
	self.height = height
end

return ChartProjection
