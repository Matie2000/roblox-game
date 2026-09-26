--!nonstrict
-- Biome 3: jungle. Мультяшный набор «золотой середины» (22 сентября 2026):
-- язык карты через Toon, 180–320 деталей на растение.
local T = require(script.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad

local Jungle = { seeds = {}, plants = {} }
Jungle.name = "Jungle"

Jungle.order = {
	{ slot = 1, seed = "FernSpore",     plant = "GiantFern" },
	{ slot = 2, seed = "BambooNode",    plant = "BambooCluster" },
	{ slot = 3, seed = "VineSeed",      plant = "LianaVine" },
	{ slot = 4, seed = "OrchidSeed",    plant = "Orchid" },
	{ slot = 5, seed = "KapokSeed",     plant = "KapokTree" },
	{ slot = 6, seed = "PitcherSeed",   plant = "PitcherPlant" },
	{ slot = 7, seed = "FlytrapSeed",   plant = "VenusFlytrap" },
	{ slot = 8, seed = "RafflesiaSeed", plant = "Rafflesia" },
}

local MOSS, MOSS_D = C(70, 150, 72), C(54, 124, 60)
local LEAF, LEAF_D, LEAF_L = C(56, 168, 70), C(36, 132, 58), C(96, 208, 96)
local BARK, BARK_D = C(120, 84, 56), C(90, 60, 40)
local PEB = { T.ROCK, C(110, 140, 100), C(90, 118, 84) }

-- вайя папоротника: хребет дугой из трёх сегментов, перья парами
local function fernFrond(m, base, a, len, col, colL, lift)
	local d = V3(math.cos(a), 0, math.sin(a))
	local pts = { base, base + d * len * 0.3 + V3(0, len * (lift or 0.28), 0), base + d * len * 0.65 + V3(0, len * (lift or 0.28) * 0.9, 0), base + d * len + V3(0, len * 0.08, 0) }
	for i = 1, 3 do
		local p, q = pts[i], pts[i + 1]
		T.cyl(m, p, q, 0.9, colL, 0.4)
		local dirv = (q - p).Unit
		local side = V3(-dirv.Z, 0, dirv.X)
		local nn = many(3, 2)
		for k = 1, nn do
			local at = p:Lerp(q, (k - 0.4) / nn)
			local w = (3.8 - i * 0.7) * len / 18
			for s = -1, 1, 2 do
				local lf = CFrame.lookAt(at + side * s * w * 1.1, at + side * s * 3 + V3(0, -0.6, 0)) * CFrame.Angles(0, rad(90), 0)
				part(m, BALL, V3(w * 2.2, 0.6, w), lf, ((k + i) % 2 == 0) and col or colL)
				if (k + s) % 2 == 0 then
					part(m, BALL, V3(w * 1.8, 0.5, w * 0.16), lf * CFrame.new(0, 0.2, 0), colL)
				end
			end
		end
	end
	part(m, BALL, V3(1.6, 0.6, 3), CFrame.lookAt(pts[4], pts[4] + (pts[4] - pts[3])), colL)
end

-- спираль-улитка (fiddlehead) из шаров
local function coil(m, at, r, n, col, s)
	for i = 0, n do
		local t = i / n
		local a = t * math.pi * 2.6
		local rr = r * (1 - t * 0.8)
		part(m, BALL, V3(s * (1 - t * 0.5), s * (1 - t * 0.5), s * (1 - t * 0.5)), CFrame.new(at + V3(math.cos(a) * rr, math.sin(a) * rr + r, 0)), col)
	end
end

-- сердцевидный лист
local function heart(m, at, yaw, s, col, colL, pitch)
	local lf = CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch or rad(-30), 0, 0)
	part(m, BALL, V3(5.6 * s, 0.8, 7 * s), lf * CFrame.new(0, 0, -3.6 * s), col)
	part(m, BALL, V3(3 * s, 0.8, 3.2 * s), lf * CFrame.new(-1.5 * s, 0.05, -1.4 * s), col)
	part(m, BALL, V3(3 * s, 0.8, 3.2 * s), lf * CFrame.new(1.5 * s, 0.05, -1.4 * s), col)
	part(m, BALL, V3(0.7 * s, 0.6, 6 * s), lf * CFrame.new(0, 0.3, -3.6 * s), colL or LEAF_L)
	for k = 1, 2 do
		for sg = -1, 1, 2 do
			part(m, BALL, V3(0.4 * s, 0.5, 2.4 * s), lf * CFrame.new(sg * 1.2 * s, 0.3, -(1.6 + k * 1.8) * s) * CFrame.Angles(0, sg * rad(35), 0), colL or LEAF_L)
		end
	end
end

