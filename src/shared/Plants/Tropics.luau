--!nonstrict
-- Biome 2: tropics. A clear step up from the meadow — bolder fruit, richer
-- two-tone seeds, taller layered silhouettes, and the first translucent parts
-- in the game. The rarest slot is the only one allowed to glow.

local Common = require(script.Parent.Common)
local part, trunk, limb = Common.part, Common.trunk, Common.limb
local frond, glow = Common.frond, Common.glow
local tube, arc, blade, leaflets, fruit, mound =
	Common.tube, Common.arc, Common.blade, Common.leaflets, Common.fruit, Common.mound
local vein, ring, speck, many, foliage, rib = Common.vein, Common.ring, Common.speck, Common.many, Common.foliage, Common.rib

-- Height of Common.mound's dome at radius r, so litter lies ON the soil and
-- not inside the lens (same as Jungle.soilTop and Ocean.soilTop).
local function soilTop(rx: number, r: number): number
	return rx * 0.22 + rx * 0.35 * math.sqrt(math.max(0, 1 - (math.min(r, rx) / rx) ^ 2))
end
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local SAND, GLASS, NEON, SLATE = Common.SAND, Common.GLASS, Common.NEON, Common.SLATE

local Tropics = { seeds = {}, plants = {} }

Tropics.name = "Tropics"

Tropics.order = {
	{ slot = 1, seed = "CoconutSeed",     plant = "CoconutPalm" },
	-- mango and banana swapped by the owner: the mango is the rarer of
	-- the two, the banana the everyday one
	{ slot = 2, seed = "MangoSeed",       plant = "MangoTree" },
	{ slot = 3, seed = "PineappleCrown",  plant = "Pineapple" },
	{ slot = 4, seed = "BananaSeed",      plant = "BananaTree" },
	{ slot = 5, seed = "PapayaSeed",      plant = "PapayaTree" },
	{ slot = 6, seed = "HibiscusSeed",    plant = "HibiscusBush" },
	{ slot = 7, seed = "CocoaBean",       plant = "CocoaTree" },
	{ slot = 8, seed = "DragonfruitSeed", plant = "DragonfruitCactus" },
}

----------------------------------------------------------------
-- Семечки. Гладкие, тем же языком, что растения: зерно-эллипсоид,
-- швы, крап, хохолки. Тропики богаче луга: у кокоса ворс, у папайи
-- стеклянная оболочка, у драконьего фрукта — единственное свечение ряда.
----------------------------------------------------------------

local kernel, seam, freckle, tuft = Common.kernel, Common.seam, Common.freckle, Common.tuft

function Tropics.seeds.CoconutSeed(m)
	local FIBRE, FIBRE_D, FIBRE_L = C(128, 86, 52), C(86, 56, 34), C(172, 126, 80)
	local EYE = C(48, 30, 20)
	-- орех лежит на боку, тремя глазками к зрителю-вверх
	local base = CFrame.new(0, 6.4, 0) * CFrame.Angles(math.rad(-58), math.rad(20), 0)
	kernel(m, base, 5.6, 6.6, 5.4, FIBRE, FIBRE_D, FIBRE_L, FABRIC)
	part(m, BALL, Vector3.new(9.4, 8.4, 9.0), base * CFrame.new(0, -3.0, 0), FIBRE_D, FABRIC)
	-- волокна вдоль ореха: полтора десятка швов через оба полюса
	local n = many(14, 6)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + (i % 2) * 0.1
		seam(m, base, 5.7, 6.7, 5.5, a, -0.9, 0.85, 7, (i % 3 == 0) and 0.7 or 0.45,
			(i % 3 == 0) and FIBRE_D or ((i % 2 == 0) and FIBRE_L or FIBRE), FABRIC)
	end
	-- три глазка на макушке
	for k = 0, 2 do
		local a = k * (math.pi * 2 / 3) + 0.6
		part(m, BALL, Vector3.new(1.9, 1.2, 1.9),
			base * CFrame.new(math.cos(a) * 1.9, 6.4, math.sin(a) * 1.9), EYE, FABRIC)
	end
	-- пучки ворса, торчащие из скорлупы, и волокно, осыпавшееся вниз
	tuft(m, (base * CFrame.new(3.8, 3.2, 2.6)).Position, (base * CFrame.new(3.8, 3.2, 2.6)).Position - base.Position, 6, 3.0, 0.32, 0.9, { FIBRE_L, FIBRE }, 2101, FABRIC)
	tuft(m, (base * CFrame.new(-4.6, -1.0, 2.2)).Position, (base * CFrame.new(-4.6, -1.0, 2.2)).Position - base.Position, 5, 2.6, 0.3, 0.9, { FIBRE, FIBRE_D }, 2102, FABRIC)
	tuft(m, (base * CFrame.new(1.0, -6.2, -1.4)).Position, (base * CFrame.new(1.0, -6.2, -1.4)).Position - base.Position, 5, 2.4, 0.3, 0.8, { FIBRE_L, FIBRE }, 2103, FABRIC)
	ring(m, Vector3.new(0, 0.4, 0), 5.2, 7, 1.0, { FIBRE_L, FIBRE }, 2104, FABRIC, 0.2, 0.5)
end

function Tropics.seeds.MangoSeed(m)
	local HUSK, HUSK_D, HUSK_L = C(226, 210, 168), C(182, 160, 116), C(244, 234, 200)
	local FIBRE, FIBRE_D = C(232, 148, 52), C(196, 112, 36)
	-- плоская косточка стоит на ребре, чуть развёрнута
	-- повёрнута на три четверти: плашмя к зрителю плоская косточка
	-- читается шаром, а ребром — ломтиком; плоскость видна только вкось
	local base = CFrame.new(0, 7.2, 0) * CFrame.Angles(math.rad(-6), math.rad(-52), math.rad(10))
	kernel(m, base, 6.4, 6.8, 2.5, HUSK, HUSK_D, HUSK_L, FABRIC)
	part(m, BALL, Vector3.new(10.4, 9.4, 3.6), base * CFrame.new(0.4, 2.8, 0), HUSK, FABRIC)
	part(m, BALL, Vector3.new(5.4, 4.4, 2.6), base * CFrame.new(-1.8, -5.0, 0), HUSK_D, FABRIC)
	-- оранжевые волокна мякоти, приставшие к плоской стороне
	local n = many(9, 4)
	for i = 1, n do
		local a = math.rad(90) + (i - (n + 1) / 2) * 0.28
		seam(m, base, 6.5, 6.9, 2.6, a, -0.6 + (i % 3) * 0.15, 0.5 + (i % 2) * 0.3, 5, 0.5,
			(i % 2 == 0) and FIBRE or FIBRE_D, FABRIC)
	end
	-- бахрома по ребру: косточка манго всегда в лохмах
	tuft(m, (base * CFrame.new(6.2, 1.0, 0)).Position, base.RightVector, 7, 3.2, 0.3, 0.7, { FIBRE, HUSK_D }, 2401, FABRIC)
	tuft(m, (base * CFrame.new(-5.6, 3.6, 0)).Position, (-base.RightVector + base.UpVector * 0.5).Unit, 6, 2.8, 0.28, 0.7, { FIBRE_D, HUSK_D }, 2402, FABRIC)
	tuft(m, (base * CFrame.new(1.4, 7.0, 0)).Position, base.UpVector, 6, 2.6, 0.28, 0.8, { FIBRE, FIBRE_D }, 2403, FABRIC)
	freckle(m, base, 6.4, 6.8, 2.5, 6, 0.9, { HUSK_D, C(160, 136, 92) }, 2404, FABRIC)
end

function Tropics.seeds.PineappleCrown(m)
	local RIND, RIND_D, RIND_L = C(216, 158, 46), C(168, 116, 26), C(246, 202, 92)
	local LEAF, LEAF_D, LEAF_L = C(84, 158, 68), C(58, 122, 52), C(126, 190, 96)
	-- срезанная макушка плода: купол с глазками, из него розетка листьев
	local base = CFrame.new(0, 3.2, 0)
	part(m, BALL, Vector3.new(9.4, 6.2, 9.4), base, RIND, FABRIC)
	part(m, BALL, Vector3.new(7.6, 3.6, 7.6), base * CFrame.new(0, -1.6, 0), RIND_D, FABRIC)
	freckle(m, base, 4.7, 3.1, 4.7, 14, 2.0, { RIND_L, RIND_D, RIND }, 2301, FABRIC, { -0.4, 0.6 })
	ring(m, Vector3.new(0, 1.1, 0), 4.4, 8, 1.5, { RIND_D, RIND }, 2302, FABRIC, 0.2, 0.6)
	-- листья: два яруса жёстких лент, каждая — два звена эллипсоида
	-- с изломом: наружные длиннее и отогнуты сильнее. Не `blade`: тот
	-- кладёт по дюжине долек на лист, и семечко выходило в двести деталей
	local top = Vector3.new(0, 5.6, 0)
	for tier = 0, 1 do
		local n = many(7 - tier * 2, 4)
		for k = 0, n - 1 do
			local yaw = (k / n) * math.pi * 2 + tier * 0.55
			local ln = (tier == 0) and 14.0 or 10.0
			local lean = (tier == 0) and 0.7 or 0.4
			local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
			local a0 = top + Vector3.new(0, tier * 1.4, 0) + dir * 1.2
			local a1 = a0 + (dir * lean + Vector3.yAxis).Unit * (ln * 0.5)
			local a2 = a1 + (dir * (lean + 0.5) + Vector3.yAxis * 0.5).Unit * (ln * 0.5)
			part(m, BALL, Vector3.new(2.4, 1.0, ln * 0.62), CFrame.lookAt(a0:Lerp(a1, 0.5), a1), (k % 2 == 0) and LEAF or LEAF_L, GRASS)
			part(m, BALL, Vector3.new(1.9, 0.9, ln * 0.6), CFrame.lookAt(a1:Lerp(a2, 0.5), a2), (k % 2 == 0) and LEAF_D or LEAF, GRASS)
			vein(m, a0 + Vector3.new(0, 0.5, 0), a1 + Vector3.new(0, 0.5, 0), 0.5, LEAF_L, GRASS)
		end
	end
	part(m, BALL, Vector3.new(3.4, 2.2, 3.4), CFrame.new(top + Vector3.new(0, 0.6, 0)), LEAF_D, GRASS)
end

function Tropics.seeds.BananaSeed(m)
	local PEEL, PEEL_D, PEEL_L = C(214, 196, 76), C(160, 146, 44), C(236, 226, 132)
	local GREEN, GREEN_D = C(150, 176, 84), C(104, 130, 60)
	local INK = C(52, 42, 34)
	-- a baby hand: three small green-yellow fingers still joined at their
	-- crown, curling up off the ground, the dried floret on every nose and
	-- a scrap of the purple bract the hand grew under. The single lying
	-- banana with a black seed in its nose read as a slug
	local crown = Vector3.new(-4.4, 3.6, 0)
	part(m, BALL, Vector3.new(4.4, 3.4, 4.0), CFrame.new(crown), GREEN_D, FABRIC)
	tube(m, { crown + Vector3.new(-2.0, 0.4, 0), crown + Vector3.new(-5.0, 2.4, -0.8), crown + Vector3.new(-7.0, 5.4, -1.6) }, 2.4, 1.6, GREEN_D, GREEN, FABRIC)
	for k = -1, 1 do
		local d = Vector3.new(1, 0, k * 0.38).Unit
		local side = Vector3.new(-d.Z, 0, d.X)
		local root = crown + d * 1.6 + Vector3.new(0, k * 0.4, 0)
		local pts = { root, root + d * 3.4 + Vector3.new(0, -0.4, 0), root + d * 6.8 + Vector3.new(0, 1.2, 0), root + d * 9.4 + Vector3.new(0, 4.0, 0) }
		tube(m, pts, 3.4, 2.4, (k == 0) and PEEL or GREEN, (k == 0) and PEEL_D or GREEN_D, FABRIC)
		for i = 1, 3 do
			local pa, pb = pts[i], pts[i + 1]
			local cf = CFrame.lookAt(pa:Lerp(pb, 0.5), pb)
			part(m, BALL, Vector3.new(1.9 - i * 0.2, 1.2, (pb - pa).Magnitude + 0.8), cf * CFrame.new(0, 1.2 - i * 0.1, 0), (k == 0) and PEEL_L or C(178, 200, 110), FABRIC)
		end
		for e = -1, 1 do
			local q = {}
			for i = 1, 4 do
				q[i] = pts[i] + side * (e * 1.0) + Vector3.new(0, -0.9 + math.abs(e) * 0.5, 0)
			end
			for i = 1, 3 do
				rib(m, q[i], q[i + 1], 0.5, (e == 0) and ((k == 0) and PEEL_D or GREEN_D) or ((k == 0) and PEEL_L or C(178, 200, 110)), FABRIC)
			end
		end
		part(m, BALL, Vector3.new(1.3, 1.6, 1.3), CFrame.new(pts[4] + d * 0.6 + Vector3.new(0, 0.5, 0)), INK, FABRIC)
	end
	-- the bract, purple outside and cream inside, lying open behind the hand
	local br = CFrame.new(-7.4, 1.4, 3.0) * CFrame.Angles(math.rad(-30), 2.6, math.rad(10))
	part(m, BALL, Vector3.new(5.4, 1.0, 8.4), br, C(112, 46, 82), FABRIC)
	part(m, BALL, Vector3.new(4.0, 0.8, 6.6), br * CFrame.new(0, 0.5, 0), C(150, 70, 110), FABRIC)
	-- ants on the sweet skin
	speck(m, Vector3.new(2, 4.4, 0), 4.0, 1.6, 5, 0.45, { C(40, 34, 30) }, 2201, FABRIC)
end

