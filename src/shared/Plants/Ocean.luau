--!nonstrict
-- Biome 4: ocean. Мультяшный набор «золотой середины» (22 сентября 2026):
-- язык карты через Toon, 180–320 деталей на растение.
local T = require(script.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad

local Ocean = { seeds = {}, plants = {} }
Ocean.name = "Ocean"

Ocean.order = {
	{ slot = 1, seed = "KelpSeed",     plant = "KelpFrond" },
	{ slot = 2, seed = "SeagrassSeed", plant = "SeagrassBed" },
	{ slot = 3, seed = "CoralSeed",    plant = "BrainCoral" },
	-- clam and anemone swapped by the owner: the clam is the commoner
	{ slot = 4, seed = "ClamSeed",     plant = "GiantClam" },
	{ slot = 5, seed = "BubbleSeed",   plant = "BubbleWeed" },
	{ slot = 6, seed = "FanSeed",      plant = "SeaFan" },
	{ slot = 7, seed = "AnemoneSeed",  plant = "SeaAnemone" },
	{ slot = 8, seed = "AbyssSeed",    plant = "AbyssBloom" },
}

local SAND, SAND_D = C(232, 218, 176), C(210, 194, 150)
local KELP, KELP_D, KELP_L = C(90, 176, 84), C(66, 140, 70), C(130, 210, 110)
local ROCK, ROCK_D = C(150, 160, 196), C(128, 138, 178)
local SHELLS = { C(250, 236, 206), C(255, 170, 130), C(230, 200, 210), ROCK }

-- пузырь: полупрозрачный голубой шар с бликом
local function bubble(m, at, d)
	local b = part(m, BALL, V3(d, d, d), CFrame.new(at), C(190, 230, 255))
	b.Transparency = 0.45
	part(m, BALL, V3(d * 0.3, d * 0.2, d * 0.3), CFrame.new(at + V3(-d * 0.25, d * 0.28, -d * 0.2)), T.WHITE)
	return b
end

-- ракушки и камешки на песке
local function shells(m, G, n, r0, r1, seed)
	T.scatter(m, G, n, r0, r1, function(at, a, i)
		if i % 3 == 0 then
			local sf = CFrame.new(at + V3(0, 0.5, 0)) * CFrame.Angles(0, a, 0)
			part(m, BALL, V3(2.4, 1.0, 2.0), sf, SHELLS[1])
			for k = 1, 3 do
				part(m, BALL, V3(0.4, 0.8, 1.8), sf * CFrame.new(-0.6 + k * 0.5, 0.2, 0.2), SHELLS[2])
			end
		else
			part(m, BALL, V3(2.2, 1.4, 1.9), CFrame.new(at + V3(0, 0.4, 0)) * CFrame.Angles(0, a, 0), SHELLS[(i % 4) + 1])
		end
	end, seed)
end

-- стебель ламинарии: ломаная вверх с покачиванием, листья-ленты
local function kelpStalk(m, base, h, sway, s, colA, colB)
	local prev = base
	local n = 7
	for i = 1, n do
		local t = i / n
		local nxt = base + V3(math.sin(t * 3.1 + sway) * 3.2 * s, t * h, math.cos(t * 2.3 + sway) * 2.6 * s)
		T.cyl(m, prev, nxt, 1.6 * s, colA, 0.5)
		local dirv = (nxt - prev).Unit
		local side = V3(-dirv.Z, 0, dirv.X)
		local sgn = (i % 2 == 0) and 1 or -1
		local at = prev:Lerp(nxt, 0.55)
		local lf = CFrame.lookAt(at + side * sgn * 3.6 * s, at + side * sgn * 8 + V3(0, 1.4, 0)) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(0, 0, rad(sgn * 18))
		part(m, BALL, V3(7 * s, 0.7, 4.4 * s), lf, (i % 2 == 0) and colB or colA)
		part(m, BALL, V3(6 * s, 0.6, 0.7 * s), lf * CFrame.new(0, 0.3, 0), KELP_L)
		part(m, BALL, V3(2.0 * s, 0.6, 2.6 * s), lf * CFrame.new(3.2 * s, 0, 1.4 * s), colB)
		if i % 2 == 0 then
			part(m, BALL, V3(2.2 * s, 2.6 * s, 2.2 * s), CFrame.new(nxt), KELP_L)
		end
		prev = nxt
	end
	return prev
end

-- рыбка
local function fish(m, at, yaw, col, colD)
	local ff = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, V3(4.4, 2.6, 2.2), ff, col)
	part(m, BALL, V3(0.9, 2.8, 2.4), ff * CFrame.new(-0.6, 0, 0), T.WHITE)
	part(m, BALL, V3(0.9, 2.8, 2.4), ff * CFrame.new(1.2, 0, 0), T.WHITE)
	part(m, BALL, V3(1.8, 2.0, 0.6), ff * CFrame.new(2.6, 0, 0), colD or col)
	part(m, BALL, V3(1.4, 0.5, 1.2), ff * CFrame.new(0.2, 1.3, 0), colD or col)
	part(m, BALL, V3(0.6, 0.6, 0.6), ff * CFrame.new(-1.6, 0.5, 1.0), T.INK)