----------------------------------------------------------------
-- СЕМЕЧКИ
----------------------------------------------------------------
function Jungle.seeds.FernSpore(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local p0, p1 = V3(0, 1, 0), V3(1.2, 8.5, 0)
	T.cyl(m, p0, p1, 2.8, LEAF_D, 0.5)
	coil(m, p1, 3.8, 9, LEAF_L, 3.2)
	for i = 1, many(8, 4) do
		part(m, BALL, V3(1.8, 1.0, 1.0), CFrame.new(p0:Lerp(p1, i / 9) + V3(1.4, 0, (i % 2) * 1.6 - 0.8)) * CFrame.Angles(0, 0, rad(30)), C(150, 110, 70))
	end
	for i = 1, 2 do
		local lf = CFrame.new(-3.6 + i * 1.2, 1.6, 2 + i) * CFrame.Angles(0, rad(30 + i * 40), rad(-10))
		part(m, BALL, V3(4, 1.0, 6), lf, (i % 2 == 0) and LEAF or LEAF_D)
		part(m, BALL, V3(0.5, 0.8, 5), lf * CFrame.new(0, 0.3, 0), LEAF_L)
	end
	-- споры-точки на нижней стороне листика
	for i = 1, many(6, 3) do
		part(m, BALL, V3(0.6, 0.5, 0.6), CFrame.new(-4 + (i % 3) * 1.2, 2.0, 1.4 + i * 0.6), C(150, 110, 70))
	end
end

function Jungle.seeds.BambooNode(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local CUL, CUL_D = C(150, 200, 80), C(110, 160, 60)
	part(m, CYL, V3(11, 6, 6), CFrame.new(0, 6.5, 0) * CFrame.Angles(0, 0, rad(90)) * CFrame.Angles(0, 0, rad(-4)), CUL)
	part(m, CYL, V3(1.2, 6.8, 6.8), CFrame.new(0, 3.4, 0) * CFrame.Angles(0, 0, rad(90)), CUL_D)
	part(m, CYL, V3(1.2, 6.8, 6.8), CFrame.new(0, 9.6, 0) * CFrame.Angles(0, 0, rad(90)), CUL_D)
	part(m, CYL, V3(1.0, 5.2, 5.2), CFrame.new(0, 12, 0) * CFrame.Angles(0, 0, rad(90)), C(230, 220, 170))
	part(m, CYL, V3(0.6, 3.6, 3.6), CFrame.new(0, 12.4, 0) * CFrame.Angles(0, 0, rad(90)), C(200, 190, 140))
	for i = 1, many(5, 3) do
		part(m, BALL, V3(0.7, 4.5, 0.6), CFrame.Angles(0, i * 1.26, 0) * CFrame.new(0, 6.5, -3.0), CUL_D)
	end
	local p = V3(2.4, 9.6, 0)
	T.cyl(m, p, p + V3(2.4, 6.5, 0.6), 1.2, LEAF_L, 0.4)
	part(m, BALL, V3(1.8, 0.6, 6), CFrame.new(p + V3(2, 8.2, 0.4)) * CFrame.Angles(0, rad(-20), rad(-50)), LEAF)
	part(m, BALL, V3(1.6, 0.6, 5.4), CFrame.new(p + V3(3.4, 6.6, 1.4)) * CFrame.Angles(0, rad(40), rad(-30)), LEAF_L)
	part(m, BALL, V3(1.4, 0.6, 4.6), CFrame.new(p + V3(1.4, 5.4, -1.4)) * CFrame.Angles(0, rad(-70), rad(-24)), LEAF_D)
	T.pebbles(m, 0.4, 3, 4.5, 5.5, PEB, 0.5)
end

function Jungle.seeds.VineSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local POD, POD_D = C(130, 90, 130), C(96, 60, 100)
	local prev = V3(0, 1, 0)
	for i = 1, 14 do
		local t = i / 14
		local a = t * math.pi * 3
		local nxt = V3(math.cos(a) * 2.4, 1 + t * 12, math.sin(a) * 2.4)
		T.cyl(m, prev, nxt, 1.3 - t * 0.5, (i % 2 == 0) and LEAF or LEAF_L, 0.5)
		if i % 4 == 0 then
			part(m, BALL, V3(2.2, 0.6, 3.2), CFrame.new(nxt + V3(1.2, 0.4, 0)) * CFrame.Angles(0, a, rad(20)), LEAF_L)
		end
		prev = nxt
	end
	local cf = CFrame.new(3.4, 7.2, 1) * CFrame.Angles(rad(10), rad(20), rad(-60))
	part(m, BALL, V3(4.4, 11, 3.6), cf, POD)
	part(m, BALL, V3(2.6, 9, 2.0), cf * CFrame.new(0, 0, -1.4), C(250, 236, 220))
	for i = 1, 4 do
		part(m, BALL, V3(2.0, 2.0, 1.4), cf * CFrame.new(0, -3.6 + i * 1.9, -2.2), POD_D)
		part(m, BALL, V3(0.6, 0.5, 0.5), cf * CFrame.new(-0.4, -3.2 + i * 1.9, -2.8), C(160, 120, 160))
	end
	part(m, BALL, V3(0.5, 10, 0.6), cf * CFrame.new(-1.9, 0, 0.6), POD_D)
end

function Jungle.seeds.OrchidSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local CAP, CAP_D = C(200, 190, 120), C(160, 146, 90)
	part(m, CYL, V3(5, 3, 3), CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, rad(90)), LEAF_D)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		local vf = CFrame.new(0, 6, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 5, -2.2) * CFrame.Angles(rad(-28), 0, 0)
		part(m, BALL, V3(4, 10, 2.4), vf, (i % 2 == 0) and CAP or CAP_D)
		part(m, BALL, V3(0.7, 8.6, 1.0), vf * CFrame.new(0, 0, -1.0), C(180, 166, 104))
	end
	part(m, BALL, V3(4.4, 5.4, 4.4), CFrame.new(0, 10.6, 0), C(244, 228, 170))
	for i = 1, many(12, 5) do
		local a = i * 0.8
		part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * (2 + (i % 3)), 13 + (i % 4) * 1.2, math.sin(a) * (2 + (i % 3))), C(250, 240, 200))
	end
	part(m, BALL, V3(3.6, 0.8, 6.2), CFrame.new(3.6, 1.6, -1) * CFrame.Angles(0, rad(-40), rad(-8)), LEAF)
	part(m, BALL, V3(3.0, 0.8, 5.2), CFrame.new(-3.8, 1.5, 1.4) * CFrame.Angles(0, rad(50), rad(8)), LEAF_D)
