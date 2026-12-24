local Adaptive = require("../VFX/Adaptive")
local Pool = require("../Render/Pool")
local LookController = require("../Render/LookController")
local Adapter = require("./StateAdapter")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local level = require(shared.Contracts.Units).SEA_LEVEL_Y
local OceanRenderer = require("../Ocean/OceanRenderer")
local Surface = require("../VFX/Surface")
local physics = shared:WaitForChild("ShipPhysics")
local config = shared:WaitForChild("Config")
local profiles = require(physics:WaitForChild("HullProfiles"))
local seakeeping = require(physics:WaitForChild("Seakeeping"))
local weatherWaves = require(shared:WaitForChild("Ocean"):WaitForChild("WeatherWaves"))
local regions = require(config:WaitForChild("MapRegions"))
local classes = require(config:WaitForChild("ShipClasses"))
local Assets = require("./ShipAssets")
local Policy = require("./VisualPolicy")
local Glow = require("./SelectionGlow")
local Rig = require("../VFX/Rig")
local Look = require("../VFX/Look")
local Weather = require("../Fx/Weather")
local ShipRenderer = {}
ShipRenderer.__index = ShipRenderer
local active

function ShipRenderer.new(store)
	local folder, bucket = Pool.instance("Folder", "ships")
	folder.Name = "ClientShips"
	folder.Parent = workspace
	active = setmetatable({
		store = store,
		folder = folder,
		bucket = bucket,
		ships = {},
		pools = {},
		adapt = Adaptive.new(),
		look = LookController.new(),
		surface = Surface.new(regions, workspace:FindFirstChild("World"), level),
	}, ShipRenderer)
	Glow.start(active)
	active.sky = Weather.new(folder, function(x, z)
		return OceanRenderer.getRenderedHeight(x, z) or level
	end)
	return active
end
local function clear(rig)
	rig.model.Parent = nil
	for _, item in rig.model:GetDescendants() do
		if item:IsA("ParticleEmitter") or item:IsA("Trail") then
			item.Enabled = false
			pcall(function()
				item:Clear()
			end)
		end
	end
end

function ShipRenderer:_swap(ship, lod)
	local source = Assets.source(ship.spec, lod)
	local key = ship.class .. "/" .. lod .. "/" .. source
	local pool = self.pools[key]
	if not pool then
		local spec, profile = ship.spec, ship.profile
		pool = Pool.new(
			function()
				local model, paint, mounts, piece = Assets.create(spec, profile, lod)
				return {
					model = model,
					paint = paint,
					mounts = mounts,
					update = Rig.build(model, profile, piece, lod),
				}
			end,
			clear,
			function(rig)
				rig.model:Destroy()
			end,
			12
		)
		self.pools[key] = pool
	end
	if ship.pool then
		ship.pool:release(ship.rig)
	end
	local rig = pool:acquire()
	ship.pool, ship.rig, ship.lod, ship.model = pool, rig, lod, rig.model
	rig.model.Name = ship.id
	for _, item in rig.model:GetDescendants() do
		if item:IsA("ParticleEmitter") then
			item.Enabled = true
		end
	end
	ship.team = nil
	ship.nextAim = nil
	ship.source = source
end
-- Main's M0 selection is private to ClientApp. Read only an exact camera
-- lock from the preceding frame until C3 hands off the selected ID.
local function focused(self, camera)
	if self.selectedId then
		return self.ships[self.selectedId]
	end
	if not camera then
		return nil
	end
	local focus = camera.Focus.Position
	for _, ship in self.ships do
		local frame = ship.transform
		if not frame then
			continue
		end
		local bow = frame:PointToWorldSpace(Vector3.new(0, ship.length * 0.1, -ship.length * 0.3))
		if (frame.Position - focus).Magnitude < 0.1 or (bow - focus).Magnitude < 0.1 then
			return ship
		end
	end
	return nil
end