end

----------------------------------------------------------------
-- СЕМЕЧКИ
----------------------------------------------------------------
function Ocean.seeds.KelpSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	T.cyl(m, V3(0, 1, 0), V3(0.6, 5, 0), 2.0, KELP_D, 0.4)
	local cf = CFrame.new(0.6, 9.2, 0) * CFrame.Angles(0, 0, rad(-6))
	T.kernel(m, cf, 9.5, 9, 9, KELP, KELP_L, KELP_D)
	T.speckle(m, cf, 9.5, 9, 9, 8, 1.2, { KELP_D, KELP_L }, 4)
	part(m, BALL, V3(4.4, 0.8, 12), cf * CFrame.new(3.6, 4.6, 0) * CFrame.Angles(0, rad(30), rad(-40)), KELP_L)
	part(m, BALL, V3(0.6, 0.7, 10), cf * CFrame.new(3.6, 4.9, 0) * CFrame.Angles(0, rad(30), rad(-40)), KELP)
	part(m, BALL, V3(3.6, 0.8, 9), cf * CFrame.new(-3.4, 4.2, 1) * CFrame.Angles(0, rad(-40), rad(38)), KELP)
	bubble(m, V3(6, 14, -1), 2.6)
	bubble(m, V3(-5, 16, 2), 1.8)
	shells(m, 0.6, 3, 4.5, 5.5, 0.4)
end

function Ocean.seeds.SeagrassSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	local SG, SG_L = C(110, 200, 90), C(150, 226, 120)
	local cf = CFrame.new(0, 4.2, 0) * CFrame.Angles(0, rad(20), rad(80))
	T.kernel(m, cf, 6.5, 9, 6, C(200, 176, 100), C(236, 216, 150), C(160, 136, 76))
	part(m, BALL, V3(0.6, 8, 0.7), cf * CFrame.new(0, 0, 3.0), C(160, 136, 76))
	for i = 1, many(9, 5) do
		local a = i * 0.7
		local lean = rad(10 + (i % 3) * 10)
		local lf = CFrame.new(math.cos(a) * 1.4, 5, math.sin(a) * 1.4) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, lean)
		local len = 10 + (i % 3) * 2.5
		part(m, BALL, V3(1.5, len, 0.7), lf * CFrame.new(0.4, len / 2, 0) * CFrame.Angles(0, 0, rad(-6)), (i % 2 == 0) and SG or SG_L)
	end
	shells(m, 0.6, 4, 4.5, 5.5, 1.2)
	bubble(m, V3(4, 15, 2), 1.6)
end

function Ocean.seeds.CoralSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	local PK, PK_D = C(255, 120, 150), C(230, 80, 120)
	part(m, BALL, V3(11, 5, 9), CFrame.new(0, 3, 0) * CFrame.Angles(0, rad(20), 0), ROCK)
	part(m, BALL, V3(6, 3, 5), CFrame.new(3, 4.6, 1), ROCK_D)
	for i, o in ipairs({ { 0, 0, 9, 0 }, { 2.6, -1.4, 7, 22 }, { -2.4, 1.6, 6.5, -20 }, { 0.8, 2.4, 5, 12 } }) do
		local cf = CFrame.new(o[1], 5, o[2]) * CFrame.Angles(0, 0, rad(o[4]))
		part(m, BALL, V3(4, o[3], 4), cf * CFrame.new(0, o[3] / 2 - 0.5, 0), (i % 2 == 0) and PK_D or PK)
		part(m, BALL, V3(3.2, 3, 3.2), cf * CFrame.new(0, o[3] - 0.8, 0), PK)
		for k = 1, 4 do
			part(m, BALL, V3(1.2, 1.0, 1.2), cf * CFrame.new(math.cos(k * 1.6) * 2.0, o[3] * 0.4 + k, math.sin(k * 1.6) * 2.0), C(255, 190, 210))
		end
	end
	bubble(m, V3(4, 15, -2), 2.0)
	shells(m, 0.6, 3, 5, 5.5, 2.2)
end

