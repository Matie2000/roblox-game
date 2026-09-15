--!nonstrict
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, limb = Common.part, Common.limb
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local PEBBLE, SLATE, METAL = Common.PEBBLE, Common.SLATE, Common.METAL
local GLASS, NEON, SAND = Common.GLASS, Common.NEON, Common.SAND
local domeY, leafy, blossom, berryCone = Kit.domeY, Kit.leafy, Kit.blossom, Kit.berryCone

-- WheatStalk — растение луга. Строит в модель m; см. Kit и Common.
--
-- Пучок из двух десятков соломин, веером из одной кроны, каждая гнётся
-- под колосом; колос — два ряда зёрен вперемежку, прижатых к стержню,
-- с длинной остью у каждого. Несколько соломин полегли ниже, один колос
-- ещё зелёный. Внизу длинные узкие листья дугой, перевязь снопа, зёрна
-- в траве и мышь.
return function(m)
	local RX = 10
	-- отметка земли: всё, что ниже, тонет в грядке (Common.mound, GroundY)
	local G = RX * 0.57 - RX * Common.PAD

	local STALK, STALK_B, STALK_D = C(206, 184, 104), C(196, 174, 96), C(170, 144, 66)
	local GRAIN, GRAIN_D, GRAIN_L = C(234, 186, 72), C(194, 146, 46), C(250, 222, 124)
	local GLUME, AWN = C(240, 222, 156), C(242, 228, 164)
	-- незрелый колос: молочно-зелёный, остья светлее тела
	local GREEN, GREEN_D, GREEN_L = C(138, 178, 76), C(104, 142, 56), C(184, 214, 112)
	-- листья в тон спелой соломы, а не весенней зелени: зелёные на золотых
	-- соломинах читались другим растением
	local BLADE, BLADE_D, RIB = C(198, 182, 96), C(160, 142, 70), C(140, 122, 54)
	local TWINE, TWINE_D = C(150, 108, 58), C(112, 78, 40)
	local MOUSE, MOUSE_D, PINK, EYE = C(178, 164, 152), C(132, 118, 108), C(222, 166, 160), C(30, 26, 26)

	mound(m, RX, C(112, 96, 62), C(92, 78, 52), GRASS)

	local r = Random.new(1510)

	----------------------------------------------------------------
	-- Колос: рама frame, +Y — ось колоса. Два ряда зёрен вперемежку по
	-- сторонам стержня, каждое отклонено наружу и несёт ость вверх.
	----------------------------------------------------------------
	local function ear(frame, ripe)
		local body, dark, light, glume, awn = GRAIN, GRAIN_D, GRAIN_L, GLUME, AWN
		if not ripe then
			body, dark, light, glume, awn = GREEN, GREEN_D, GREEN_L, GREEN_L, GREEN_L
		end
		local L = 17
		local n = many(14, 8)
		local step = L / n
		local gh = math.min(4.2, step * 2.7)
		-- стержень колоса
		tube(m, { frame.Position, (frame * CFrame.new(0, L + 1.0, 0)).Position }, 1.2, 0.8, dark, dark, GRASS)
		for i = 0, n - 1 do
			local y = 1.4 + i * step
			local s = (i % 2 == 0) and 1 or -1
			local cf = frame * CFrame.new(s * 0.95, y, 0) * CFrame.Angles(0, 0, -s * math.rad(22))
			part(m, BALL, Vector3.new(2.1, gh, 1.6), cf, (i % 3 == 0) and light or body, FABRIC)
			-- чешуя (глюма) обнимает нижнюю половину зерна снаружи
			if i % 4 < 2 then
				part(m, BALL, Vector3.new(1.4, gh * 0.85, 1.9), cf * CFrame.new(s * 0.6, -gh * 0.1, 0), glume, FABRIC)
			end
			-- ость: одна деталь на зерно, и именно остья делают колос пшеницей
			local from = (cf * CFrame.new(0, gh * 0.42, 0)).Position
			local to = frame:PointToWorldSpace(Vector3.new(s * (1.8 + i * 0.06), y + gh * 0.42 + 7.5 + i * 0.3, 0))
			vein(m, from, to, 0.7, awn, GRASS)
		end
		part(m, BALL, Vector3.new(1.5, 2.6, 1.2), frame * CFrame.new(0, L + 1.8, 0), light, FABRIC)
	end

	----------------------------------------------------------------
	-- Соломины: веер из кроны. Ноги на макушке купола по спирали
	-- подсолнуха (радиус √k), наклон растёт с радиусом — наружные
	-- соломины расходятся сильнее, внутренние стоят прямее, и колосья
	-- ложатся конусом, а не пучком в одной точке.
	----------------------------------------------------------------
	local stalks = many(20, 10)
	local segs = many(6, 4)
	for k = 1, stalks do
		local a = k * 2.399 + r:NextNumber(-0.25, 0.25)
		local d = math.sqrt(k / stalks) * 3.6
		local x, z = math.cos(a) * d, math.sin(a) * d
		local low = (k % 6 == 2)
		local ripe = (k ~= 5)
		local h = low and r:NextNumber(32, 38) or r:NextNumber(40, 50)
		local th0 = math.rad(3 + d * 2.4) + r:NextNumber(-0.03, 0.03)
		-- полёгшие гнутся под шестьдесят, не до горизонта: горизонтальный колос
		-- торчал из пучка палкой
		local bend = low and math.rad(r:NextNumber(48, 62)) or math.rad(r:NextNumber(12, 28))
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local y0 = domeY(RX, d) - 0.4
		local pts = { Vector3.new(x, y0, z) }
		local pos = pts[1]
		local th = th0
		for i = 1, segs do
			local t = i / segs
			local bt = math.clamp((t - 0.45) / 0.55, 0, 1)
			th = th0 + bend * bt * bt
			local dir = out * math.sin(th) + Vector3.yAxis * math.cos(th)
			pos = pos + dir * (h / segs)
			pts[i + 1] = pos
		end
		tube(m, pts, 1.7, 1.05, ripe and STALK or GREEN_D, ripe and STALK_B or GREEN, GRASS)
		-- узлы: утолщение на каждом втором стыке
		for i = 3, #pts - 1, 2 do
			part(m, BALL, Vector3.new(2.3, 1.7, 2.3), CFrame.new(pts[i]), STALK_D, GRASS)
		end
		-- влагалище листа у ноги: соломина не протыкает землю, а выходит из воротника
		part(m, BALL, Vector3.new(3.0, 2.8, 3.0), CFrame.new(pts[1] + Vector3.new(0, 0.9, 0)), BLADE_D, GRASS)
		-- флаговый лист на верхнем узле у каждой четвёртой соломины
		if k % 4 == 0 then
			local at = pts[math.max(2, #pts - 3)]
			local fl = arc(at, a + r:NextNumber(-0.9, 0.9), 11, 4, 7, many(4, 3), 0.4)
			blade(m, fl, 2.4, 12, BLADE, BLADE_D, nil, GRASS)
		end
		-- колос продолжает соломину, ещё чуть ниже клонясь под своим весом
		local top = pts[#pts]
		local thE = th + math.rad(12)
		local dirE = out * math.sin(thE) + Vector3.yAxis * math.cos(thE)
		local frame = CFrame.lookAt(top, top + dirE) * CFrame.Angles(-math.pi / 2, 0, 0)
			* CFrame.Angles(0, r:NextNumber(0, math.pi), 0)
		ear(frame, ripe)
	end

	----------------------------------------------------------------
	-- Листья от основания: длинные узкие пластины дугой, кончик ложится
	-- на землю за краем шайбы. Продольные жилки — вся разница между
	-- листом и травинкой.
	----------------------------------------------------------------
	local leaves = many(9, 5)
	for k = 1, leaves do
		local a = (k / leaves) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
		local base = Vector3.new(math.cos(a) * 2.4, G + 1.4, math.sin(a) * 2.4)
		local len = r:NextNumber(20, 27)
		local segsL = many(6, 4)
		local pts = arc(base, a, len, 7.5, r:NextNumber(7.5, 9.5), segsL, r:NextNumber(-0.5, 0.5))
		blade(m, pts, 2.7, 12, (k % 2 == 0) and BLADE or BLADE_D, BLADE, nil, GRASS)
		for i = 1, #pts - 1 do
			vein(m, pts[i] + Vector3.new(0, 0.5, 0), pts[i + 1] + Vector3.new(0, 0.5, 0), 0.5, RIB)
		end
	end

	----------------------------------------------------------------
	-- Перевязь снопа: витая бечёвка вокруг кроны с узлом и двумя концами
	----------------------------------------------------------------
	local ty = G + 4.2
	local loop = {}
	local tn = many(12, 8)
	for i = 0, tn do
		local a = (i / tn) * math.pi * 2
		loop[i + 1] = Vector3.new(math.cos(a) * 4.6, ty + math.sin(a * 2) * 0.25, math.sin(a) * 4.6)
	end
	tube(m, loop, 0.9, 0.9, TWINE, TWINE_D, FABRIC)
	local knot = Vector3.new(4.6, ty, 0.6)
	part(m, BALL, Vector3.new(1.8, 1.5, 1.6), CFrame.new(knot), TWINE_D, FABRIC)
	tube(m, { knot, knot + Vector3.new(1.6, -1.4, 0.8), knot + Vector3.new(2.4, -3.2, 1.9) }, 0.8, 0.5, TWINE, TWINE_D, FABRIC)
	tube(m, { knot, knot + Vector3.new(1.2, -1.6, -1.0), knot + Vector3.new(1.4, -3.4, -2.2) }, 0.8, 0.5, TWINE, TWINE_D, FABRIC)

	----------------------------------------------------------------
	-- У подножия: осыпавшиеся зёрна, пара соломинок и мышь
	----------------------------------------------------------------
	local grains = many(10, 5)
	for _ = 1, grains do
		local a = r:NextNumber(0, math.pi * 2)
		local dd = r:NextNumber(6.0, 9.4)
		part(m, BALL, Vector3.new(1.6, 1.1, 2.6),
			CFrame.new(math.cos(a) * dd, G + 0.5, math.sin(a) * dd) * CFrame.Angles(0, r:NextNumber(0, math.pi), 0),
			(r:NextInteger(0, 1) == 0) and GRAIN or GRAIN_D, FABRIC)
	end
	limb(m, Vector3.new(-6, G + 0.5, 5), Vector3.new(-11, G + 0.4, 8), 0.9, STALK_D, GRASS)
	limb(m, Vector3.new(7, G + 0.5, -6), Vector3.new(11, G + 0.4, -10), 0.9, STALK, GRASS)

	-- мышь сидит спереди, носом к зрителю (−Z): сзади она читалась
	-- кучкой серых шариков за листьями
	local mp = Vector3.new(5.5, G + 1.1, -7.5)
	local mf = CFrame.new(mp) * CFrame.Angles(0, math.rad(200), 0)
	part(m, BALL, Vector3.new(3.0, 2.2, 3.8), mf, MOUSE, FABRIC)
	part(m, BALL, Vector3.new(2.4, 1.4, 3.0), mf * CFrame.new(0, -0.5, 0), MOUSE_D, FABRIC)
	part(m, BALL, Vector3.new(2.0, 1.8, 2.2), mf * CFrame.new(0, 0.3, 2.3), MOUSE, FABRIC)
	part(m, BALL, Vector3.new(0.8, 0.7, 0.9), mf * CFrame.new(0, 0.1, 3.5), PINK, FABRIC)
	for _, s in ipairs({ -1, 1 }) do
		part(m, BALL, Vector3.new(1.4, 1.4, 0.6), mf * CFrame.new(s * 0.9, 1.3, 1.8), MOUSE, FABRIC)
		part(m, BALL, Vector3.new(0.9, 0.9, 0.4), mf * CFrame.new(s * 0.9, 1.3, 1.9), PINK, FABRIC)
		part(m, BALL, Vector3.new(0.5, 0.5, 0.5), mf * CFrame.new(s * 0.6, 0.6, 3.1), EYE, FABRIC)
	end
	tube(m, {
		(mf * CFrame.new(0, -0.2, -1.8)).Position,
		(mf * CFrame.new(0.8, -0.6, -3.6)).Position,
		(mf * CFrame.new(2.4, -0.7, -5.0)).Position,
		(mf * CFrame.new(4.4, -0.5, -5.4)).Position,
	}, 0.7, 0.35, PINK, PINK, FABRIC)
end
