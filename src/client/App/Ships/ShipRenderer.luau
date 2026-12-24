local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local physics = shared:WaitForChild("ShipPhysics")
local config = shared:WaitForChild("Config")
local profiles = require(physics:WaitForChild("HullProfiles"))
local seakeeping = require(physics:WaitForChild("Seakeeping"))
local weatherWaves = require(shared:WaitForChild("Ocean"):WaitForChild("WeatherWaves"))
local regions = require(config:WaitForChild("MapRegions"))
local classes = require(config:WaitForChild("ShipClasses"))
local PlaceholderHull = require(script.Parent.PlaceholderHull)
local ShipRenderer = {}
ShipRenderer.__index = ShipRenderer
local activeRenderer

function ShipRenderer.new(store)
	local folder = Instance.new("Folder")
	folder.Name = "ClientShips"
	folder.Parent = workspace
	local self = setmetatable({ store = store, folder = folder, ships = {} }, ShipRenderer)
	activeRenderer = self
	return self
end

function ShipRenderer.getVisualPose(selfOrId, maybeId)
	local renderer, id
	if type(selfOrId) == "table" and selfOrId.ships then
		renderer, id = selfOrId, maybeId
	else
		renderer, id = activeRenderer, selfOrId
	end
	if not renderer or not id then
		return nil, nil
	end
	local ship = renderer.ships[id]
	if not ship then
		return nil, nil
	end
	return ship.transform, table.clone(ship.pose)
end

function ShipRenderer:_create(id, hullId)
	local profile = profiles.get(hullId)
	local model, length = PlaceholderHull.create(id, profile)
	local entry = {
		model = model,
		length = length,
		profile = profile,
		pose = seakeeping.new(profile),
	}
	self.ships[id] = entry
	return entry
end

function ShipRenderer:update(ids, planarTime, now, dt)
	local weather = self.store:getWeather()
	if self.weather ~= weather then
		self.waves = weatherWaves.paramsFor(weather, regions)
		self.weather = weather
	end

	for _, ship in pairs(self.ships) do
		ship.visible = false
	end
	for _, id in ipairs(ids) do
		local planar = self.store:planarAt(id, planarTime)
		local state = self.store:getLatest(id)
		local classDef = state and classes[state.class]
		local ship = self.ships[id]
		if planar and state and classDef then
			local hullId = classDef.hull
			if ship and (ship.profile.id ~= hullId or ship.model.Parent ~= self.folder) then
				ship.model:Destroy()
				ship = nil
			end
			if not ship then
				ship = self:_create(id, hullId)
			end
			local pose = seakeeping.step(ship.pose, ship.profile, planar, now, self.waves, dt)
			-- Clockwise from -Z. Local +X pitch raises the bow.
			local cf = CFrame.new(planar.x, pose.y, planar.z)
				* CFrame.Angles(0, -math.rad(planar.heading_deg), 0)
				* CFrame.Angles(math.rad(pose.pitch_deg), 0, math.rad(pose.roll_deg))
			ship.model:PivotTo(cf)
			if not ship.model.Parent then
				ship.model.Parent = self.folder
			end
			ship.transform = cf
			ship.visible = true
		end
	end
	for id, ship in pairs(self.ships) do
		if not ship.visible then
			ship.model:Destroy()
			self.ships[id] = nil
		end
	end
end

function ShipRenderer:destroy()
	if activeRenderer == self then
		activeRenderer = nil
	end
	self.folder:Destroy()
	table.clear(self.ships)
end

return ShipRenderer