function Ocean.seeds.ClamSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	local SH, SH_D, SH_L = C(230, 190, 200), C(200, 150, 170), C(250, 226, 232)
	local lower = CFrame.new(0, 3.6, 0) * CFrame.Angles(rad(-8), 0, 0)
	part(m, BALL, V3(13, 4.6, 11), lower, SH)
	for i = 1, many(8, 4) do
		local a = -1.05 + i * 0.3
		part(m, BALL, V3(1.2, 1.2, 9), lower * CFrame.Angles(0, -a, 0) * CFrame.new(0, 2.0, -3.5), SH_D)
	end
	local upper = CFrame.new(0, 6.8, -3.6) * CFrame.Angles(rad(-42), 0, 0)
	part(m, BALL, V3(13, 4.2, 11), upper * CFrame.new(0, 0, 3.2), SH_L)
	for i = 1, many(8, 4) do
		local a = -1.05 + i * 0.3
		part(m, BALL, V3(1.2, 1.2, 9), upper * CFrame.new(0, 0, 3.2) * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.9, -3.5), SH_D)
	end
	part(m, BALL, V3(9, 3, 7.5), lower * CFrame.new(0, 2.2, 0.6), C(255, 170, 190))
	for i = 1, 5 do
		part(m, BALL, V3(1.6, 1.4, 1.6), lower * CFrame.new(-4 + i * 1.6, 3.4, 3.2), C(255, 210, 220))
	end
	part(m, BALL, V3(4.8, 4.8, 4.8), lower * CFrame.new(0, 4.6, 0.8), C(250, 246, 240))
	part(m, BALL, V3(1.4, 1.0, 1.4), lower * CFrame.new(-1.2, 6.6, -0.4), T.WHITE)
	shells(m, 0.6, 3, 5.2, 5.6, 0.9)
end

function Ocean.seeds.BubbleSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	local at = V3(0, 9.2, 0)
	bubble(m, at, 16)
	T.kernel(m, CFrame.new(at) * CFrame.Angles(rad(20), rad(30), 0), 6, 8, 6, KELP, KELP_L, KELP_D)
	part(m, BALL, V3(2.2, 0.6, 3.4), CFrame.new(at + V3(2.4, 3.8, 0)) * CFrame.Angles(0, 0, rad(-40)), KELP_L)
	bubble(m, V3(7, 4, 3), 4.4)
	bubble(m, V3(-6.5, 5, -2), 3.4)
	bubble(m, V3(2, 19, -4), 2.6)
	bubble(m, V3(-3, 21, 3), 1.6)
	shells(m, 0.6, 3, 5, 5.5, 1.7)
end

function Ocean.seeds.FanSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	local FN, FN_D = C(236, 100, 80), C(200, 70, 60)
	part(m, BALL, V3(7, 3, 6), CFrame.new(0, 1.8, 0), ROCK_D)
part(m, CYL, V3(4.5, 2.4, 2.4), CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, rad(90)), FN_D)
	local cf = CFrame.new(0, 6.4, 0)
	for i = 0, 5 do
		local a = rad(-55 + i * 22)
		part(m, BALL, V3(1.6, 12, 1.2), cf * CFrame.Angles(0, 0, a) * CFrame.new(0, 5.6, 0), (i % 2 == 0) and FN or FN_D)
		part(m, BALL, V3(2.6, 2.6, 2.2), cf * CFrame.Angles(0, 0, a) * CFrame.new(0, 11.4, 0), FN)
		for s = -1, 1, 2 do
			part(m, BALL, V3(1.0, 4, 0.9), cf * CFrame.Angles(0, 0, a) * CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, s * rad(30)) * CFrame.new(0, 2, 0), FN)
		end
	end
	local web = part(m, BALL, V3(10, 9, 0.8), cf * CFrame.new(0, 6, 0), C(255, 150, 130))
	web.Transparency = 0.25
	shells(m, 0.6, 3, 5, 5.5, 2.6)
end

function Ocean.seeds.AnemoneSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	local AN, AN_L, TIP = C(160, 90, 220), C(200, 140, 240), C(255, 200, 120)
	part(m, BALL, V3(11, 9, 11), CFrame.new(0, 5, 0), AN)
	T.speckle(m, CFrame.new(0, 5, 0), 11, 9, 11, 8, 1.2, { AN_L, C(140, 70, 200) }, 6, { -0.4, 0.5 })
	part(m, BALL, V3(9.4, 3, 9.4), CFrame.new(0, 9.4, 0), AN_L)
	for i = 1, many(12, 6) do
		local a = i / 12 * math.pi * 2
		local tf = CFrame.new(0, 9.6, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -3.4) * CFrame.Angles(rad(-55), 0, 0)
		part(m, BALL, V3(2.0, 5.4, 2.0), tf * CFrame.new(0, 2.4, 0), AN_L)
		part(m, BALL, V3(2.4, 2.4, 2.4), tf * CFrame.new(0, 5.2, 0), TIP)
	end
	part(m, BALL, V3(3.6, 3.6, 3.6), CFrame.new(0, 11.6, 0), TIP)
	shells(m, 0.6, 3, 5.2, 5.6, 0.2)
end

