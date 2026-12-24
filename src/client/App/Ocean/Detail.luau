-- Periodic tangent-space normal data. No geometry or clock dependencies.
local Detail = {}
function Detail.normal(u, v)
	local a = 2 * math.pi * u
	local b = 2 * math.pi * v
	local x = 0.10 * math.sin(4 * a + 3 * b) + 0.065 * math.sin(11 * a - 5 * b) + 0.05 * math.cos(21 * a + 4 * b)
	local y = 0.06 * math.sin(3 * a + 5 * b) + 0.04 * math.sin(13 * b - 2 * a) + 0.035 * math.cos(10 * a + 17 * b)
	local m = math.sqrt(1 + x * x + y * y)
	return x / m, y / m, 1 / m
end
function Detail.create(service, owner)
	local size = 128
	local img = service:CreateEditableImage({ Size = Vector2.new(size, size) })
	if not img then
		return
	end
	owner.normal = img
	local bytes = buffer.create(size * size * 4)
	for j = 0, size - 1 do
		for i = 0, size - 1 do
			local x, y, z = Detail.normal(i / size, j / size)
			local p = 4 * (j * size + i)
			buffer.writeu8(bytes, p, math.round((1 + x) * 127.5))
			buffer.writeu8(bytes, p + 1, math.round((1 + y) * 127.5))
			buffer.writeu8(bytes, p + 2, math.round((1 + z) * 127.5))
			buffer.writeu8(bytes, p + 3, 255)
		end
	end
	owner.pixels = bytes
	owner.shifted = buffer.create(buffer.len(bytes))
	img:WritePixelsBuffer(Vector2.zero, img.Size, bytes)
	return service:CreateSurfaceAppearanceAsync({ NormalMap = Content.fromObject(img) })
end
-- Roll whole rows of the periodic normal. Keep the sampled vertex data intact.
function Detail.shift(owner, t)
	if not owner.pixels then
		return
	end
	local row = math.floor(t * 12) % 128
	if row == owner.row then
		return
	end
	owner.row = row
	local start = row * 128 * 4
	local count = buffer.len(owner.pixels) - start
	buffer.copy(owner.shifted, 0, owner.pixels, start, count)
	if start > 0 then
		buffer.copy(owner.shifted, count, owner.pixels, 0, start)
	end
	return row
end
function Detail.scroll(owner, t)
	if Detail.shift(owner, t) then
		owner.normal:WritePixelsBuffer(Vector2.zero, owner.normal.Size, owner.shifted)
	end
end
return Detail
