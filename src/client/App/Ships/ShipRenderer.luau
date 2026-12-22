local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local physics = shared:WaitForChild("ShipPhysics")
local config = shared:WaitForChild("Config")
local profiles = require(physics:WaitForChild("HullProfiles"))
local seakeeping = require(physics:WaitForChild("Seakeeping"))
local weatherWaves = require(shared:WaitForChild("Ocean"):WaitForChild("WeatherWaves"))
local regions = require(config:WaitForChild("MapRegions"))
local classes = require(config:WaitForChild("ShipClasses"))
local PlaceholderHull = require(script.Parent.PlaceholderHull)
local Rig = require(script.Parent.Parent.VFX.Rig)
local Look = require(script.Parent.Parent.VFX.Look)
local ShipRenderer = {}
ShipRenderer.__index = ShipRenderer

function ShipRenderer.new(store)
	local folder = Instance.new("Folder")
	folder.Name = "ClientShips"
	folder.Parent = workspace
	return setmetatable({ store = store, folder = folder, ships = {} }, ShipRenderer)
end

function ShipRenderer:_create(id, hullId)
	local profile = profiles.get(hullId)
	local model, length = PlaceholderHull.create(id, profile)
	local entry = {
		model = model,
		rig = Rig.build(model, profile, PlaceholderHull.block),
		length = length,
		profile = profile,
		pose = seakeeping.new(profile),
	}
	self.ships[id] = entry
	return entry
end

function ShipRenderer:update(ids, planarTime, now, dt, q, overhead)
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
			ship.roll, ship.pitch, ship.throttle = pose.roll_deg, pose.pitch_deg, planar.throttle
			ship.rig(
				cf,
				Look.power(planar.u_sps, ship.profile.maxSpeed_sps),
				weather.windFrom_deg,
				now,
				q or 2,
				overhead
			)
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
	self.folder:Destroy()
	table.clear(self.ships)
end

return ShipRenderer
