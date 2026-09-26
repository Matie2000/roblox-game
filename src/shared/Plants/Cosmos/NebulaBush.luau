--!nonstrict
-- КОСМОС · слот 3 · Nebula Bush · Uncommon. Мультяшный (Toon): куст из
-- полупрозрачных облаков-туманностей (лиловый, маджента, бирюза) на
-- тёмных ветках с узлами, внутри звёзды-точки и линии созвездий, планетка
-- в ветвях, туманная лужа у подножия.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3 = Vector3.new
local NEON = T.NEON

local BR, BR_L = C(40, 34, 60), C(60, 50, 90)
local NB = { C(170, 110, 240), C(240, 110, 220), C(110, 220, 240) }

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.DUST, K.DUST_D)
	local c = V3(0, G + 12, 0)
	part(m, BALL, V3(8, 4, 8), CFrame.new(0, G + 1.6, 0), BR)
	part(m, BALL, V3(5, 2.6, 5), CFrame.new(0, G + 2.8, 0), BR_L)
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.2
		local mid = V3(math.cos(a) * 3, G + 7, math.sin(a) * 3)
		local to = c + V3(math.cos(a) * 7, (i % 3) * 3 - 2, math.sin(a) * 7)
		T.rope(m, { V3(0, G + 1, 0), mid, to }, 2.0, 1.2, BR, BR_L)
		part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(mid), BR_L)
		T.cyl(m, mid, mid + V3(-math.sin(a) * 3, 2, math.cos(a) * 3), 0.8, BR_L, 0.3)
	end
	local clouds = { { 0, 0, 0, 24, 18, 22 }, { 9, 3, 5, 16, 12, 14 }, { -9, 2, -4, 16, 12, 14 }, { 3, -2, -10, 14, 10, 12 }, { -3, 7, 3, 14, 10, 12 }, { 7, 5, -6, 11, 8, 10 }, { -8, -3, 6, 11, 8, 10 }, { 1, 10, -3, 9, 7, 8 } }
	local rng = Random.new(3)
	for i, o in ipairs(clouds) do
		local col = NB[(i % 3) + 1]
		local cc = c + V3(o[1], o[2], o[3])
		local b = part(m, BALL, V3(o[4], o[5], o[6]), CFrame.new(cc), col)
		b.Transparency = 0.35
		local core = part(m, BALL, V3(o[4] * 0.55, o[5] * 0.5, o[6] * 0.5), CFrame.new(cc), col:Lerp(T.WHITE, 0.3))
		core.Transparency = 0.5
		local hi = part(m, BALL, V3(o[4] * 0.3, o[5] * 0.22, o[6] * 0.3), CFrame.new(cc + V3(-o[4] * 0.2, o[5] * 0.3, -o[6] * 0.2)), T.WHITE)
		hi.Transparency = 0.55
		for _ = 1, many(6, 3) do
			local at = cc + V3(rng:NextNumber(-o[4] * 0.4, o[4] * 0.4), rng:NextNumber(-o[5] * 0.35, o[5] * 0.35), rng:NextNumber(-o[6] * 0.4, o[6] * 0.4))
			local s = part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(at), T.WHITE, NEON)
			s.Transparency = 0.1
		end
	end
	-- созвездия по фасаду и по боку
	K.constellation(m, { c + V3(-8, 4, 11), c + V3(-2, 7, 12), c + V3(4, 3, 12), c + V3(8, 6, 10) }, T.WHITE)
	K.constellation(m, { c + V3(12, -2, 2), c + V3(13, 2, -2), c + V3(11, 5, -5) }, K.GL, 0.8)
	-- планетка в ветвях
	K.planet(m, c + V3(-10, -6, 6), 4.4, { C(120, 200, 255), C(180, 230, 255) }, true, 1)
	-- туманная лужа у подножия
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.3
		local p = part(m, BALL, V3(6, 1.2, 5), CFrame.new(math.cos(a) * 5, G + 0.6, math.sin(a) * 5), NB[(i % 3) + 1])
		p.Transparency = 0.5
	end
	K.floor(m, G, 0.9, { glow = NB[1], motes = 10 })
end

function M.seed(m)
	K.seedPad(m)
	-- клубок туманности на ветке с узлом, внутри звезда и созвездие
	local p0, p1 = V3(-4, 1.2, 0), V3(0, 6, 0.5)
	T.cyl(m, p0, p1, 1.8, BR, 0.5)
	part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(p1), BR_L)
	T.cyl(m, p1, p1 + V3(2.4, 1.6, -1), 0.9, BR_L, 0.3)
	local c = p1 + V3(0, 5, 0)
	for i, o in ipairs({ { 0, 0, 0, 12, 10, 11 }, { 4, 2, 2, 8, 7, 7 }, { -4, 1, -2, 8, 7, 7 }, { 1, -3, 4, 6, 5, 6 }, { -1, 4, -3, 5, 4, 5 } }) do
		local b = part(m, BALL, V3(o[4], o[5], o[6]), CFrame.new(c + V3(o[1], o[2], o[3])), NB[(i % 3) + 1])
		b.Transparency = 0.35
	end
	part(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(c), T.WHITE, NEON)
	for i = 1, many(8, 4) do
		local a = i * 0.785
		part(m, BALL, V3(0.8, 0.8, 0.8), CFrame.new(c + V3(math.cos(a) * 3.6, (i % 3) - 1, math.sin(a) * 3.6)), T.WHITE, NEON)
	end
	K.constellation(m, { c + V3(-3, 2, 5.6), c + V3(0, 4, 6), c + V3(3, 2.6, 5.4) }, T.WHITE, 0.6)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 2.0)
end

return M
