--!nonstrict
-- КОСМОС · слот 8 · Cosmic Tree · Legendary. Мультяшный (Toon): тёмное
-- дерево с жилами света, крона — тёмно-синие массы со звёздами и
-- созвездиями, в ветвях планеты с кольцами и луны на кронштейнах, орбита
-- вокруг кроны, комета над макушкой — единственная лампа биома.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local BK, BK_D = C(50, 44, 70), C(36, 30, 52)
local NV, NV_D, NV_L = C(50, 60, 130), C(36, 40, 96), C(80, 100, 180)
local PLANETS = { { C(255, 150, 80), C(255, 200, 120) }, { C(120, 200, 255), C(180, 230, 255) }, { C(200, 120, 240), C(230, 180, 255) }, { C(120, 220, 160), C(180, 240, 200) } }

local M = {}

function M.plant(m)
	local G = T.mound(m, 10, K.DUST, K.DUST_D)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-3))
	local top = T.trunk(m, base, 26, 7, BK, BK_D, 6)
	for i = 1, many(5, 3) do
		local a = i * 1.26 + 0.4
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 5.6, -0.3, math.sin(a) * 5.6), 2.2, BK_D, 0.4)
	end
	for k = 1, many(5, 3) do
		local v = part(m, BALL, V3(0.4, 7, 0.5), base * CFrame.Angles(0, k * 1.3, 0) * CFrame.new(0, 4 + k * 4, -3.4) * CFrame.Angles(0, 0, rad(10)), K.GL, NEON)
		v.Transparency = 0.2
	end
	for _, s in ipairs({ { 1, 0.3 }, { -0.9, 0.5 }, { 0.2, -1 }, { -0.5, -0.8 }, { 0.7, -0.7 }, { -0.3, 0.95 } }) do
		local to = top + V3(s[1] * 11, 7, s[2] * 11)
		T.limb(m, top - V3(0, 2, 0), to, 2.8, BK_D)
		T.limb(m, to, to + V3(s[1] * 4, 5, s[2] * 4), 1.8, BK_D)
		T.limb(m, to, to + V3(-s[2] * 3, 4, s[1] * 3), 1.2, BK_D)
	end
	local cy = top.Y + 12
	local skin = T.crown(m, V3(0, cy, 0), {
		{ 0, 0, 0, 34, 22, 32, NV },
		{ 11, 4, 7, 24, 16, 22, NV_L },
		{ -12, 3, -5, 24, 16, 22, NV_D },
		{ 2, -3, -13, 22, 14, 20, NV },
		{ -1, 9, 3, 22, 13, 20, NV_L },
		{ 8, -2, 12, 20, 13, 18, NV_D },
	}, 34, 4.6, NV_L, NV_D, 88)
	-- звёзды по коже кроны, созвездия из них
	local r = Random.new(88)
	local stars = {}
	for _ = 1, many(36, 16) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 1.2)
		local dir = T.dir(a, e)
		local at = V3(0, cy, 0) + dir * (skin(dir) - 0.2)
		local s = part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(at), T.WHITE, NEON)
		s.Transparency = 0.1
		table.insert(stars, at)
	end
	for i = 1, many(6, 3) do
		local a1, a2 = stars[i * 2 - 1], stars[i * 2]
		if a1 and a2 and (a1 - a2).Magnitude < 14 then
			local l = T.cyl(m, a1, a2, 0.25, T.WHITE, 0, NEON)
			l.Transparency = 0.4
		end
	end
	-- планеты в ветвях и под кроной на кронштейнах
	local spots = { { 0.3, -0.4, 7, true, 1 }, { 2.4, -0.3, 5.5, false, 2 }, { 4.4, -0.5, 6, true, 0 }, { 1.4, 0.9, 5, false, 1 }, { 3.6, 0.8, 4.5, false, 0 }, { 5.4, 0.2, 5, false, 2 }, { 0.9, 0.3, 4, true, 0 } }
	for i, sp in ipairs(spots) do
		local dir = T.dir(sp[1], sp[2])
		local at = V3(0, cy, 0) + dir * (skin(dir) + sp[3] * 0.5)
		T.cyl(m, V3(0, cy, 0) + dir * (skin(dir) - 1), at, 0.6, BK_D, 0.3)
		K.planet(m, at, sp[3], PLANETS[(i % 4) + 1], sp[4], sp[5])
	end
	-- орбита вокруг кроны с бусами
	K.orbit(m, CFrame.new(0, cy - 2, 0) * CFrame.Angles(rad(14), 0.5, 0), 22, 36, K.ROCK_L, 0.5)
	for k = 1, many(6, 3) do
		local a = k * 1.05
		local o = CFrame.new(0, cy - 2, 0) * CFrame.Angles(rad(14), 0.5, 0) * CFrame.new(math.cos(a) * 22, 0, math.sin(a) * 22)
		part(m, BALL, V3(1.4, 1.4, 1.4), o, T.WHITE, NEON)
	end
	-- комета над макушкой — лампа
	local cm = V3(-10, cy + 20, 4)
	local head = part(m, BALL, V3(4.4, 4.4, 4.4), CFrame.new(cm), T.WHITE, NEON)
	T.glow(head, C(200, 220, 255), 30, 1.6)
	for k = 1, 6 do
		local t = part(m, BALL, V3(3.6 - k * 0.45, 3.6 - k * 0.45, 3.6 - k * 0.45), CFrame.new(cm + V3(k * 3.2, k * 1.1, -k * 1.5)), C(120, 200, 255), NEON)
		t.Transparency = 0.2 + k * 0.11
		if k % 2 == 0 then
			local sp = part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(cm + V3(k * 3.2 + 1, k * 1.1 + 1.4, -k * 1.5)), T.WHITE, NEON)
			sp.Transparency = 0.2
		end
	end
	K.floor(m, G, 0.3, { motes = 14 })
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.2
		K.star(m, V3(math.cos(a) * 8, G + 1.6, math.sin(a) * 8), 0.35, T.WHITE, 4, CFrame.Angles(rad(90), 0, 0))
	end
end

function M.seed(m)
	K.seedPad(m)
	-- планета с кольцом на камешке с кратером, две луны, орбита-обруч,
	-- искры
	part(m, BALL, V3(10, 4, 9), CFrame.new(0, 2.2, 0), K.ROCK)
	K.crater(m, V3(-2.6, 3.6, 1.6), 2.4)
	K.planet(m, V3(0, 9.5, 0), 10, PLANETS[1], true, 2)
	K.orbit(m, CFrame.new(0, 9.5, 0) * CFrame.Angles(rad(-30), 0, 0), 8.2, 20, K.ROCK_L, 0.4)
	local core = part(m, BALL, V3(2, 2, 2), CFrame.new(0, 9.5, 0), T.WHITE, NEON)
	core.Transparency = 0.5
	for i = 1, many(8, 4) do
		local a = i * 0.785
		local s = part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * 7, 6 + (i % 3) * 3, math.sin(a) * 7), T.WHITE, NEON)
		s.Transparency = 0.2
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 1.4)
end

return M