function ShipRenderer:update(ids, planarTime, now, dt)
	local q = self.adapt(dt, self.folder)
	local camera = workspace.CurrentCamera
	local selected = focused(self, camera)
	local weather = self.store:getWeather()
	if self.weather ~= weather then
		self.waves = weatherWaves.paramsFor(weather, regions)
		self.weather = weather
	end
	-- Finalize the snapped center, zoom and fallback before drawing any hull.
	self.surface:update(self.waves, now, q, dt, selected)
	local seaTime = self.surface.seaTime or now
	local flash = if self.sky and camera then self.sky:update(weather, camera, now, q) else 0
	if self.look and camera then
		self.look:update(weather, (camera.CFrame.Position - camera.Focus.Position).Magnitude, q, dt, flash)
	end
	for _, entry in self.ships do
		entry.visible = false
	end
	for _, id in ids do
		local planar = self.store:planarAt(id, planarTime)
		local state = self.store:getLatest(id)
		local ship = self.ships[id]
		if planar and state then
			local class = state.class
			if ship and (ship.class ~= class or ship.model.Parent ~= self.folder) then
				ship.pool:release(ship.rig, ship.model.Parent ~= self.folder)
				ship = nil
			end
			if not ship then
				local spec = Assets.spec(class)
				local configClass = classes[class] or spec
				local ok, profile = pcall(profiles.get, configClass and configClass.hull)
				if not ok then
					-- New combat profiles cannot run Seakeeping until C2 supplies them.
					profile = profiles.get(classes.SupportM.hull)
					spec = nil
				end
				ship = {
					id = id,
					class = class,
					spec = spec,
					length = profile.length,
					profile = profile,
					pose = seakeeping.new(profile),
				}
				self.ships[id] = ship
			end
			local visual = Adapter.read(state, ship.spec or { hp = 1 })
			if ship.seaTime ~= seaTime then
				local step = if ship.seaTime then math.max(0, seaTime - ship.seaTime) else dt
				ship.drawn = seakeeping.step(
					ship.pose,
					ship.profile,
					Adapter.planar(planar, visual),
					seaTime,
					self.surface.params or self.waves,
					step
				)
				ship.seaTime = seaTime
			end
			local pose = ship.drawn
			local blend = OceanRenderer.blendAt(planar.x, planar.z)
			local y, pitch, roll = Policy.drawPose(pose, level, ship.profile.draft, blend)
			local cf = CFrame.new(planar.x, y, planar.z)
				* CFrame.Angles(0, -math.rad(planar.heading_deg), 0)
				* CFrame.Angles(math.rad(pitch), 0, -math.rad(roll))
			-- First frame precedes C3 camera placement. Keep the pose across swaps.
			local distance = if camera and ship.lod then (camera.CFrame.Position - cf.Position).Magnitude else 0
			local lod = Policy.lod(ship.lod, distance)
			if lod ~= ship.lod or Assets.source(ship.spec, lod) ~= ship.source then
				self:_swap(ship, lod)
			end
			ship.model:PivotTo(cf)
			if ship.team ~= state.team or ship.team == nil then
				ship.team = state.team
				Assets.paint(ship.rig.paint, state.team, classes[class])
			end
			if lod == 1 or (lod == 2 and (not ship.nextAim or now >= ship.nextAim)) then
				Assets.aim(ship.rig.mounts, visual, cf)
				ship.nextAim = now + 0.1
			end
			ship.transform = cf
			ship.roll, ship.pitch, ship.throttle = roll, pitch, planar.throttle
			if not ship.model.Parent then
				ship.model.Parent = self.folder
			end
			ship.rig.update(
				visual,
				Look.power(planar.u_sps, ship.profile.maxSpeed_sps),
				weather.windFrom_deg,
				now,
				q,
				planar.u_sps
			)
			ship.visible = true
		end
	end
	for id, ship in self.ships do
		if not ship.visible then
			ship.pool:release(ship.rig)
			self.ships[id] = nil
		end
	end
	local focus = if selected and selected.visible and self.ships[selected.id] == selected then selected else nil
	Glow.update(focus)
end

function ShipRenderer.setSelected(id)
	if active then
		active.selectedId = id
	end
end
function ShipRenderer.smokeScreen(x, z, seconds)
	return active and active.sky and active.sky:screen(x, z, seconds, workspace:GetServerTimeNow())
end
function ShipRenderer.getVisualPose(id)
	local ship = active and active.ships[id]
	if ship then
		return ship.transform, table.clone(ship.pose)
	end
	return nil, nil
end
function ShipRenderer.setHovered(id)
	if active then
		active.hoveredId = id
	end
end
function ShipRenderer:destroy()
	if active == self then
		Glow.stop()
		active = nil
	end
	for _, pool in self.pools do
		pool:destroy()
	end
	if self.look then
		self.look:destroy()
	end
	self.surface:destroy()
	if self.sky then
		self.sky:destroy()
	end
	self.bucket:release(self.folder)
	table.clear(self.ships)
end
return ShipRenderer
