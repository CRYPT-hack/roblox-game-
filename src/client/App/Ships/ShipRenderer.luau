local Adaptive = require("../VFX/Adaptive")
local LookController = require("../Render/LookController")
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

function ShipRenderer.new(store)
	local folder = Instance.new("Folder")
	folder.Name = "ClientShips"
	folder.Parent = workspace
	return setmetatable(
		{ store = store, folder = folder, ships = {}, look = LookController.new(), adapt = Adaptive.new() },
		ShipRenderer
	)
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
	local q = self.adapt(dt, self.folder)
	local weather = self.store:getWeather()
	local camera = workspace.CurrentCamera
	if self.look and camera then
		self.look:update(weather, (camera.CFrame.Position - camera.Focus.Position).Magnitude, q, dt)
	end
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
		local ship = self.ships[id]
		if planar and state then
			local hullId = classes[state.class].hull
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
	if self.look then
		self.look:destroy()
	end
	self.folder:Destroy()
	table.clear(self.ships)
end

return ShipRenderer
