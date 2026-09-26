--!nonstrict
-- КОСМОС · слот 3 · B · Satellite Flower · Uncommon
-- Замысел (docs/sky-cosmos.md): цветок-тарелка со спутником на обруче-орбите.
--
-- Растение — АНТЕННА, выросшая из земли: мачта-стебель из тёмной стали
-- с коленцами и парой усов-антенн, по ней восемь листьев — СОЛНЕЧНЫЕ
-- ПАНЕЛИ (плоские тёмно-синие пластины с неоновой бирюзовой сеткой
-- жилок); на макушке — ГОЛОВА-ТАРЕЛКА: чаша из двух рядов лепестков
-- (лавандовый наружный ряд, кремовый внутренний), сердцевина-диск,
-- по кромке бусины, тренога из трёх стоек сходится к РУПОРУ-тычинке
-- перед чашей, и от рупора наружу расходится прозрачный конус сигнала
-- с двумя кольцами по ширине — по нему читается «тарелка», а не ромашка. Две тарелки поменьше на
-- боковых стеблях смотрят чуть в стороны, два бутона ещё сложены.
-- ОРБИТЫ: большой бирюзовый обруч вокруг головы, на нём СПУТНИК
-- (корпус, две панели с сеткой, своя тарелочка, антенна, огни, сопло
-- с бирюзовым выхлопом по касательной); малый маджентовый обруч
-- в другом наклоне несёт лунку в кратерах. Всё одной рамой: голова
-- лицом к зрителю (+Z: стенд смотрят со стороны большего Z) и вверх
-- на 40°, сигнал и тренога считаются от той же рамы. Ламп нет — Uncommon.
--
-- Семечко — КАПСУЛА СВЯЗИ: стальной боб в панельных швах и заклёпках
-- лежит в пыли наискось, из открытого люка на макушке уже вылезла
-- крошечная тарелка на неоновом стебельке и ловит сигнал (луч и кольцо),
-- вокруг боба — первый обруч-орбита с бусиной.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, limb, mound, ring, speck, vein, many, kernel, seam, freckle =
	Common.part, Common.tube, Common.limb, Common.mound, Common.ring, Common.speck, Common.vein, Common.many, Common.kernel, Common.seam, Common.freckle
local C = Common.C
local BALL, CYL, BLOCK = Common.BALL, Common.CYL, Common.BLOCK
local NEON, SLATE = Common.NEON, Common.SLATE
local SP = Enum.Material.SmoothPlastic
local METAL = Enum.Material.Metal
local V3 = Vector3.new
local rad = math.rad
local domeY = Kit.domeY

local M = {}

local MAST, MAST_L, MAST_D = C(46, 60, 96), C(78, 96, 142), C(30, 38, 66)
local LEAF, LEAF_L = C(30, 44, 92), C(54, 74, 132)
local PET, PET_D = Kit.VIOLET_L, Kit.VIOLET
local PET_IN, PET_IN2 = Kit.STAR_W, C(222, 214, 255)

-- ОБРУЧ в заданной раме: кольцо радиуса r в плоскости XZ рамы cf,
-- трубкой из n звеньев, неон на прозрачности alpha. Kit.orbit всегда
-- кладёт 32 звена, а кольцу сигнала хватает 18, семечку — 12–16.
local function hoop(m, cf, r, w, n, color, alpha)
	local pts = {}
	local k = many(n, 10)
	for i = 0, k do
		local a = (i / k) * math.pi * 2
		pts[i + 1] = (cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)).Position
	end
	local before = #m:GetChildren()
	tube(m, pts, w, w, color, color, NEON)
	local kids = m:GetChildren()
	for i = before + 1, #kids do
		kids[i].Transparency = alpha or 0.3
	end
end

