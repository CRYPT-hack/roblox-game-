--!strict
-- Deterministic, portable PRNG: xoshiro128** on 32-bit words using only bit32
-- and small multipliers (products stay below 2^53, so doubles are exact).
-- The same seed gives the same stream on the server, every client and Lune.
local M = 0xFFFFFFFF
local band, bxor, lshift, rshift, lrotate = bit32.band, bit32.bxor, bit32.lshift, bit32.rshift, bit32.lrotate

export type Rng = { s: { number }, spare: number? }

local Rng = {}

local function xorshift32(x: number): number
	x = bxor(x, lshift(x, 13))
	x = bxor(x, rshift(x, 17))
	return bxor(x, lshift(x, 5))
end

-- Mix a seed and an index into a new non-zero 32-bit seed (per-shell streams).
function Rng.derive(seed: number, index: number): number
	local x = band(math.floor(seed), M)
	x = bxor(x, band(math.floor(index) * 0x9E37 + 0x79B9, M))
	for _ = 1, 3 do
		x = xorshift32(if x == 0 then 0x6D2B79F5 else x)
	end
	return if x == 0 then 0x6D2B79F5 else x
end

function Rng.new(seed: number): Rng
	local x = band(math.floor(seed), M)
	if x == 0 then
		x = 0x9E3779B9
	end
	local s = table.create(4, 0)
	for i = 1, 4 do
		x = xorshift32(x)
		s[i] = x
	end
	return { s = s, spare = nil }
end

function Rng.nextU32(r: Rng): number
	local s = r.s
	local result = band(lrotate(band(s[2] * 5, M), 7) * 9, M)
	local t = lshift(s[2], 9)
	s[3] = bxor(s[3], s[1])
	s[4] = bxor(s[4], s[2])
	s[2] = bxor(s[2], s[3])
	s[1] = bxor(s[1], s[4])
	s[3] = bxor(s[3], t)
	s[4] = lrotate(s[4], 11)
	return result
end

-- Uniform in [0, 1).
function Rng.next(r: Rng): number
	return Rng.nextU32(r) / 4294967296
end

-- Uniform in (0, 1], safe for log().
function Rng.nextOpen(r: Rng): number
	return (Rng.nextU32(r) + 1) / 4294967296
end

-- Standard normal via Box-Muller; caches the second value.
function Rng.gaussian(r: Rng): number
	local spare = r.spare
	if spare then
		r.spare = nil
		return spare
	end
	local u1, u2 = Rng.nextOpen(r), Rng.next(r)
	local mag = math.sqrt(-2 * math.log(u1))
	local a = 2 * math.pi * u2
	r.spare = mag * math.sin(a)
	return mag * math.cos(a)
end

-- True with probability p.
function Rng.chance(r: Rng, p: number): boolean
	return Rng.next(r) < p
end

return table.freeze(Rng)
