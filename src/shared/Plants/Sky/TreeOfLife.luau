--!nonstrict
-- НЕБО · слот 8 · Tree of Life · Legendary. Мультяшный (Toon): большое
-- дерево с золотым стволом в жилах света и корнями-водопадами в чашу,
-- крона — мятно-золотые массы с листьями, по коже плоды всех цветов
-- радуги, цветы, птицы, нимб-обруч над макушкой с лучами — единственная
-- лампа биома, у подножия чаша воды, облачка, бабочки.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, CYL = T.BALL, T.CYL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local BK, BK_D = C(224, 180, 90), C(190, 140, 60)
local LV, LV_L, LV_D = C(140, 220, 160), C(190, 240, 200), C(100, 190, 130)
local GD, GD_L = K.GOLD, C(255, 236, 150)
local FRUITS = { C(255, 90, 90), C(255, 170, 60), C(255, 240, 90), C(90, 220, 120), C(80, 170, 255), C(200, 120, 240) }
local WATER = C(120, 210, 255)

local function bird(m, f, s, col, colL)
	part(m, BALL, V3(2.2 * s, 2.0 * s, 3.0 * s), f, col)
	part(m, BALL, V3(1.6 * s, 1.6 * s, 1.6 * s), f * CFrame.new(0, 1.3 * s, -1.4 * s), col)
	part(m, BALL, V3(1.4 * s, 1.2 * s, 1.8 * s), f * CFrame.new(0, -0.3 * s, 0.2 * s), colL)
	part(m, BALL, V3(0.5 * s, 0.4 * s, 1.0 * s), f * CFrame.new(0, 1.2 * s, -2.5 * s), C(255, 190, 60))
	part(m, BALL, V3(1.2 * s, 0.5 * s, 2.4 * s), f * CFrame.new(0, 0.6 * s, 2.2 * s) * CFrame.Angles(rad(15), 0, 0), col)
	for k = -1, 1, 2 do
		part(m, BALL, V3(0.4 * s, 0.4 * s, 0.4 * s), f * CFrame.new(k * 0.55 * s, 1.5 * s, -2.0 * s), T.INK)
		part(m, BALL, V3(0.6 * s, 1.4 * s, 2.2 * s), f * CFrame.new(k * 1.1 * s, 0.4 * s, 0.2 * s) * CFrame.Angles(0, 0, k * rad(-35)), colL)
	end
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 11, K.MINT, K.MINT_D)
	-- чаша воды у подножия с кольцами, ободок из белых камней
	local w = part(m, CYL, V3(1.2, 20, 20), CFrame.new(0, G + 0.7, 0) * CFrame.Angles(0, 0, rad(90)), WATER)
	w.Transparency = 0.3
	for k = 1, many(3, 2) do
		local ring = part(m, CYL, V3(0.2, 4 + k * 4, 4 + k * 4), CFrame.new(0, G + 1.32 + k * 0.02, 0) * CFrame.Angles(0, 0, rad(90)), C(220, 244, 255))
		ring.Transparency = 0.4
	end
	for i = 1, many(14, 7) do
		local a = i / 14 * math.pi * 2
		part(m, BALL, V3(3.6, 2.0, 3.0), CFrame.new(math.cos(a) * 10, G + 1.0, math.sin(a) * 10) * CFrame.Angles(0, -a, 0), K.PEB[(i % 3) + 1])
	end
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(2), 0, rad(-2))
	local top = T.trunk(m, base, 28, 8, BK, BK_D, 6)
	-- корни-водопады: пять корней в чашу, по ним вода
	for i = 1, many(6, 4) do
		local a = i * 1.05 + 0.3
		local to = V3(math.cos(a) * 7, G + 0.6, math.sin(a) * 7)
		T.rope(m, { base.Position + V3(0, 3, 0), base.Position + V3(math.cos(a) * 4.5, 1.5, math.sin(a) * 4.5), to }, 2.6, 1.4, BK, BK_D)
		local wf = T.cyl(m, base.Position + V3(math.cos(a) * 4.2, 2.2, math.sin(a) * 4.2), to + V3(0, 0.8, 0), 1.0, WATER, 0.2)
		wf.Transparency = 0.3
		part(m, BALL, V3(2.6, 0.8, 2.6), CFrame.new(to + V3(0, 0.5, 0)), C(230, 248, 255))
	end
	for k = 1, many(6, 3) do
		local v = part(m, BALL, V3(0.5, 8, 0.6), base * CFrame.Angles(0, k * 1.1, 0) * CFrame.new(0, 5 + k * 3.4, -3.9) * CFrame.Angles(0, 0, rad(8)), GD_L, NEON)
		v.Transparency = 0.2
	end
	for i, s in ipairs({ { 1, 0.4 }, { -1, -0.5 }, { 0.2, -1 }, { -0.5, 0.9 }, { 0.9, -0.8 }, { -0.9, 0.2 } }) do
		local to = top + V3(s[1] * 11, 9, s[2] * 9)
		T.limb(m, top - V3(0, 2, 0), to, 3.2, BK_D)
		T.limb(m, to, to + V3(s[1] * 4, 5, s[2] * 4), 2.0, BK_D)
		T.limb(m, to, to + V3(-s[2] * 4, 4, s[1] * 4), 1.4, BK_D)
		if i % 2 == 0 then
			part(m, BALL, V3(2.6, 1.6, 2.2), CFrame.new((top - V3(0, 2, 0)):Lerp(to, 0.5) + V3(0, 1.4, 0)), LV_D)
		end
	end
	local cy = top.Y + 13
	local skin = T.crown(m, V3(0, cy, 0), {
		{ 0, 0, 0, 38, 24, 36, LV },
		{ 12, 5, 8, 26, 17, 24, LV_L },
		{ -13, 4, -6, 26, 17, 24, LV_D },
		{ 3, -4, -14, 24, 15, 22, LV },
		{ -1, 10, 3, 24, 14, 22, LV_L },
		{ 9, -3, 13, 22, 14, 20, LV_D },
	}, 40, 5, LV_L, LV_D, 99)
	K.dressTree(m, { G = G, base = base, H = 28, d = 8, cc = V3(0, cy, 0), skin = skin,
		bark = { col = BK, colD = BK_D, colL = GD_L }, kind = "leaf", leaf = { A = LV_L, B = LV, V = LV_D },
		sprays = 34, strands = 12, hi = LV_L:Lerp(T.WHITE, 0.3), lo = LV_D, bloom = { K.ROSE, T.WHITE }, metal = GD,
		roof = C(255, 120, 120), houseCol = T.WHITE, seed = 4.1 })
	-- качели с сука на двух верёвках
	for s = -1, 1, 2 do
		T.rod(m, V3(-8 + s * 1.7, cy - 8, 9), V3(-8 + s * 1.7, G + 6.4, 9), 0.35, C(236, 226, 200))
	end
	part(m, T.BLOCK, V3(5.2, 0.7, 2.0), CFrame.new(-8, G + 6, 9), BK_D)
	part(m, BALL, V3(4.6, 0.8, 1.6), CFrame.new(-8, G + 6.6, 9), K.ROSE)
	-- парящие островки с деревцами и облачками
	for k, p in ipairs({ V3(-24, cy - 3, 8), V3(23, cy + 7, -4) }) do
		local ty = K.islet(m, p, 4.2, 3.2, nil, nil, K.MINT, 30 + k)
		T.cyl(m, V3(p.X, ty, p.Z), V3(p.X, ty + 4, p.Z), 0.8, BK_D)
		part(m, BALL, V3(5, 4, 5), CFrame.new(p.X, ty + 5.4, p.Z), LV)
		part(m, BALL, V3(3, 2.4, 3), CFrame.new(p.X + 1, ty + 6.8, p.Z - 0.6), LV_L)
		part(m, BALL, V3(1.2, 1.2, 1.2), CFrame.new(p.X - 1.6, ty + 5.2, p.Z + 2), FRUITS[k * 2])
		K.puff(m, p + V3(0, -4.5, 0), 1.6, 40 + k)
	end
	-- плоды всех цветов и цветы по коже
	local r = Random.new(99)
	for i = 1, many(28, 15) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.0)
		local dir = T.dir(a, e)
		local col = FRUITS[(i % 6) + 1]
		T.fruitOnSkin(m, V3(0, cy, 0), skin, dir, 3.4, col, col:Lerp(T.WHITE, 0.4), BK_D)
	end
	for i = 1, many(20, 11) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.2, 1.2)
		local dir = T.dir(a, e)
		local at = V3(0, cy, 0) + dir * (skin(dir) - 0.3)
		T.flower(m, T.faceAlong(at, dir), 5, 2.4, 1.8, (i % 2 == 0) and K.ROSE or T.WHITE, C(255, 250, 220), 0.9, GD, 12)
	end
	-- нимб над макушкой с лучами — лампа
	local hc = CFrame.new(0, cy + 18, 0) * CFrame.Angles(rad(10), 0, rad(-5))
	local ring = part(m, CYL, V3(1.6, 24, 24), hc * CFrame.Angles(0, 0, rad(90)), GD, NEON)
	ring.Transparency = 0.1
	T.hoop(m, hc * CFrame.new(0, 0.9, 0), 12, 20, 1.6, GD_L)
	for k = 1, many(14, 7) do
		local a = k / 14 * math.pi * 2
		local ray = part(m, BALL, V3(0.7, 0.5, 6), hc * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -15), GD_L, NEON)
		ray.Transparency = 0.3
	end
	local core = part(m, BALL, V3(3.4, 3.4, 3.4), hc, C(255, 250, 220), NEON)
	core.Transparency = 0.15
	T.glow(core, C(255, 230, 160), 34, 1.6)
	-- птицы, бабочки, облачка в кроне, искры
	bird(m, CFrame.new(top + V3(10, 11, 6)) * CFrame.Angles(0, rad(130), 0), 1.0, C(120, 180, 255), T.WHITE)
	bird(m, CFrame.new(top + V3(-11, 12, -4)) * CFrame.Angles(0, rad(40), 0), 0.9, K.ROSE, T.WHITE)
	K.puff(m, V3(-16, cy + 4, 10), 2.4, 21)
	K.puff(m, V3(17, cy - 2, -8), 2.0, 22)
	T.motes(m, V3(0, cy, 0), 14, 18, GD_L, 100, 0.6, 0.3)
	K.floor(m, G, 0.9, { motes = 6 })
	T.butterfly(m, V3(-14, G + 30, 8), rad(50), K.ROSE, K.LAVENDER)
	T.butterfly(m, V3(15, G + 24, 9), rad(-50), K.AZURE, T.WHITE)