-- ТАРЕЛКА в раме face (+Y — нормаль чаши, смотрит на зрителя), масштаб s.
-- Лепесток кладётся по радиусу: Angles(0, π/2 − a, 0) ставит его
-- локальную Z вдоль (cos a, 0, sin a), отрицательный наклон по X
-- поднимает кончик к нормали — так ряд складывается в чашу. Кромка
-- наружного ряда выходит на радиус 0.79 L и высоту 0.62 L (по
-- тригонометрии наклона 38°), по ней и считаются бусины и стойки.
local function dish(m, face, s, seed, full)
	local rng = Random.new(seed)
	local L = 5.2 * s
	local n1 = many(full and 22 or 16, 9)
	for k = 0, n1 - 1 do
		local a = (k / n1) * math.pi * 2 + rng:NextNumber(-0.04, 0.04)
		local cf = face * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-38), 0, 0) * CFrame.new(0, 0, L * 0.5)
		part(m, BALL, V3(1.95 * s, 0.34 * s, L), cf, (k % 2 == 0) and PET or PET_D, SP)
		if full or k % 2 == 0 then
			local v = vein(m, (cf * CFrame.new(0, 0.2 * s, -L * 0.4)).Position, (cf * CFrame.new(0, 0.2 * s, L * 0.44)).Position, 0.2 * s, Kit.CYAN, NEON)
			if v then
				v.Transparency = 0.3
			end
		end
	end
	local n2 = many(14, 7)
	local L2 = 3.5 * s
	for k = 0, n2 - 1 do
		local a = (k / n2) * math.pi * 2 + 0.2
		local cf = face * CFrame.new(0, 0.32 * s, 0) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-24), 0, 0) * CFrame.new(0, 0, L2 * 0.5)
		part(m, BALL, V3(1.5 * s, 0.3 * s, L2), cf, (k % 2 == 0) and PET_IN or PET_IN2, SP)
	end
	-- сердцевина: тёмный диск (цилиндр лицом к нормали) и маджентовый узел
	part(m, CYL, V3(0.4 * s, 3.0 * s, 3.0 * s), face * CFrame.new(0, 0.5 * s, 0) * CFrame.Angles(0, 0, rad(90)), Kit.INK, SP)
	part(m, BALL, V3(1.5 * s, 0.9 * s, 1.5 * s), face * CFrame.new(0, 0.85 * s, 0), Kit.MAGENTA, NEON)
	-- бусины по кромке
	local nb = many(full and 22 or 16, 8)
	for k = 1, nb do
		local a = (k / nb) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local sz = (0.42 + rng:NextNumber(-0.08, 0.1)) * s
		part(m, BALL, V3(sz, sz, sz), face * CFrame.new(math.cos(a) * L * 0.8, L * 0.6, math.sin(a) * L * 0.8),
			(k % 3 == 0) and Kit.STAR or Kit.MAGENTA, NEON)
	end
	-- тренога к рупору: три стойки с кромки в фокус, рупор — конус
	-- носом в чашу и бирюзовый светящийся зрачок
	local focus = face * CFrame.new(0, L * 1.05, 0)
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.5
		limb(m, (face * CFrame.new(math.cos(a) * L * 0.62, L * 0.46, math.sin(a) * L * 0.62)).Position, focus.Position, 0.22 * s, MAST_L, METAL)
	end
	part(m, BALL, V3(1.0 * s, 1.5 * s, 1.0 * s), face * CFrame.new(0, L * 1.0, 0), MAST_D, SP)
	part(m, BALL, V3(0.62 * s, 0.62 * s, 0.62 * s), face * CFrame.new(0, L * 0.9, 0), Kit.CYAN, NEON)
	-- сигнал от рупора наружу: прозрачный КОНУС-луч по нормали (узкий
	-- у рупора, широкий на конце) и два кольца по его ширине — три
	-- кольца одного размера вдоль нормали читались пружиной
	local beam = part(m, BALL, V3(L * 0.7, L * 1.1, L * 0.7), face * CFrame.new(0, L * 1.55, 0), Kit.CYAN, NEON)
	beam.Transparency = 0.72
	local beam2 = part(m, BALL, V3(L * 0.34, L * 0.8, L * 0.34), face * CFrame.new(0, L * 1.3, 0), Kit.STAR_W, NEON)
	beam2.Transparency = 0.6
	local nr = many(2, 1)
	for j = 1, nr do
		hoop(m, face * CFrame.new(0, L * (1.15 + j * 0.42), 0), L * (0.12 + j * 0.2), 0.14 * s + 0.04, 18, Kit.CYAN, 0.25 + j * 0.15)
	end