function Ocean.seeds.AbyssSeed(m)
	T.seedPad(m, SAND, SAND_D, 12)
	local DK, GL = C(30, 36, 70), C(80, 220, 255)
	local cf = CFrame.new(0, 8.6, 0) * CFrame.Angles(rad(6), rad(16), rad(-8))
	T.kernel(m, cf, 11, 15, 10, DK, C(70, 80, 130), nil)
	for i = 1, 3 do
		local a = i * 2.1
		for k = 0, 3 do
			local y = -5 + k * 3.2
			local g = part(m, BALL, V3(1.0, 3.6, 0.9), cf * CFrame.Angles(0, -a - k * 0.3, 0) * CFrame.new(0, y, -5.2 + math.abs(y) * 0.08) * CFrame.Angles(0, 0, rad((k % 2 == 0) and 14 or -14)), GL, T.NEON)
			g.Transparency = 0.1
		end
	end
	T.speckle(m, cf, 11, 15, 10, 8, 0.9, { C(60, 70, 120) }, 9)
	for i = 1, many(7, 3) do
		local a = i * 0.95
		local p = part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(math.cos(a) * (7 + (i % 2) * 2), 6 + (i % 3) * 4, math.sin(a) * (7 + (i % 2) * 2)), GL, T.NEON)
		p.Transparency = 0.2
	end
	shells(m, 0.6, 3, 5, 5.5, 3.0)
end

----------------------------------------------------------------
-- РАСТЕНИЯ
----------------------------------------------------------------
function Ocean.plants.KelpFrond(m)
	local G = T.mound(m, 9, SAND, SAND_D)
	part(m, BALL, V3(9, 3.4, 8), CFrame.new(0, G + 0.8, 0), ROCK_D)
	part(m, BALL, V3(5, 2.4, 4.4), CFrame.new(3.6, G + 1.2, -2.6), ROCK)
	local tops = {}
	tops[1] = kelpStalk(m, V3(0, G + 1, 0), 36, 0, 1.15, KELP, KELP_D)
	tops[2] = kelpStalk(m, V3(4.5, G + 1, 2), 26, 1.4, 0.9, KELP_D, KELP)
	tops[3] = kelpStalk(m, V3(-4, G + 1, -3), 22, 2.6, 0.8, KELP, KELP_L)
	tops[4] = kelpStalk(m, V3(2, G + 1, -5), 16, 4.0, 0.6, KELP_L, KELP)
	for i, tp in ipairs(tops) do
		part(m, BALL, V3(4, 4.4, 4), CFrame.new(tp), KELP_L)
		part(m, BALL, V3(1.4, 0.9, 1.4), CFrame.new(tp + V3(-1, 1.5, -1)), C(170, 230, 150))
		bubble(m, tp + V3(2, 3 + i, 0), 2.4)
		bubble(m, tp + V3(-1, 6 + i * 1.5, 1), 1.6)
	end
	shells(m, G, 6, 5.5, 8, 0.8)
	fish(m, V3(-8, G + 14, 5), rad(30), C(255, 200, 60), C(240, 150, 40))
	T.tufts(m, G, 3, 6, 7.5, KELP_D, KELP_L, 1.3)
end

function Ocean.plants.SeagrassBed(m)
	local G = T.mound(m, 9.5, SAND, SAND_D)
	local SG, SG_D, SG_L = C(110, 200, 90), C(80, 168, 74), C(150, 226, 120)
	local tufts = many(8, 5)
	for t = 1, tufts do
		local a = t / tufts * math.pi * 2
		local r = (t == 1) and 0 or 4.5 + (t % 2) * 2
		local base = V3(math.cos(a) * r, G + 0.5, math.sin(a) * r)
		local s = (t == 1) and 1.3 or 0.85 + (t % 3) * 0.12
		part(m, BALL, V3(4 * s, 1.6, 4 * s), CFrame.new(base), SG_D)
		local nb = many(8, 4)
		for i = 1, nb do
			local la = i * 0.8 + t
			local lean = rad(8 + (i % 3) * 9)
			local len = (16 + (i % 3) * 5) * s
			local lf = CFrame.new(base + V3(math.cos(la) * 1.4, 0, math.sin(la) * 1.4)) * CFrame.Angles(0, -la, 0) * CFrame.Angles(0, 0, lean)
			part(m, BALL, V3(2.2 * s, len, 0.7), lf * CFrame.new(0.5, len / 2, 0) * CFrame.Angles(0, 0, rad(-8)), ({ SG, SG_D, SG_L })[(i % 3) + 1])
			part(m, BALL, V3(0.5 * s, len * 0.8, 0.9), lf * CFrame.new(0.5, len / 2, 0) * CFrame.Angles(0, 0, rad(-8)), SG_L)
			part(m, BALL, V3(1.6 * s, len * 0.36, 0.7), lf * CFrame.new(0.5 + len * 0.16, len * 0.95, 0) * CFrame.Angles(0, 0, rad(-34)), (i % 2 == 0) and SG_L or SG)
		end
	end
	local sf = CFrame.new(6.5, G + 0.8, 4) * CFrame.Angles(0, rad(30), 0)
	part(m, BALL, V3(2.6, 1.4, 2.6), sf, C(255, 140, 90))
	for k = 1, 5 do
		part(m, BALL, V3(4.4, 1.0, 1.6), sf * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(2.4, 0, 0), C(255, 140, 90))
		part(m, BALL, V3(0.6, 0.5, 0.6), sf * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(2.4, 0.5, 0), C(255, 190, 140))
	end
	shells(m, G, 5, 6, 8.5, 1.9)
	for i = 1, 4 do
		bubble(m, V3(math.cos(i * 1.6) * 4, G + 12 + i * 4, math.sin(i * 1.6) * 4), 1.6 + i * 0.4)
	end
	fish(m, V3(7, G + 16, -6), rad(-120), C(90, 170, 255), C(60, 120, 230))