function Tropics.seeds.PapayaSeed(m)
	local CORE, CORE_L, WRINKLE = C(40, 34, 42), C(78, 68, 78), C(22, 18, 24)
	local JELLY = C(196, 232, 210)
	-- зерно в студенистой оболочке: стеклянный шар, внутри чёрное ядро в морщинах
	local base = CFrame.new(0, 7.4, 0) * CFrame.Angles(math.rad(8), math.rad(30), math.rad(-6))
	local coat = part(m, BALL, Vector3.new(13.4, 14.4, 13.4), base, JELLY, GLASS)
	coat.Transparency = 0.6
	coat.Reflectance = 0.12
	kernel(m, base, 4.4, 5.0, 4.4, CORE, WRINKLE, CORE_L, FABRIC)
	part(m, BALL, Vector3.new(6.4, 6.4, 6.4), base * CFrame.new(0, 1.4, 0), CORE, FABRIC)
	-- морщины: короткие волнистые швы по всему ядру
	local n = many(9, 4)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + (i % 2) * 0.3
		seam(m, base, 4.5, 5.1, 4.5, a, -0.55 + (i % 3) * 0.2, 0.55 + (i % 2) * 0.25, 4, 0.55, (i % 2 == 0) and WRINKLE or CORE_L, FABRIC)
	end
	freckle(m, base, 4.4, 5.0, 4.4, 8, 0.9, { WRINKLE, CORE_L }, 2501, FABRIC)
	-- рубчик и хвостик, за который зерно держалось в плоде
	part(m, BALL, Vector3.new(1.6, 1.0, 1.4), base * CFrame.new(0, 5.2, 0), C(120, 110, 120), FABRIC)
	tube(m, { (base * CFrame.new(0.05, 5.6, 0.05)).Position, (base * CFrame.new(0.4, 7.4, 0.6)).Position }, 0.5, 0.3, C(120, 110, 120), C(120, 110, 120), FABRIC)
	-- блик на студне
	part(m, BALL, Vector3.new(3.0, 1.6, 2.0), base * CFrame.new(-2.6, 4.2, 4.4), C(240, 252, 246), GLASS).Transparency = 0.35
end

function Tropics.seeds.HibiscusSeed(m)
	local CAP, CAP_D, CAP_L = C(140, 96, 58), C(98, 62, 38), C(184, 138, 92)
	local SEED, SEED_D, FUZZ = C(112, 70, 44), C(78, 46, 30), C(214, 186, 150)
	local SEPAL, SEPAL_D = C(96, 118, 62), C(70, 90, 48)
	-- сухая коробочка раскрыта пятью створками, внутри почковидные семена в пушке
	local base = CFrame.new(0, 5.6, 0) * CFrame.Angles(0, math.rad(15), 0)
	part(m, BALL, Vector3.new(8.4, 7.4, 8.4), base, CAP_D, FABRIC)
	part(m, BALL, Vector3.new(6.0, 4.0, 6.0), base * CFrame.new(0, -2.6, 0), CAP_D, FABRIC)
	local valves = many(5, 5)
	for k = 0, valves - 1 do
		local a = (k / valves) * math.pi * 2
		local hinge = base * CFrame.new(math.cos(a) * 2.6, 1.4, math.sin(a) * 2.6)
		local out = Vector3.new(math.cos(a), 0.55, math.sin(a)).Unit
		local cf = CFrame.lookAt(hinge.Position + out * 2.8, hinge.Position + out * 8)
		part(m, BALL, Vector3.new(4.6, 1.1, 6.6), cf, (k % 2 == 0) and CAP or CAP_L, FABRIC)
		part(m, BALL, Vector3.new(3.4, 0.7, 5.0), cf * CFrame.new(0, -0.6, 0), CAP_D, FABRIC)
		vein(m, (cf * CFrame.new(0, 0.6, 2.6)).Position, (cf * CFrame.new(0, 0.6, -2.8)).Position, 0.6, CAP_D, FABRIC)
	end
	-- семена: три фасолины в мохнатом пушке
	local seedsAt = { { 0.4, 0.9, -0.6 }, { -1.6, 1.6, 0.9 }, { 1.4, 2.2, 1.2 } }
	for i, o in ipairs(seedsAt) do
		local sb = base * CFrame.new(o[1], o[2] + 1.8, o[3]) * CFrame.Angles(i * 0.7, i * 1.3, 0.4)
		kernel(m, sb, 1.9, 1.6, 1.5, SEED, SEED_D, nil, FABRIC)
		part(m, BALL, Vector3.new(2.2, 1.6, 1.6), sb * CFrame.new(1.0, 0.3, 0), SEED, FABRIC)
		freckle(m, sb, 2.4, 1.8, 1.7, 6, 0.55, { FUZZ }, 2601 + i, FABRIC)
	end
	ring(m, (base * CFrame.new(0, 2.2, 0)).Position, 2.2, 8, 1.0, { FUZZ, C(190, 160, 128) }, 2610, FABRIC, 0.6, 0.7)
	-- сухая чашечка снизу: пять острых чашелистиков
	local sep = many(5, 4)
	for k = 0, sep - 1 do
		local a = (k / sep) * math.pi * 2 + 0.3
		local d = Vector3.new(math.cos(a), -0.35, math.sin(a)).Unit
		local from = (base * CFrame.new(0, -2.4, 0)).Position
		part(m, BALL, Vector3.new(2.2, 0.8, 6.0), CFrame.lookAt(from + d * 3.2, from + d * 8), (k % 2 == 0) and SEPAL or SEPAL_D, GRASS)
	end
	tube(m, { Vector3.new(0.3, 0.2, 0.2), Vector3.new(0, 2.2, 0) }, 1.6, 1.2, SEPAL_D, SEPAL_D, GRASS)
end

function Tropics.seeds.CocoaBean(m)
	local BEAN, BEAN_D, BEAN_L = C(118, 62, 62), C(78, 40, 42), C(158, 98, 90)
	local PULP, PULP_D, BLOOM = C(238, 224, 198), C(206, 186, 160), C(206, 186, 172)
	-- главный боб стоит торчком в обрывке мякоти, два поменьше лежат рядом
	local base = CFrame.new(0, 7.6, 0) * CFrame.Angles(math.rad(6), math.rad(-20), math.rad(-10))
	kernel(m, base, 4.4, 6.6, 3.7, BEAN, BEAN_D, BEAN_L, FABRIC)
	part(m, BALL, Vector3.new(7.2, 8.0, 6.0), base * CFrame.new(0, 2.0, 0), BEAN, FABRIC)
	-- бороздка по боку и четыре тупых ребра
	seam(m, base, 4.45, 6.65, 3.75, math.rad(90), -0.85, 0.85, 7, 0.8, BEAN_D, FABRIC)
	for k = 0, 3 do
		local a = k * (math.pi / 2) + 0.35
		seam(m, base, 4.45, 6.65, 3.75, a, -0.7, 0.75, 6, 0.55, BEAN_L, FABRIC)
	end
	-- мякоть: кремовая плёнка, налипшая на нижнюю половину
	local pulp = part(m, BALL, Vector3.new(9.6, 8.4, 8.4), base * CFrame.new(0, -2.6, 0), PULP, FABRIC)
	pulp.Transparency = 0.25
	part(m, BALL, Vector3.new(4.4, 3.0, 3.6), base * CFrame.new(2.6, 0.8, 2.2), PULP_D, FABRIC).Transparency = 0.2
	freckle(m, base, 4.4, 6.6, 3.7, 6, 1.0, { BLOOM }, 2701, FABRIC, { 0.2, 0.9 })
	-- два боба у подножия, боком
	for i, o in ipairs({ { 5.2, 1.6, 1.8, 0.9 }, { -4.8, 1.5, 2.6, -0.6 } }) do
		local sb = CFrame.new(o[1], o[2], o[3]) * CFrame.Angles(0, o[4], math.rad(90))
		kernel(m, sb, 2.2, 3.4, 1.9, (i == 1) and BEAN or BEAN_D, BEAN_D, BEAN_L, FABRIC)
		seam(m, sb, 2.25, 3.45, 1.95, math.rad(90), -0.8, 0.8, 5, 0.5, BEAN_D, FABRIC)
	end
end

function Tropics.seeds.DragonfruitSeed(m)
	-- самый редкий слот: единственное семечко ряда, которому можно светиться
	local RIND, RIND_D, RIND_L = C(224, 46, 118), C(168, 24, 84), C(240, 96, 150)
	local SCALE, SCALE_D = C(126, 214, 96), C(90, 172, 72)
	local FLESH, FLESH_D, PIP = C(250, 244, 246), C(226, 214, 222), C(28, 24, 30)
	-- ломтик: чаша кожуры, в ней купол мякоти с зёрнами, изнутри свет
	local cup = CFrame.new(0, 3.6, 0)
	part(m, BALL, Vector3.new(13.0, 7.2, 12.4), cup, RIND, FABRIC)
	part(m, BALL, Vector3.new(10.0, 4.6, 9.4), cup * CFrame.new(0, -1.8, 0), RIND_D, FABRIC)
	part(m, BALL, Vector3.new(4.4, 2.0, 3.6), cup * CFrame.new(-3.2, 1.8, 3.4), RIND_L, FABRIC)
	-- чешуи по краю чаши: плоские, лежат на кожуре и отгибаются кончиком наружу
	local scales = many(7, 4)
	for k = 0, scales - 1 do
		local a = (k / scales) * math.pi * 2 + 0.2
		local d = Vector3.new(math.cos(a), 0.15, math.sin(a)).Unit
		local root = cup.Position + Vector3.new(math.cos(a) * 4.4, -0.6 + (k % 2) * 1.4, math.sin(a) * 4.4)
		part(m, BALL, Vector3.new(2.6, 1.0, 6.0), CFrame.lookAt(root + d * 2.6, root + d * 7 + Vector3.new(0, 2.4, 0)),
			(k % 2 == 0) and SCALE or SCALE_D, FABRIC)
		part(m, BALL, Vector3.new(1.9, 1.2, 1.9), CFrame.new(root), RIND_D, FABRIC)
	end
	-- мякоть: белый купол, весь в чёрных зёрнышках
	local flesh = CFrame.new(0, 7.2, 0)
	part(m, BALL, Vector3.new(11.0, 8.6, 10.4), flesh, FLESH, FABRIC)
	part(m, BALL, Vector3.new(7.0, 4.0, 6.6), flesh * CFrame.new(1.6, -1.4, 1.8), FLESH_D, FABRIC)
	freckle(m, flesh, 5.5, 4.3, 5.2, 28, 0.9, { PIP, C(50, 44, 52) }, 2801, FABRIC, { 0.05, 0.95 })
	-- свет изнутри
	local core = part(m, BALL, Vector3.new(6.0, 5.0, 6.0), flesh * CFrame.new(0, 0.4, 0), C(255, 120, 180), NEON)
	core.Transparency = 0.5
	speck(m, flesh.Position + Vector3.new(0, 5.0, 0), 5.0, 3.2, 7, 0.6, { C(255, 150, 196), C(255, 210, 226) }, 2802, NEON)
end

----------------------------------------------------------------
-- Plants. This row is deliberately built in a different language from the
-- rest of the map: no stepped cubes, no pixel accents, nothing angular.
-- Every form here is an ellipsoid or a tapered tube following a curve, and
-- the part budget is roughly double the neighbouring biomes.
--
-- Every ornament loop below takes its count from `many`, so the plot build
-- really does shed half its detail. `ring` and `speck` are the exception:
-- they run their own count through the same lever, and passing them a
-- pre-thinned number would leave a quarter of the litter, not a half.
----------------------------------------------------------------