end

-- ЛИСТ-ПАНЕЛЬ: черешок от мачты, пластина наискось вверх-наружу,
-- по ней сетка неоновых жилок — продольная и две поперечных.
local function panelLeaf(m, from, yaw, len, k)
	local dir = V3(math.cos(yaw), 0.42, math.sin(yaw)).Unit
	local base = from + dir * 1.1
	local mid = base + dir * (len * 0.5)
	local cf = CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, 0, rad((k % 2 == 0) and 9 or -9))
	limb(m, from, base + dir * 0.4, 0.34, MAST_L, METAL)
	part(m, BALL, V3(len * 0.42, 0.34, len), cf, (k % 3 == 0) and LEAF_L or LEAF, SP)
	part(m, BALL, V3(len * 0.34, 0.3, len * 0.84), cf * CFrame.new(0, -0.22, 0), Kit.INK, SP)
	local v = vein(m, (cf * CFrame.new(0, 0.2, -len * 0.46)).Position, (cf * CFrame.new(0, 0.2, len * 0.46)).Position, 0.16, Kit.CYAN, NEON)
	if v then
		v.Transparency = 0.25
	end
	-- поперечных жилок две (четыре читались лесенкой)
	local nx = many(2, 1)
	for j = 1, nx do
		local z = -len * 0.2 + (j - 1) * (len * 0.4 / math.max(1, nx - 1))
		local w = len * 0.38 * math.sqrt(1 - (z / (len * 0.5)) ^ 2)
		local x = vein(m, (cf * CFrame.new(-w * 0.5, 0.2, z)).Position, (cf * CFrame.new(w * 0.5, 0.2, z)).Position, 0.1, Kit.CYAN, NEON)
		if x then
			x.Transparency = 0.5
		end
	end
end

-- СПУТНИК в раме cf (+Y — от центра орбиты наружу, +Z — по касательной).
local function satellite(m, cf, s)
	part(m, BLOCK, V3(1.7 * s, 1.1 * s, 1.1 * s), cf, Kit.IRON, METAL)
	part(m, BLOCK, V3(1.0 * s, 1.16 * s, 1.16 * s), cf, Kit.DUST_L, SP)
	local stripe = part(m, BLOCK, V3(1.74 * s, 0.16 * s, 1.14 * s), cf, Kit.MAGENTA, NEON)
	stripe.Transparency = 0.2
	for sx = -1, 1, 2 do
		limb(m, (cf * CFrame.new(sx * 0.8 * s, 0, 0)).Position, (cf * CFrame.new(sx * 1.6 * s, 0, 0)).Position, 0.16 * s, MAST_L, METAL)
		local pcf = cf * CFrame.new(sx * 2.7 * s, 0, 0)
		part(m, BLOCK, V3(2.4 * s, 0.1 * s, 1.2 * s), pcf, LEAF, SP)
		local v = vein(m, (pcf * CFrame.new(-1.15 * s, 0.07 * s, 0)).Position, (pcf * CFrame.new(1.15 * s, 0.07 * s, 0)).Position, 0.1 * s, Kit.CYAN, NEON)
		if v then
			v.Transparency = 0.2
		end
		for j = -1, 1 do
			local x = vein(m, (pcf * CFrame.new(j * 0.72 * s, 0.07 * s, -0.55 * s)).Position, (pcf * CFrame.new(j * 0.72 * s, 0.07 * s, 0.55 * s)).Position, 0.1 * s, Kit.CYAN, NEON)
			if x then
				x.Transparency = 0.2
			end
		end
	end
	-- тарелочка сверху, антенна, огни, сопло с выхлопом по касательной
	part(m, CYL, V3(0.16 * s, 1.0 * s, 1.0 * s), cf * CFrame.new(0, 0.7 * s, 0.15 * s) * CFrame.Angles(0, 0, rad(90)), Kit.STAR_W, SP)
	part(m, BALL, V3(0.24 * s, 0.24 * s, 0.24 * s), cf * CFrame.new(0, 0.95 * s, 0.15 * s), Kit.CYAN, NEON)
	limb(m, (cf * CFrame.new(0, 0.5 * s, -0.3 * s)).Position, (cf * CFrame.new(0, 1.6 * s, -0.4 * s)).Position, 0.1 * s, MAST_L, METAL)
	part(m, BALL, V3(0.26 * s, 0.26 * s, 0.26 * s), cf * CFrame.new(0, 1.65 * s, -0.4 * s), Kit.MAGENTA, NEON)
	part(m, BALL, V3(0.2 * s, 0.2 * s, 0.2 * s), cf * CFrame.new(0.75 * s, 0.5 * s, 0.5 * s), Kit.CYAN, NEON)
	part(m, BALL, V3(0.2 * s, 0.2 * s, 0.2 * s), cf * CFrame.new(-0.75 * s, -0.5 * s, 0.5 * s), Kit.MAGENTA, NEON)
	part(m, CYL, V3(0.4 * s, 0.6 * s, 0.6 * s), cf * CFrame.new(0, 0, -0.75 * s) * CFrame.Angles(0, rad(90), 0), MAST_D, METAL)
	local jet = part(m, BALL, V3(0.5 * s, 0.5 * s, 1.6 * s), cf * CFrame.new(0, 0, -1.6 * s), Kit.CYAN, NEON)
	jet.Transparency = 0.35
	local jet2 = part(m, BALL, V3(0.3 * s, 0.3 * s, 2.6 * s), cf * CFrame.new(0, 0, -2.4 * s), Kit.STAR_W, NEON)
	jet2.Transparency = 0.55