end

function Ocean.plants.BrainCoral(m)
	local G = T.mound(m, 9.5, SAND, SAND_D)
	local PK, PK_D, PK_L = C(255, 130, 160), C(230, 90, 130), C(255, 180, 200)
	part(m, BALL, V3(14, 5, 13), CFrame.new(0, G + 1.5, 0), ROCK)
	local c = V3(0, G + 5, 0)
	local R = 12
	part(m, BALL, V3(R * 2, R * 1.7, R * 2), CFrame.new(c), PK_D)
	for row = 0, 4 do
		local e = 0.12 + row * 0.28
		local rr = R * math.cos(e) * 0.98
		local y = R * 0.85 * math.sin(e)
		local nn = many(math.max(4, 11 - row * 2), 3)
		for k = 1, nn do
			local a = k / nn * math.pi * 2 + row * 0.5
			local len = rr * math.pi * 2 / nn * 0.9
			local vf = CFrame.new(c + V3(math.cos(a) * rr, y, math.sin(a) * rr)) * CFrame.Angles(0, -a + rad(90), rad(math.sin(a * 3) * 22))
			part(m, BALL, V3(len, 3.2, 3.6), vf, (k % 2 == 0) and PK or PK_L)
			part(m, BALL, V3(len * 0.7, 1.2, 1.4), vf * CFrame.new(0, 1.2, 0), (k % 2 == 0) and PK_L or PK)
		end
	end
	part(m, BALL, V3(6, 3.6, 5), CFrame.new(c + V3(0, R * 0.85, 0)), PK_L)
	-- полипы-точки между извилинами
	for k = 1, many(14, 6) do
		local a = k * 0.9
		local e = 0.3 + (k % 3) * 0.3
		local dv = T.dir(a, e)
		part(m, BALL, V3(1.0, 0.8, 1.0), CFrame.new(c + V3(dv.X * R, dv.Y * R * 0.85, dv.Z * R)), C(255, 220, 230))
	end
	-- малый мозговик рядом
	local c2 = V3(-9, G + 3.5, 4)
	part(m, BALL, V3(9, 7, 9), CFrame.new(c2), PK_D)
	for row = 0, 1 do
		for k = 1, many(6, 3) do
			local a = k / 6 * math.pi * 2 + row * 0.5
			local rr = 4.4 * math.cos(0.3 + row * 0.5)
			part(m, BALL, V3(3.6, 1.6, 1.8), CFrame.new(c2 + V3(math.cos(a) * rr, 3 * math.sin(0.3 + row * 0.5), math.sin(a) * rr)) * CFrame.Angles(0, -a + rad(90), 0), (k % 2 == 0) and PK or PK_L)
		end
	end
	-- малые кораллы рядом: гриб и веточка
	part(m, BALL, V3(7, 5.5, 7), CFrame.new(9, G + 2.4, -3), C(255, 170, 90))
	part(m, BALL, V3(4, 3, 4), CFrame.new(9, G + 4.8, -3), C(255, 210, 130))
	for i = 1, 4 do
		part(m, BALL, V3(1.2, 1.0, 1.2), CFrame.new(9 + math.cos(i * 1.57) * 2.6, G + 4.2, -3 + math.sin(i * 1.57) * 2.6), C(255, 210, 130))
	end
	for i = 1, 3 do
		local a = i * 2.1
		local p0 = V3(-9, G + 1, 4)
		local p1 = p0 + V3(math.cos(a) * 2, 5 + i, math.sin(a) * 2)
		T.cyl(m, p0, p1, 1.6, C(120, 200, 230), 0.4)
		part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(p1), C(170, 230, 250))
	end
	for i = 1, 4 do
		bubble(m, c + V3(math.cos(i * 1.6) * 5, R + 3 + i * 3, math.sin(i * 1.6) * 5), 1.8)
	end
	shells(m, G, 4, 7, 8.5, 0.6)
	fish(m, c + V3(12, 10, 6), rad(60), C(255, 130, 40), C(255, 90, 30))
end

