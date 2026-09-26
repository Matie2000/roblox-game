--!nonstrict
-- КОСМОС · слот 1 · A · Moon Moss · Common
-- Замысел (docs/sky-cosmos.md): кочки серебристого мха с кратерами
-- и светящимися точками.
--
-- Что построено (сентябрь 2026): семь кочек-подушек серебристого мха
-- разной величины на лунной пыли — большая в середине, остальные
-- кольцом. Кожа каждой кочки — россыпь мховых пипок (шарики по нормали
-- к куполу, три тона серебра и голубизны), на больших — кратеры-ямки
-- с валом из светлых комьев, по всем — светящиеся точки спор бирюзой
-- и белым (одна из четырёх — маджентой). Из кочек торчат СПОРОФИТЫ —
-- тонкие ножки с коробочкой и светящимся колпачком: они и дают силуэт
-- выше подушек, без них моховая кочка с тридцати студов читалась бы
-- кучей серых шаров. Между кочками — стелющиеся комья мха, лунные
-- камешки с оспинами, два кратера в пыли и искры спор в воздухе.
--
-- Правила: всё через Common.part (эллипсоид — Block+Sphere), счётчики
-- через Common.many с полом, насыпь Common.mound (GroundY), ScaleTo
-- не зовётся. Ножка спорофита никогда не строго вертикальна: lookAt
-- вдоль мировой Y даёт NaN, поэтому у направления всегда есть
-- горизонтальная составляющая не меньше десятой.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, ring, speck, many, mound, kernel =
	Common.part, Common.tube, Common.ring, Common.speck, Common.many, Common.mound, Common.kernel
local C = Common.C
local BALL = Common.BALL
local NEON, SLATE, FABRIC = Common.NEON, Common.SLATE, Common.FABRIC
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local domeY = Kit.domeY

-- серебристый мох: основной, светлый, тёмный и голубоватый тон
-- серебро с лиловым отливом: насыщенность ниже четверти, чтобы подъём
-- цвета в Common.part не увёл мох в сирень (первая версия 168,172,204
-- на стенде читалась снегом с мыльными пузырями)
local MOSS, MOSS_L, MOSS_D, MOSS_B = C(158, 160, 176), C(194, 196, 208), C(110, 110, 126), C(140, 156, 196)
-- пипки почти в тон тела: белые на лиловом читались горошком; второй
-- заход (стенд, 60 студов): и светлые 206,208,220 на гладком пластике
-- читались жемчугом на снегу — тона ещё ближе к телу и матовая ткань,
-- чтобы блик не рисовал каждую пипку точкой
local PIP = { MOSS_L, C(176, 178, 194), C(184, 186, 200), MOSS_B, C(168, 170, 186) }
local GLOW = { Kit.CYAN, Kit.STAR, Kit.CYAN, Kit.MAGENTA }
-- ножка одним тоном: двухцветная трубка в два звена читалась шлагбаумом
local STALK = C(126, 112, 178)
local CAPSULE, CAPSULE_D = C(178, 168, 222), C(134, 122, 182)
local INK_D = C(14, 14, 34)
-- камень серый с каплей синевы: насыщенность ниже 0.10, подъём цвета
-- его не трогает (DUST_L с 0.24 становился лиловым)
local ROCK = { C(122, 122, 136), C(90, 88, 102), C(158, 158, 172) }
-- камень семечка темнее мха: на стенде тело 122,122,136 после подъёма
-- яркости сливалось с подушкой, и семечко читалось одним светлым шаром
local SEED_ROCK = { C(84, 84, 98), C(58, 58, 70), C(116, 116, 132) }

-- Точка на верхней части эллипсоида и нормаль в ней: `b` — доля высоты
-- (−1…1), так же считает Common.freckle.
local function surfacePoint(rng, rx, ry, rz, bLo, bHi)
	local a = rng:NextNumber(0, math.pi * 2)
	local b = rng:NextNumber(bLo, bHi)
	local s = math.sqrt(1 - b * b)
	local lp = V3(math.cos(a) * s * rx, b * ry, math.sin(a) * s * rz)
	local nrm = V3(lp.X / (rx * rx), lp.Y / (ry * ry), lp.Z / (rz * rz)).Unit
	return lp, nrm
end