end

function M.seed(m)
	K.seedPad(m)
	-- золотой жёлудь светится, в шапочке с чешуёй, на облачке, вокруг
	-- листики всех цветов и искры
	K.puff(m, V3(0, 2.2, 0), 2.6, 7)
	local cf = CFrame.new(0, 8.6, 0) * CFrame.Angles(rad(4), rad(20), rad(-6))
	T.kernel(m, cf, 9, 11, 9, GD, GD_L, C(200, 150, 50))
	local g = part(m, BALL, V3(4, 4, 4), cf, C(255, 250, 220), NEON)
	g.Transparency = 0.5
	T.glow(g, C(255, 230, 160), 14, 0.7)
	part(m, BALL, V3(9.6, 5, 9.6), cf * CFrame.new(0, 3.6, 0), BK_D)
	T.speckle(m, cf * CFrame.new(0, 3.6, 0), 9.6, 5, 9.6, 14, 1.4, { BK, C(160, 116, 50) }, 9, { 0.1, 0.95 })
	part(m, BALL, V3(1.6, 2.4, 1.6), cf * CFrame.new(0.4, 6.4, 0), BK_D)
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.2
		part(m, BALL, V3(1.6, 0.4, 2.6), CFrame.new(math.cos(a) * 5.6, 1.4 + (i % 2) * 1.6, math.sin(a) * 5.6) * CFrame.Angles(rad(20), a, 0), FRUITS[(i % 6) + 1]:Lerp(LV, 0.4))
	end
	T.motes(m, V3(0, 10, 0), 6, 6, GD_L, 10, 0.5)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 1.0)
end

return M