end

function M.plant(m)
	local RX = 10
	local GROUND = RX * (0.57 - Common.PAD)
	local function groundAt(rr)
		return math.max(domeY(RX, rr), GROUND)
	end

	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	ring(m, V3(0, GROUND, 0), 7.6, 14, 1.4, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 3302, SLATE, 0.4, 0.6)
	Kit.crater(m, V3(-5.2, GROUND, -3.0), 1.5, Kit.DUST_L, Kit.INK, 3303)
	Kit.crater(m, V3(5.4, GROUND, 3.2), 1.1, Kit.DUST_L, Kit.INK, 3304)
	-- растяжки мачты: три троса от коленца к колышкам в пыли
	local npeg = many(4, 2)
	for i = 1, npeg do
		local a = (i / npeg) * math.pi * 2 + 0.9
		local peg = V3(math.cos(a) * 5.6, groundAt(5.6), math.sin(a) * 5.6)
		part(m, BALL, V3(0.7, 1.1, 0.7), CFrame.new(peg + V3(0, 0.3, 0)), Kit.IRON, METAL)
		limb(m, peg + V3(0, 0.6, 0), V3(math.cos(a) * 0.6, 7.2, math.sin(a) * 0.6), 0.12, MAST_L, METAL)
	end

	----------------------------------------------------------------
	-- Мачта: тонкая стальная с лёгким изгибом, коленца-муфты, усы
	----------------------------------------------------------------
	local TOP = V3(0, 15.6, 1.2)
	local mast = {
		V3(0, GROUND - 0.4, 0), V3(0.3, 4.2, -0.2), V3(0.6, 8.0, -0.1), V3(0.4, 11.8, 0.5), TOP,
	}
	tube(m, mast, 1.5, 0.75, MAST, MAST_L, METAL)
	part(m, CYL, V3(1.0, 2.6, 2.6), CFrame.new(V3(0, GROUND + 0.3, 0)) * CFrame.Angles(0, 0, rad(90)), MAST_D, METAL)
	for i = 2, 4 do
		local p = mast[i]
		part(m, CYL, V3(0.7, 2.0 - i * 0.18, 2.0 - i * 0.18), CFrame.new(p) * CFrame.Angles(0, 0, rad(90)), MAST_D, METAL)
		local nb = many(6, 3)
		for k = 1, nb do
			local a = (k / nb) * math.pi * 2
			local rr = 1.0 - i * 0.09
			part(m, BALL, V3(0.26, 0.26, 0.26), CFrame.new(p + V3(math.cos(a) * rr, 0, math.sin(a) * rr)), (k % 2 == 0) and Kit.CYAN or Kit.MAGENTA, NEON)
		end
	end
	-- усы-антенны у макушки с бусинами на концах
	for w = -1, 1, 2 do
		local from = mast[4] + V3(0, 1.0, 0)
		local to = from + V3(w * 2.6, 3.4, 0.6)
		limb(m, from, to, 0.16, MAST_L, METAL)
		part(m, BALL, V3(0.42, 0.42, 0.42), CFrame.new(to), (w > 0) and Kit.CYAN or Kit.MAGENTA, NEON)
	end

	----------------------------------------------------------------
	-- Листья-панели: восемь по спирали, ниже длиннее
	----------------------------------------------------------------
	local nl = many(9, 4)
	for k = 1, nl do
		local t = (k - 0.5) / nl
		local y = 3.0 + t * 8.6
		local yaw = k * 2.4 + 0.3
		local on = V3(0.3 + 0.3 * math.sin(y * 0.5), y, 0.1 - 0.2 * t)
		panelLeaf(m, on, yaw, 5.6 - t * 1.6, k)
	end

	----------------------------------------------------------------
	-- Голова: тарелка лицом к зрителю (+Z), вверх на 40°
	----------------------------------------------------------------
	local yaw0 = math.pi / 2
	local face = CFrame.new(TOP + V3(0, 0.9, 0.3)) * CFrame.Angles(0, math.pi / 2 - yaw0, 0) * CFrame.Angles(rad(40), 0, 0)
	-- шейка: чашечка из чешуй под тарелкой
	local nc = many(6, 3)
	for k = 1, nc do
		local a = (k / nc) * math.pi * 2
		part(m, BALL, V3(1.3, 0.5, 2.4), face * CFrame.new(0, -0.35, 0) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-18), 0, 0) * CFrame.new(0, 0, 1.0), MAST_D, SP)
	end
	dish(m, face, 1.15, 3310, true)

	-- боковые тарелки: на коротких стеблях от мачты, в стороны и к зрителю
	local sides = { { 6.3, 1.1, 0.66, -0.75 }, { 8.6, -1.1, 0.56, 0.75 } }
	for i = 1, many(#sides, 1) do
		local y, sx, s, dy = sides[i][1], sides[i][2], sides[i][3], sides[i][4]
		local yaw = yaw0 + dy
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local from = V3(0.3 * sx, y, 0)
		local head = from + dir * 5.4 + V3(0, 4.8 + i * 0.6, 0)
		local f = CFrame.new(head) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(rad(44), 0, 0)
		tube(m, { from, from + dir * 2.2 + V3(0, 2.4, 0), head - f.UpVector * 2.2, head - f.UpVector * 0.6 }, 0.7, 0.42, MAST, MAST_L, METAL)
		part(m, CYL, V3(0.5, 1.2, 1.2), CFrame.new(from + dir * 2.2 + V3(0, 2.4, 0)) * CFrame.Angles(0, 0, rad(90)), MAST_D, METAL)
		dish(m, f, s, 3320 + i, false)
	end

	-- бутоны: сложенные тарелки — восемь лепестков вкруг узла, на стебельке
	local buds = { { 4.6, 3.4, 1.6 }, { 9.8, 2.6, -1.7 }, { 12.6, 2.2, 2.6 } }
	for i = 1, many(#buds, 2) do
		local y, reach, dy = buds[i][1], buds[i][2], buds[i][3]
		local yaw = yaw0 + dy
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local from = V3(0.3, y, 0)
		local top = from + dir * reach + V3(0, 2.6, 0)
		tube(m, { from, from + dir * (reach * 0.5) + V3(0, 1.5, 0), top }, 0.5, 0.32, MAST, MAST_L, METAL)
		local f = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(rad(20), 0, 0)
		part(m, BALL, V3(1.3, 1.5, 1.3), f * CFrame.new(0, 0.6, 0), Kit.MAGENTA, NEON)
		local nb = many(8, 4)
		for k = 1, nb do
			local a = (k / nb) * math.pi * 2
			part(m, BALL, V3(1.0, 0.3, 2.6), f * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-68), 0, 0) * CFrame.new(0, 0, 1.2), (k % 2 == 0) and PET or PET_D, SP)
		end
	end

	----------------------------------------------------------------
	-- Орбиты вокруг головы: большая со спутником, малая с лункой
	----------------------------------------------------------------
	local oc = TOP + V3(0, 2.4, 1.0)
	local rot = Kit.orbit(m, oc, 9.2, CFrame.Angles(rad(24), 0, rad(9)), Kit.CYAN, 0.32)
	do
		local phi = 0.75
		local pos = oc + rot:VectorToWorldSpace(V3(math.cos(phi) * 9.2, 0, math.sin(phi) * 9.2))
		local up = rot:VectorToWorldSpace(V3(math.cos(phi), 0, math.sin(phi)))
		local tangent = rot:VectorToWorldSpace(V3(-math.sin(phi), 0, math.cos(phi)))
		local right = up:Cross(tangent).Unit
		satellite(m, CFrame.fromMatrix(pos + up * 0.5, right, up), 1.15)
	end
	local rot2 = Kit.orbit(m, oc, 5.6, CFrame.Angles(rad(-34), 0, rad(-16)), Kit.MAGENTA, 0.24)
	do
		local phi = 3.7
		local pos = oc + rot2:VectorToWorldSpace(V3(math.cos(phi) * 5.6, 0, math.sin(phi) * 5.6))
		part(m, BALL, V3(1.5, 1.5, 1.5), CFrame.new(pos), Kit.DUST_L, SLATE)
		part(m, BALL, V3(0.5, 0.5, 0.36), CFrame.new(pos + V3(0.45, 0.35, -0.5)), Kit.INK_L, SLATE)
		part(m, BALL, V3(0.36, 0.36, 0.3), CFrame.new(pos + V3(-0.4, -0.1, -0.6)), Kit.INK_L, SLATE)
	end

	-- пыль-искры в воздухе и у земли
	speck(m, V3(0, 16, 1), 12, 6, many(18, 6), 0.36, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 3330, NEON)
	speck(m, V3(0, GROUND + 1.0, 0), 8.0, 0.8, many(8, 3), 0.5, { Kit.DUST_L, Kit.IRON }, 3331, SLATE)
	-- следы обломков: три болтика в пыли
	for i = 1, many(3, 2) do
		local a = i * 2.1 + 0.4
		part(m, CYL, V3(0.5, 0.6, 0.6), CFrame.new(V3(math.cos(a) * 6.4, groundAt(6.4) + 0.2, math.sin(a) * 6.4)) * CFrame.Angles(0, a, rad(90)), MAST_L, METAL)
	end
