--!nonstrict
-- КОСМОС · слот 7 · Galaxy Willow · Epic. Мультяшный (Toon): ива с тёмным
-- стволом в кольцах и жилах света, крона — спиральный диск галактики
-- с двумя рукавами, с него свисают нити звёзд-бус, у подножия пыль,
-- кратеры и звёздная крошка, планетка на орбите.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local BK, BK_D = C(50, 44, 70), C(36, 30, 52)
local GX = { C(170, 120, 255), C(120, 200, 255), C(255, 140, 230) }

local M = {}

function M.plant(m)
	local G = T.mound(m, 10, K.DUST, K.DUST_D)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(3), 0, rad(-4))
	local top = T.trunk(m, base, 22, 6, BK, BK_D, 5)
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.4
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 5, -0.3, math.sin(a) * 5), 2.0, BK_D, 0.4)
	end
	for k = 1, many(4, 2) do
		local v = part(m, BALL, V3(0.4, 6, 0.5), base * CFrame.Angles(0, k * 1.6, 0) * CFrame.new(0, 4 + k * 3.6, -2.9) * CFrame.Angles(0, 0, rad(12)), GX[(k % 3) + 1], NEON)
		v.Transparency = 0.2
	end
	for i, s in ipairs({ { 1, 0.3 }, { -0.9, 0.5 }, { 0.2, -1 }, { -0.5, -0.8 }, { 0.7, 0.9 } }) do
		local to = top + V3(s[1] * 10, 5, s[2] * 10)
		T.limb(m, top - V3(0, 2, 0), to, 2.4, BK_D)
		T.limb(m, to, to + V3(s[1] * 3, 3, s[2] * 3), 1.4, BK_D)
		if i % 2 == 0 then
			K.star(m, to + V3(0, 2, 0), 0.4, T.WHITE)
		end
	end
	-- диск галактики: наклонённый к зрителю, ярусы полупрозрачных дисков и
	-- два спиральных рукава из шаров с искрами между ними
	local c = top + V3(0, 7, 0)
	local gf = CFrame.new(c) * CFrame.Angles(rad(18), 0, 0)
	for k, o in ipairs({ { 34, 3.2, 0.45 }, { 24, 3.6, 0.35 }, { 14, 4.2, 0.2 } }) do
		local d = part(m, BALL, V3(o[1], o[2], o[1]), gf * CFrame.new(0, k * 0.2, 0), GX[k])
		d.Transparency = o[3]
	end
	local core = part(m, BALL, V3(7, 5, 7), gf, T.WHITE, NEON)
	core.Transparency = 0.1
	T.glow(core, C(200, 180, 255), 22, 0.9)
	part(m, BALL, V3(4, 3, 4), gf * CFrame.new(0, 2.4, 0), C(255, 240, 220))
	for arm = 0, 1 do
		for i = 1, many(16, 8) do
			local t = i / 16
			local a = arm * math.pi + t * math.pi * 1.6
			local r = 4 + t * 13
			local s = 2.2 - t * 1.2
			local b = part(m, BALL, V3(s, s * 0.7, s), gf * CFrame.new(math.cos(a) * r, 1.2, math.sin(a) * r), (i % 2 == 0) and T.WHITE or GX[(i % 3) + 1], NEON)
			b.Transparency = 0.1
			if i % 3 == 0 then
				local sp = part(m, BALL, V3(0.6, 0.6, 0.6), gf * CFrame.new(math.cos(a + 0.3) * (r + 1.5), 1.8, math.sin(a + 0.3) * (r + 1.5)), T.WHITE, NEON)
				sp.Transparency = 0.2
			end
		end
	end
	-- свисающие нити звёзд по кромке диска с бусиной на конце
	local n = many(16, 8)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local p0 = (gf * CFrame.new(math.cos(a) * 15, 0, math.sin(a) * 15)).Position
		local len = 12 + (i % 3) * 4
		local th = T.cyl(m, p0, p0 - V3(0, len, 0), 0.35, C(120, 100, 180), 0.2)
		th.Transparency = 0.3
		for k = 0, math.floor(len / 2.4) do
			local s = part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(p0 - V3(0, k * 2.4 + 0.8, 0)), (k % 2 == 0) and T.WHITE or GX[(i % 3) + 1], NEON)
			s.Transparency = 0.15
		end
		K.star(m, p0 - V3(0, len + 1.2, 0), 0.35, GX[(i % 3) + 1])
	end
	-- планетка на орбите вокруг ствола
	K.orbit(m, CFrame.new(top - V3(0, 6, 0)) * CFrame.Angles(rad(12), 0, 0), 13, 26, K.ROCK_L, 0.4)
	K.planet(m, top + V3(13, -6, 2), 3.6, { C(255, 150, 80), C(255, 200, 120) }, false, 1)
	K.floor(m, G, 0.4, { glow = GX[1], motes = 12 })
end

function M.seed(m)
	K.seedPad(m)
	-- галактика-диск на камешке с кратером, наклонена к зрителю, с ядром,
	-- рукавами и нитью-бусами
	part(m, BALL, V3(10, 4, 9), CFrame.new(0, 2.2, 0), K.ROCK)
	K.crater(m, V3(2.4, 3.6, -1.6), 2.4)
	local gf = CFrame.new(0, 8, 0) * CFrame.Angles(rad(25), 0, rad(6))
	for k, o in ipairs({ { 15, 2.2, 0.4 }, { 10, 2.6, 0.3 } }) do
		local d = part(m, BALL, V3(o[1], o[2], o[1]), gf * CFrame.new(0, k * 0.2, 0), GX[k])
		d.Transparency = o[3]
	end
	part(m, BALL, V3(3.6, 2.6, 3.6), gf, T.WHITE, NEON)
	for arm = 0, 1 do
		for i = 1, many(8, 4) do
			local t = i / 8
			local a = arm * math.pi + t * math.pi * 1.5
			local r = 1.8 + t * 5.6
			part(m, BALL, V3(1.2 - t * 0.5, 0.8, 1.2 - t * 0.5), gf * CFrame.new(math.cos(a) * r, 0.9, math.sin(a) * r), (i % 2 == 0) and T.WHITE or GX[(i % 3) + 1], NEON)
		end
	end
	for k = 1, many(4, 2) do
		local s = part(m, BALL, V3(0.9, 0.9, 0.9), gf * CFrame.new(6.4, -k * 1.6, 2), (k % 2 == 0) and T.WHITE or GX[2], NEON)
		s.Transparency = 0.2
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.9)
end

return M
