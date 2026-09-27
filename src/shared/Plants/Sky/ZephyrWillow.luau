--!nonstrict
-- НЕБО · слот 7 · Zephyr Willow · Epic. Мультяшный (Toon): ива, сдутая
-- ветром: кремовый ствол с кольцами, крона — мятные массы с листьями,
-- с неё в одну сторону летят ленты (лазурь, роза, лаванда) с бантами,
-- фонарики-бумажные на ветках, завитки ветра, лепестки в воздухе.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local BK, BK_D = C(230, 214, 180), C(196, 176, 140)
local LV, LV_L, LV_D = C(160, 226, 190), C(200, 244, 220), C(120, 196, 160)
local RIB = { K.AZURE, K.ROSE, K.LAVENDER, K.GOLD }

-- лента ветра: цепочка плоских сегментов по волне в сторону d
local function ribbon(m, from, d, len, col, seed)
	local rng = Random.new(seed)
	local last = from
	local n = many(8, 5)
	for i = 1, n do
		local t = i / n
		local nxt = from + d * len * t + V3(math.sin(t * 6 + seed) * 1.6, math.sin(t * 5 + seed) * 2.2 - t * 3, math.cos(t * 4) * 1.2)
		local seg = part(m, BALL, V3(1.8 * (1 - t * 0.4), 0.4, (nxt - last).Magnitude + 0.8), CFrame.lookAt(last:Lerp(nxt, 0.5), nxt) * CFrame.Angles(0, 0, rng:NextNumber(-0.4, 0.4)), col)
		seg.Transparency = 0.05
		last = nxt
	end
	-- бант на конце
	for s = -1, 1, 2 do
		part(m, BALL, V3(1.6, 0.6, 1.0), CFrame.new(last) * CFrame.Angles(0, 0, s * rad(40)) * CFrame.new(s * 0.8, 0, 0), col:Lerp(T.WHITE, 0.3))
	end
	part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(last), T.WHITE)
end