end

function Jungle.seeds.KapokSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local cf = CFrame.new(0, 8, 0)
	for i, o in ipairs({ { 0, 0, 0, 12 }, { 4, 2.5, 2, 8 }, { -4, 2, -2.5, 8 }, { 1, -3.5, 3.5, 7 }, { -2, 4.5, 1, 6.5 }, { 3, -1.5, -4, 6.5 }, { -3.5, -2, 3, 5.5 }, { 2.5, 4, -2.5, 5 } }) do
		part(m, BALL, V3(o[4], o[4] * 0.9, o[4]), cf * CFrame.new(o[1], o[2], o[3]), (i % 2 == 0) and C(244, 240, 232) or T.WHITE)
	end
	for i = 1, many(6, 3) do
		local a = i * 1.05
		part(m, BALL, V3(2.6, 2.4, 2.6), cf * CFrame.new(math.cos(a) * 6.6, (i % 3) * 2 - 2, math.sin(a) * 6.6), T.WHITE)
	end
	part(m, BALL, V3(4.2, 5.2, 4.0), cf * CFrame.new(1, 0.4, 5.4) * CFrame.Angles(rad(-20), 0, rad(16)), C(60, 42, 32))
	part(m, BALL, V3(1.4, 1.8, 1.0), cf * CFrame.new(0.2, 1.8, 6.6), C(120, 100, 90))
	part(m, BALL, V3(3, 6, 2), CFrame.new(-4.6, 2.8, 2.2) * CFrame.Angles(0, 0, rad(30)), C(130, 96, 66))
	part(m, BALL, V3(2.4, 2.2, 2.0), CFrame.new(5.2, 1.5, -3), C(60, 42, 32))
end

function Jungle.seeds.PitcherSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local CUP, CUP_D, LID = C(150, 210, 90), C(110, 170, 70), C(210, 70, 80)
	local cf = CFrame.new(0, 8, 0) * CFrame.Angles(0, 0, rad(-6))
	part(m, BALL, V3(8, 12, 7.6), cf, CUP)
	part(m, BALL, V3(6.4, 6, 6), cf * CFrame.new(0, -3.4, 0), CUP_D)
	T.speckle(m, cf, 8, 12, 7.6, 10, 1.1, { LID, C(230, 110, 110) }, 8, { -0.3, 0.6 })
part(m, CYL, V3(1.4, 7.4, 7.4), cf * CFrame.new(0, 5.8, 0) * CFrame.Angles(0, 0, rad(90)), LID)
part(m, CYL, V3(1.0, 4.8, 4.8), cf * CFrame.new(0, 6.3, 0) * CFrame.Angles(0, 0, rad(90)), C(40, 30, 40))
	part(m, BALL, V3(8, 1.4, 7), cf * CFrame.new(-1.2, 9.4, -0.6) * CFrame.Angles(rad(8), 0, rad(-26)), LID)
	part(m, BALL, V3(5, 0.9, 4.4), cf * CFrame.new(-1.6, 9.9, -0.6) * CFrame.Angles(rad(8), 0, rad(-26)), C(240, 120, 120))
	for i = 1, 3 do
		part(m, BALL, V3(1.0, 8, 1.0), cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, 0.6, -3.7) * CFrame.Angles(0, 0, rad(4)), LID)
	end
	local p0 = (cf * CFrame.new(0, -5.6, 0)).Position
	T.cyl(m, p0, V3(-5, 1.6, 2), 0.9, LEAF_D, 0.4)
	part(m, BALL, V3(4, 0.8, 7), CFrame.new(-7, 1.6, 2.6) * CFrame.Angles(0, rad(30), 0), LEAF)
	part(m, BALL, V3(0.5, 0.7, 6), CFrame.new(-7, 1.9, 2.6) * CFrame.Angles(0, rad(30), 0), LEAF_L)
end

function Jungle.seeds.FlytrapSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local OUT, IN, TOOTH = C(120, 200, 80), C(230, 80, 90), C(240, 236, 200)
	local p0 = V3(0, 1, 0)
	local p1 = V3(0.6, 6, 1)
	T.cyl(m, p0, p1, 2.6, LEAF_D, 0.5)
	part(m, BALL, V3(3.6, 0.8, 5), CFrame.new(p0:Lerp(p1, 0.5) + V3(1.8, 0, 0)) * CFrame.Angles(0, 0, rad(-30)), LEAF)
	local cf = CFrame.new(p1 + V3(0, 3.6, 0)) * CFrame.Angles(rad(-14), rad(16), 0)
	for s = -1, 1, 2 do
		local half = cf * CFrame.new(s * 2.2, 0, 0) * CFrame.Angles(0, 0, s * rad(10))
		part(m, BALL, V3(5, 7.4, 8), half, OUT)
		part(m, BALL, V3(2.6, 5.4, 6), half * CFrame.new(-s * 1.4, 0, 0), IN)
		for k = 1, 3 do
			part(m, BALL, V3(0.7, 0.6, 0.7), half * CFrame.new(s * 2.2, 1 - k * 1.2, 1.5 - k), C(90, 170, 60))
		end
	end
	for i = 1, many(9, 5) do
		local z = -3.6 + i * 0.85
		part(m, BALL, V3(0.8, 3.4, 0.8), cf * CFrame.new((i % 2 == 0) and 0.6 or -0.6, 3.6, z) * CFrame.Angles(0, 0, (i % 2 == 0) and rad(-20) or rad(20)), TOOTH)
	end
	part(m, BALL, V3(1.4, 1.0, 1.0), cf * CFrame.new(0, 1.2, 4.2), C(40, 36, 40))
	part(m, BALL, V3(1.0, 0.4, 1.6), cf * CFrame.new(0, 1.7, 4.2), C(200, 220, 240))
