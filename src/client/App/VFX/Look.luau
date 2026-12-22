local Look = {}
Look.names = { "Low", "Medium", "High", "Ultra" }

function Look.limit(name)
	local n = tonumber(string.match(name, "%d+$")) or 6
	return if n <= 2 then 1 elseif n <= 5 then 2 elseif n <= 8 then 3 else 4
end

-- Require sustained headroom before restoring a tier.
function Look.adapt(level, limit, seconds)
	if seconds > 0.020 then
		return math.max(1, math.min(limit, level - 1))
	end
	return math.min(limit, level + (if seconds < 0.017 then 1 else 0))
end

function Look.water(height, curvature, distance, grazing)
	local shallow = math.clamp(1 - distance / 360, 0, 1)
	local foam = math.clamp(curvature * 0.45 + math.max(0, 1 - distance / 38), 0, 1)
	local tint = math.clamp(shallow * 0.78 + grazing * 0.18 - height * 0.025, 0, 1)
	return tint, foam
end

function Look.finish(id)
	local seed = 17
	for i = 1, #id do
		seed = (seed * 31 + string.byte(id, i)) % 997
	end
	return (seed % 23) / 22
end

function Look.power(speed, maximum)
	return math.clamp(math.abs(speed) / maximum, 0, 1)
end
function Look.glint(t, i, q)
	local phase = (t * 0.38 + i * 0.618034) % 1
	return phase, math.sin(phase * math.pi) ^ 4 * math.clamp(q * 32 - i + 1, 0, 1)
end
return Look