function Ocean.plants.GiantClam(m)
	local G = T.mound(m, 10, SAND, SAND_D)
	local SH, SH_D, SH_L = C(230, 200, 210), C(190, 150, 170), C(250, 232, 238)
	local MAN, MAN_L = C(70, 200, 230), C(120, 230, 250)
	part(m, BALL, V3(16, 5, 15), CFrame.new(0, G + 1.4, 0), ROCK_D)
	local lower = CFrame.new(0, G + 5, 0) * CFrame.Angles(rad(-6), 0, 0)
	part(m, BALL, V3(24, 8, 20), lower, SH)
	local upper = CFrame.new(0, G + 9.6, -7) * CFrame.Angles(rad(-58), 0, 0)
	part(m, BALL, V3(24, 7.5, 20), upper * CFrame.new(0, 0, 6.5), SH_L)
	for i = 1, many(9, 5) do
		local a = -1.2 + i * 0.3
		part(m, BALL, V3(2.4, 2.4, 15), lower * CFrame.Angles(0, -a, 0) * CFrame.new(0, 3.4, -5.5), SH_D)
		part(m, BALL, V3(1.0, 1.0, 12), lower * CFrame.Angles(0, -a - 0.15, 0) * CFrame.new(0, 3.9, -5.5), SH_L)
		part(m, BALL, V3(2.4, 2.4, 15), upper * CFrame.new(0, 0, 6.5) * CFrame.Angles(0, -a, 0) * CFrame.new(0, -3.2, -5.5), SH_D)
	end
	part(m, BALL, V3(19, 3.6, 15), lower * CFrame.new(0, 4, 1), MAN)
	for i = 1, many(9, 5) do
		local a = -1.3 + i * 0.32
		part(m, BALL, V3(3.4, 2.4, 3.4), lower * CFrame.Angles(0, -a, 0) * CFrame.new(0, 4.8, -7.8), (i % 2 == 0) and MAN_L or C(60, 150, 220))
		part(m, BALL, V3(1.2, 0.8, 1.2), lower * CFrame.Angles(0, -a, 0) * CFrame.new(0, 5.4, -5.6), C(40, 90, 180))
	end
	part(m, BALL, V3(7, 7, 7), lower * CFrame.new(0, 7.4, 1.5), C(250, 246, 240))
	part(m, BALL, V3(2, 1.4, 2), lower * CFrame.new(-1.8, 10.4, 0), T.WHITE)
	-- крап по верхней створке, усоногие на камне, звезда на створке
	T.speckle(m, upper * CFrame.new(0, 0, 6.5), 24, 7.5, 20, 10, 1.4, { SH_D, C(220, 170, 190) }, 12, { 0.3, 0.9 })
	for i = 1, 3 do
		local bf = CFrame.new(V3(6 + i * 1.6, G + 3.2, -5 + i))
part(m, CYL, V3(1.6, 1.8, 1.8), bf * CFrame.Angles(0, 0, rad(90)), C(226, 220, 204))
part(m, CYL, V3(0.3, 0.9, 0.9), bf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, rad(90)), C(60, 70, 96))
	end
	local sf = lower * CFrame.new(8, 3.2, -4) * CFrame.Angles(0, rad(20), rad(-30))
	part(m, BALL, V3(2.0, 1.0, 2.0), sf, C(255, 140, 90))
	for k = 1, 5 do
		part(m, BALL, V3(3.4, 0.8, 1.2), sf * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(1.8, 0, 0), C(255, 140, 90))
	end
	for i = 1, 4 do
		bubble(m, V3(math.cos(i * 1.6) * 4, G + 16 + i * 4, math.sin(i * 1.6) * 4), 1.6 + i * 0.5)
	end
	shells(m, G, 6, 7, 9, 1.1)
	fish(m, V3(-11, G + 12, 6), rad(120), C(255, 200, 60), C(240, 150, 40))
end

function Ocean.plants.BubbleWeed(m)
	local G = T.mound(m, 9, SAND, SAND_D)
	local BW, BW_L = C(70, 176, 120), C(110, 210, 150)
	part(m, BALL, V3(9, 3.4, 8), CFrame.new(0, G + 0.8, 0), ROCK_D)
	local n = many(6, 4)
	for s = 1, n do
		local a = s / n * math.pi * 2 + 0.4
		local r = (s == 1) and 0 or 3.5
		local base = V3(math.cos(a) * r, G + 1, math.sin(a) * r)
		local h = (s == 1) and 30 or 18 + (s % 2) * 6
		local prev = base
		for i = 1, 6 do
			local t = i / 6
			local nxt = base + V3(math.sin(t * 3 + s) * 2.4, t * h, math.cos(t * 2.2 + s) * 2.4)
			T.cyl(m, prev, nxt, 1.1, (i % 2 == 0) and BW or BW_L, 0.4)
			local d = (2.4 + t * 4) * (s == 1 and 1.2 or 0.9)
			local side = V3(math.cos(a + i), 0, math.sin(a + i))
			bubble(m, nxt + side * d * 0.5, d)
			local lf = CFrame.new(nxt - side * 2.6) * CFrame.Angles(0, a + i, rad(20))
			part(m, BALL, V3(2.4, 0.7, 4), lf, BW_L)
			part(m, BALL, V3(0.4, 0.6, 3.2), lf * CFrame.new(0, 0.3, 0), BW)
			prev = nxt
		end
		bubble(m, prev + V3(0, 3, 0), (s == 1) and 8 or 5)
	end
	shells(m, G, 5, 6, 8, 2.4)
	fish(m, V3(9, G + 22, 4), rad(-30), C(255, 130, 220), C(230, 80, 190))
