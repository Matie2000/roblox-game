--!nonstrict
-- КОСМОС · слот 1 · Star Sprout · Common. Мультяшный (22 сентября 2026,
-- Toon): росток с S-изгибом и узлами, листья-полумесяцы спиралью со
-- светящейся кромкой и прожилкой, звезда на макушке с тремя спутниками
-- на лучах, сеянцы вокруг, кратеры и жилы света у подножия.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, BLOCK = T.BALL, T.BLOCK
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local LF, LF_L, GL = C(60, 120, 170), C(90, 170, 210), K.GL
local STAR = K.STAR

local function sprout(m, base, h, s, leaves)
	local pts = { base, base + V3(2 * s, h * 0.35, 0), base + V3(-1.5 * s, h * 0.7, 1 * s), base + V3(1 * s, h, 0) }
	T.rope(m, pts, 2.2 * s, 1.2 * s, LF, LF_L)
	for k = 2, 3 do
		part(m, BALL, V3(2.6 * s, 0.9 * s, 2.6 * s), CFrame.new(pts[k]), LF_L)
	end
	for i = 1, many(leaves, math.floor(leaves * 0.5)) do
		local t = 0.15 + (i / leaves) * 0.75
		local seg = math.min(3, math.floor(t * 3) + 1)
		local at = pts[seg]:Lerp(pts[seg + 1], t * 3 - (seg - 1))
		local a = i * 1.9
		local lf = CFrame.new(at) * CFrame.Angles(0, -a, 0) * CFrame.new(2.6 * s, 0.4, 0) * CFrame.Angles(0, 0, rad(-25))
		local ls = s * (0.7 + (1 - t) * 0.5)
		K.crescent(m, lf, ls, (i % 2 == 0) and LF_L or LF)
		part(m, BALL, V3(0.3, 3.4 * ls, 0.5), lf * CFrame.new(0.4 * ls, 0, 0.3), LF_L)
		T.cyl(m, at, (lf * CFrame.new(-1.2 * ls, 0, 0)).Position, 0.5 * s, LF, 0.2)
	end
	return pts[4]
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.DUST, K.DUST_D)
	local top = sprout(m, V3(0, G + 1, 0), 30, 1.1, 14)
	K.star(m, top + V3(0, 3.5, 0), 1.4, STAR)
	T.glow(m:GetChildren()[#m:GetChildren()], STAR, 10, 0.4)
	for i = 1, 3 do
		local a = i * 2.1 + 0.3
		local sat = top + V3(math.cos(a) * 5, 5 + i, math.sin(a) * 5)
		local ray = T.cyl(m, top + V3(0, 3.5, 0), sat, 0.35, GL, 0, NEON)
		ray.Transparency = 0.3
		K.star(m, sat, 0.5, T.WHITE)
		for k = 1, 2 do
			local d = part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new((top + V3(0, 3.5, 0)):Lerp(sat, k / 3)), T.WHITE, NEON)
			d.Transparency = 0.2
		end
	end
	for i, o in ipairs({ { 7, 3, 0.55 }, { -6.5, -2, 0.45 }, { 2, -7.5, 0.4 }, { -4, 6.5, 0.35 } }) do
		local t2 = sprout(m, V3(o[1], G + 1, o[2]), 14 * o[3] * 1.8, o[3], 6)
		K.star(m, t2 + V3(0, 2, 0), 0.6 + i * 0.1, STAR)
	end
	K.crescent(m, CFrame.new(6, G + 1.2, -6) * CFrame.Angles(rad(80), 0.6, 0), 0.8, LF)
	K.floor(m, G, 0.7, { motes = 10 })
	T.snail(m, CFrame.new(-6.4, G + 0.6, 6) * CFrame.Angles(0, rad(40), 0), 0.9, C(110, 190, 230), C(70, 130, 180), C(200, 220, 240))
end

function M.seed(m)
	K.seedPad(m)
	-- звёздочка-семя: пятилучевая звезда стоймя на камешке с кратером,
	-- светится, полумесяц-листок, крошки
	part(m, BALL, V3(9, 4, 8), CFrame.new(0, 2.2, 0), K.ROCK)
	K.crater(m, V3(2, 3.6, -1.2), 2.6)
	local cf = CFrame.new(0, 9, 0) * CFrame.Angles(0, 0, rad(-8))
	for k = 0, 4 do
		part(m, BLOCK, V3(2.4, 8, 2.0), cf * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 2.6, 0), STAR)
		part(m, BALL, V3(1.2, 1.2, 1.2), cf * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 6.6, 0), C(255, 250, 220))
	end
	part(m, BALL, V3(5.5, 5.5, 4), cf, C(255, 250, 220))
	local core = part(m, BALL, V3(3, 3, 3), cf, T.WHITE, NEON)
	core.Transparency = 0.2
	for i = 1, many(8, 4) do
		local a = i * 0.785
		local p = part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * 6, 6 + (i % 3) * 3, math.sin(a) * 6), GL, NEON)
		p.Transparency = 0.2
	end
	K.crescent(m, CFrame.new(5.6, 3, 2) * CFrame.Angles(rad(70), 0.4, 0), 0.7, LF)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 1.2)
end

return M