end

function Jungle.seeds.RafflesiaSeed(m)
	T.seedPad(m, MOSS, MOSS_D, 12)
	local BUD, BUD_D, SC = C(150, 60, 50), C(110, 40, 36), C(90, 50, 40)
	part(m, CYL, V3(12, 3.2, 3.2), CFrame.new(0, 1.8, 0) * CFrame.Angles(0, rad(20), 0), BARK_D)
	part(m, BALL, V3(2.2, 1.6, 1.6), CFrame.new(4.6, 2.4, 1.6), BARK_D)
	local cf = CFrame.new(0, 7.6, 0)
	part(m, BALL, V3(12, 11, 12), cf, BUD)
	for row = 0, 2 do
		local nn = many(7, 4)
		for i = 1, nn do
			local a = i / nn * math.pi * 2 + row * 0.5
			local sf = cf * CFrame.Angles(0, -a, 0) * CFrame.new(0, -3.4 + row * 3.2, -5.4 + row * 0.6) * CFrame.Angles(rad(-18 + row * 22), 0, 0)
			part(m, BALL, V3(5.6, 6.4, 2.6), sf, (i % 2 == 0) and SC or BUD_D)
			part(m, BALL, V3(1.4, 1.2, 1.0), sf * CFrame.new(0, 1.6, -1.2), C(200, 120, 100))
		end
	end
	part(m, BALL, V3(4.4, 3.4, 4.4), cf * CFrame.new(0, 5.4, 0), C(240, 200, 170))
	for i = 1, many(6, 3) do
		local a = i * 1.05
		part(m, BALL, V3(1.4, 1.0, 1.4), cf * CFrame.new(math.cos(a) * 4.6, 2.4, math.sin(a) * 4.6), C(250, 220, 200))
	end
end

----------------------------------------------------------------
-- РАСТЕНИЯ
----------------------------------------------------------------
function Jungle.plants.GiantFern(m)
	local G = T.mound(m, 9.5, MOSS, MOSS_D)
	local c = V3(0, G + 2, 0)
	part(m, BALL, V3(9, 6, 9), CFrame.new(c), LEAF_D)
	local n = many(10, 6)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.3
		fernFrond(m, c, a, 22 + (i % 2) * 4, (i % 2 == 0) and LEAF or LEAF_D, LEAF_L, 0.55)
	end
	for i = 1, many(6, 3) do
		local a = i / 6 * math.pi * 2 + 1
		fernFrond(m, c + V3(0, 2, 0), a, 13, LEAF_L, LEAF, 0.7)
	end
	for i = 1, 3 do
		local a = i * 2.1
		local p1 = c + V3(math.cos(a) * 2, 9 + i, math.sin(a) * 2)
		T.cyl(m, c, p1, 1.4, LEAF_L, 0.4)
		coil(m, p1, 2.4, 8, LEAF_L, 2.0)
	end
	T.pebbles(m, G, 5, 6, 8.5, PEB, 0.3)
	T.tufts(m, G, 3, 6.5, 8, MOSS_D, LEAF_L, 1.1)
	T.ladybug(m, CFrame.new(c + V3(6, 6, 6)) * CFrame.Angles(rad(-20), 0, 0), 1.1)
end

function Jungle.plants.BambooCluster(m)
	local G = T.mound(m, 9, MOSS, MOSS_D)
	local CUL, CUL_D, CUL_L = C(150, 200, 80), C(110, 160, 60), C(190, 226, 120)
	local canes = { { 0, 0, 38, 4.2 }, { 4.5, 2, 30, 3.6 }, { -4, 3, 34, 3.8 }, { 2, -4.5, 26, 3.2 }, { -3, -3.5, 22, 3.0 }, { 5.5, -2, 18, 2.6 }, { -1, 5, 14, 2.2 } }
	local nc = many(#canes, 4)
	for i = 1, nc do
		local cn = canes[i]
		local base = CFrame.new(cn[1], G - 0.5, cn[2]) * CFrame.Angles(rad(cn[2] * 0.8), 0, rad(-cn[1] * 0.8))
		part(m, CYL, V3(cn[3], cn[4], cn[4]), base * CFrame.new(0, cn[3] / 2, 0) * CFrame.Angles(0, 0, rad(90)), (i % 2 == 0) and CUL or CUL_L)
		for k = 1, math.floor(cn[3] / 7) do
			part(m, CYL, V3(1.1, cn[4] + 0.9, cn[4] + 0.9), base * CFrame.new(0, k * 7, 0) * CFrame.Angles(0, 0, rad(90)), CUL_D)
			part(m, BALL, V3(0.5, 5.4, 0.5), base * CFrame.Angles(0, k * 1.9 + i, 0) * CFrame.new(0, k * 7 - 3.5, -cn[4] * 0.5), CUL_D)
		end
		local top = (base * CFrame.new(0, cn[3], 0)).Position
		part(m, BALL, V3(cn[4] + 0.6, 2, cn[4] + 0.6), CFrame.new(top), CUL_D)
		for k = 0, 2 do
			local at = (base * CFrame.new(0, cn[3] - k * 7 + 0.5, 0)).Position
			for s = 1, 4 do
				local a = s * 1.57 + k + i
				local lf = CFrame.new(at) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-30 - k * 10))
				part(m, BALL, V3(1.8, 8, 0.7), lf * CFrame.new(0.8, 4, 0) * CFrame.Angles(0, 0, rad(-20)), (s % 2 == 0) and LEAF or LEAF_L)
				part(m, BALL, V3(0.4, 6.4, 0.9), lf * CFrame.new(0.8, 4, 0) * CFrame.Angles(0, 0, rad(-20)), LEAF_D)
			end
		end
	end
	T.scatter(m, G, 4, 5.5, 7.5, function(at, a, i)
		if i % 2 == 0 then
			part(m, BALL, V3(2.4, 1.6, 2.0), CFrame.new(at + V3(0, 0.5, 0)) * CFrame.Angles(0, a, 0), T.ROCK)
		else
			part(m, BALL, V3(1.8, 5, 1.8), CFrame.new(at + V3(0, 2.2, 0)), CUL_L)
			part(m, BALL, V3(1.0, 0.6, 3), CFrame.new(at + V3(0.8, 4.4, 0)) * CFrame.Angles(0, a, rad(30)), LEAF_L)
		end
	end, 0.6)
	T.tufts(m, G, 3, 6.5, 8, MOSS_D, CUL_L, 2.0)
	-- панда-мишень? нет: бабочка
	T.butterfly(m, V3(-8, G + 24, 5), rad(30), C(255, 240, 120), C(255, 190, 60))