function Tropics.plants.CoconutPalm(m)
	local BARK, BARK_D, BARK_L = C(150, 122, 88), C(112, 88, 62), C(182, 156, 118)
	local LEAF, LEAF_D, LEAF_L = C(78, 152, 72), C(50, 116, 56), C(126, 194, 108)
	local DEAD, DEAD_D = C(162, 128, 76), C(118, 90, 52)
	local NUT, NUT_D, NUT_L = C(126, 92, 58), C(92, 64, 40), C(168, 132, 92)
	local GREEN, GREEN_D, GREEN_L = C(146, 178, 92), C(108, 142, 66), C(178, 204, 122)
	local BLOOM = C(240, 224, 156)
	-- Насыпь ужата с 16 до 10 по всему ряду: под пальмой в 66 студов
	-- она читалась дюной, на грядке съедала половину участка
	mound(m, 10, C(226, 208, 168), C(238, 224, 190))
	-- shell chips and beach grass: the trunk has to come out of something
	ring(m, Vector3.new(0, 1.8, 0), 8.4, 13, 2.6,
		{ C(224, 206, 166), C(198, 178, 136), C(176, 156, 116) }, 2110, SAND, 1.0, 0.42)
	ring(m, Vector3.new(0, 2.4, 0), 6.0, 10, 3.0, { LEAF_D, C(104, 158, 86) }, 2111, GRASS, 2.4, 1.4)
	-- shells and a crab-hole's worth of small litter: what a beach foot
	-- actually looks like
	for k = 1, many(4, 2) do
		local a = k * 1.7 + 0.4
		local at = Vector3.new(math.cos(a) * 7.4, 2.6, math.sin(a) * 7.4)
		part(m, BALL, Vector3.new(2.2, 1.4, 1.8), CFrame.new(at) * CFrame.Angles(0, a, 0.2), C(244, 236, 222), FABRIC)
		part(m, BALL, Vector3.new(1.2, 0.9, 1.0), CFrame.new(at + Vector3.new(0.5, 0.4, 0.3)), C(222, 196, 176), FABRIC)
	end

	-- a leaning trunk swept as one curve, with smooth ring scars instead of steps
	local spine = {}
	for i = 0, 13 do
		local t = i / 13
		spine[i + 1] = Vector3.new(math.sin(t * 1.25) * 14, 4 + t * 62, math.sin(t * 0.8) * 4)
	end
	tube(m, spine, 10.4, 6.0, BARK, BARK_D, WOOD)
	for i = 2, 13 do
		local d = 10.4 + (6.0 - 10.4) * ((i - 1) / 12)
		part(m, BALL, Vector3.new(d + 1.1, 1.2, d + 1.1), CFrame.new(spine[i]), BARK_L, WOOD)
	end
	-- fibre grooves between the scars; a palm trunk is never a clean pipe.
	-- They are cut DARK and kept thin: a pale bar laid across the trunk reads
	-- as a rung nailed on, and the trunk turns into a ladder
	local gr = Random.new(2112)
	local grooves = many(22, 8)
	for i = 1, grooves do
		local t = (i - 0.6) / grooves
		local seg = 1 + t * 12
		local lo = math.floor(seg)
		local at = spine[lo]:Lerp(spine[math.min(14, lo + 1)], seg - lo)
		local d = (10.4 + (6.0 - 10.4) * t) * 0.46
		local a = gr:NextNumber(0, math.pi * 2)
		local off = Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local tilt = Vector3.new(math.cos(a + 1.4) * 0.5, 0, math.sin(a + 1.4) * 0.5)
		vein(m, at + off - tilt + Vector3.new(0, -3.4, 0), at + off + tilt + Vector3.new(0, 3.4, 0),
			gr:NextNumber(0.6, 1.0), BARK_D, WOOD)
	end
	-- the trunk swells where it meets the sand
	local flare = many(7, 5)
	for k = 1, flare do
		local a = (k / flare) * math.pi * 2 + 0.4
		part(m, BALL, Vector3.new(4.6, 7.0, 5.6),
			CFrame.new(math.cos(a) * 5.2, 3.6, math.sin(a) * 5.2) * CFrame.Angles(0, -a, math.rad(14)),
			BARK_D, WOOD)
	end
	local crown = spine[14]
	part(m, BALL, Vector3.new(15, 11, 15), CFrame.new(crown), BARK_L, WOOD)

	for k = 0, 6 do
		local yaw = (k / 7) * math.pi * 2 + 0.3
		local pts = arc(crown, yaw, 42, 16, 38, 11, (k % 2 == 0) and 0.5 or -0.5)
		tube(m, pts, 3.2, 0.9, LEAF_D, LEAF, GRASS)
		leaflets(m, pts, yaw, 15, LEAF, LEAF_D, GRASS)
		-- a lit midrib picks each frond out of the mass around it
		local ribs = many(8, 3)
		for i = 1, ribs do
			local a = pts[1 + math.floor((i - 1) / ribs * (#pts - 1))]
			local b = pts[1 + math.floor(i / ribs * (#pts - 1))]
			vein(m, a + Vector3.new(0, 1.0, 0), b + Vector3.new(0, 1.0, 0), 1.2, LEAF_L, GRASS)
		end
	end

	-- two spent fronds still hanging under the crown. A palm carries its dead
	-- leaves for months, and without them the crown reads as a plastic star
	for k = 0, 2 do
		local yaw = k * 2.05 + 1.5
		local pts = arc(crown + Vector3.new(0, -2.4, 0), yaw, 30 - k * 3, 3, 33, 9, (k % 2 == 0) and 0.4 or -0.4)
		tube(m, pts, 2.6, 0.8, DEAD_D, DEAD, WOOD)
		leaflets(m, pts, yaw, 9, DEAD, DEAD_D, FABRIC)
	end

	-- flower spikes that have not set fruit yet
	for k = 0, 2 do
		local a = k * 2.1 + 0.9
		local base = crown + Vector3.new(math.cos(a) * 5, -2.6, math.sin(a) * 5)
		local tip = base + Vector3.new(math.cos(a) * 13, -9.4, math.sin(a) * 13)
		tube(m, { base, base:Lerp(tip, 0.5) + Vector3.new(0, 1.8, 0), tip }, 2.2, 1.0, DEAD, DEAD_D, WOOD)
		local buds = many(10, 4)
		for i = 1, buds do
			local t = i / (buds + 1)
			local at = base:Lerp(tip, t) + Vector3.new(0, math.sin(t * 3.2) * 0.9, 0)
			local d = 1.9 - t * 0.5
			part(m, BALL, Vector3.new(d, d * 0.9, d),
				CFrame.new(at + Vector3.new(math.cos(a + t * 7) * 1.9, -0.7, math.sin(a + t * 7) * 1.9)),
				BLOOM, FABRIC)
		end
	end

	-- the nuts sit in the armpit of the crown, never floating beside it
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2
		local at = crown + Vector3.new(math.cos(a) * 8.4, -6.4 - (k % 2) * 3, math.sin(a) * 8.4)
		fruit(m, at, 4.6, 5.2, 4.6, NUT, NUT_D, NUT_L, LEAF_D, crown + Vector3.new(0, -2, 0), FABRIC)
		local fibres = many(4, 2)
		for f = 1, fibres do
			local fa = a + f * 1.5
			vein(m, at + Vector3.new(math.cos(fa) * 3.4, 3.6, math.sin(fa) * 3.4),
				at + Vector3.new(math.cos(fa + 0.5) * 3.0, -3.8, math.sin(fa + 0.5) * 3.0), 1.0, NUT_D, FABRIC)
		end
	end
	for k = 0, 1 do
		local a = k * 2.6 + 1.1
		fruit(m, crown + Vector3.new(math.cos(a) * 10, -3.4, math.sin(a) * 10),
			5.4, 6.0, 5.4, GREEN, GREEN_D, GREEN_L, LEAF_D, crown, FABRIC)
	end
	-- green nuts above the ripe ones: one crown carries every stage at once
	local young = many(4, 2)
	for k = 1, young do
		local a = k * 1.62 + 0.4
		local at = crown + Vector3.new(math.cos(a) * 6.6, -1.4, math.sin(a) * 6.6)
		part(m, BALL, Vector3.new(4.0, 4.6, 4.0), CFrame.new(at), GREEN_D, FABRIC)
		part(m, BALL, Vector3.new(2.8, 3.0, 2.8), CFrame.new(at + Vector3.new(0.7, 1.1, 0.5)), GREEN_L, FABRIC)
	end

	-- fallen fruit at the foot, one of it already sprouting
	local dropped = many(3, 1)
	for k = 1, dropped do
		local a = k * 2.3 + 1.1
		local at = Vector3.new(math.cos(a) * 8.2, 4.0, math.sin(a) * 8.2)
		fruit(m, at, 4.0, 4.4, 4.0, NUT_D, C(76, 52, 34), NUT, nil, nil, FABRIC)
		-- husk fibre on the fallen nuts too, not only on the ones in the crown
		for f = 1, many(3, 2) do
			local fa = a + f * 1.9
			vein(m, at + Vector3.new(math.cos(fa) * 3.0, 3.0, math.sin(fa) * 3.0),
				at + Vector3.new(math.cos(fa + 0.5) * 2.8, -3.2, math.sin(fa + 0.5) * 2.8), 0.8, C(76, 52, 34), FABRIC)
		end
	end
	local sprout = Vector3.new(-8.6, 4.4, 4.4)
	fruit(m, sprout, 4.4, 4.6, 4.4, NUT, NUT_D, NUT_L, nil, nil, FABRIC)
	local shoots = many(3, 2)
	for k = 1, shoots do
		local pts = arc(sprout + Vector3.new(0, 3.2, 0), k * 2.0, 11, 6, 3, 4, 0.3)
		tube(m, pts, 1.4, 0.6, LEAF_D, LEAF, GRASS)
		blade(m, pts, 4.4, 22, LEAF, LEAF_D, nil, GRASS)
	end

	speck(m, crown + Vector3.new(0, -5, 0), 26, 13, 16, 0.9,
		{ C(250, 244, 180), C(224, 232, 152) }, 2113, FABRIC)
end

function Tropics.plants.BananaTree(m)
	local SHEATH, SHEATH_D, SHEATH_L = C(126, 158, 84), C(92, 122, 62), C(164, 190, 118)
	local LEAF, LEAF_D, BACK = C(84, 162, 76), C(56, 124, 58), C(120, 178, 104)
	local RIB, DRY, DRY_D = C(158, 200, 120), C(178, 156, 88), C(134, 112, 60)
	local FRUIT, FRUIT_D, FRUIT_L = C(232, 200, 76), C(190, 156, 48), C(248, 228, 140)
	local BELL, BELL_D, BELL_L = C(126, 52, 92), C(96, 34, 70), C(148, 62, 104)
	mound(m, 9.5, C(122, 104, 78), C(96, 82, 62))
	ring(m, Vector3.new(0, 2.0, 0), 8.0, 13, 3.4, { DRY, DRY_D, LEAF_D }, 2210, GRASS, 1.0, 0.4)
	ring(m, Vector3.new(0, 2.4, 0), 5.4, 9, 3.0, { LEAF_D, C(98, 150, 82) }, 2211, GRASS, 2.6, 1.4)

	-- a pseudostem is a bundle of leaf sheaths, so build it from nested tubes
	for s = 0, 4 do
		local off = Vector3.new(math.cos(s * 1.3) * (2.6 - s * 0.4), 0, math.sin(s * 1.3) * (2.6 - s * 0.4))
		local pts = {}
		for i = 0, 6 do
			local t = i / 6
			pts[i + 1] = off * (1 - t * 0.4) + Vector3.new(0, 3 + t * (34 - s * 3), 0)
		end
		tube(m, pts, 11 - s * 1.6, 6.4 - s * 1.0, (s % 2 == 0) and SHEATH or SHEATH_D, SHEATH_L, GRASS)
	end
	-- the seams where one sheath wraps over the next
	local seams = many(12, 5)
	for i = 1, seams do
		local a = (i / seams) * math.pi * 2 + 0.3
		local h = 4 + (i % 4) * 7
		local d = 5.6 - h * 0.045
		vein(m, Vector3.new(math.cos(a) * d, h, math.sin(a) * d),
			Vector3.new(math.cos(a + 0.16) * d, h + 9, math.sin(a + 0.16) * d),
			1.3, (i % 2 == 0) and SHEATH_D or SHEATH_L, GRASS)
	end
	-- the dry outer sheaths always peeling off the bottom
	local peels = many(5, 2)
	for k = 1, peels do
		local a = (k / peels) * math.pi * 2 + 0.9
		part(m, BALL, Vector3.new(4.4, 9.4, 2.4),
			CFrame.new(math.cos(a) * 6.2, 7.4, math.sin(a) * 6.2) * CFrame.Angles(math.rad(12), -a, math.rad(10)),
			(k % 2 == 0) and DRY or DRY_D, FABRIC)
	end
	local crown = Vector3.new(0, 37, 0)
	part(m, BALL, Vector3.new(11, 8, 11), CFrame.new(crown), SHEATH_L, GRASS)

	-- six huge channelled blades, the tips torn the way real banana leaves are.
	-- The parallel ribs running off the midrib are what make it a banana leaf
	-- and not a green sheet
	for k = 0, 5 do
		local yaw = (k / 6) * math.pi * 2 + 0.2
		local pts = arc(crown, yaw, 34, 17, 26, 6, (k % 2 == 0) and 0.35 or -0.35)
		tube(m, pts, 3.0, 1.0, LEAF_D, LEAF, GRASS)
		blade(m, pts, 18, 26, LEAF, LEAF_D, BACK, GRASS)
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local ribs = many(10, 4)
		for i = 1, ribs do
			local t = i / (ribs + 1)
			local at = pts[1 + math.floor(t * (#pts - 1))]
			local w = 7.6 * math.sin(t * math.pi * 0.94) ^ 0.55 + 1.2
			for s = -1, 1, 2 do
				vein(m, at + Vector3.new(0, 0.7, 0),
					at + side * (s * w) + dir * 3.4 + Vector3.new(0, -0.6, 0), 0.8, RIB, GRASS)
			end
		end
		-- the wind tears every banana leaf along the ribs: dark notches
		-- along both edges, and a pale dry rim on the outer third
		local tears = many(3, 1)
		for i = 1, tears do
			local t = 0.45 + i * 0.16
			local at = pts[1 + math.floor(t * (#pts - 1))]
			local w = 7.6 * math.sin(t * math.pi * 0.94) ^ 0.55 + 0.6
			local sg = (i % 2 == 0) and 1 or -1
			part(m, BALL, Vector3.new(1.6, 1.6, 3.2),
				CFrame.lookAt(at + side * (sg * w) + Vector3.new(0, 0.2, 0), at + side * (sg * w) + dir * 3), LEAF_D, GRASS)
			part(m, BALL, Vector3.new(2.4, 0.5, 2.0),
				CFrame.lookAt(at + side * (sg * w * 0.92) + dir * 1.8 + Vector3.new(0, 0.5, 0), at + side * (sg * w) + dir * 5), DRY, GRASS)
		end
	end
	-- two leaves always yellowing and folded down the stem, at different ages
	local dpts = arc(crown + Vector3.new(0, -3.4, 0), 2.4, 26, 2, 30, 6, 0.3)
	tube(m, dpts, 2.6, 0.9, DRY_D, DRY, WOOD)
	blade(m, dpts, 13, 30, DRY, DRY_D, nil, GRASS)
	local dpts2 = arc(crown + Vector3.new(0, -6.0, 0), 5.1, 20, 0, 26, 5, -0.3)
	tube(m, dpts2, 2.2, 0.8, DRY_D, DRY_D, WOOD)
	blade(m, dpts2, 10, 34, DRY_D, C(112, 92, 48), nil, GRASS)

	-- the bunch: three tiers of crescents, then the purple bell below it
	local hang = crown + Vector3.new(9, -6, 4)
	tube(m, { crown, crown + Vector3.new(6, -3, 3), hang }, 3.0, 2.4, SHEATH_D, SHEATH, GRASS)
	for tier = 0, 2 do
		local y = hang.Y - tier * 6.4
		local n = many(5, 3)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + tier * 0.4
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local root = Vector3.new(hang.X, y, hang.Z) + d * 2.8
			-- Each finger is ONE curved tube: out from the stalk, then up, the
			-- way a hanging bunch curls toward the light. A chain of shrinking
			-- balls read as beads on a string.
			local pts = { root, root + d * 3.0 + Vector3.new(0, -0.8, 0), root + d * 6.0 + Vector3.new(0, 0.2, 0), root + d * 8.2 + Vector3.new(0, 2.4, 0) }
			tube(m, pts, 3.2, 2.2, FRUIT, FRUIT_D, FABRIC)
			-- the lit belly along the outer curve and the ridges down the back
			for i = 1, 3 do
				local pa, pb = pts[i], pts[i + 1]
				local cf = CFrame.lookAt(pa:Lerp(pb, 0.5), pb)
				part(m, BALL, Vector3.new(1.8 - i * 0.2, 1.2, (pb - pa).Magnitude + 0.8), cf * CFrame.new(0, 1.1 - i * 0.1, 0), FRUIT_L, FABRIC)
			end
			for e = -1, 1 do
				local q = {}
				for i = 1, 4 do
					local side = Vector3.new(-d.Z, 0, d.X)
					q[i] = pts[i] + side * (e * 0.9) + Vector3.new(0, -0.9 + math.abs(e) * 0.4, 0)
				end
				for i = 1, 3 do
					rib(m, q[i], q[i + 1], 0.5, (e == 0) and FRUIT_D or FRUIT_L, FABRIC)
				end
			end
			-- the dried black floret still stuck on the nose of every finger
			part(m, BALL, Vector3.new(1.4, 1.8, 1.4), CFrame.new(pts[4] + d * 0.6 + Vector3.new(0, 0.6, 0)), C(64, 52, 34), FABRIC)
			part(m, BALL, Vector3.new(2.2, 2.4, 2.2), CFrame.new(root - d * 0.4), FRUIT_D, FABRIC)
		end
	end
	local bell = hang + Vector3.new(0, -22, 0)
	for i = 0, 4 do
		local t = i / 5
		part(m, BALL, Vector3.new(9 - t * 5, 12 - t * 5, 9 - t * 5), CFrame.new(bell + Vector3.new(0, -t * 5, 0)),
			(i % 2 == 0) and BELL or BELL_D, FABRIC)
	end
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2
		part(m, BALL, Vector3.new(5.4, 1.4, 11),
			CFrame.lookAt(bell + Vector3.new(math.cos(a) * 4.4, 1.4, math.sin(a) * 4.4),
				bell + Vector3.new(math.cos(a) * 12, -3.4, math.sin(a) * 12)), BELL_L, FABRIC)
	end
	-- bracts lifted off the bell, with the cream florets showing underneath
	local bracts = many(4, 2)
	for k = 1, bracts do
		local a = (k / bracts) * math.pi * 2 + 0.8
		part(m, BALL, Vector3.new(4.4, 1.2, 8.4),
			CFrame.lookAt(bell + Vector3.new(math.cos(a) * 3.4, 4.4, math.sin(a) * 3.4),
				bell + Vector3.new(math.cos(a) * 9, 1.4, math.sin(a) * 9)), BELL_D, FABRIC)
	end
	local florets = many(8, 3)
	for k = 1, florets do
		local a = (k / florets) * math.pi * 2
		part(m, BALL, Vector3.new(1.4, 1.4, 4.4),
			CFrame.lookAt(bell + Vector3.new(math.cos(a) * 3.0, 3.0, math.sin(a) * 3.0),
				bell + Vector3.new(math.cos(a) * 8, 2.2, math.sin(a) * 8)), C(246, 234, 196), FABRIC)
	end
	speck(m, hang + Vector3.new(0, -8, 0), 13, 12, 12, 0.7, { C(60, 50, 40), C(96, 84, 62) }, 2212, FABRIC)

	-- a sucker at the foot: a banana is a clump, never a single stem
	local pupAt = Vector3.new(-8.2, 0, 3.8)
	local pupPts = {}
	for i = 0, 5 do
		local t = i / 5
		pupPts[i + 1] = pupAt + Vector3.new(t * 1.4, 2.4 + t * 15, 0)
	end
	tube(m, pupPts, 5.4, 3.0, SHEATH, SHEATH_D, GRASS)
	local pupLeaves = many(4, 2)
	for k = 1, pupLeaves do
		local yaw = (k / pupLeaves) * math.pi * 2 + 0.4
		local pts = arc(pupPts[6], yaw, 14, 7, 9, 5, (k % 2 == 0) and 0.3 or -0.3)
		tube(m, pts, 1.6, 0.7, LEAF_D, LEAF, GRASS)
		blade(m, pts, 7.4, 24, LEAF, LEAF_D, nil, GRASS)
	end
	-- and a cigar leaf still rolled shut beside it
	tube(m, { Vector3.new(6.8, 2, -4.6), Vector3.new(7.4, 12, -5.0), Vector3.new(7.8, 19, -5.2) },
		3.4, 1.2, LEAF_D, LEAF, GRASS)
	part(m, BALL, Vector3.new(2.4, 5.4, 2.4), CFrame.new(8.0, 21.4, -5.2), BACK, GRASS)
end

function Tropics.plants.Pineapple(m)
	local SKIN, SKIN_D, SKIN_L = C(214, 164, 52), C(168, 120, 34), C(238, 200, 96)
	local SEAM, BLUSH, TOOTH = C(172, 124, 34), C(214, 108, 44), C(176, 196, 110)
	local LEAF, LEAF_D, LEAF_L = C(96, 152, 78), C(64, 116, 60), C(140, 186, 104)
	local UP = Vector3.new(0, 1, 0)
	mound(m, 9, C(150, 130, 96), C(122, 106, 78))
	ring(m, Vector3.new(0, 2.0, 0), 8.0, 12, 3.0,
		{ C(132, 114, 84), C(158, 138, 100), LEAF_D }, 2310, GRASS, 1.0, 0.5)

	-- The fruit stands on a short stalk ABOVE the basal rosette, the way a
	-- pineapple actually grows; sitting straight on the soil it read as a
	-- barrel someone had set down among a few leaves
	local Y0 = 9
	tube(m, { Vector3.new(0, 3.4, 0), Vector3.new(0.3, Y0 + 2, 0) }, 5.0, 4.4, LEAF_D, C(120, 130, 70), GRASS)
	-- a smooth barrel; the eyes are rounded bosses set in a spiral, not scales
	for i = 0, 8 do
		local t = i / 8
		local r = 13 * math.sin((t * 0.86 + 0.14) * math.pi) ^ 0.42
		part(m, BALL, Vector3.new(r * 2, 5.4, r * 2), CFrame.new(0, Y0 + t * 30, 0),
			(i % 2 == 0) and SKIN or SKIN_D, FABRIC)
	end
	for i = 0, 6 do
		local t = i / 6
		local r = 13 * math.sin((t * 0.86 + 0.14) * math.pi) ^ 0.42
		local eyes = many(math.max(5, math.floor(r * 0.66)), 5)
		for k = 0, eyes - 1 do
			local a = (k / eyes) * math.pi * 2 + i * 0.72
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local at = dir * (r * 0.92) + UP * (Y0 + t * 30)
			part(m, BALL, Vector3.new(6.4, 5.4, 6.4), CFrame.new(at),
				((i + k) % 3 == 0) and SKIN_L or SKIN, FABRIC)
			-- The eye itself: a darker dimple set into the boss, and the diamond
			-- net drawn as ROUND ribs running up-left and up-right to the next
			-- row of eyes. The square plates of the second pass were the one
			-- cube left in the biome and the owner read them as unnatural;
			-- the net of ribs carries the same read on a smooth skin.
			local face = at + dir * 2.7
			part(m, BALL, Vector3.new(2.6, 2.2, 1.6), CFrame.lookAt(face, face + dir), ((i + k) % 3 == 0) and SKIN or SKIN_D, FABRIC)
			if i < 6 then
				for sg = -1, 1, 2 do
					local na = a + sg * 0.36
					local nr = 13 * math.sin(((t + 1 / 6) * 0.86 + 0.14) * math.pi) ^ 0.42
					local nxt = Vector3.new(math.cos(na), 0, math.sin(na)) * (nr * 0.98) + UP * (Y0 + (t + 1 / 6) * 30)
					rib(m, at + dir * 2.4, nxt, 0.9, (sg > 0) and SEAM or SKIN_D, FABRIC)
				end
			end
			-- the dry bract spine every eye carries
			part(m, BALL, Vector3.new(1.4, 1.1, 2.8),
				CFrame.lookAt(face + UP * 0.4, face + dir * 4 + UP * 2.4),
				(k % 2 == 0) and LEAF_D or SEAM, FABRIC)
		end
	end
	-- a pineapple ripens unevenly, and the sunny cheek goes first
	local blushes = many(6, 3)
	for k = 1, blushes do
		local a = k * 1.4 + 0.5
		local h = Y0 + 4 + (k % 3) * 8
		local r = 13 * math.sin(((h - Y0) / 30 * 0.86 + 0.14) * math.pi) ^ 0.42
		part(m, BALL, Vector3.new(5.4, 4.6, 5.4),
			CFrame.new(math.cos(a) * r * 0.94, h, math.sin(a) * r * 0.94), BLUSH, FABRIC)
	end

	-- The crown: three tiers of sword leaves. The outer tier arches out and
	-- over, the middle stands at forty-five, the inner is a tight upright
	-- spike — a pineapple top is a rosette seen from the side, and one flat
	-- tier of blades read as a propeller
	local top = Vector3.new(0, Y0 + 31, 0)
	local function sword(base, yaw, ln, rise, droop, wid, bend, colA, colB, seed)
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local pts = arc(base, yaw, ln, rise, droop, 4, bend)
		tube(m, pts, 1.6, 0.5, LEAF_D, colA, GRASS)
		-- one lamina per segment, widest at a third of the length, folded
		-- up a little at the sides: the channelled `blade` split every leaf
		-- into two rows and the rosette read as a pile of ridged strips
		for i = 1, #pts - 1 do
			local t = (i - 0.5) / (#pts - 1)
			local w = wid * math.sin(t * math.pi * 0.9 + 0.2)
			local a, bb = pts[i], pts[i + 1]
			local cf = CFrame.lookAt(a:Lerp(bb, 0.5), bb)
			part(m, BALL, Vector3.new(w, 0.9, (bb - a).Magnitude * 1.5), cf, (i % 2 == 0) and colA or colB, GRASS)
			part(m, BALL, Vector3.new(w * 0.6, 0.6, (bb - a).Magnitude * 1.2), cf * CFrame.new(0, -0.5, 0), LEAF_D, GRASS)
			vein(m, (cf * CFrame.new(0, 0.5, (bb - a).Magnitude * 0.7)).Position, (cf * CFrame.new(0, 0.5, -(bb - a).Magnitude * 0.7)).Position, 0.7, LEAF_L, GRASS)
		end
		-- the teeth down both edges: a pineapple leaf saws the hand. They
		-- sit ON the edge of the blade, not inside it, or they read as
		-- beads sprinkled over the leaf
		local teeth = many(4, 2)
		for i = 1, teeth do
			local tt = i / (teeth + 1)
			local at = pts[1 + math.floor(tt * (#pts - 1))]
			local w = wid * math.sin(tt * math.pi * 0.94) ^ 0.55 * 0.68 + 0.6
			for sg = -1, 1, 2 do
				part(m, BALL, Vector3.new(0.9, 0.7, 2.2),
					CFrame.lookAt(at + side * (sg * w), at + side * (sg * w * 1.6) + dir * 2.0), TOOTH, GRASS)
			end
		end
		-- the drawn-out tip
		local tip = pts[#pts]
		part(m, BALL, Vector3.new(1.4, 0.8, 4.4), CFrame.lookAt(tip, tip + (tip - pts[#pts - 1])), colB, GRASS)
		return pts
	end
	local tiers = { { 9, 19, 0.60, 0.55, 4.8 }, { 7, 15, 0.90, 0.30, 4.0 }, { 5, 11, 1.20, 0.08, 3.2 } }
	for ti, tier in ipairs(tiers) do
		local n, ln, lift, droop, wid = tier[1], tier[2], tier[3], tier[4], tier[5]
		for k = 0, n - 1 do
			local yaw = (k / n) * math.pi * 2 + ti * 0.45
			sword(top + Vector3.new(0, (ti - 1) * 2.0, 0), yaw, ln, ln * lift, ln * droop, wid,
				(k % 2 == 0) and 0.3 or -0.3, (k % 2 == 0) and LEAF or LEAF_D, LEAF_D, 2320 + ti * 10 + k)
		end
	end
	-- the heart of the crown: three short blades still furled round each other
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2
		part(m, BALL, Vector3.new(2.6, 9.4, 2.0),
			CFrame.new(top + Vector3.new(math.cos(a) * 1.0, 8.4, math.sin(a) * 1.0)) * CFrame.Angles(0, -a, math.rad(-8)),
			LEAF_L, GRASS)
	end
	-- the basal rosette the fruit grows out of: long sword leaves, alternating
	-- lengths, arching out and down over the mound. The plant is mostly leaf,
	-- and five stubby blades were not a plant, they were packaging
	-- long sword leaves rising steeply out of the crown and arching over
	-- around the fruit, the way a pineapple plant actually stands; the
	-- stubby skirt of the second pass hugged the ground and read as packaging
	local skirt = many(11, 6)
	for k = 1, skirt do
		local yaw = (k / skirt) * math.pi * 2 + 0.3
		local ln = 24 + (k % 2) * 5
		sword(Vector3.new(0, 4.6, 0), yaw, ln, ln * 0.66, ln * 0.36, 5.6, (k % 2 == 0) and 0.2 or -0.2,
			(k % 3 == 0) and LEAF_D or LEAF, LEAF_D, 2340 + k)
	end
	-- an inner ring, shorter and steeper, so the rosette has depth
	local inner = many(6, 4)
	for k = 1, inner do
		local yaw = (k / inner) * math.pi * 2 + 0.8
		sword(Vector3.new(0, 5.2, 0), yaw, 16, 13.0, 3.0, 4.4, 0, LEAF, LEAF_D, 2360 + k)
	end
	-- a slip at the foot: a pineapple throws pups, and one always sits beside
	-- the mother plant
	local pup = Vector3.new(-8.2, 3.2, 4.6)
	part(m, BALL, Vector3.new(6.4, 5.4, 6.4), CFrame.new(pup), SKIN_D, FABRIC)
	local pupLeaves = many(6, 3)
	for k = 1, pupLeaves do
		local yaw = (k / pupLeaves) * math.pi * 2 + 0.7
		local pts = arc(pup + Vector3.new(0, 2.4, 0), yaw, 11, 6, 3.4, 3, (k % 2 == 0) and 0.3 or -0.3)
		blade(m, pts, 3.4, 30, LEAF, LEAF_D, nil, GRASS)
	end
	speck(m, Vector3.new(0, 22, 0), 18, 14, 12, 0.8, { C(246, 232, 158), C(230, 200, 120) }, 2311, FABRIC)
end

function Tropics.plants.MangoTree(m)
	local BARK, BARK_D, BARK_L = C(112, 84, 62), C(80, 58, 42), C(142, 112, 84)
	local CAN, CAN_D, CAN_L = C(58, 120, 64), C(38, 92, 52), C(96, 158, 82)
	local RIB, FLUSH, FLUSH_L = C(96, 152, 82), C(178, 96, 74), C(198, 124, 100)
	local MANGO, MANGO_D, BLUSH = C(230, 176, 62), C(190, 132, 40), C(214, 78, 54)
	local GREEN, GREEN_D, FLOWER = C(126, 156, 74), C(96, 124, 56), C(232, 214, 148)
	mound(m, 10, C(112, 96, 72), C(88, 76, 58))
	ring(m, Vector3.new(0, 2.2, 0), 8.6, 13, 3.4,
		{ CAN_D, C(126, 104, 72), C(150, 128, 88) }, 2411, GRASS, 1.0, 0.42)
	ring(m, Vector3.new(0, 2.6, 0), 6.0, 9, 3.0, { C(86, 134, 72), CAN_D }, 2412, GRASS, 2.4, 1.3)

	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 1.1) * 5, 4 + t * 30, math.sin(t * 0.7) * 3)
	end
	tube(m, spine, 13, 8.4, BARK, BARK_D, WOOD)
	-- a mango trunk is deeply fissured; the furrows are what stop it reading
	-- as a brown pipe
	local fr = Random.new(2413)
	local furrows = many(18, 6)
	for i = 1, furrows do
		local t = (i - 0.5) / furrows
		local seg = 1 + t * 7
		local lo = math.floor(seg)
		local at = spine[lo]:Lerp(spine[math.min(9, lo + 1)], seg - lo)
		local d = (13 + (8.4 - 13) * t) * 0.46
		local a = fr:NextNumber(0, math.pi * 2)
		vein(m, at + Vector3.new(math.cos(a) * d, -3.4, math.sin(a) * d),
			at + Vector3.new(math.cos(a + 0.16) * d, 3.4, math.sin(a + 0.16) * d),
			fr:NextNumber(0.7, 1.2), BARK_D, WOOD)
	end
	local roots = many(6, 4)
	for k = 1, roots do
		local a = (k / roots) * math.pi * 2 + 0.3
		part(m, BALL, Vector3.new(5.4, 7.4, 7.4),
			CFrame.new(math.cos(a) * 6.4, 3.4, math.sin(a) * 6.4) * CFrame.Angles(0, -a, math.rad(18)), BARK_D, WOOD)
	end
	local fork = spine[9]
	local tips = {}
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local mid = fork + Vector3.new(math.cos(a) * 9, 8, math.sin(a) * 9)
		local tip = mid + Vector3.new(math.cos(a) * 11, 7, math.sin(a) * 11)
		tube(m, { fork, mid, tip }, 6.4, 3.0, BARK_D, BARK_L, WOOD)
		tips[#tips + 1] = tip
	end

	-- canopy masses first, then individual leaves on the skin of them
	local r = Random.new(2410)
	for _, tip in ipairs(tips) do
		part(m, BALL, Vector3.new(24, 18, 24), CFrame.new(tip + Vector3.new(0, 4, 0)), CAN, GRASS)
		part(m, BALL, Vector3.new(17, 13, 17), CFrame.new(tip + Vector3.new(r:NextNumber(-5, 5), 9, r:NextNumber(-5, 5))), CAN_D, GRASS)
	end
	part(m, BALL, Vector3.new(34, 22, 34), CFrame.new(0, 52, 0), CAN, GRASS)
	part(m, BALL, Vector3.new(24, 16, 24), CFrame.new(4, 58, -3), CAN_L, GRASS)
	-- the gaps matter as much as the mass: smaller crowns break the big one up
	local puffs = many(7, 3)
	for k = 1, puffs do
		local a = (k / puffs) * math.pi * 2 + 0.6
		local rad = r:NextNumber(14, 24)
		part(m, BALL, Vector3.new(r:NextNumber(11, 17), r:NextNumber(8, 13), r:NextNumber(11, 17)),
			CFrame.new(math.cos(a) * rad, r:NextNumber(44, 60), math.sin(a) * rad),
			(k % 2 == 0) and CAN_D or CAN_L, GRASS)
	end
	local leaves = many(92, 30)
	for _ = 1, leaves do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.5, 1.0)
		local rad = r:NextNumber(19, 28)
		local at = Vector3.new(math.cos(a) * math.cos(e) * rad, 50 + math.sin(e) * 16, math.sin(a) * math.cos(e) * rad)
		local out = Vector3.new(math.cos(a) * 6, r:NextNumber(-4, 1), math.sin(a) * 6)
		local cf = CFrame.lookAt(at, at + out)
		-- one leaf in seven is a new flush: mango pushes its new growth in copper
		local flush = r:NextNumber() > 0.86
		part(m, BALL, Vector3.new(3.6, 1.1, 13), cf,
			flush and FLUSH or ((r:NextNumber() > 0.5) and CAN_L or CAN), GRASS)
		part(m, BALL, Vector3.new(2.6, 0.7, 10), cf * CFrame.new(0, -0.8, 0), CAN_D, GRASS)
		vein(m, (cf * CFrame.new(0, 0.6, -5)).Position, (cf * CFrame.new(0, 0.6, 5)).Position,
			0.65, flush and FLUSH_L or RIB, GRASS)
	end
	-- a few leaves on the lower boughs so the crown is not a floating ball
	local low = many(24, 8)
	for _ = 1, low do
		local a = r:NextNumber(0, math.pi * 2)
		local rad = r:NextNumber(11, 19)
		local at = Vector3.new(math.cos(a) * rad, r:NextNumber(34, 44), math.sin(a) * rad)
		local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(a) * 5, -4, math.sin(a) * 5))
		part(m, BALL, Vector3.new(3.4, 1.0, 12), cf, (r:NextNumber() > 0.5) and CAN or CAN_D, GRASS)
		vein(m, (cf * CFrame.new(0, 0.55, -4.4)).Position, (cf * CFrame.new(0, 0.55, 4.4)).Position, 0.6, RIB, GRASS)
	end

	-- the flower panicles: a tree in fruit still carries spikes that have not
	-- set, and they stand above the leaves the way a candle does
	for k = 0, 4 do
		local a = k * 1.3 + 0.2
		local base = Vector3.new(math.cos(a) * 21, 47 + (k % 2) * 5, math.sin(a) * 21)
		local tip = base + Vector3.new(math.cos(a) * 5, 11, math.sin(a) * 5)
		tube(m, { base, base:Lerp(tip, 0.55) + Vector3.new(0, 0.6, 0), tip }, 1.6, 0.8, FLUSH, CAN_D, GRASS)
		local buds = many(11, 4)
		for i = 1, buds do
			local t = i / (buds + 1)
			local at = base:Lerp(tip, t)
			local sa = a + i * 1.9
			local sp = 3.4 * (1 - t)
			part(m, BALL, Vector3.new(1.6, 1.4, 1.6),
				CFrame.new(at + Vector3.new(math.cos(sa) * sp, 0.4, math.sin(sa) * sp)), FLOWER, FABRIC)
		end
	end

	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2 + 0.5
		-- four fifths of the old fruit on half the old stalk: at twelve studs
		-- on seventeen-stud strings the mangoes hung like lanterns
		local hangFrom = Vector3.new(math.cos(a) * 20, 46, math.sin(a) * 20)
		local at = hangFrom + Vector3.new(0, -7.4 - (k % 2) * 2.4, 0)
		tube(m, { hangFrom, at + Vector3.new(0, 4, 0) }, 1.3, 1.0, CAN_D, CAN_D, GRASS)
		local fc = CFrame.new(at) * CFrame.Angles(0, -a, math.rad(14))
		part(m, BALL, Vector3.new(7.4, 9.6, 6.4), fc, MANGO, FABRIC)
		part(m, BALL, Vector3.new(5.8, 7.4, 5.0), CFrame.new(at + Vector3.new(0, -1.1, 0)) * CFrame.Angles(0, -a, math.rad(14)), MANGO_D, FABRIC)
		part(m, BALL, Vector3.new(4.8, 5.8, 4.0), CFrame.new(at + Vector3.new(math.cos(a) * 1.3, 1.8, math.sin(a) * 1.3)) * CFrame.Angles(0, -a, math.rad(14)), BLUSH, FABRIC)
		-- the pale lenticels speckling a ripe mango's cheek
		local dots = many(5, 2)
		for i = 1, dots do
			local da = i * 1.9 + k
			part(m, BALL, Vector3.new(0.9, 0.9, 0.9),
				fc * CFrame.new(math.cos(da) * 2.8, math.sin(da) * 2.7, -2.7), C(244, 222, 150), FABRIC)
		end
	end
	-- and the green ones still swelling on the same boughs
	local unripe = many(5, 2)
	for k = 1, unripe do
		local a = k * 1.28 + 1.4
		local hangFrom = Vector3.new(math.cos(a) * 17, 44, math.sin(a) * 17)
		local at = hangFrom + Vector3.new(0, -5.4, 0)
		tube(m, { hangFrom, at + Vector3.new(0, 2.4, 0) }, 1.1, 0.9, CAN_D, CAN_D, GRASS)
		part(m, BALL, Vector3.new(4.4, 5.8, 3.8), CFrame.new(at) * CFrame.Angles(0, -a, math.rad(10)), GREEN, FABRIC)
		part(m, BALL, Vector3.new(3.4, 4.2, 2.8), CFrame.new(at + Vector3.new(0, -0.8, 0)) * CFrame.Angles(0, -a, math.rad(10)), GREEN_D, FABRIC)
	end
	-- windfall under the tree
	fruit(m, Vector3.new(7.4, 4.6, -4.4), 3.4, 4.2, 3.0, MANGO_D, C(150, 100, 34), BLUSH, nil, nil, FABRIC)
	fruit(m, Vector3.new(-7.4, 4.4, -6.4), 3.0, 3.6, 2.6, GREEN_D, C(74, 96, 44), GREEN, nil, nil, FABRIC)
	speck(m, Vector3.new(0, 46, 0), 26, 16, 16, 0.9,
		{ C(246, 236, 176), C(226, 208, 140) }, 2414, FABRIC)
end

function Tropics.plants.PapayaTree(m)
	local TRUNK, TRUNK_D, SCAR = C(146, 152, 118), C(112, 118, 90), C(176, 180, 146)
	local LEAF, LEAF_D, STALKC = C(72, 146, 78), C(48, 110, 60), C(120, 154, 92)
	local RIB, DRY, DRY_D = C(112, 178, 92), C(196, 186, 108), C(168, 152, 84)
	local PAP, PAP_D, PAP_L = C(190, 196, 96), C(150, 158, 68), C(232, 200, 96)
	local SET, BLOOMC = C(126, 166, 84), C(246, 240, 214)
	-- grass, not sand: the tan lump the trunk stood in read as a pot
	mound(m, 10, C(104, 146, 82), C(84, 122, 68), GRASS)
	ring(m, Vector3.new(0, 2.4, 0), 8.4, 12, 3.6, { LEAF_D, DRY, C(132, 116, 84) }, 2510, GRASS, 1.0, 0.4)
	ring(m, Vector3.new(0, 2.8, 0), 5.4, 9, 2.8, { LEAF_D, C(96, 150, 84) }, 2511, GRASS, 2.4, 1.3)
	-- a papaya stands on a flare of shallow roots; without them the trunk is
	-- a post driven into a lawn
	for k = 0, many(6, 4) - 1 do
		local a = (k / 6) * math.pi * 2 + 0.5
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		tube(m, { Vector3.new(0, 6.0, 0), d * 5.0 + Vector3.new(0, 4.4, 0), d * 8.6 + Vector3.new(0, 2.8, 0) },
			3.8, 1.6, (k % 2 == 0) and TRUNK or TRUNK_D, TRUNK_D, WOOD)
	end
	-- dropped petioles and a dry leaf: a papaya sheds its lower leaves as it grows
	for k = 1, many(4, 2) do
		local a = k * 1.6 + 0.9
		local at = Vector3.new(math.cos(a) * 7.6, soilTop(10, 7.6) + 0.5, math.sin(a) * 7.6)
		local cf = CFrame.new(at) * CFrame.Angles(0, -a + 0.5, 0)
		part(m, CYL, Vector3.new(8.4, 1.3, 1.3), cf * CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), 0), DRY_D, WOOD)
		if k % 2 == 0 then
			for l = -1, 1 do
				part(m, BALL, Vector3.new(2.6, 0.7, 5.4), cf * CFrame.new(l * 1.8, 0.3, -5.4) * CFrame.Angles(0, l * 0.5, 0), DRY, FABRIC)
			end
		end
	end
	-- a fallen papaya going soft in the grass, and the ants that found it
	fruit(m, Vector3.new(-6.0, soilTop(10, 8.0) + 3.4, 5.4), 3.0, 4.2, 3.0, PAP_L, PAP_D, C(246, 222, 130), nil, nil, FABRIC)
	speck(m, Vector3.new(-6.0, soilTop(10, 8.0) + 5.4, 5.4), 3.0, 1.2, 5, 0.5, { C(52, 40, 34) }, 2513, FABRIC)

	-- a papaya trunk never branches; the leaf scars ring it all the way up
	local spine = {}
	for i = 0, 9 do
		local t = i / 9
		spine[i + 1] = Vector3.new(math.sin(t * 0.9) * 3, 4 + t * 42, 0)
	end
	tube(m, spine, 9.4, 6.0, TRUNK, TRUNK_D, WOOD)
	for i = 2, 10 do
		local d = 9.4 + (6.0 - 9.4) * ((i - 1) / 9)
		part(m, BALL, Vector3.new(d + 1.0, 0.9, d + 1.0), CFrame.new(spine[i]), SCAR, WOOD)
		-- the crescent left where a petiole dropped off, not a full collar
		part(m, BALL, Vector3.new(3.4, 1.6, 2.2),
			CFrame.new(spine[i] + Vector3.new(math.cos(i * 2.1) * d * 0.5, 0.6, math.sin(i * 2.1) * d * 0.5)), TRUNK_D, WOOD)
	end
	-- the fibre lines running between one ring of scars and the next
	local gr = Random.new(2512)
	local lines = many(16, 6)
	for i = 1, lines do
		local t = (i - 0.5) / lines
		local seg = 1 + t * 8
		local lo = math.floor(seg)
		local at = spine[lo]:Lerp(spine[math.min(10, lo + 1)], seg - lo)
		local d = (9.4 + (6.0 - 9.4) * t) * 0.48
		local a = gr:NextNumber(0, math.pi * 2)
		vein(m, at + Vector3.new(math.cos(a) * d, -2.0, math.sin(a) * d),
			at + Vector3.new(math.cos(a + 0.12) * d, 2.0, math.sin(a + 0.12) * d),
			gr:NextNumber(0.8, 1.4), (i % 2 == 0) and TRUNK_D or SCAR, WOOD)
	end
	local crown = spine[10]
	part(m, BALL, Vector3.new(12, 8, 12), CFrame.new(crown), TRUNK, WOOD)

	-- palmate leaves: five lobes off a hub at the end of a long petiole, with
	-- the pale veins fanning out of the hub. A papaya leaf is a hand, and the
	-- veins are what say so
	for k = 0, 5 do
		local yaw = (k / 6) * math.pi * 2 + 0.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local hub = crown + dir * 17 + Vector3.new(0, 8 - (k % 2) * 4, 0)
		tube(m, { crown, crown + dir * 9 + Vector3.new(0, 6, 0), hub }, 2.4, 1.6, STALKC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(6.4, 1.6, 6.4), CFrame.new(hub), LEAF_D, GRASS)
		for l = -2, 2 do
			local ly = yaw + l * 0.42
			local pts = arc(hub, ly, 16 - math.abs(l) * 2.6, 2.4, 6.4, 3, 0)
			tube(m, pts, 1.6, 0.7, LEAF_D, LEAF, GRASS)
			blade(m, pts, 9.4 - math.abs(l) * 1.4, 16, LEAF, LEAF_D, nil, GRASS)
			local ribs = many(3, 2)
			for i = 1, ribs do
				local a = pts[1 + math.floor((i - 1) / ribs * (#pts - 1))]
				local b = pts[1 + math.floor(i / ribs * (#pts - 1))]
				vein(m, a + Vector3.new(0, 0.7, 0), b + Vector3.new(0, 0.7, 0), 1.0, RIB, GRASS)
			end
			local ldir = Vector3.new(math.cos(ly), 0, math.sin(ly))
			local lside = Vector3.new(-ldir.Z, 0, ldir.X)
			for s = -1, 1, 2 do
				local mid = pts[3]
				vein(m, mid + Vector3.new(0, 0.6, 0),
					mid + lside * (s * 3.6) + ldir * 2.4 + Vector3.new(0, -0.4, 0), 0.8, RIB, GRASS)
			end
		end
	end
	-- two new leaves still folded shut at the very top
	local buds = many(2, 1)
	for k = 1, buds do
		local a = k * 2.6 + 0.5
		local at = crown + Vector3.new(math.cos(a) * 3.4, 4.4, math.sin(a) * 3.4)
		tube(m, { crown + Vector3.new(0, 1, 0), at,
			at + Vector3.new(math.cos(a) * 2.4, 7.4, math.sin(a) * 2.4) }, 2.0, 1.2, STALKC, LEAF_D, GRASS)
		part(m, BALL, Vector3.new(3.4, 7.4, 3.4),
			CFrame.new(at + Vector3.new(math.cos(a) * 2.6, 8.4, math.sin(a) * 2.6)) * CFrame.Angles(math.rad(-14), -a, 0), LEAF, GRASS)
		part(m, BALL, Vector3.new(2.0, 5.4, 2.0),
			CFrame.new(at + Vector3.new(math.cos(a) * 3.0, 9.4, math.sin(a) * 3.0)) * CFrame.Angles(math.rad(-14), -a, 0), LEAF_D, GRASS)
	end
	-- and one leaf always yellowing and folding down under the crown
	do
		local yaw = 2.2
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local hub = crown + dir * 13 + Vector3.new(0, -5, 0)
		tube(m, { crown, crown + dir * 7 + Vector3.new(0, 0.4, 0), hub }, 2.2, 1.4, DRY, LEAF_D, WOOD)
		part(m, BALL, Vector3.new(5.4, 1.4, 5.4), CFrame.new(hub), DRY, GRASS)
		for l = -1, 1 do
			local pts = arc(hub, yaw + l * 0.5, 12, 0.6, 8.4, 3, 0)
			tube(m, pts, 1.4, 0.6, DRY, DRY_D, GRASS)
			blade(m, pts, 7.4, 20, DRY, DRY_D, nil, GRASS)
		end
	end

	-- flowers in the leaf axils with the pea-sized set right behind them: the
	-- same collar carries flower, set and ripe fruit at once
	local blooms = many(6, 3)
	for k = 1, blooms do
		local a = (k / blooms) * math.pi * 2 + 0.35
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = crown + dir * 6.4 + Vector3.new(0, -3.4, 0)
		tube(m, { crown + dir * 2.4 + Vector3.new(0, -2.4, 0), at }, 1.2, 0.9, STALKC, STALKC, GRASS)
		local face = CFrame.lookAt(at, at + dir + Vector3.new(0, -0.3, 0))
		local pet = many(5, 4)
		for p = 1, pet do
			local pa = (p / pet) * math.pi * 2
			part(m, BALL, Vector3.new(1.8, 0.8, 3.4), face * CFrame.Angles(0, 0, pa) * CFrame.new(0, 1.9, 0.4), BLOOMC, FABRIC)
		end
		part(m, BALL, Vector3.new(2.4, 2.4, 2.4), face * CFrame.new(0, 0, 0.4), C(238, 226, 150), FABRIC)
		part(m, BALL, Vector3.new(3.0, 3.4, 3.0), CFrame.new(at - dir * 1.8), SET, FABRIC)
	end

	-- fruit rings the trunk right under the crown, the way papayas actually grow
	for tier = 0, 1 do
		local n = 6 - tier
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + tier * 0.6
			local d = 7.4 - tier * 0.6
			local at = crown + Vector3.new(math.cos(a) * d, -8 - tier * 9, math.sin(a) * d)
			part(m, BALL, Vector3.new(7.4, 9.4, 7.4), CFrame.new(at), (tier == 0) and PAP_L or PAP, FABRIC)
			part(m, BALL, Vector3.new(5.8, 7.0, 5.8), CFrame.new(at + Vector3.new(0, -1.2, 0)), PAP_D, FABRIC)
			tube(m, { at + Vector3.new(0, 5, 0), crown + Vector3.new(math.cos(a) * 3, -5 - tier * 8, math.sin(a) * 3) }, 1.4, 1.2, STALKC, STALKC, GRASS)
			-- the shallow ribs down a papaya, and the star scar on its nose
			-- the ribs are ROUND: a block vein on a smooth fruit reads as a
			-- bar screwed to the skin
			local ribs = many(5, 3)
			for i = 1, ribs do
				local ra = a + (i / ribs) * math.pi * 2
				rib(m, at + Vector3.new(math.cos(ra) * 3.4, 3.6, math.sin(ra) * 3.4),
					at + Vector3.new(math.cos(ra + 0.2) * 3.5, -3.6, math.sin(ra + 0.2) * 3.5),
					1.3, (tier == 0) and PAP or PAP_D, FABRIC)
			end
			part(m, BALL, Vector3.new(2.2, 1.2, 2.2), CFrame.new(at + Vector3.new(0, -4.6, 0)), C(206, 180, 96), FABRIC)
		end
	end
	speck(m, crown + Vector3.new(0, -6, 0), 20, 12, 12, 0.8,
		{ C(248, 240, 190), C(226, 220, 150) }, 2513, FABRIC)
end

function Tropics.plants.HibiscusBush(m)
	local WOODC, WOODC_D = C(104, 82, 62), C(76, 58, 44)
	local LEAF, LEAF_D, LEAF_L = C(46, 118, 58), C(30, 88, 46), C(88, 158, 78)
	local RIB = C(126, 186, 92)
	local PET, PET_D, THROAT = C(226, 62, 74), C(182, 34, 52), C(248, 176, 96)
	local COL, ANTH = C(240, 118, 128), C(248, 220, 108)
	local SEPAL, BUD = C(58, 124, 62), C(214, 74, 86)
	mound(m, 9.5, C(108, 94, 72), C(86, 74, 56))
	-- the ground under a hibiscus is always red: every flower lives one day
	ring(m, Vector3.new(0, 2.0, 0), 8.2, 13, 3.2,
		{ PET, PET_D, C(236, 108, 108) }, 2611, FABRIC, 0.8, 0.35)
	ring(m, Vector3.new(0, 2.4, 0), 5.6, 10, 3.0, { LEAF_D, C(74, 132, 66) }, 2612, GRASS, 2.4, 1.3)

	local tips = {}
	for b = 0, 4 do
		local a = (b / 5) * math.pi * 2 + 0.3
		local base = Vector3.new(math.cos(a) * 3, 4, math.sin(a) * 3)
		local mid = base + Vector3.new(math.cos(a) * 7, 12, math.sin(a) * 7)
		local tip = mid + Vector3.new(math.cos(a) * 8, 11, math.sin(a) * 8)
		tube(m, { base, mid, tip }, 4.4, 2.0, WOODC, WOODC_D, WOOD)
		tips[#tips + 1] = tip
		for s = 0, 1 do
			local sa = a + (s == 0 and 0.7 or -0.7)
			local t2 = mid + Vector3.new(math.cos(sa) * 9, 9, math.sin(sa) * 9)
			tube(m, { mid, t2 }, 2.4, 1.4, WOODC_D, WOODC, WOOD)
			tips[#tips + 1] = t2
		end
		-- pale streaks up the old wood, laid on the stem itself
		local streaks = many(3, 1)
		for i = 1, streaks do
			local t = (i - 0.4) / streaks * 0.9
			local at = base:Lerp(mid, t)
			local d = 2.0 - t * 0.7
			local sa = a + 1.4 + i
			vein(m, at + Vector3.new(math.cos(sa) * d, -2.2, math.sin(sa) * d),
				at + Vector3.new(math.cos(sa + 0.3) * d, 2.2, math.sin(sa + 0.3) * d), 0.8, WOODC_D, WOOD)
		end
	end

	-- ovate leaves scattered over the crown, each one its own blade, each with
	-- its midrib and the coarse teeth a hibiscus leaf carries
	local r = Random.new(2610)
	local leaves = many(46, 16)
	for _ = 1, leaves do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 1.0)
		local rad = r:NextNumber(9, 17)
		local at = Vector3.new(math.cos(a) * math.cos(e) * rad, 22 + math.sin(e) * 12, math.sin(a) * math.cos(e) * rad)
		local out = Vector3.new(math.cos(a) * 5, r:NextNumber(-2, 2), math.sin(a) * 5)
		local cf = CFrame.lookAt(at, at + out)
		part(m, BALL, Vector3.new(5.4, 1.1, 9.4), cf, (r:NextNumber() > 0.5) and LEAF or LEAF_L, GRASS)
		part(m, BALL, Vector3.new(4.0, 0.7, 7.4), cf * CFrame.new(0, -0.8, 0), LEAF_D, GRASS)
		vein(m, (cf * CFrame.new(0, 0.6, -4.2)).Position, (cf * CFrame.new(0, 0.6, 4.2)).Position, 0.8, RIB, GRASS)
		for s = -1, 1, 2 do
			part(m, BALL, Vector3.new(1.4, 0.8, 3.4),
				cf * CFrame.new(s * 2.4, 0.2, r:NextNumber(-1.4, 1.4)) * CFrame.Angles(0, math.rad(s * 24), 0),
				LEAF_L, GRASS)
		end
	end

	-- the flowers: five overlapping petals, a lit throat, and the long
	-- staminal column that no other flower on the map has
	for i, tip in ipairs(tips) do
		if i % 2 == 1 or i > 8 then
			local face = CFrame.new(tip) * CFrame.Angles(math.rad(-30), i * 1.1, 0)
			-- the green calyx behind it. Without one the petals read as a paper
			-- cut-out stuck on the end of a stick
			local sep = many(5, 3)
			for k = 1, sep do
				local a = (k / sep) * math.pi * 2
				part(m, BALL, Vector3.new(2.6, 1.0, 6.4),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, 3.0) * CFrame.Angles(math.rad(24), 0, 0),
					SEPAL, GRASS)
			end
			for k = 0, 4 do
				local a = (k / 5) * math.pi * 2
				local pf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -6.4) * CFrame.Angles(math.rad(-14), 0, 0)
				part(m, BALL, Vector3.new(12, 1.6, 13), pf, (k % 2 == 0) and PET or PET_D, FABRIC)
				part(m, BALL, Vector3.new(7.4, 1.0, 8.4),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.7, -4.4) * CFrame.Angles(math.rad(-14), 0, 0),
					THROAT, FABRIC)
				-- the dark veins fanning out of the throat across every petal
				local ribs = many(3, 2)
				for v = 1, ribs do
					local off = (v - (ribs + 1) * 0.5) * 2.8
					vein(m, (pf * CFrame.new(off * 0.25, 0.9, 5.0)).Position,
						(pf * CFrame.new(off, 0.9, -5.0)).Position, 0.9, PET_D, FABRIC)
				end
			end
			part(m, BALL, Vector3.new(5.4, 5.4, 5.4), face * CFrame.new(0, 0, 0.6), THROAT, FABRIC)
			local col = face * CFrame.new(0, 0, -0.4)
			tube(m, { col.Position, (face * CFrame.new(0, 0, -11)).Position }, 1.6, 1.2, COL, COL, FABRIC)
			local anth = many(5, 3)
			for k = 1, anth do
				local a = (k / anth) * math.pi * 2
				part(m, BALL, Vector3.new(2.2, 2.2, 2.2),
					face * CFrame.new(math.cos(a) * 1.8, math.sin(a) * 1.8, -11.4), ANTH, FABRIC)
			end
			speck(m, (face * CFrame.new(0, 0, -12.6)).Position, 3.4, 2.4, 5, 0.6,
				{ ANTH, C(252, 238, 170) }, 2620 + i, FABRIC)
		end
	end
	-- and the buds on the tips that have not opened. A bush flowers in waves,
	-- so every stage is on it at once
	for i, tip in ipairs(tips) do
		if i % 2 == 0 and i <= 8 then
			local face = CFrame.new(tip) * CFrame.Angles(math.rad(-24), i * 1.3, 0)
			local swirl = many(5, 3)
			for k = 1, swirl do
				local a = (k / swirl) * math.pi * 2
				part(m, BALL, Vector3.new(2.6, 2.2, 7.4),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(1.1, 0, -3.4) * CFrame.Angles(math.rad(-8), 0, math.rad(18)),
					(k % 2 == 0) and BUD or PET_D, FABRIC)
			end
			local sep = many(5, 3)
			for k = 1, sep do
				local a = (k / sep) * math.pi * 2
				part(m, BALL, Vector3.new(2.2, 1.0, 5.4),
					face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, 1.4) * CFrame.Angles(math.rad(28), 0, 0),
					SEPAL, GRASS)
			end
			part(m, BALL, Vector3.new(2.4, 2.4, 2.4), face * CFrame.new(0, 0, -7.4), BUD, FABRIC)
		end
	end
end

function Tropics.plants.CocoaTree(m)
	local BARK, BARK_D, BARK_L = C(92, 70, 54), C(64, 48, 38), C(122, 98, 76)
	local MOSS, MOSS_L = C(84, 118, 66), C(116, 152, 88)
	local LEAF, LEAF_D, LEAF_N = C(44, 108, 56), C(28, 82, 44), C(126, 74, 62)
	local RIB, RIB_N = C(110, 168, 92), C(196, 132, 118)
	local POD, POD_D, POD_L = C(206, 122, 44), C(160, 82, 30), C(238, 170, 78)
	local RIPE, YOUNG, YOUNG_L = C(214, 70, 52), C(126, 162, 76), C(158, 190, 100)
	-- dark forest soil, not sand: cocoa grows in shade, and the tan mound
	-- under it read as a beach
	mound(m, 10, C(78, 64, 48), C(60, 50, 38), WOOD)
	-- deep shade litter: cocoa grows under other trees, and the floor beneath
	-- it is leaves, husks and moss
	ring(m, Vector3.new(0, soilTop(10, 8.4) - 0.6, 0), 8.4, 13, 3.6, { LEAF_D, C(118, 92, 58), MOSS }, 2711, GRASS, 0.9, 0.36)
	ring(m, Vector3.new(0, soilTop(10, 5.4) - 0.6, 0), 5.4, 9, 2.8, { MOSS, MOSS_L }, 2712, GRASS, 2.0, 1.2)
	-- the root flare: a trunk that meets the ground as a pipe stands ON the
	-- soil; one that spreads into it grows OUT of it
	for k = 0, many(6, 4) - 1 do
		local a = (k / 6) * math.pi * 2 + 0.35
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		tube(m, { Vector3.new(0, 6.4, 0), d * 5.4 + Vector3.new(0, 4.6, 0), d * 9.2 + Vector3.new(0, 2.6, 0) },
			4.6, 1.8, (k % 2 == 0) and BARK or BARK_D, BARK_D, WOOD)
		part(m, BALL, Vector3.new(3.0, 1.6, 3.0), CFrame.new(d * 7.6 + Vector3.new(0, 3.4, 0)), MOSS, GRASS)
	end
	-- big fallen cocoa leaves, brown and curled, the way the floor under a
	-- cocoa tree actually looks
	for k = 1, many(7, 3) do
		local a = k * 1.75 + 0.2
		local dd = 5.4 + (k % 3) * 1.6
		local at = Vector3.new(math.cos(a) * dd, soilTop(10, dd) + 0.4, math.sin(a) * dd)
		local cf = CFrame.new(at) * CFrame.Angles(0, -a + (k % 2) * 0.7, math.rad((k % 3) * 9 - 6))
		part(m, BALL, Vector3.new(3.4, 0.8, 8.4), cf, (k % 2 == 0) and C(132, 96, 58) or C(110, 78, 48), FABRIC)
		vein(m, (cf * CFrame.new(0, 0.5, 3.6)).Position, (cf * CFrame.new(0, 0.5, -3.6)).Position, 0.5, C(96, 66, 40), FABRIC)
	end
	-- two seedlings under the parent, a cotyledon pair each: fallen pods
	-- germinate where they land
	for k = 1, many(2, 1) do
		local a = k * 2.6 + 1.1
		local at = Vector3.new(math.cos(a) * 7.8, soilTop(10, 7.8) - 0.2, math.sin(a) * 7.8)
		tube(m, { at, at + Vector3.new(0.4, 4.0, 0.2) }, 1.0, 0.7, LEAF_N, LEAF_D, GRASS)
		for sd = -1, 1, 2 do
			local ld = Vector3.new(math.cos(a + sd * 1.4), 0.3, math.sin(a + sd * 1.4)).Unit
			part(m, BALL, Vector3.new(2.2, 0.7, 4.4), CFrame.lookAt(at + Vector3.new(0.4, 4.2, 0.2) + ld * 2.0, at + Vector3.new(0.4, 4.2, 0.2) + ld * 6),
				(sd > 0) and LEAF_N or LEAF, GRASS)
		end
	end

	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 0.8) * 3, 4 + t * 30, 0)
	end
	tube(m, spine, 10, 6.4, BARK, BARK_D, WOOD)
	-- moss and lichen up the shaded side of the trunk
	local mr = Random.new(2713)
	local patches = many(12, 4)
	for i = 1, patches do
		local t = (i - 0.5) / patches
		local a = mr:NextNumber(0, math.pi * 2)
		local d = (10 + (6.4 - 10) * t) * 0.46
		part(m, BALL, Vector3.new(mr:NextNumber(2.4, 4.4), mr:NextNumber(2.0, 4.0), mr:NextNumber(2.4, 4.4)),
			CFrame.new(math.cos(a) * d, 4 + t * 28, math.sin(a) * d),
			(i % 2 == 0) and MOSS or MOSS_L, GRASS)
	end
	local furrows = many(10, 4)
	for i = 1, furrows do
		local t = (i - 0.5) / furrows
		local a = mr:NextNumber(0, math.pi * 2)
		local d = (10 + (6.4 - 10) * t) * 0.46
		local at = Vector3.new(math.sin(t * 0.8) * 3, 4 + t * 28, 0)
		vein(m, at + Vector3.new(math.cos(a) * d, -2.4, math.sin(a) * d),
			at + Vector3.new(math.cos(a + 0.2) * d, 2.4, math.sin(a + 0.2) * d),
			mr:NextNumber(0.9, 1.6), (i % 2 == 0) and BARK_D or BARK_L, WOOD)
	end
	local fork = spine[9]
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local mid = fork + Vector3.new(math.cos(a) * 8, 7, math.sin(a) * 8)
		local tip = mid + Vector3.new(math.cos(a) * 10, 5, math.sin(a) * 10)
		tube(m, { fork, mid, tip }, 5.0, 2.4, BARK_D, BARK_L, WOOD)
		-- a shaded lower layer hanging off the bough itself, never off nothing
		local hangs = many(2, 1)
		for h = 1, hangs do
			local at = mid:Lerp(tip, 0.35 + (h - 1) * 0.4) + Vector3.new(0, -1.4, 0)
			local la = a + (h - 1.5) * 0.9
			local cf = CFrame.lookAt(at, at + Vector3.new(math.cos(la) * 4, -8, math.sin(la) * 4))
			part(m, BALL, Vector3.new(7.0, 1.1, 15), cf, LEAF_D, GRASS)
			part(m, BALL, Vector3.new(5.0, 0.7, 11), cf * CFrame.new(0, -0.7, 0), LEAF, GRASS)
			vein(m, (cf * CFrame.new(0, 0.6, -6.4)).Position, (cf * CFrame.new(0, 0.6, 6.4)).Position, 0.9, RIB, GRASS)
		end
	end

	-- THE CANOPY HAS A BODY. The first pass hung forty leaves in the air
	-- around the crown and nothing between them: from any distance the
	-- top of the tree was a cloud of separate flakes that never joined up.
	-- Now every bough tip carries a leaf mass and a bigger one sits over
	-- the fork, and the hanging leaves ride on the skin of those masses
	foliage(m, Vector3.new(0, 44, 0), 15, 9, { LEAF_D, LEAF, LEAF_D }, 5, 18, 9.0, 4.4, 2716)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + 0.4
		local tip = fork + Vector3.new(math.cos(a) * 18, 12, math.sin(a) * 18)
		foliage(m, tip + Vector3.new(0, 1.5, 0), 9, 6, { LEAF, LEAF_D, LEAF }, 3, 10, 8.0, 4.0, 2720 + k)
	end
	-- cocoa leaves are long and hang straight down; new ones flush red, and
	-- every one of them ends in the drip tip a rainforest leaf needs
	local r = Random.new(2710)
	local leaves = many(40, 14)
	for _ = 1, leaves do
		local a = r:NextNumber(0, math.pi * 2)
		local rad = r:NextNumber(12, 22)
		local at = Vector3.new(math.cos(a) * rad, r:NextNumber(35, 47), math.sin(a) * rad)
		local out = Vector3.new(math.cos(a) * 4, -9, math.sin(a) * 4)
		local tone = r:NextNumber()
		local cf = CFrame.lookAt(at, at + out)
		local new = tone > 0.85
		part(m, BALL, Vector3.new(8.4, 1.2, 18), cf,
			new and LEAF_N or ((tone > 0.5) and LEAF or LEAF_D), GRASS)
		part(m, BALL, Vector3.new(6.0, 0.7, 14), cf * CFrame.new(0, -0.8, 0), LEAF_D, GRASS)
		vein(m, (cf * CFrame.new(0, 0.7, -8)).Position, (cf * CFrame.new(0, 0.7, 8)).Position,
			1.0, new and RIB_N or RIB, GRASS)
		part(m, BALL, Vector3.new(2.4, 0.9, 5.4), cf * CFrame.new(0, 0, 10.4), new and LEAF_N or LEAF_D, GRASS)
	end

	-- cauliflory: the pods grow straight out of the trunk, and that is the
	-- single detail that makes a cocoa tree unmistakable
	local pods = many(9, 5)
	for i = 0, pods - 1 do
		local a = i * 1.32
		local y = 9 + i * 3.4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = Vector3.new(dir.X * 4.4, y, dir.Z * 4.4)
		local at = base + dir * 7.4 + Vector3.new(0, -3.4, 0)
		-- the woody cushion a pod always grows out of
		part(m, BALL, Vector3.new(3.4, 3.0, 3.4), CFrame.new(base), BARK_L, WOOD)
		tube(m, { base, at + Vector3.new(0, 4, 0) }, 2.2, 1.6, BARK_L, BARK_D, WOOD)
		local face = CFrame.lookAt(at, at + dir + Vector3.new(0, -0.9, 0))
		part(m, BALL, Vector3.new(5.4, 5.0, 11), face,
			(i % 4 == 0) and RIPE or ((i % 3 == 0) and POD_D or POD), FABRIC)
		part(m, BALL, Vector3.new(4.0, 3.6, 8.0), face * CFrame.new(0, 0.6, 0), POD_L, FABRIC)
		-- the smooth ridges every cocoa pod carries, and the furrows between
		for k = 0, 5 do
			local ra = (k / 6) * math.pi * 2
			part(m, BALL, Vector3.new(1.3, 1.3, 9.8),
				face * CFrame.new(math.cos(ra) * 2.3, math.sin(ra) * 2.1, 0), POD_D, FABRIC)
		end
		local furrow = many(6, 3)
		for k = 1, furrow do
			local ra = (k / furrow) * math.pi * 2 + 0.52
			rib(m, (face * CFrame.new(math.cos(ra) * 2.1, math.sin(ra) * 2.0, -4.0)).Position,
				(face * CFrame.new(math.cos(ra) * 2.2, math.sin(ra) * 2.1, 4.0)).Position, 1.0, POD_D, FABRIC)
		end
		-- and the warts. A cocoa pod is never a smooth melon
		local warts = many(4, 2)
		for k = 1, warts do
			local wa = k * 1.7 + i
			part(m, BALL, Vector3.new(1.4, 1.2, 1.4),
				face * CFrame.new(math.cos(wa) * 2.4, math.sin(wa) * 2.2, math.sin(k * 2.2) * 3.4), POD_L, FABRIC)
		end
		part(m, BALL, Vector3.new(1.8, 1.8, 2.6), face * CFrame.new(0, 0, -5.4), POD_D, FABRIC)
	end
	-- cherelles: the thumb-sized green pods that have only just set
	local cher = many(6, 3)
	for i = 1, cher do
		local a = i * 1.9 + 0.7
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = Vector3.new(dir.X * 4.6, 8 + (i % 4) * 6, dir.Z * 4.6)
		local at = base + dir * 3.0 + Vector3.new(0, -1.4, 0)
		part(m, BALL, Vector3.new(2.4, 2.2, 2.4), CFrame.new(base), BARK_L, WOOD)
		tube(m, { base, at }, 1.2, 1.0, BARK_L, BARK_D, WOOD)
		local face = CFrame.lookAt(at, at + dir + Vector3.new(0, -0.6, 0))
		part(m, BALL, Vector3.new(2.4, 2.2, 5.4), face, YOUNG, FABRIC)
		part(m, BALL, Vector3.new(1.4, 1.2, 3.4), face * CFrame.new(0, 0.4, 0), YOUNG_L, FABRIC)
	end
	-- and the tiny flowers, also straight off the bark, each on its own cushion
	local flowers = many(10, 5)
	for i = 1, flowers do
		local a = i * 0.9 + 0.4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = dir * 5.4 + Vector3.new(0, 7 + (i % 5) * 5, 0)
		part(m, BALL, Vector3.new(2.0, 1.8, 2.0), CFrame.new(at - dir * 1.4), BARK_L, WOOD)
		local face = CFrame.lookAt(at, at + dir)
		local pet = many(5, 4)
		for k = 1, pet do
			local pa = (k / pet) * math.pi * 2
			part(m, BALL, Vector3.new(2.4, 0.7, 3.0), face * CFrame.Angles(0, 0, pa) * CFrame.new(0, 1.6, 0),
				C(248, 226, 200), FABRIC)
			part(m, BALL, Vector3.new(1.0, 0.6, 1.6), face * CFrame.Angles(0, 0, pa) * CFrame.new(0, 2.6, 0.4),
				C(226, 158, 96), FABRIC)
		end
		part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(at + dir * 0.8), C(226, 158, 96), FABRIC)
	end
	-- the midges that pollinate it, because nothing else does
	speck(m, Vector3.new(0, 16, 0), 14, 12, 14, 0.6, { C(60, 52, 44), C(96, 86, 70) }, 2714, FABRIC)
	-- a husk split open on the ground: something got here first
	local husk1 = Vector3.new(7.6, 5.0, -4.4)
	part(m, BALL, Vector3.new(5.0, 4.4, 10), CFrame.new(husk1) * CFrame.Angles(0, 0.7, math.rad(96)), POD_D, FABRIC)
	part(m, BALL, Vector3.new(3.4, 3.0, 7.4),
		CFrame.new(husk1 + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, 0.7, math.rad(96)), C(238, 226, 206), FABRIC)
	ring(m, husk1 + Vector3.new(0, 1.0, 0), 3.4, 7, 1.6, { C(112, 62, 62), C(146, 96, 88) }, 2715, FABRIC, 0.4, 0.9)
end

function Tropics.plants.DragonfruitCactus(m)
	local POST, POST_D, POST_L = C(122, 98, 74), C(92, 72, 54), C(150, 126, 98)
	local ROPE, ROOT, SPINEC = C(198, 176, 130), C(146, 128, 96), C(232, 222, 186)
	local STEM, STEM_D, STEM_L = C(64, 138, 78), C(42, 106, 62), C(112, 178, 104)
	local SKIN, SKIN_D, SCALE = C(214, 44, 84), C(168, 24, 66), C(112, 190, 92)
	local SCALE_D, STRAP, STRAP_D = C(88, 162, 74), C(196, 214, 120), C(158, 190, 96)
	local GLOWC = C(255, 118, 158)
	mound(m, 10, C(150, 128, 96), C(122, 104, 78))
	ring(m, Vector3.new(0, 2.0, 0), 8.6, 13, 3.2,
		{ C(158, 138, 104), C(132, 112, 82), STEM_D }, 2811, SAND, 1.0, 0.44)
	ring(m, Vector3.new(0, 2.4, 0), 6.0, 9, 2.6, { STEM_D, C(88, 150, 84) }, 2812, GRASS, 2.2, 1.2)

	-- a post to climb, since a dragonfruit cactus cannot hold itself up
	tube(m, { Vector3.new(0, 3, 0), Vector3.new(0, 26, 0), Vector3.new(0, 46, 0) }, 7.4, 6.4, POST, POST_D, WOOD)
	part(m, BALL, Vector3.new(10, 4.4, 10), CFrame.new(0, 46.6, 0), POST_D, WOOD)
	-- the crossbars every dragonfruit trellis carries at the top: the arms
	-- drape over them instead of over thin air
	for _, yaw in ipairs({ 0.2, 0.2 + math.pi / 2 }) do
		local d = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		limb(m, Vector3.new(0, 47.4, 0) - d * 13, Vector3.new(0, 47.4, 0) + d * 13, 2.2, POST_L, WOOD)
	end
	-- grain and saw marks: the post is a cut piece of timber, not a pipe
	local grain = many(10, 4)
	for i = 1, grain do
		local t = (i - 0.5) / grain
		local a = i * 2.3
		vein(m, Vector3.new(math.cos(a) * 3.6, 4 + t * 38, math.sin(a) * 3.6),
			Vector3.new(math.cos(a + 0.1) * 3.6, 10 + t * 38, math.sin(a + 0.1) * 3.6), 1.0,
			(i % 2 == 0) and POST_D or POST_L, WOOD)
	end
	-- twine ties: the stems are lashed to the post until they grip it themselves
	local ties = many(3, 2)
	for i = 1, ties do
		local y = 12 + (i - 1) * 13
		local n = many(7, 5)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + i
			part(m, BALL, Vector3.new(1.6, 1.4, 1.6),
				CFrame.new(math.cos(a) * 4.0, y + math.sin(a * 2) * 0.6, math.sin(a) * 4.0), ROPE, FABRIC)
		end
	end

	-- three stems spiralling up it, each a smooth three-ridged rope. The
	-- arms are kept so the bloom, the bud and the spent flower can sit ON
	-- them: placed by their own numbers they hung a stem's width off in the air
	local droops, phases = {}, {}
	for s = 0, 2 do
		local phase = (s / 3) * math.pi * 2
		phases[s + 1] = phase
		local pts = {}
		for i = 0, 12 do
			local t = i / 12
			local a = phase + t * 3.1
			local rad = 7.4 + math.sin(t * 5) * 0.9
			pts[i + 1] = Vector3.new(math.cos(a) * rad, 4 + t * 44, math.sin(a) * rad)
		end
		tube(m, pts, 6.4, 5.0, STEM, STEM_D, GRASS)
		-- the three ridges of the stem as three CONTINUOUS ropes riding the
		-- spiral. The first pass laid a short ellipsoid at every notch of
		-- each ridge, and those read as forty little leaves stuck to a pipe
		for k = 0, 2 do
			local ridge = {}
			for i = 1, 13 do
				local at = pts[i]
				local ahead = pts[math.min(i + 1, 13)]
				local back = pts[math.max(i - 1, 1)]
				local cf = CFrame.lookAt(at, at + (ahead - back))
				local ra = (k / 3) * math.pi * 2 + (i - 1) * 0.26 + s
				ridge[i] = (cf * CFrame.new(math.cos(ra) * 2.9, math.sin(ra) * 2.9, 0)).Position
			end
			tube(m, ridge, 2.4, 1.9, STEM_L, STEM_L, GRASS)
		end
		-- areoles: the woolly pad with two spines that sits at every notch of
		-- a ridge. Nothing else says cactus this cheaply
		local areoles = many(9, 4)
		for i = 1, areoles do
			local idx = 1 + math.floor((i - 0.5) / areoles * 11)
			local at = pts[idx]
			local cf = CFrame.lookAt(at, pts[math.min(idx + 1, 13)])
			local ra = i * 2.1
			local pad = cf * CFrame.new(math.cos(ra) * 3.4, math.sin(ra) * 3.4, 0)
			part(m, BALL, Vector3.new(1.4, 1.3, 1.4), pad, C(236, 232, 214), FABRIC)
			for sp = -1, 1, 2 do
				vein(m, pad.Position,
					(pad * CFrame.new(math.cos(ra) * 1.4, math.sin(ra) * 1.4 + sp * 1.1, sp * 1.3)).Position,
					0.5, SPINEC, FABRIC)
			end
		end
		-- aerial roots gripping the post: this is how the plant climbs at all
		local roots = many(6, 3)
		for i = 1, roots do
			local at = pts[1 + math.floor((i - 0.5) / roots * 11)]
			local flat = Vector3.new(at.X, 0, at.Z).Unit
			local to = flat * 3.4 + Vector3.new(0, at.Y - 1.6, 0)
			tube(m, { at, at:Lerp(to, 0.6) + Vector3.new(0, -0.8, 0), to }, 1.2, 0.7, ROOT, POST_D, FABRIC)
		end
		-- the arms that flop back over once a stem passes the top
		local top = pts[13]
		local droop = { top, top + Vector3.new(math.cos(phase) * 7, 3.6, math.sin(phase) * 7),
			top + Vector3.new(math.cos(phase) * 13, -3, math.sin(phase) * 13),
			top + Vector3.new(math.cos(phase) * 16, -13, math.sin(phase) * 16) }
		tube(m, droop, 5.4, 3.4, STEM, STEM_D, GRASS)
		droops[s + 1] = droop
		for k = 0, 2 do
			local ridge = {}
			for i = 1, 4 do
				local at = droop[i]
				local ahead = droop[math.min(i + 1, 4)]
				local back = droop[math.max(i - 1, 1)]
				local cf = CFrame.lookAt(at, at + (ahead - back))
				local ra = (k / 3) * math.pi * 2 + 0.4
				ridge[i] = (cf * CFrame.new(math.cos(ra) * 2.4, math.sin(ra) * 2.4, 0)).Position
			end
			tube(m, ridge, 2.0, 1.4, STEM_L, STEM_L, GRASS)
		end
	end

	-- fruit: smooth body, scales that curl back off it, lit from inside.
	-- Four fifths of the first size: at twelve across the berries outweighed
	-- the arms carrying them and the cactus read as a fruit stand
	local fs = 0.78
	local spots = { { 0.6, 40 }, { 2.7, 33 }, { 4.6, 44 }, { 5.6, 27 } }
	for i, sp in ipairs(spots) do
		local a, y = sp[1], sp[2]
		local at = Vector3.new(math.cos(a) * 15, y, math.sin(a) * 15)
		part(m, BALL, Vector3.new(12 * fs, 15 * fs, 12 * fs), CFrame.new(at), SKIN, FABRIC)
		part(m, BALL, Vector3.new(9.4 * fs, 11 * fs, 9.4 * fs), CFrame.new(at + Vector3.new(0, -1.6 * fs, 0)), SKIN_D, FABRIC)
		part(m, BALL, Vector3.new(4.4 * fs, 6.0 * fs, 3.0 * fs), CFrame.new(at + Vector3.new(-2.8 * fs, 3.2 * fs, 3.6 * fs)), C(236, 92, 140), FABRIC)
		-- The scales LIE ON the fruit and curl up at the tip, in three rows,
		-- each row phased off the last. The first pass stuck them out
		-- radially like spokes, and the berry read as a pink mine
		for row = 0, 2 do
			local n = many(6, 4)
			for k = 0, n - 1 do
				local sa = (k / n) * math.pi * 2 + row * 0.52
				local e = -0.55 + row * 0.5
				local ce = math.cos(e)
				local root = at + Vector3.new(math.cos(sa) * ce * 5.6 * fs, math.sin(e) * 7.0 * fs, math.sin(sa) * ce * 5.6 * fs)
				local nrm = Vector3.new(math.cos(sa) * ce, math.sin(e) * 0.8, math.sin(sa) * ce).Unit
				-- the scale runs up the meridian and lifts off it by 30 degrees
				local up = (Vector3.yAxis - nrm * nrm.Y).Unit
				local along = (up * 0.86 + nrm * 0.5).Unit
				part(m, BALL, Vector3.new(3.0 * fs, 1.2, 7.4 * fs),
					CFrame.lookAt(root + along * 2.6 * fs, root + along * 8), ((k + row) % 2 == 0) and SCALE or SCALE_D, FABRIC)
				part(m, BALL, Vector3.new(2.0 * fs, 0.8, 4.6 * fs),
					CFrame.lookAt(root + along * 2.2 * fs - nrm * 0.5, root + along * 7 - nrm * 0.5), SKIN_D, FABRIC)
			end
		end
		-- the seams of the skin between the scales. Short: a straight rib run
		-- the full height of the fruit cuts a flat panel across a round body,
		-- and six of them turn the berry into a lantern
		local ribs = many(6, 3)
		for k = 1, ribs do
			local ra = (k / ribs) * math.pi * 2 + 0.4
			vein(m, at + Vector3.new(math.cos(ra) * 5.4 * fs, 3.6 * fs, math.sin(ra) * 5.4 * fs),
				at + Vector3.new(math.cos(ra + 0.3) * 5.4 * fs, -3.6 * fs, math.sin(ra + 0.3) * 5.4 * fs), 0.8, SKIN_D, FABRIC)
		end
		-- the dried flower scar on its nose
		part(m, BALL, Vector3.new(2.6, 2.2, 2.6), CFrame.new(at + Vector3.new(0, -7.4 * fs, 0)), C(198, 176, 120), FABRIC)
		if i == 1 then
			local core = part(m, BALL, Vector3.new(8.4 * fs, 10 * fs, 8.4 * fs), CFrame.new(at), GLOWC, NEON)
			core.Transparency = 0.42
			glow(core, GLOWC, 26, 1.5)
			-- motes lifting off the lit fruit. Neon here and nowhere else in
			-- the biome: this is the one slot allowed to glow
			speck(m, at + Vector3.new(0, 4, 0), 9, 8, 10, 0.8, { GLOWC, C(255, 196, 214) }, 2813, NEON)
		end
	end

	-- the night bloom, the largest flower in the biome, growing off the side
	-- of the second arm where it droops past the crossbar
	local armPt = droops[2][3]:Lerp(droops[2][4], 0.3)
	local armDir = Vector3.new(math.cos(phases[2]), 0, math.sin(phases[2]))
	local bat = armPt + armDir * 2.4 + Vector3.new(0, 1.6, 0)
	local face = CFrame.new(bat) * CFrame.Angles(0, math.pi / 2 - phases[2], 0) * CFrame.Angles(math.rad(44), 0, 0)
	tube(m, { armPt, bat }, 2.4, 2.0, STEM_D, STEM, GRASS)
	for tier = 0, 1 do
		local n, ln, wd = 8 - tier * 2, 12 - tier * 3, 4.2 - tier * 1.0
		for k = 0, n - 1 do
			local pa = (k / n) * math.pi * 2 + tier * 0.4
			part(m, BALL, Vector3.new(wd, 1.4, ln),
				face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, tier * 1.4, -ln * 0.5) * CFrame.Angles(math.rad(-16 - tier * 10), 0, 0),
				(tier == 0) and C(238, 232, 206) or C(252, 250, 240), FABRIC)
		end
	end
	-- the outer straps: greenish, longer than the petals, and the one thing
	-- that keeps the bloom from reading as a daisy
	local straps = many(9, 5)
	for k = 1, straps do
		local pa = (k / straps) * math.pi * 2 + 0.3
		part(m, BALL, Vector3.new(2.0, 1.0, 15),
			face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -1.2, -6.8) * CFrame.Angles(math.rad(8), 0, 0),
			(k % 2 == 0) and STRAP or STRAP_D, FABRIC)
	end
	local stamens = many(12, 6)
	for k = 1, stamens do
		local pa = (k / stamens) * math.pi * 2
		part(m, BALL, Vector3.new(1.0, 1.0, 5.4),
			face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0.6, -2.6) * CFrame.Angles(math.rad(30), 0, 0),
			C(246, 226, 148), FABRIC)
	end
	-- the star stigma standing above them
	local lobes = many(8, 4)
	for k = 1, lobes do
		local pa = (k / lobes) * math.pi * 2
		part(m, BALL, Vector3.new(0.8, 0.8, 2.8),
			face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 3.2, -1.6) * CFrame.Angles(math.rad(52), 0, 0),
			C(252, 246, 214), FABRIC)
	end
	part(m, BALL, Vector3.new(4.0, 4.0, 4.0), face * CFrame.new(0, 0.6, 0), C(250, 238, 190), FABRIC)

	-- a fat bud not open yet, and last night's flower already collapsing:
	-- this cactus blooms one night at a time, and never all at once
	local budArm = droops[3][3]:Lerp(droops[3][4], 0.5)
	local bdir = Vector3.new(math.cos(phases[3]), 0.42, math.sin(phases[3])).Unit
	local bud = budArm + bdir * 6.4
	tube(m, { bud - bdir * 4, bud + bdir * 5 }, 3.6, 2.4, STRAP, STRAP_D, FABRIC)
	local bscales = many(7, 4)
	for k = 1, bscales do
		local sa = (k / bscales) * math.pi * 2
		local at = bud - bdir * 4 + bdir * (2 + (k % 3) * 2.6)
		part(m, BALL, Vector3.new(1.8, 1.2, 5.4),
			CFrame.lookAt(at, at + bdir * 3 + Vector3.new(math.cos(sa) * 2.4, 0, math.sin(sa) * 2.4)),
			(k % 2 == 0) and SCALE or SCALE_D, FABRIC)
	end
	part(m, BALL, Vector3.new(3.0, 3.0, 3.4), CFrame.new(bud + bdir * 5.4), C(228, 226, 180), FABRIC)

	local spent = droops[1][4] + Vector3.new(math.cos(phases[1]) * 2.8, 1.0, math.sin(phases[1]) * 2.8)
	tube(m, { spent + Vector3.new(0, 2.4, 0), spent, spent + Vector3.new(1.4, -6.4, 0.8) },
		2.6, 1.4, C(176, 168, 120), C(146, 138, 96), FABRIC)
	local rags = many(5, 3)
	for k = 1, rags do
		local ra = (k / rags) * math.pi * 2
		part(m, BALL, Vector3.new(1.8, 1.0, 6.4),
			CFrame.lookAt(spent + Vector3.new(math.cos(ra) * 1.4, -5.4, math.sin(ra) * 1.4),
				spent + Vector3.new(math.cos(ra) * 3.4, -9.4, math.sin(ra) * 3.4)), C(196, 186, 146), FABRIC)
	end
	fruit(m, Vector3.new(-8.0, 4.4, 5.0), 3.6, 4.4, 3.6, SKIN_D, C(132, 20, 54), SKIN, nil, nil, FABRIC)
	-- a lizard-sized gecko would be too much; a few dropped scales and a
	-- second, smaller fallen fruit split open are enough to say "ripe"
	local split = Vector3.new(7.4, 4.6, 5.6)
	part(m, BALL, Vector3.new(6.0, 4.4, 5.4), CFrame.new(split) * CFrame.Angles(0.4, 0.6, 0), SKIN, FABRIC)
	part(m, BALL, Vector3.new(4.6, 2.6, 4.0), CFrame.new(split + Vector3.new(0.6, 1.6, 0.4)) * CFrame.Angles(0.4, 0.6, 0), C(250, 244, 246), FABRIC)
	speck(m, split + Vector3.new(0.6, 2.6, 0.4), 1.8, 0.5, 9, 0.5, { C(28, 24, 30) }, 2814, FABRIC)
	for k = 1, many(4, 2) do
		local a = k * 1.9
		part(m, BALL, Vector3.new(1.6, 0.6, 3.4), CFrame.new(math.cos(a) * 8.2, 2.6, math.sin(a) * 8.2) * CFrame.Angles(0, -a, 0), SCALE_D, FABRIC)
	end
end

return Tropics