end

function Ocean.plants.SeaFan(m)
	local G = T.mound(m, 9.5, SAND, SAND_D)
	local FN, FN_D, FN_L = C(236, 100, 80), C(200, 70, 60), C(255, 150, 130)
	part(m, BALL, V3(12, 4.4, 10), CFrame.new(0, G + 1.2, 0), ROCK)
	local c = V3(0, G + 4, 0)
part(m, CYL, V3(7, 3.4, 3.4), CFrame.new(c + V3(0, 2.5, 0)) * CFrame.Angles(0, 0, rad(90)), FN_D)
	local fc = CFrame.new(c + V3(0, 6, 0))
	local web = part(m, BALL, V3(30, 26, 1.0), fc * CFrame.new(0, 12, -0.6), FN_L)
	web.Transparency = 0.25
	local nr = many(11, 6)
	for i = 0, nr - 1 do
		local a = rad(-70 + i * 140 / (nr - 1))
		local len = 22 - math.abs(a) * 6
		part(m, BALL, V3(1.8, len, 1.6), fc * CFrame.Angles(0, 0, a) * CFrame.new(0, len / 2, 0), (i % 2 == 0) and FN or FN_D)
		for s = -1, 1, 2 do
			part(m, BALL, V3(1.2, len * 0.42, 1.2), fc * CFrame.Angles(0, 0, a) * CFrame.new(0, len * 0.55, 0) * CFrame.Angles(0, 0, s * rad(28)) * CFrame.new(0, len * 0.2, 0), FN)
			part(m, BALL, V3(0.8, len * 0.22, 0.8), fc * CFrame.Angles(0, 0, a) * CFrame.new(0, len * 0.8, 0) * CFrame.Angles(0, 0, s * rad(40)) * CFrame.new(0, len * 0.1, 0), FN_D)
		end
		part(m, BALL, V3(2.6, 2.6, 2.4), fc * CFrame.Angles(0, 0, a) * CFrame.new(0, len, 0), FN_L)
		-- полипы-точки по лучу
		for k = 1, 5 do
			part(m, BALL, V3(1.0, 1.0, 1.0), fc * CFrame.Angles(0, 0, a) * CFrame.new(((k % 2 == 0) and 0.9 or -0.9), len * k / 6, 0.3), C(255, 210, 190))
		end
	end
	local fc2 = CFrame.new(c + V3(8, 3, -4)) * CFrame.Angles(0, rad(-40), rad(10))
	part(m, BALL, V3(14, 12, 0.9), fc2 * CFrame.new(0, 6, 0), FN_L)
	for i = 0, 5 do
		local a = rad(-50 + i * 20)
		part(m, BALL, V3(1.4, 11, 1.2), fc2 * CFrame.Angles(0, 0, a) * CFrame.new(0, 5.5, 0), FN_D)
	end
	for i = 1, 4 do
		bubble(m, c + V3(math.cos(i * 1.6) * 6, 20 + i * 4, math.sin(i * 1.6) * 3), 1.8)
	end
	shells(m, G, 5, 6.5, 8.5, 1.5)
	fish(m, c + V3(-12, 14, 6), rad(40), C(120, 220, 120), C(80, 180, 90))
end

function Ocean.plants.SeaAnemone(m)
	local G = T.mound(m, 9.5, SAND, SAND_D)
	local AN, AN_L, TIP = C(160, 90, 220), C(200, 140, 240), C(255, 200, 120)
	part(m, BALL, V3(13, 4.6, 12), CFrame.new(0, G + 1.2, 0), ROCK_D)
	local function anemone(c, s, tipCol)
		local body = CFrame.new(c + V3(0, 4 * s, 0))
		part(m, BALL, V3(11 * s, 10 * s, 11 * s), body, AN)
		T.speckle(m, body, 11 * s, 10 * s, 11 * s, 8, 1.2 * s, { AN_L, C(140, 70, 200) }, 6, { -0.4, 0.5 })
		part(m, BALL, V3(8 * s, 3 * s, 8 * s), CFrame.new(c + V3(0, 8.6 * s, 0)), AN_L)
		local nt = many(16, 8)
		for i = 1, nt do
			local a = i / nt * math.pi * 2
			local e = 0.5 + (i % 3) * 0.28
			local d = T.dir(a, e)
			local p0 = c + V3(0, 8.2 * s, 0) + V3(d.X, 0, d.Z) * 3 * s
			local p1 = p0 + d * 7 * s
			local p2 = p1 + (d + V3(0, 0.5, 0)).Unit * 5 * s
			T.cyl(m, p0, p1, 2.0 * s, AN_L, 0.5)
			part(m, BALL, V3(2.2 * s, 2.2 * s, 2.2 * s), CFrame.new(p1), AN_L)
			T.cyl(m, p1, p2, 1.5 * s, AN_L, 0.5)
			part(m, BALL, V3(2.6 * s, 2.6 * s, 2.6 * s), CFrame.new(p2), tipCol)
			part(m, BALL, V3(0.9 * s, 0.6 * s, 0.9 * s), CFrame.new(p2 + V3(-0.5 * s, 1.0 * s, -0.5 * s)), T.WHITE)
		end
		part(m, BALL, V3(3.6 * s, 2 * s, 3.6 * s), CFrame.new(c + V3(0, 9.4 * s, 0)), C(120, 60, 180))
	end
	anemone(V3(0, G + 2.4, 0), 1.25, TIP)
	anemone(V3(8.5, G + 2, 3), 0.6, C(120, 230, 250))
	anemone(V3(-7.5, G + 2, -3), 0.5, C(255, 140, 160))
	fish(m, V3(6, G + 16, 5), rad(-40), C(255, 130, 40), C(255, 90, 30))
	for i = 1, 4 do
		bubble(m, V3(math.cos(i * 1.6) * 5, G + 18 + i * 4, math.sin(i * 1.6) * 5), 1.6 + i * 0.4)
	end
	shells(m, G, 5, 7, 8.5, 0.3)