-- Кратер-ямка на склоне кочки: тёмное дно — эллипсоид, вдавленный
-- по нормали, вокруг вал из светлых комьев в касательной плоскости.
-- Плоский диск Kit.crater годится только на горизонтали, на склоне
-- он торчал бы ребром.
-- `rim` — пара тонов вала: на кочке мох, на камне семечка — камень
-- (мховые белые комья вокруг оспин читались жемчугом вокруг глаз).
local function dimple(m, at, nrm, r, seed, rim)
	rim = rim or { MOSS_L, MOSS }
	local cf = CFrame.lookAt(at, at + nrm)
	part(m, BALL, V3(r * 2, r * 2, r * 0.8), cf * CFrame.new(0, 0, r * 0.14), INK_D, SLATE)
	local rng = Random.new(seed)
	local n = many(7, 4)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local rr = r * rng:NextNumber(0.92, 1.18)
		local s = r * rng:NextNumber(0.3, 0.46)
		part(m, BALL, V3(s, s * 0.9, s * 0.7), cf * CFrame.new(math.cos(a) * rr, math.sin(a) * rr, -s * 0.16),
			(i % 3 == 0) and rim[2] or rim[1], FABRIC)
	end
end

-- Спорофит: ножка из трёх точек с лёгким изгибом, коробочка вдоль
-- конца ножки, светящийся колпачок на её макушке, воротник у ноги.
local function sporophyte(m, base, dir, len, rng, glowCol)
	local side = V3(-dir.Z, 0, dir.X)
	if side.Magnitude < 0.05 then
		side = V3(1, 0, 0)
	end
	side = side.Unit
	local bendK = rng:NextNumber(-0.18, 0.18)
	local p1 = base + dir * (len * 0.55) + side * (bendK * len * 0.5)
	local p2 = base + dir * len + side * (bendK * len)
	tube(m, { base, p1, p2 }, 0.26, 0.15, STALK, STALK, SP)
	local dEnd = (p2 - p1).Unit
	local cf = CFrame.lookAt(p2 + dEnd * 0.62, p2 + dEnd * 2.0) * CFrame.Angles(math.pi / 2, 0, 0)
	part(m, BALL, V3(0.72, 1.35, 0.72), cf, CAPSULE, SP)
	part(m, BALL, V3(0.56, 0.72, 0.56), cf * CFrame.new(0, -0.4, 0), CAPSULE_D, SP)
	part(m, BALL, V3(0.5, 0.5, 0.5), CFrame.new(p2 + dEnd * 1.3), glowCol, NEON)
	part(m, BALL, V3(0.7, 0.55, 0.7), CFrame.new(base), MOSS_L, SP)
end