local function lantern(m, at, col)
	T.cyl(m, at + V3(0, 2.6, 0), at + V3(0, 1.4, 0), 0.25, C(200, 60, 60), 0.2)
	part(m, BALL, V3(2.6, 3.2, 2.6), CFrame.new(at), col)
	part(m, CYL, V3(0.4, 2.2, 2.2), CFrame.new(at + V3(0, 1.6, 0)) * CFrame.Angles(0, 0, rad(90)), C(200, 60, 60))
	part(m, CYL, V3(0.4, 2.2, 2.2), CFrame.new(at - V3(0, 1.6, 0)) * CFrame.Angles(0, 0, rad(90)), C(200, 60, 60))
	local g = part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(at), C(255, 250, 220), NEON)
	g.Transparency = 0.2
	part(m, BALL, V3(0.4, 1.6, 0.4), CFrame.new(at - V3(0, 2.6, 0)), C(200, 60, 60))
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 10, K.MINT, K.MINT_D)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-8))
	local top = T.trunk(m, base, 24, 6, BK, BK_D, 5)
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.4
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 5, -0.3, math.sin(a) * 5), 2.0, BK_D, 0.4)
	end
	-- суки, сдутые в +X
	for i, s in ipairs({ { 1, 0.4 }, { 0.9, -0.5 }, { 0.5, 0.9 }, { -0.6, 0.3 }, { 0.2, -0.9 } }) do
		local to = top + V3(s[1] * 9 + 3, 7, s[2] * 7)
		T.limb(m, top - V3(0, 2, 0), to, 2.6, BK_D)
		T.limb(m, to, to + V3(s[1] * 3 + 2, 3, s[2] * 3), 1.5, BK_D)
		if i % 2 == 1 then
			lantern(m, (top - V3(0, 2, 0)):Lerp(to, 0.55) - V3(0, 4, 0), RIB[(i % 4) + 1])
		end
	end
	local cy = top.Y + 9
	local cc = V3(4, cy, 0)
	local skin = T.crown(m, cc, {
		{ 0, 0, 0, 30, 18, 26, LV },
		{ 10, 3, 5, 20, 13, 18, LV_L },
		{ -9, 2, -4, 18, 12, 16, LV_D },
		{ 3, -3, -10, 18, 11, 16, LV },
		{ 0, 7, 2, 18, 10, 16, LV_L },
		{ 8, -2, 9, 16, 10, 14, LV_D },
	}, 34, 4.4, LV_L, LV_D, 71)
	K.dressTree(m, { G = G, base = base, H = 24, d = 6, cc = cc, skin = skin,
		bark = { col = BK, colD = BK_D, colL = BK:Lerp(T.WHITE, 0.45) }, kind = "leaf", leaf = { A = LV_L, B = LV, V = LV_D },
		hi = LV_L:Lerp(T.WHITE, 0.3), lo = LV_D, bloom = { K.ROSE, K.AZURE }, metal = K.GOLD, ribbon = K.LAVENDER,
		roof = K.AZURE, drift = V3(1.5, 0, 0), seed = 3.3 })
	-- ленты летят с кроны в +X
	local r = Random.new(71)
	for i = 1, many(20, 11) do
		local a, e = r:NextNumber(-1.2, 1.2), r:NextNumber(-0.3, 0.9)
		local dir = T.dir(a, e)
		local from = cc + dir * (skin(dir) - 0.5)
		ribbon(m, from, V3(1, 0.1 + r:NextNumber(-0.2, 0.2), r:NextNumber(-0.3, 0.3)).Unit, 14 + r:NextNumber(0, 10), RIB[(i % 4) + 1], 100 + i)
	end
	-- плакучие пряди листьев вниз
	for _ = 1, many(10, 5) do
		local a = r:NextNumber(0, math.pi * 2)
		local dir = T.dir(a, -0.2)
		local from = cc + dir * (skin(dir) - 0.6)
		local n = many(5, 3)
		for k = 1, n do
			local at = from + V3(dir.X * k * 0.8 + k * 0.6, -k * 2.2, dir.Z * k * 0.8)
			part(m, BALL, V3(1.4, 0.5, 2.4), CFrame.new(at) * CFrame.Angles(0, a, rad(-30)), (k % 2 == 0) and LV_L or LV_D)
		end
	end
	-- завитки ветра и лепестки в воздухе
	K.wind(m, cc + V3(-16, 4, 6), 2.0, rad(0), 2)
	K.wind(m, cc + V3(-14, -6, -6), 1.6, rad(0), 3)
	for i = 1, many(10, 5) do
		local pt = part(m, BALL, V3(1.4, 0.4, 1.0), CFrame.new(cc + V3(8 + i * 2.4, (i % 4) * 4 - 6, (i % 3) * 4 - 4)) * CFrame.Angles(rad(20), i, 0), RIB[(i % 4) + 1])
		pt.Transparency = 0.1
	end
	T.motes(m, cc, 8, 14, K.GOLD, 72, 0.5, 0.3)
	K.floor(m, G, 0.4, { wind = false })
	T.butterfly(m, cc + V3(-12, 10, 4), rad(60), K.ROSE, K.LAVENDER)
end

function M.seed(m)
	K.seedPad(m)
	-- зерно с лентой на хвостике: кремовое зерно на облачке, лента летит
	-- в сторону с бантом, завиток ветра
	K.puff(m, V3(0, 2.2, 0), 2.4, 6)
	local cf = CFrame.new(0, 7.4, 0) * CFrame.Angles(rad(6), rad(-20), rad(-10))
	T.kernel(m, cf, 8, 10, 7.6, BK, C(250, 240, 220), BK_D)
	T.speckle(m, cf, 8, 10, 7.6, 8, 0.9, { BK_D }, 5, { -0.5, 0.5 })
	part(m, BALL, V3(1.4, 2.0, 1.4), cf * CFrame.new(0, 5.4, 0), BK_D)
	ribbon(m, (cf * CFrame.new(0, 5.8, 0)).Position, V3(1, 0.15, 0.2).Unit, 12, K.AZURE, 9)
	ribbon(m, (cf * CFrame.new(1.4, 2, 2.2)).Position, V3(1, -0.1, 0.4).Unit, 8, K.ROSE, 10)
	K.wind(m, V3(-6, 8, 2), 1.3, 0, 4)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.4)
end

return M
