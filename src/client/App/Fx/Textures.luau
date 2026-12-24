-- Small client-only procedural textures. One image per pattern, shared
-- across all pooled rigs. Denied or exhausted budgets use plain geometry.
local Textures = {}
local images = {}
local function sprite(x, y, t, fire)
	local r = math.sqrt(x * x + y * y)
	local f = math.noise(x * 2.6, y * 2.6, t * 2)
	local swirl = math.noise(4 * x + f, 4 * y - t * 1.5, 3 + t)
	local edge = math.clamp((0.73 + 0.22 * f + 0.14 * swirl - r) * 5, 0, 1)
	if fire then
		local h = math.clamp(1.33 - r * 0.72 - t * 0.92 + 0.48 * f + 0.32 * swirl, 0, 1)
		return math.min(1, 2.8 * h), h ^ 1.6, h ^ 5, edge * math.min(1, h * 2.5)
	end
	local a = math.clamp(0.73 + 0.34 * f - 0.24 * swirl - y * 0.12, 0, 1)
	return a, a, a, edge
end
function Textures.pixels(name, size, yieldRow)
	local grid = if name == "Fireball" or name == "Smoke" then 8 else 1
	local side = size / grid
	local out = buffer.create(size * size * 4)
	for j = 0, size - 1 do
		for i = 0, size - 1 do
			local x, y = ((i % side) + 0.5) * 2 / side - 1, ((j % side) + 0.5) * 2 / side - 1
			local r, g, b, a = 1, 1, 1, 0
			if grid == 8 then
				local t = (math.floor(j / side) * 8 + math.floor(i / side)) / 63
				r, g, b, a = sprite(x, y, t, name == "Fireball")
			elseif name == "Wake" then
				local n = math.noise(x * 5, y * 10, 3) + 0.4 * math.noise(x * 22, y * 28)
				local band = math.max(0, 1 - math.abs(math.abs(y) - 0.8 - 0.07 * n) * 6)
				local wash = math.max(0, 1 - 3 * math.abs(y))
				a = (band + wash * 0.75) * math.clamp(0.55 + n, 0, 1)
			else
				local rim = math.sqrt(x * x + y * y)
				local n = math.noise(3 * x, 4 * y, 2)
				if name == "Ring" then
					a = math.clamp(1 - math.abs(rim - 0.89 + 0.015 * n) * 17, 0, 1)
				else
					a = math.clamp((0.74 + 0.29 * n - rim) * 5, 0, 1) * (0.81 + 0.16 * n)
				end
			end
			local k = (j * size + i) * 4
			buffer.writeu8(out, k, r * 255)
			buffer.writeu8(out, k + 1, g * 255)
			buffer.writeu8(out, k + 2, b * 255)
			buffer.writeu8(out, k + 3, a * 255)
		end
		if yieldRow and j % 16 == 15 then
			yieldRow()
		end
	end
	return out
end
function Textures.prepare(name)
	if images[name] ~= nil then
		return
	end
	images[name] = false
	task.spawn(function()
		local image
		local ok = pcall(function()
			local size = if name == "Fireball" or name == "Smoke" then 256 else 64
			local service = game:GetService("AssetService")
			image = service:CreateEditableImage({ Size = Vector2.new(size, size) })
			if image then
				local pixels = Textures.pixels(name, size, if size > 64 then task.wait else nil)
				image:WritePixelsBuffer(Vector2.zero, image.Size, pixels)
				images[name] = image
			end
		end)
		if not ok and image then
			image:Destroy()
		end
	end)
end
function Textures.bind(target, property, name)
	local image = images[name]
	if not image then
		return false
	end
	return pcall(function()
		target[property] = Content.fromObject(image)
	end)
end
return Textures