end

function Jungle.plants.LianaVine(m)
	local G = T.mound(m, 9.5, MOSS, MOSS_D)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(3), 0, rad(-4))
	part(m, CYL, V3(24, 6.4, 6.4), base * CFrame.new(0, 12, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	part(m, BALL, V3(9, 3.6, 9), base * CFrame.new(0, 1, 0), BARK_D)
	for i = 1, many(6, 3) do
		part(m, BALL, V3(1.4, 4, 1.0), base * CFrame.Angles(0, i * 1.1, 0) * CFrame.new(0, 3 + i * 3, -3.2) * CFrame.Angles(0, 0, rad(10)), BARK_D)
	end
	local top = (base * CFrame.new(0, 24, 0)).Position
	T.limb(m, top - V3(0, 4, 0), top + V3(8, 5, 2), 3.0, BARK_D)
	local VN, VN_L = C(76, 170, 68), C(110, 210, 90)
	local cc = top + V3(2, 4, 0)
	T.crown(m, cc, {
		{ 0, 0, 0, 22, 12, 20, LEAF },
		{ 7, 2, 4, 15, 9, 13, LEAF_L },
		{ -7, 1, -4, 14, 9, 13, LEAF_D },
		{ 6, 3, -6, 12, 8, 11, LEAF },
	}, 26, 5, LEAF_L, LEAF_D, 4)
	local prev = (base * CFrame.new(3.8, 0, 0)).Position
	local leaves = {}
	for i = 1, 16 do
		local t = i / 16
		local a = t * math.pi * 3.6
		local nxt = (base * CFrame.new(math.cos(a) * 4.2, t * 23, math.sin(a) * 4.2)).Position
		T.cyl(m, prev, nxt, 1.9 - t * 0.5, (i % 2 == 0) and VN or VN_L, 0.6)
		if i % 3 == 0 then table.insert(leaves, { nxt, a }) end
		if i % 4 == 2 then
			part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(nxt), VN_L)
		end
		prev = nxt
	end
	for _, l in ipairs(leaves) do
		heart(m, l[1], -l[2] + rad(90), 1.1, LEAF, LEAF_L)
	end
	local n = many(5, 3)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.9
		local d = V3(math.cos(a), 0, math.sin(a))
		local p = cc + d * 9
		local pts = { p, p + d * 4 - V3(0, 7, 0), p + d * 6 - V3(0, 15, 0), p + d * 5 - V3(0, 22, 0), p + d * 2 - V3(0, 26, 0) }
		for k = 1, 4 do
			T.cyl(m, pts[k], pts[k + 1], 1.6 - k * 0.2, (k % 2 == 0) and VN or VN_L, 0.6)
			heart(m, pts[k + 1], a + k * 1.3, 0.75 + (k % 2) * 0.2, (k % 2 == 0) and LEAF_L or LEAF, LEAF_D)
			-- усик-завиток
			part(m, BALL, V3(0.5, 0.5, 2.6), CFrame.new(pts[k + 1] + d * 1.6 + V3(0, 1.2, 0)) * CFrame.Angles(rad(40), a, 0), VN_L)
		end
		local fat = pts[3] + d * 2.6
		T.cyl(m, pts[3], fat, 1.2, C(200, 120, 220), 0.3)
		local face = CFrame.lookAt(fat, fat + d + V3(0, 0.3, 0)) * CFrame.Angles(rad(-90), 0, 0)
		T.flower(m, face, 5, 4, 3, C(210, 110, 230), C(240, 160, 250), 1.8, C(255, 220, 100), 22)
	end
	T.rosette(m, V3(0, G + 0.3, 0), 6, 8, 4, LEAF_D, LEAF, rad(-20), 0.5, true)
	T.pebbles(m, G, 4, 6.5, 8.5, PEB, 1.3)
	T.butterfly(m, cc + V3(-12, 6, 8), rad(70), C(120, 200, 255), C(60, 150, 240))
end

function Jungle.plants.Orchid(m)
	local G = T.mound(m, 8.5, MOSS, MOSS_D)
	local ST = C(110, 170, 80)
	T.rosette(m, V3(0, G + 0.6, 0), 8, 11, 5, LEAF_D, LEAF, rad(-28), 0.4, true)
	part(m, BALL, V3(6, 3, 6), CFrame.new(0, G + 1.6, 0), LEAF_D)
	for i = 1, many(6, 3) do
		local a = i * 1.1
		local p = V3(math.cos(a) * 2, G + 1.5, math.sin(a) * 2)
		local q = p + V3(math.cos(a) * 6, -1.6, math.sin(a) * 6)
		T.cyl(m, p, q, 1.2, C(200, 210, 170), 0.4)
		part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(q), C(150, 200, 120))
	end
	local PK, PK_L, LIP = C(236, 90, 170), C(255, 170, 210), C(160, 40, 120)
	for s = 1, 3 do
		local a = s * 2.1 - 0.9
		local d = V3(math.cos(a), 0, math.sin(a))
		local pts = { V3(0, G + 2, 0), V3(0, G + 12, 0) + d * 3, V3(0, G + 20, 0) + d * 9, V3(0, G + 24, 0) + d * 16 }
		for i = 1, 3 do
			T.cyl(m, pts[i], pts[i + 1], 1.1, ST, 0.5)
			part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(pts[i + 1]), C(90, 150, 70))
		end
		local nf = many(4, 3)
		for i = 1, nf do
			local t = 0.45 + i * 0.16
			local seg = math.min(3, math.floor(t * 3) + 1)
			local at = pts[seg]:Lerp(pts[seg + 1], t * 3 - (seg - 1))
			local side = V3(-d.Z, 0, d.X) * ((i % 2 == 0) and 1 or -1)
			local fdir = (d * 0.6 + side * 0.7 + V3(0, 0.5, 0)).Unit
			local fat = at + fdir * 2.4
			T.cyl(m, at, fat, 0.5, ST, 0.2)
			local face = T.faceAlong(fat, fdir)
			T.flower(m, face, 5, 5.2, 3.4, PK, PK_L, 0, nil, 6)
			part(m, BALL, V3(3.0, 1.0, 3.6), face * CFrame.new(0, 0.4, 2.0) * CFrame.Angles(rad(30), 0, 0), LIP)
			part(m, BALL, V3(1.4, 0.8, 1.6), face * CFrame.new(0, 0.9, 2.6) * CFrame.Angles(rad(30), 0, 0), C(255, 120, 190))
			part(m, BALL, V3(1.8, 1.4, 1.8), face * CFrame.new(0, 0.8, 0.4), C(255, 220, 90))
			for k = 1, 3 do
				part(m, BALL, V3(0.5, 0.4, 0.5), face * CFrame.new(math.cos(k * 2.1) * 0.7, 1.4, math.sin(k * 2.1) * 0.7), C(150, 40, 100))
			end
		end
		part(m, BALL, V3(2.2, 3.2, 2.2), CFrame.new(pts[4]), PK_L)
		part(m, BALL, V3(1.6, 2.4, 1.6), CFrame.new(pts[4] + d * 1.6 - V3(0, 1.4, 0)), PK)
	end
	T.pebbles(m, G, 4, 6, 7.5, PEB, 0.9)
	T.bee(m, V3(6, G + 20, 8), rad(-40))