end

function Ocean.plants.AbyssBloom(m)
	local G = T.mound(m, 10, C(120, 118, 140), C(96, 94, 116))
	local DK, DK_L, GL, GL_D = C(34, 40, 80), C(60, 70, 120), C(80, 220, 255), C(40, 160, 220)
	part(m, BALL, V3(14, 5, 13), CFrame.new(0, G + 1.4, 0), C(70, 74, 100))
	local top = V3(0, G + 22, 0)
	T.cyl(m, V3(0, G + 1, 0), top, 4.4, DK, 1)
	for i = 1, many(8, 4) do
		local t = i / 9
		local at = V3(0, G + 1, 0):Lerp(top, t)
		local g = part(m, BALL, V3(1.4, 4, 1.2), CFrame.new(at) * CFrame.Angles(0, i * 1.1, 0) * CFrame.new(0, 0, -2.3), GL, T.NEON)
		g.Transparency = 0.1
		part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(at) * CFrame.Angles(0, i * 1.1 + 1.5, 0) * CFrame.new(0, 0, -2.4), DK_L)
	end
	local face = T.face(top + V3(0, 1, 2), rad(90), rad(48))
	local np = many(9, 6)
	for p = 1, np do
		local pa = (p / np) * math.pi * 2 + 0.2
		local pf = face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -9.5) * CFrame.Angles(rad(-10), 0, 0)
		part(m, BALL, V3(7, 1.4, 13), pf, (p % 2 == 0) and DK or DK_L)
		local v = part(m, BALL, V3(1.4, 0.9, 10), pf * CFrame.new(0, 0.7, 0), GL, T.NEON)
		v.Transparency = 0.1
		for s = -1, 1, 2 do
			local vv = part(m, BALL, V3(0.6, 0.7, 4), pf * CFrame.new(s * 1.8, 0.6, -1) * CFrame.Angles(0, s * rad(30), 0), GL_D, T.NEON)
			vv.Transparency = 0.2
		end
		part(m, BALL, V3(3.2, 1.2, 3.2), pf * CFrame.new(0, 0.5, -6), GL_D)
	end
	local core = part(m, BALL, V3(8, 5, 8), face * CFrame.new(0, 1.2, 0), GL, T.NEON)
	core.Transparency = 0.05
	part(m, BALL, V3(4, 2.4, 4), face * CFrame.new(0, 3.6, 0), T.WHITE, T.NEON)
	T.glow(core, GL, 22, 0.9)
	for k = 1, many(12, 6) do
		local a = k / 12 * math.pi * 2
		local l = part(m, BALL, V3(1.6, 1.6, 1.6), face * CFrame.new(math.cos(a) * 6.5, 2.6, math.sin(a) * 6.5), C(180, 240, 255), T.NEON)
		l.Transparency = 0.1
	end
	T.rosette(m, V3(0, G + 1.4, 0), 8, 9, 3.6, DK, DK_L, rad(-24), 0.3, true)
	for i = 1, 6 do
		local a = i * 1.05 + 0.7
		local p0 = V3(math.cos(a) * 5, G + 3, math.sin(a) * 5)
		local p1 = V3(math.cos(a) * 9, G + 14 + i * 3, math.sin(a) * 9)
		T.cyl(m, p0, p1, 0.8, DK_L, 0.3)
		local l = part(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(p1), GL, T.NEON)
		l.Transparency = 0.15
	end
	for i = 1, 4 do
		bubble(m, V3(math.cos(i * 1.6) * 6, G + 24 + i * 4, math.sin(i * 1.6) * 6), 1.6 + i * 0.5)
	end
	shells(m, G, 5, 7, 9, 2.1)
	fish(m, V3(-10, G + 20, 7), rad(20), C(60, 80, 140), C(40, 60, 110))
end

return Ocean