-- Кочка: тело, широкая юбка снизу, светлая макушка; кожа из пипок,
-- светящиеся точки, ямки на больших; из макушки — спорофиты.
local function hummock(m, at, rx, ry, rz, seed, craters, stalks)
	local rng = Random.new(seed)
	part(m, BALL, V3(rx * 2, ry * 2, rz * 2), CFrame.new(at), MOSS, FABRIC)
	-- юбка уже тела и глубже: широкая (2.14 rx) со стенда читалась
	-- тарелкой, на которой стоят подушки
	part(m, BALL, V3(rx * 1.9, ry * 1.2, rz * 1.9), CFrame.new(at - V3(0, ry * 0.42, 0)), MOSS_D, FABRIC)
	part(m, BALL, V3(rx * 1.25, ry * 1.1, rz * 1.25), CFrame.new(at + V3(rx * 0.1, ry * 0.42, -rz * 0.1)), MOSS_L, FABRIC)
	-- пипки — плоские листочки по нормали, а не шарики: шарики в студ
	-- читались мыльными пузырями на снегу
	local pipS = 0.7 + rx * 0.05
	local n = many(math.floor(rx * rz * 3.4 + 8), 10)
	for _ = 1, n do
		local lp, nrm = surfacePoint(rng, rx, ry, rz, -0.05, 0.96)
		local d = rng:NextNumber(0.4, 0.7) * pipS
		local at2 = at + lp + nrm * d * 0.06
		part(m, BALL, V3(d, d * 0.75, d * 0.36), CFrame.lookAt(at2, at2 + nrm), PIP[rng:NextInteger(1, #PIP)], FABRIC)
	end
	local g = many(math.floor(rx * 1.6 + 2), 3)
	for _ = 1, g do
		local lp, nrm = surfacePoint(rng, rx, ry, rz, 0.1, 0.98)
		local s = rng:NextNumber(0.3, 0.55)
		part(m, BALL, V3(s, s, s), CFrame.new(at + lp + nrm * s * 0.45), GLOW[rng:NextInteger(1, #GLOW)], NEON)
	end
	for k = 1, craters do
		-- первая ямка у макушки, остальные на склоне
		local lp, nrm = surfacePoint(rng, rx, ry, rz, k == 1 and 0.86 or 0.45, k == 1 and 0.98 or 0.8)
		dimple(m, at + lp, nrm, math.min(rx * 0.3, 1.9) * rng:NextNumber(0.8, 1.1), seed + k)
	end
	for k = 1, stalks do
		local lp, nrm = surfacePoint(rng, rx, ry, rz, 0.55, 0.98)
		local phi = rng:NextNumber(0, math.pi * 2)
		local tilt = rng:NextNumber(0.12, 0.34)
		local dir = (nrm * 0.5 + Vector3.yAxis + V3(math.cos(phi) * tilt, 0, math.sin(phi) * tilt)).Unit
		sporophyte(m, at + lp - nrm * 0.3, dir, rng:NextNumber(0.85, 1.3) * (2.6 + rx * 0.62), rng,
			(k % 3 == 0) and Kit.STAR or Kit.CYAN)
	end
end

-- Лунный камешек с оспинами, вросший в пыль.
local function pebble(m, at, s, seed)
	local rng = Random.new(seed)
	local cf = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi), rng:NextNumber(-0.2, 0.2))
	part(m, BALL, V3(s * 1.5, s, s * 1.2), cf, ROCK[rng:NextInteger(1, #ROCK)], SLATE)
	for k = 1, many(2, 1) do
		local a = rng:NextNumber(0, math.pi * 2)
		part(m, BALL, V3(s * 0.34, s * 0.2, s * 0.3),
			cf * CFrame.new(math.cos(a) * s * 0.5, s * 0.36 + (k - 1) * 0.05, math.sin(a) * s * 0.4), INK_D, SLATE)
	end
end

local M = {}

function M.plant(m)
	local RX = 10
	local G = RX * 0.57 - RX * Common.PAD
	local function floorY(d)
		return math.max(domeY(RX, d), G)
	end
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	local rng = Random.new(10101)

	-- кочки: большая у центра, шесть вокруг; y — так, чтобы юбка
	-- тонула в пыли, а не стояла на ней шаром
	local H = {
		{ -0.5, 0.6, 6.2, 4.4, 5.6, 3, 5 },
		{ 6.6, -3.2, 4.2, 3.1, 3.9, 2, 3 },
		{ -6.4, -2.6, 3.9, 2.8, 3.6, 2, 3 },
		{ 2.4, 6.4, 3.6, 2.6, 3.3, 1, 2 },
		{ -3.8, 5.6, 3.0, 2.2, 2.8, 1, 2 },
		{ 7.0, 3.6, 2.5, 1.9, 2.4, 0, 1 },
		{ -7.6, 3.0, 2.2, 1.7, 2.1, 0, 1 },
	}
	local hn = many(#H, 4)
	for i = 1, hn do
		local h = H[i]
		local d = math.sqrt(h[1] * h[1] + h[2] * h[2])
		local y = floorY(d) - h[4] * 0.3
		hummock(m, V3(h[1], y, h[2]), h[3], h[4], h[5], 10110 + i * 7, h[6], many(h[7], math.min(h[7], 1)))
	end

	-- стелющийся мох между кочками: низкие комья с пипками
	local lumps = many(8, 4)
	for k = 1, lumps do
		local a = (k / lumps) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local d = rng:NextNumber(3.6, 6.2)
		local at = V3(math.cos(a) * d, floorY(d) + 0.2, math.sin(a) * d)
		local s = rng:NextNumber(1.6, 2.6)
		part(m, BALL, V3(s * 1.4, s * 0.7, s * 1.2), CFrame.new(at) * CFrame.Angles(0, a, 0), (k % 2 == 0) and MOSS or MOSS_D, FABRIC)
		for _ = 1, many(5, 2) do
			local b = rng:NextNumber(0, math.pi * 2)
			local ps = rng:NextNumber(0.35, 0.6)
			part(m, BALL, V3(ps, ps, ps), CFrame.new(at + V3(math.cos(b) * s * 0.5, s * 0.3, math.sin(b) * s * 0.42)), PIP[rng:NextInteger(1, #PIP)], SP)
		end
	end

	-- лунные камешки, вросшие в пыль, дальше кочек
	local rocks = many(9, 4)
	for k = 1, rocks do
		local a = (k / rocks) * math.pi * 2 + rng:NextNumber(-0.35, 0.35) + 0.4
		local d = rng:NextNumber(8.6, 11.4)
		local s = rng:NextNumber(0.9, 1.7)
		pebble(m, V3(math.cos(a) * d, G + s * 0.28, math.sin(a) * d), s, 10160 + k)
	end

	-- два кратера прямо в пыли, между кочками у переднего края
	Kit.crater(m, V3(4.4, G + 0.05, -7.8), 1.5, Kit.DUST_L, INK_D, 10171)
	Kit.crater(m, V3(-3.2, G + 0.05, 8.6), 1.2, Kit.DUST_L, INK_D, 10172)

	-- споры в воздухе над кочками
	speck(m, V3(0, 13, 0), 9, 6, many(18, 6), 0.34, { Kit.CYAN, Kit.STAR, Kit.VIOLET_L }, 10180, NEON)
end

-- Семечко: лунный камешек, на котором завёлся мох — подушка с пипками
-- на макушке, первый спорофит со светящимся колпачком, мох сползает
-- по одному боку, три оспины на камне, пыль вокруг.
--
-- Насыпь у семечка КРОШЕЧНАЯ (rx 3.2): она тут не видна вовсе — нужна
-- только за отметку земли GroundY, по которой стенд и грядка сажают
-- модель; насыпь rx 6 при постаменте семечка Ø16 торчала из-под него
-- лиловым бубликом (×2 она шире постамента).
function M.seed(m)
	local RX = 3.2
	local G = RX * 0.57 - RX * Common.PAD
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	local rng = Random.new(10190)
	local cf = CFrame.new(0, G + 2.9, 0) * CFrame.Angles(math.rad(6), 0.5, math.rad(-9))
	kernel(m, cf, 4.6, 3.4, 4.2, SEED_ROCK[1], SEED_ROCK[2], SEED_ROCK[3], SLATE)
	-- оспины с обеих сторон: три к зрителю (−Z), две со спины — в саду
	-- подходят с любой стороны
	for k = 1, 5 do
		local a = (k <= 3) and math.rad(-120 + k * 34) or math.rad(40 + (k - 3) * 50)
		local lp = V3(math.cos(a) * 4.3, ((k - 1) % 3 - 1) * 1.2, math.sin(a) * 3.9)
		local nrm = V3(lp.X / (4.6 * 4.6), lp.Y / (3.4 * 3.4), lp.Z / (4.2 * 4.2)).Unit
		dimple(m, cf:PointToWorldSpace(lp), cf:VectorToWorldSpace(nrm), 0.8 + k * 0.1, 10195 + k, { SEED_ROCK[3], SEED_ROCK[1] })
	end
	-- подушка мха на макушке камня
	local top = cf:PointToWorldSpace(V3(0.3, 3.1, -0.3))
	hummock(m, top + V3(0, -0.5, 0), 2.9, 1.8, 2.7, 10200, 1, 0)
	-- первый спорофит, чуть наклонённый к зрителю
	sporophyte(m, top + V3(0.3, 1.0, -0.4), V3(0.12, 1, -0.28).Unit, 5.8, rng, Kit.CYAN)
	-- мох сползает по одному боку камня
	for k = 1, many(8, 4) do
		local t = k / 9
		local lp = V3(-4.4 * math.sin(t * 1.5), 2.9 - t * 5.4, -1.0 + t * 1.4)
		local s = 0.5 + rng:NextNumber(0, 0.4)
		part(m, BALL, V3(s, s * 0.8, s * 0.5), CFrame.new(cf:PointToWorldSpace(lp)) * CFrame.Angles(0, 0, math.rad(90)), PIP[rng:NextInteger(1, #PIP)], SP)
	end
	-- пыль: плоский диск и камешки по кругу; серый без синевы — Kit.DUST
	-- после подъёма цвета ложился на постамент лиловой тарелкой. Диск
	-- не шире 7.6: на стенде (×2) диск в 11 торчал из-под постамента Ø16
	part(m, BALL, V3(7.6, 0.9, 7.0), CFrame.new(0, G + 0.05, 0), C(62, 62, 70), SLATE)
	ring(m, V3(0, G + 0.35, 0), 3.3, many(7, 3), 0.8, ROCK, 10210, SLATE, 0.3, 0.6)
	speck(m, V3(0, 11, 0), 4, 3, many(6, 3), 0.3, { Kit.CYAN, Kit.STAR }, 10211, NEON)
end

return M