end

function Jungle.plants.KapokTree(m)
	local G = T.mound(m, 10, MOSS, MOSS_D)
	local base = CFrame.new(0, G - 1, 0)
	local H = 34
	part(m, CYL, V3(H, 9, 9), base * CFrame.new(0, H / 2, 0) * CFrame.Angles(0, 0, rad(90)), BARK)
	for i = 1, many(8, 4) do
		part(m, BALL, V3(1.6, 4.4, 1.2), base * CFrame.Angles(0, i * 0.9, 0) * CFrame.new(0, 8 + (i % 4) * 5.5, -4.5) * CFrame.Angles(0, 0, rad((i % 2 == 0) and 14 or -14)), BARK_D)
	end
	local nr = many(6, 4)
	for i = 1, nr do
		local a = i / nr * math.pi * 2 + 0.2
		local d = V3(math.cos(a), 0, math.sin(a))
		local rf = CFrame.new(base.Position + d * 6 + V3(0, 3, 0)) * CFrame.Angles(0, rad(90) - a, 0) * CFrame.Angles(rad(35), 0, 0)
		part(m, BALL, V3(2.6, 12, 12), rf, (i % 2 == 0) and BARK or BARK_D)
		part(m, BALL, V3(3.0, 1.4, 8), rf * CFrame.new(0, 5.4, 0), BARK_D)
	end
	local top = (base * CFrame.new(0, H, 0)).Position
	local KL, KL_D, KL_L = C(64, 160, 72), C(44, 128, 60), C(100, 200, 96)
	for _, s in ipairs({ { 1, 0 }, { -0.5, 0.86 }, { -0.5, -0.86 }, { 0.6, 0.6 }, { -0.9, -0.2 } }) do
		T.limb(m, top - V3(0, 3, 0), top + V3(s[1] * 15, 4, s[2] * 15), 3.0, BARK_D)
	end
	local cc = top + V3(0, 6, 0)
	local skin = T.crown(m, cc, {
		{ 0, 0, 0, 44, 12, 42, KL },
		{ 14, 2, 8, 26, 10, 24, KL_L },
		{ -14, 1, -8, 26, 10, 24, KL_D },
		{ 4, 5, -14, 22, 9, 20, KL },
		{ -6, 4, 14, 22, 9, 20, KL_L },
		{ 0, 8, 0, 20, 9, 18, KL_L },
	}, 44, 5.6, KL_L, KL_D, 15)
	for i = 1, many(9, 5) do
		local a = i / 9 * math.pi * 2 + 0.5
		local dir = T.dir(a, -0.6)
		local at = T.hangFruit(m, cc, skin, dir, 4, 3.4, C(120, 90, 60), nil, BARK_D)
		part(m, BALL, V3(3.0, 2.6, 3.0), CFrame.new(at + V3(0, -2.2, 0)), T.WHITE)
		part(m, BALL, V3(1.8, 1.6, 1.8), CFrame.new(at + V3(1.2, -3.2, 0.6)), C(244, 240, 232))
	end
	T.scatter(m, G, 5, 6.5, 8.5, function(at, _, i)
		part(m, BALL, V3(2.6, 2.2, 2.6), CFrame.new(at + V3(0, 0.6, 0)), (i % 2 == 0) and T.WHITE or C(244, 240, 232))
		part(m, BALL, V3(1.2, 1.0, 1.2), CFrame.new(at + V3(1.4, 0.4, 0.6)), T.WHITE)
	end, 1.7)
	T.pebbles(m, G, 4, 7, 9, PEB, 0.2)
	T.butterfly(m, cc + V3(20, 7, 12), rad(10), C(255, 130, 80), C(240, 80, 60))