end

function M.seed(m)
	local HULL, HULL_D, HULL_L = C(70, 84, 118), C(44, 52, 78), C(120, 138, 176)
	local rng = Random.new(3401)
	-- пыль, в которой лежит капсула
	part(m, BALL, V3(12, 1.4, 11), CFrame.new(0, 0.4, 0), Kit.DUST, SLATE)
	ring(m, V3(0, 0.6, 0), 5.6, 7, 1.3, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 3402, SLATE, 0.3, 0.55)
	Kit.crater(m, V3(-4.6, 0.55, 2.4), 1.0, Kit.DUST_L, Kit.INK, 3403)

	-- капсула: боб наискось, панельные швы по трём меридианам, заклёпки
	local RX, RY, RZ = 5.2, 3.3, 3.4
	local cf = CFrame.new(0, 4.2, 0) * CFrame.Angles(rad(-8), 0.5, rad(22))
	kernel(m, cf, RX, RY, RZ, HULL, HULL_D, HULL_L, METAL)
	for k = 0, 2 do
		seam(m, cf, RX * 1.01, RY * 1.01, RZ * 1.01, k * 1.05 + 0.3, -0.8, 0.85, 4, 0.3, HULL_D, SP)
	end
	freckle(m, cf, RX, RY, RZ, 7, 0.42, { HULL_L, Kit.IRON }, 3404, METAL, { -0.7, 0.7 })
	-- экваториальный пояс с огоньками
	local nl = many(6, 4)
	for k = 1, nl do
		local a = (k / nl) * math.pi * 2
		part(m, BALL, V3(0.4, 0.4, 0.4), cf * CFrame.new(math.cos(a) * RX * 0.98, 0.2, math.sin(a) * RZ * 0.98), (k % 2 == 0) and Kit.CYAN or Kit.MAGENTA, NEON)
	end
	-- иллюминатор на боку к зрителю (+Z)
	local port = cf * CFrame.new(0, 0.3, RZ * 0.92) * CFrame.Angles(rad(90), 0, 0)
	part(m, CYL, V3(0.3, 1.6, 1.6), port * CFrame.Angles(0, 0, rad(90)), HULL_D, METAL)
	local pg = part(m, CYL, V3(0.34, 1.1, 1.1), port * CFrame.Angles(0, 0, rad(90)), Kit.CYAN, NEON)
	pg.Transparency = 0.25

	-- люк на макушке: откинутая крышка и венец, из него неоновый стебелёк
	-- с крошечной тарелкой
	local hatch = cf * CFrame.new(0.3, RY * 0.92, -0.2)
	part(m, CYL, V3(0.5, 2.4, 2.4), hatch * CFrame.Angles(0, 0, rad(90)), HULL_D, METAL)
	part(m, CYL, V3(0.3, 2.3, 2.3), hatch * CFrame.new(1.6, 0.8, 0) * CFrame.Angles(0, 0, rad(50)), HULL_L, METAL)
	local top = hatch.Position
	local stalk = { top, top + V3(-0.4, 1.6, 0.3), top + V3(-1.0, 3.2, 0.8), top + V3(-1.1, 4.4, 1.2) }
	tube(m, stalk, 0.7, 0.36, Kit.VIOLET_L, Kit.CYAN, NEON)
	local yaw = math.pi / 2
	local f = CFrame.new(stalk[4] + V3(0, 0.4, 0.2)) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(rad(38), 0, 0)
	local nb = many(10, 6)
	for k = 0, nb - 1 do
		local a = (k / nb) * math.pi * 2
		part(m, BALL, V3(0.9, 0.2, 2.4), f * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-36), 0, 0) * CFrame.new(0, 0, 1.15), (k % 2 == 0) and PET or PET_IN, SP)
	end
	part(m, BALL, V3(0.8, 0.5, 0.8), f * CFrame.new(0, 0.4, 0), Kit.MAGENTA, NEON)
	limb(m, (f * CFrame.new(0, 0.3, 0)).Position, (f * CFrame.new(0, 2.2, 0)).Position, 0.12, HULL_L, METAL)
	part(m, BALL, V3(0.4, 0.4, 0.4), f * CFrame.new(0, 2.2, 0), Kit.CYAN, NEON)
	local sb = part(m, BALL, V3(1.6, 2.4, 1.6), f * CFrame.new(0, 3.2, 0), Kit.CYAN, NEON)
	sb.Transparency = 0.7
	hoop(m, f * CFrame.new(0, 3.4, 0), 1.0, 0.14, 12, Kit.CYAN, 0.4)
	-- первая орбита вокруг капсулы с бусиной (своим обручем в 16 звеньев:
	-- Kit.orbit кладёт 32, а семечку положено до 130 деталей)
	local orot = CFrame.Angles(rad(18), 0, rad(-10))
	hoop(m, CFrame.new(cf.Position + V3(0, 0.6, 0)) * orot, 6.4, 0.3, 14, Kit.CYAN, 0.22)
	local bp = cf.Position + V3(0, 0.6, 0) + orot:VectorToWorldSpace(V3(math.cos(2.4) * 6.4, 0, math.sin(2.4) * 6.4))
	part(m, BALL, V3(0.9, 0.9, 0.9), CFrame.new(bp), Kit.STAR_W, NEON)
	speck(m, cf.Position + V3(0, 3, 0), 5.0, 3.5, many(5, 3), 0.3, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 3405 + rng:NextInteger(0, 3), NEON)
end

return M
