--!nonstrict
-- НЕБО · слот 6 · Starfruit Cloud Tree · Rare. Мультяшный (Toon): дерево
-- с лазурным стволом, крона — облачные клубы с листьями, по коже
-- звёзды-плоды (пятилучевые, жёлтые, с бликом) на черешках, радуга
-- сквозь крону, у подножия упавшие звёзды и облачка.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, BLOCK = T.BALL, T.BLOCK
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local BK, BK_D = C(120, 190, 240), C(80, 150, 210)
local CL, CL_D, CL_L = K.CLOUD, K.CLOUD_D, C(255, 255, 255)
local ST, ST_L = C(255, 220, 80), C(255, 240, 160)

-- звезда-плод лицом по +Z рамы
local function starfruit(m, f, s)
	for k = 0, 4 do
		part(m, BLOCK, V3(1.2 * s, 3.2 * s, 1.1 * s), f * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 1.2 * s, 0), ST)
		part(m, BALL, V3(1.3 * s, 1.3 * s, 1.3 * s), f * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 2.7 * s, 0), ST_L)
	end
	part(m, BALL, V3(2.6 * s, 2.6 * s, 2.0 * s), f, ST)
	part(m, BALL, V3(0.9 * s, 0.6 * s, 0.7 * s), f * CFrame.new(-0.6 * s, 0.7 * s, 0.9 * s), C(255, 255, 255))
	local g = part(m, BALL, V3(1.0 * s, 1.0 * s, 1.0 * s), f, C(255, 250, 200), NEON)
	g.Transparency = 0.4
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 10, K.MINT, K.MINT_D)
	local base = CFrame.new(0, G - 1, 0) * CFrame.Angles(rad(-2), 0, rad(3))
	local top = T.trunk(m, base, 22, 6, BK, BK_D, 5)
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.9
		T.cyl(m, base.Position + V3(0, 1, 0), base.Position + V3(math.cos(a) * 5, -0.3, math.sin(a) * 5), 2.0, BK_D, 0.4)
	end
	for i, s in ipairs({ { 1, 0.4 }, { -1, -0.5 }, { 0.2, -1 }, { -0.5, 0.9 }, { 0.8, -0.8 } }) do
		local to = top + V3(s[1] * 9, 8, s[2] * 7)
		T.limb(m, top - V3(0, 2, 0), to, 2.6, BK_D)
		T.limb(m, to, to + V3(s[1] * 3, 4, s[2] * 3), 1.5, BK_D)
		if i % 2 == 0 then
			K.puff(m, (top - V3(0, 2, 0)):Lerp(to, 0.5) + V3(0, 1.4, 0), 1.6, 10 + i)
		end
	end
	local cy = top.Y + 10
	local skin = T.crown(m, V3(0, cy, 0), {
		{ 0, 0, 0, 32, 20, 30, CL },
		{ 10, 4, 6, 22, 14, 20, CL_L },
		{ -11, 3, -4, 22, 14, 20, CL },
		{ 2, -4, -12, 20, 12, 18, CL_D },
		{ -1, 8, 2, 20, 12, 18, CL_L },
		{ 7, -3, 11, 18, 12, 17, CL_D },
	}, 30, 4.4, C(200, 240, 220), C(170, 220, 200), 61)
	part(m, BALL, V3(30, 5, 28), CFrame.new(0, cy - 9, 0), CL_D)
	K.dressTree(m, { G = G, base = base, H = 22, d = 6, cc = V3(0, cy, 0), skin = skin,
		bark = { col = BK, colD = BK_D, colL = BK:Lerp(T.WHITE, 0.45) }, kind = "cloud", cloud = { CL, CL_L },
		hi = CL_L, lo = CL_D, bloom = { ST, ST_L }, metal = ST, ribbon = ST_L, roof = ST, houseCol = T.WHITE, seed = 2.9 })
	-- звёзды-плоды по коже на черешках
	local r = Random.new(61)
	for _ = 1, many(24, 13) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.0)
		local dir = T.dir(a, e)
		local root = V3(0, cy, 0) + dir * (skin(dir) - 0.6)
		local at = root + dir * 2.2 + V3(0, -1.2, 0)
		T.cyl(m, root, at, 0.4, BK_D, 0.2)
		starfruit(m, CFrame.lookAt(at, at + V3(dir.X, 0.2, dir.Z)) * CFrame.Angles(0, 0, r:NextNumber(0, 1)), 1.0 + r:NextNumber(0, 0.4))
	end
	-- радуга сквозь крону
	K.rainbow(m, CFrame.new(0, cy - 2, 2) * CFrame.Angles(0, rad(20), 0), 21, 11)
	-- упавшие звёзды у подножия, искры
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.5
		starfruit(m, CFrame.new(math.cos(a) * 7.4, G + 1.6, math.sin(a) * 7.4) * CFrame.Angles(rad(-80), a, 0), 0.8)
	end
	T.motes(m, V3(0, cy, 0), 8, 14, ST_L, 62, 0.6, 0.3)
	K.floor(m, G, 1.3)
	T.bee(m, V3(9, G + 18, 6), rad(-40))
end

function M.seed(m)
	K.seedPad(m)
	-- ломтик звёздного плода стоймя на облачке: пятилучевая звезда
	-- с мякотью, косточки, искры
	K.puff(m, V3(0, 2.4, 0), 2.6, 5)
	local f = CFrame.new(0, 9.4, 0) * CFrame.Angles(0, rad(15), rad(-8))
	for k = 0, 4 do
		part(m, BLOCK, V3(2.6, 7, 2.4), f * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 2.6, 0), ST)
		part(m, BALL, V3(2.6, 2.6, 2.6), f * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 5.8, 0), ST_L)
		part(m, BLOCK, V3(1.4, 5.6, 0.5), f * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 2.6, 1.25), C(255, 240, 170))
	end
	part(m, BALL, V3(5.6, 5.6, 4.4), f, ST)
	part(m, BALL, V3(3.2, 3.2, 1.0), f * CFrame.new(0, 0, 2.0), C(255, 240, 170))
	for k = 1, 3 do
		part(m, BALL, V3(0.9, 1.3, 0.6), f * CFrame.new(math.cos(k * 2.1) * 1.0, math.sin(k * 2.1) * 1.0, 2.4), C(120, 84, 56))
	end
	T.motes(m, V3(0, 10, 0), 5, 6, ST_L, 8, 0.5)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 1.3)
end

return M