end

function Jungle.plants.PitcherPlant(m)
	local G = T.mound(m, 9, MOSS, MOSS_D)
	local CUP, CUP_D, LID, RIM = C(150, 210, 90), C(110, 170, 70), C(210, 70, 80), C(240, 120, 120)
	T.rosette(m, V3(0, G + 0.6, 0), 9, 12, 4.4, LEAF, LEAF_L, rad(-16), 0.2, true)
	part(m, BALL, V3(8, 5, 8), CFrame.new(0, G + 2, 0), LEAF_D)
	local function pitcher(at, s, yaw)
		local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(-6), 0, rad(6))
		part(m, BALL, V3(6.6 * s, 11 * s, 6.2 * s), cf, CUP)
		part(m, BALL, V3(5.4 * s, 5 * s, 5 * s), cf * CFrame.new(0, -3.2 * s, 0), CUP_D)
		T.speckle(m, cf, 6.6 * s, 11 * s, 6.2 * s, 8, 0.9 * s, { LID, RIM }, 3, { -0.4, 0.6 })
part(m, CYL, V3(1.3 * s, 6.4 * s, 6.4 * s), cf * CFrame.new(0, 5.4 * s, 0) * CFrame.Angles(0, 0, rad(90)), RIM)
part(m, CYL, V3(1.0 * s, 4.2 * s, 4.2 * s), cf * CFrame.new(0, 5.8 * s, 0) * CFrame.Angles(0, 0, rad(90)), C(40, 30, 40))
		part(m, BALL, V3(6.6 * s, 1.2 * s, 6 * s), cf * CFrame.new(-1 * s, 8.6 * s, -0.6 * s) * CFrame.Angles(rad(10), 0, rad(-30)), LID)
		part(m, BALL, V3(0.7 * s, 1.0 * s, 5.4 * s), cf * CFrame.new(-1 * s, 9.2 * s, -0.6 * s) * CFrame.Angles(rad(10), 0, rad(-30)), RIM)
		for i = 1, 3 do
			part(m, BALL, V3(1.0 * s, 8 * s, 1.0 * s), cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, 0.4 * s, -3.2 * s), LID)
		end
		return cf
	end
	local n = many(6, 4)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.7
		local s = 0.75 + (i % 3) * 0.18
		local high = (i % 2 == 0)
		local at = V3(math.cos(a) * (high and 6 or 9), G + (high and 12 or 4.2) * s, math.sin(a) * (high and 6 or 9))
		local leafTip = V3(math.cos(a) * 9, G + 5, math.sin(a) * 9)
		T.cyl(m, leafTip, at + V3(0, 5 * s, 0), 0.7, LEAF_D, 0.3)
		pitcher(at, s, -a)
	end
	pitcher(V3(0, G + 9, 0), 1.25, rad(90))
	T.cyl(m, V3(0, G + 3, 0), V3(0, G + 4.5, 0), 1.0, LEAF_D, 0.2)
	T.pebbles(m, G, 4, 7, 8.5, PEB, 1.5)
	-- муха кружит над центральным кувшином
	part(m, BALL, V3(1.4, 1.0, 1.0), CFrame.new(2, G + 24, 3), C(40, 36, 40))
	part(m, BALL, V3(1.8, 0.3, 1.0), CFrame.new(2, G + 24.5, 3), C(200, 220, 240))
end

