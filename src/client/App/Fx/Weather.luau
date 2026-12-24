local Budget = require("../Render/Budget")
local Pool = require("../Render/Pool")
local Pattern = require("./WeatherPattern")
local Weather = {}
local v = Vector3.new
local rgb = Color3.fromRGB

-- Camera-local precipitation is cosmetic. The optional screen request
-- never touches snapshots, visibility tests, selection or targeting.
function Weather.new(parent, water)
	if not ColorSequence then
		return nil
	end
	local weather = { rigs = {}, screens = {} }
	local function layer(name, size, tint, diameter, life, alpha)
		local function create()
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Size = size
			p.Transparency = 1
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Rate = 0
			e.Size = NumberSequence.new(diameter * 0.75, diameter)
			e.Color = ColorSequence.new(tint)
			e.Transparency = NumberSequence.new(alpha, 1)
			e.Lifetime = NumberRange.new(life)
			e.Parent = p
			return p
		end
		local p, pool = Pool.checkout("weather/" .. name, create, function(root)
			root.Parent = nil
			root.ParticleEmitter:Clear()
		end, 2)
		p.Parent = parent
		table.insert(weather.rigs, { p, pool })
		return p, p.ParticleEmitter
	end
	local roof, rain = layer("RainSheet", v(160, 1, 125), rgb(199, 226, 240), 6, 0.75, 0.53)
	rain.Speed = NumberRange.new(128, 156)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Squash = NumberSequence.new(0.92)
	rain.LockedToPart = true
	local waterPatch, splashes = layer("Raindrops", v(210, 0.4, 210), rgb(237, 251, 255), 3, 0.46, 0.14)
	splashes.Speed = NumberRange.new(6, 9)
	splashes.Acceleration = v(0, -31, 0)
	local bank, mist = layer("FogBank", v(480, 32, 240), rgb(178, 200, 206), 95, 7, 0.78)
	mist.Speed = NumberRange.new(1, 3)
	local strike, pool = Pool.instance("PointLight", "weather")
	strike.Enabled = false
	strike.Color = rgb(190, 214, 255)
	strike.Range = 60
	strike.Parent = waterPatch
	-- Reuse two screen emitters, including across renderer resets.
	for i = 1, 2 do
		local part, smoke = layer("Screen", v(140, 15, 38), rgb(111, 122, 127), 70, 8, 0.24)
		smoke.Speed = NumberRange.new(4, 9)
		weather.screens[i] = { part = part, e = smoke, untilTime = 0 }
	end
	function weather:screen(x, z, seconds, now)
		for _, slot in self.screens do
			if slot.untilTime <= now then
				slot.e:Clear()
				slot.part.CFrame = CFrame.new(x, water(x, z) + 10, z)
				slot.untilTime = now + math.clamp(seconds, 0, 60)
				return true
			end
		end
		return false
	end
	function weather:update(state, camera, t, q)
		local focus, eye = camera.Focus.Position, camera.CFrame.Position
		local distance = (focus - eye).Magnitude
		local sheet, rate, fog, flash = Pattern.values(state, t, q, distance)
		local wind = CFrame.Angles(0, -math.rad(state.windFrom_deg), 0)
			:VectorToWorldSpace(v(0, 0, state.windSpeed_mps or 14))
		rain.Acceleration = wind * 2
		mist.Acceleration = wind * 0.18
		local near = camera.CFrame.Position + camera.CFrame.LookVector * 75
		roof.CFrame = CFrame.new(near + v(0, 55, 0))
		local x, z = focus.X, focus.Z
		waterPatch.CFrame = CFrame.new(x, water(x, z) + 1, z)
		bank.CFrame = CFrame.new(x + math.sin(t * 0.04) * 320, 17, z - 195)
		if self.previous and (focus - self.previous).Magnitude > 180 then
			splashes:Clear()
			mist:Clear()
		end
		self.previous = focus
		Budget.rate(rain, sheet)
		Budget.rate(splashes, rate)
		Budget.rate(mist, fog)
		Budget.enable("light", strike, flash > 0)
		strike.Brightness = flash * 8
		for _, slot in self.screens do
			slot.e.Acceleration = wind * 0.1
			Budget.rate(slot.e, if slot.untilTime > t then q * 3 else 0)
		end
		return flash
	end
	function weather:destroy()
		pool:release(strike)
		for _, rig in self.rigs do
			rig[2]:release(rig[1])
		end
	end
	return weather
end
return Weather