function Jungle.plants.VenusFlytrap(m)
	local G = T.mound(m, 9, MOSS, MOSS_D)
	local OUT, IN, TOOTH, ST = C(120, 200, 80), C(230, 80, 90), C(240, 236, 200), C(96, 176, 76)
	part(m, BALL, V3(8, 4, 8), CFrame.new(0, G + 1.4, 0), LEAF_D)
	local n = many(8, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.4
		local d = V3(math.cos(a), 0, math.sin(a))
		local s = 0.9 + (i % 3) * 0.2
		local high = (i == 1)
		local p0 = V3(0, G + 1.5, 0)
		local p1 = p0 + d * 7 * s + V3(0, (high and 14 or 6) * s, 0)
		part(m, BALL, V3(3.2 * s, 0.9, (p1 - p0).Magnitude + 1), CFrame.lookAt(p0:Lerp(p1, 0.5), p1), ST)
		part(m, BALL, V3(0.6 * s, 0.8, (p1 - p0).Magnitude * 0.8), CFrame.lookAt(p0:Lerp(p1, 0.5) + V3(0, 0.3, 0), p1), LEAF_L)
		local open = (i % 4 ~= 0)
		local yaw = -a + rad(90)
		local tf = CFrame.new(p1) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(-10), 0, 0)
		local gap = open and rad(38) or rad(4)
		for sgn = -1, 1, 2 do
			local half = tf * CFrame.Angles(0, 0, sgn * gap) * CFrame.new(sgn * 2.4 * s, 1.5 * s, 0)
			part(m, BALL, V3(4.4 * s, 6.5 * s, 8 * s), half, OUT)
			part(m, BALL, V3(2.4 * s, 5 * s, 6 * s), half * CFrame.new(-sgn * 1.2 * s, 0.4 * s, 0), IN)
			for k = 1, many(7, 4) do
				local z = (-3.2 + k * 1.0) * s
				part(m, BALL, V3(0.7 * s, 3 * s, 0.7 * s), half * CFrame.new(-sgn * 0.6 * s, 3.4 * s, z) * CFrame.Angles(0, 0, -sgn * (open and rad(38) or rad(15))), TOOTH)
			end
			for k = 1, 3 do
				part(m, BALL, V3(0.6 * s, 0.5 * s, 0.6 * s), half * CFrame.new(sgn * 2.1 * s, 1.5 * s - k * 1.1 * s, 2 - k * 1.3), C(90, 170, 60))
			end
			part(m, BALL, V3(0.5 * s, 0.5 * s, 0.5 * s), half * CFrame.new(-sgn * 1.6 * s, 0.6 * s, 0.4), C(255, 120, 130))
		end
		if high then
			part(m, BALL, V3(1.6, 1.1, 1.1), tf * CFrame.new(0, 3.6, 3.6), C(40, 36, 40))
			part(m, BALL, V3(1.2, 0.4, 1.8), tf * CFrame.new(0, 4.2, 3.6), C(200, 220, 240))
		end
	end
	T.pebbles(m, G, 5, 6, 8, PEB, 1.2)
	T.tufts(m, G, 3, 7, 8, MOSS_D, LEAF_L, 0.4)
end

function Jungle.plants.Rafflesia(m)
	local G = T.mound(m, 10, MOSS, MOSS_D)
	local RED, RED_D, SPOT, BOWL = C(220, 60, 60), C(170, 34, 44), C(250, 220, 200), C(120, 30, 40)
	for i = 1, 3 do
		local a = i * 2.1
		T.cyl(m, V3(0, G + 0.8, 0), V3(math.cos(a) * 9, G + 0.8, math.sin(a) * 9), 2.2, BARK_D, 0.6)
		part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(math.cos(a) * 9, G + 0.8, math.sin(a) * 9), BARK_D)
	end
	local face = T.face(V3(0, G + 4, 0), rad(90), rad(18))
	local np = many(5, 5)
	for p = 1, np do
		local pa = (p / np) * math.pi * 2 + 0.3
		local pf = face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -9) * CFrame.Angles(rad(-14), 0, 0)
		part(m, BALL, V3(11, 2.6, 12), pf, (p % 2 == 0) and RED or RED_D)
		part(m, BALL, V3(7, 1.6, 8), pf * CFrame.new(0, 1.0, 0.6), RED)
		for k = 1, many(7, 4) do
			local x = (k % 3 - 1) * 2.8
			local z = -3.6 + (k % 2) * 4 + k * 0.5
			part(m, BALL, V3(1.6, 0.8, 1.6), pf * CFrame.new(x, 1.7, z), SPOT)
			part(m, BALL, V3(0.8, 0.5, 0.8), pf * CFrame.new(x + 1.4, 1.6, z - 1.2), C(255, 190, 170))
		end
	end
	local bowl = part(m, BALL, V3(13, 6, 13), face * CFrame.new(0, 1.5, 0), RED_D)
part(m, CYL, V3(2.2, 9, 9), face * CFrame.new(0, 4.2, 0) * CFrame.Angles(0, 0, rad(90)), BOWL)
part(m, CYL, V3(1.4, 6.5, 6.5), face * CFrame.new(0, 5.2, 0) * CFrame.Angles(0, 0, rad(90)), C(90, 20, 30))
	for k = 1, many(10, 5) do
		local a = k / 10 * math.pi * 2
		part(m, BALL, V3(1.6, 2.4, 1.6), face * CFrame.new(math.cos(a) * 2.2, 5.6, math.sin(a) * 2.2), C(240, 200, 120))
		part(m, BALL, V3(1.0, 1.2, 1.0), face * CFrame.new(math.cos(a) * 5.2, 4.4, math.sin(a) * 5.2), C(255, 150, 130))
	end
	T.glow(bowl, C(255, 120, 100), 18, 0.7)
	for _, o in ipairs({ { 8.5, 4, 0.7 }, { -7, 6, 0.55 } }) do
		local cf = CFrame.new(o[1], G + 3 * o[3], o[2])
		part(m, BALL, V3(7 * o[3] * 1.4, 6 * o[3] * 1.4, 7 * o[3] * 1.4), cf, RED_D)
		for i = 1, 6 do
			local a = i * 1.05
			part(m, BALL, V3(4 * o[3], 4.4 * o[3], 2 * o[3]), cf * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.6 * o[3], -3.6 * o[3]) * CFrame.Angles(rad(-20), 0, 0), C(90, 50, 40))
		end
	end
	for i = 1, 3 do
		local a = i * 2.1 + 0.4
		local at = V3(math.cos(a) * 7, G + 9 + i, math.sin(a) * 7)
		part(m, BALL, V3(1.3, 0.9, 0.9), CFrame.new(at), C(40, 36, 40))
		part(m, BALL, V3(1.8, 0.3, 1.0), CFrame.new(at + V3(0, 0.5, 0)), C(200, 220, 240))
	end
	T.pebbles(m, G, 5, 7, 9, PEB, 0.7)
	T.tufts(m, G, 3, 7.5, 9, MOSS_D, LEAF_L, 1.6)
end

return Jungle
