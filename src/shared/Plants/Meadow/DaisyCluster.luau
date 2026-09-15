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

-- DaisyCluster — растение луга. Строит в модель m; см. Kit и Common.
--
-- Букет из восьми ромашек на разной высоте, трёх бутонов и розетки
-- лопастных листьев у земли. Голова целиком строится в ОДНОЙ раме
-- (`face`: локальный +Y — нормаль цветка), наклонённой от вертикали
-- на 26–44° по направлению своего стебля: с любой стороны ближние
-- к зрителю головы смотрят на него, а не в небо. Лепестки тонкие
-- (0.55) и многочисленные — два ряда по 22, второй сдвинут на полшага
-- и приподнят; толстые лопасти читались бы бумажной тарелкой.
return function(m)
	local STEMC, STEM_D = C(92, 158, 66), C(68, 126, 52)
	local LEAF, LEAF_D, LEAF_L = C(84, 162, 70), C(58, 124, 56), C(124, 194, 92)
	local PET, PET_D, PET_W = C(252, 252, 250), C(226, 232, 236), C(244, 246, 250)
	local BLUSH = C(244, 200, 210)
	local CORE, CORE_D, CORE_L = C(248, 206, 76), C(214, 164, 44), C(252, 232, 132)
	local RIB, MOSS, STONE = C(52, 112, 52), C(96, 158, 70), C(146, 144, 136)
	local RED, INK, WING, WING_D = C(214, 40, 34), C(30, 26, 28), C(150, 200, 248), C(88, 132, 214)

	local RX = 9.5
	-- земля сада ляжет на GroundY = 0.52·RX; всё, что ниже, тонет в грядке
	local G = RX * 0.52
	mound(m, RX, C(96, 148, 68), C(78, 126, 58), GRASS)
	ring(m, Vector3.new(0, G - 0.2, 0), 3.4, 12, 2.0, { MOSS, LEAF_D }, 1601, GRASS, 1.0, 0.6)
	ring(m, Vector3.new(0, domeY(RX, 8.4) - 0.4, 0), 8.4, 9, 1.9, { STONE, MOSS, PET_D }, 1602, PEBBLE, 0.5, 0.7)
	speck(m, Vector3.new(0, 30, 0), 15, 9, 10, 0.6, { CORE_L, PET, LEAF_L }, 1603)

	-- Лист ромашки: лопатка с лопастями по краю. `cf` стоит у черешка,
	-- −Z смотрит к кончику, +Y — верх пластины. Лопасти — пары эллипсоидов,
	-- отогнутых от средней линии; без них лист — зелёное перо
	local function lobedLeaf(cf, len, wid, top, under, lobes)
		part(m, BALL, Vector3.new(wid, 0.7, len), cf * CFrame.new(0, 0, -len * 0.5), top, GRASS)
		part(m, BALL, Vector3.new(wid * 0.72, 0.5, len * 0.86), cf * CFrame.new(0, -0.32, -len * 0.5), under, GRASS)
		local nl = many(lobes, 2)
		for j = 1, nl do
			local t = 0.28 + (j - 1) / nl * 0.56
			for s = -1, 1, 2 do
				part(m, BALL, Vector3.new(wid * 0.58, 0.6, wid * 0.74),
					cf * CFrame.new(s * wid * 0.48, 0.04, -len * t) * CFrame.Angles(0, s * math.rad(-32), 0), top, GRASS)
			end
		end
		vein(m, (cf * CFrame.new(0, 0.38, -len * 0.06)).Position,
			(cf * CFrame.new(0.05, 0.38, -len * 0.9)).Position, 0.45, RIB)
	end

	-- розетка у земли: стебли растут из листьев, а не из голой почвы.
	-- Лежит чуть ВЫШЕ отметки земли и приподнимается к кончикам: под
	-- отметкой лист в грядке не виден
	local rr = Random.new(1605)
	local rosette = many(12, 6)
	for k = 0, rosette - 1 do
		local yaw = (k / rosette) * math.pi * 2 + rr:NextNumber(-0.14, 0.14)
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local len = rr:NextNumber(9, 11.5)
		local base = dir * 1.6 + Vector3.new(0, G + 0.55, 0)
		local tip = base + dir * len + Vector3.new(0, 1.6 + rr:NextNumber(0, 1.2), 0)
		lobedLeaf(CFrame.lookAt(base, tip) * CFrame.Angles(0, 0, rr:NextNumber(-0.2, 0.2)),
			len, rr:NextNumber(3.2, 4.0), (k % 2 == 0) and LEAF or LEAF_L, LEAF_D, 3)
	end

	-- Головы: { рыскание, вынос, высота, масштаб, наклон }. Разведены
	-- по высоте и по кругу так, чтобы диски не входили друг в друга:
	-- голова ~18 в поперечнике, между центрами держится 12 и больше.
	-- Первая смотрит в −Z, на камеру стенда; на её нижний лепесток
	-- садится божья коровка. Самая высокая (4-я) — под бабочкой
	local heads = {
		{ 4.71, 10, 27, 1.0, 36 }, { 5.6, 15, 19, 0.85, 42 }, { 0.25, 15, 31, 0.95, 36 },
		{ 1.1, 9, 42, 1.05, 30 }, { 2.0, 15, 23, 0.85, 42 }, { 2.9, 12, 35, 1.0, 34 },
		{ 3.85, 15, 16, 0.8, 44 }, { 4.3, 6, 38, 0.9, 26 },
	}
	local LADY = 1
	local ladyFrame, ladyLen, ladyS
	local butterflyAt
	for hi = 1, many(#heads, 6) do
		local h = heads[hi]
		local yaw, reach, lift, s, tilt = h[1], h[2], h[3], h[4], h[5]
		local r = Random.new(1610 + hi)
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local top = dir * reach + Vector3.new(0, lift, 0)
		-- рыскание снаружи, наклон внутри: наклон внутри рыскания нормаль
		-- не трогает, и все головы смотрели бы в одну сторону
		local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(math.rad(tilt), 0, 0)
		local nrm = face.UpVector
		-- стебель входит в чашечку СНИЗУ ПО НОРМАЛИ: последние две точки
		-- лежат на оси головы, и шея сгибается к цветку, а не тычется в бок
		local wob = side * r:NextNumber(-2.2, 2.2)
		local pts = {
			dir * 1.2 + Vector3.new(0, G - 0.6, 0),
			dir * (reach * 0.38) + Vector3.new(0, lift * 0.42, 0) + wob,
			top - nrm * 4.6,
			top - nrm * 1.2,
		}
		tube(m, pts, 1.5 * s + 0.2, 1.0 * s + 0.1, STEMC, STEM_D, GRASS)
		-- два листа на стебле, вбок и вверх
		for l = 0, many(2, 1) - 1 do
			-- нижний лист на первом колене стебля, верхний — на втором
			local at = (l == 0) and pts[1]:Lerp(pts[2], 0.6) or pts[2]:Lerp(pts[3], 0.45)
			local sg = (l % 2 == 0) and 1 or -1
			local d = (dir * 0.5 + side * sg * 0.85 + Vector3.new(0, 0.55, 0)).Unit
			lobedLeaf(CFrame.lookAt(at, at + d * 5) * CFrame.Angles(0, 0, sg * math.rad(14)),
				5.6 * s, 2.3 * s, (l % 2 == 0) and LEAF or LEAF_L, LEAF_D, 2)
		end

		-- ГОЛОВА. Сзади вперёд по нормали: чашечка с прицветниками,
		-- тёмное кольцо под лепестками, два ряда лепестков, купол цветков
		part(m, BALL, Vector3.new(5.2 * s, 2.2 * s, 5.2 * s), face * CFrame.new(0, -1.1 * s, 0), LEAF_D, GRASS)
		local nbr = many(9, 5)
		for k = 0, nbr - 1 do
			local a = (k / nbr) * math.pi * 2 + hi * 0.3
			part(m, BALL, Vector3.new(1.5 * s, 0.6, 3.6 * s),
				face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.0 * s, -3.3 * s) * CFrame.Angles(math.rad(-16), 0, 0),
				(k % 2 == 0) and LEAF_D or LEAF, GRASS)
		end
		part(m, BALL, Vector3.new(6.6 * s, 1.0, 6.6 * s), face * CFrame.new(0, -0.15 * s, 0), CORE_D, FABRIC)
		local dr, dt = 2.9 * s, 1.3 * s
		local ln = 7.6 * s
		-- лепестки: наружный ряд почти в плоскости, внутренний сдвинут на
		-- полшага, короче и приподнят — так между лепестками нет просветов,
		-- а голова читается чашей, не плоским диском. Длина, шаг и наклон
		-- каждого чуть гуляют: ровный веер читается шестерёнкой
		for rank = 0, 1 do
			local n = many(22, 10)
			for k = 0, n - 1 do
				local a = (k + rank * 0.5) / n * math.pi * 2 + r:NextNumber(-0.03, 0.03)
				local l = ln * (1 - rank * 0.2) * r:NextNumber(0.93, 1.07)
				local w = 2.0 * s * (1 - rank * 0.1)
				local pitch = 5 + rank * 9 + r:NextNumber(-4, 4)
				local turn = face * CFrame.Angles(0, -a, 0)
				local lay = CFrame.new(0, 0.12 + rank * 0.42, -(dr * 0.6 + l * 0.5)) * CFrame.Angles(math.rad(pitch), 0, 0)
				local col = PET
				if rank == 0 then
					col = (k % 3 == 0) and PET_D or PET
				elseif k % 2 == 0 then
					col = PET_W
				end
				part(m, BALL, Vector3.new(w, 0.55, l), turn * lay, col, FABRIC)
				-- розовый налёт на кончиках наружных лепестков — то, что
				-- отличает живую ромашку от бумажной
				if rank == 0 and k % 4 == 1 then
					part(m, BALL, Vector3.new(w * 0.62, 0.35, l * 0.32),
						turn * lay * CFrame.new(0, -0.22, -l * 0.34), BLUSH, FABRIC)
				end
				if hi == LADY and rank == 0 and k == math.floor(n * 0.53) then
					ladyFrame, ladyLen, ladyS = turn * lay, l, s
				end
			end
		end
		-- купол сердцевины и цветки-точки на его поверхности по спирали;
		-- у края — ряд раскрывшихся, светлее и крупнее: сердцевина ромашки
		-- раскрывается снаружи внутрь
		part(m, BALL, Vector3.new(dr * 2, dt * 2, dr * 2), face * CFrame.new(0, 0.45 * s, 0), CORE, FABRIC)
		local nf = many(26, 10)
		for i = 1, nf do
			local t = i / nf
			local rad = 2.45 * s * math.sqrt(t)
			local a = i * 2.39996
			local y = 0.45 * s + dt * math.sqrt(math.max(0, 1 - (rad / dr) ^ 2)) - 0.16 * s
			local sz = 0.78 * s * r:NextNumber(0.85, 1.15)
			part(m, BALL, Vector3.new(sz, sz * 0.9, sz), face * CFrame.new(math.cos(a) * rad, y, math.sin(a) * rad),
				(i % 3 == 0) and CORE_L or CORE_D, FABRIC)
		end
		local nr = many(12, 6)
		for k = 1, nr do
			local a = (k / nr) * math.pi * 2 + 0.3 + r:NextNumber(-0.1, 0.1)
			part(m, BALL, Vector3.new(0.95 * s, 0.85 * s, 0.95 * s),
				face * CFrame.new(math.cos(a) * 2.75 * s, 0.85 * s, math.sin(a) * 2.75 * s), CORE_L, FABRIC)
		end
		if hi == 4 then
			-- над самым цветком, а не рядом: в стороне она читалась чужой
			butterflyAt = top + nrm * 3.4 + side * 0.8
		end
	end

	-- бутоны трёх возрастов: букет не раскрывается весь разом. Последний
	-- полураскрыт — наружные лепестки уже вышли из чашечки
	local budsAt = { { 0.8, 9, 14, 0.8 }, { 3.3, 8, 21, 1.0 }, { 5.1, 12, 12, 1.0 } }
	local buds = many(#budsAt, 2)
	for b = 1, buds do
		local yaw, reach, lift, s = budsAt[b][1], budsAt[b][2], budsAt[b][3], budsAt[b][4]
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local top = dir * reach + Vector3.new(0, lift, 0)
		tube(m, { dir * 1.0 + Vector3.new(0, G - 0.6, 0), dir * (reach * 0.45) + Vector3.new(0, lift * 0.5, 0), top },
			1.4, 1.0, STEMC, STEM_D, GRASS)
		local open = b == buds
		part(m, BALL, Vector3.new(3.4 * s, 3.6 * s, 3.4 * s), CFrame.new(top + Vector3.new(0, 0.8, 0)), open and PET_D or LEAF, GRASS)
		local ns = many(8, 5)
		for k = 1, ns do
			local a = (k / ns) * math.pi * 2 + b
			part(m, BALL, Vector3.new(1.3 * s, 0.6, 3.4 * s),
				CFrame.new(top + Vector3.new(math.cos(a) * 1.5 * s, 0.9, math.sin(a) * 1.5 * s))
					* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(open and 48 or 66), 0, 0),
				(k % 2 == 0) and LEAF_D or LEAF, GRASS)
		end
		if open then
			local nk = many(10, 5)
			for k = 1, nk do
				local a = (k / nk) * math.pi * 2 + 0.2
				part(m, BALL, Vector3.new(1.5, 0.5, 5.0),
					CFrame.new(top + Vector3.new(math.cos(a) * 1.6, 2.6, math.sin(a) * 1.6))
						* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(62), 0, 0), (k % 2 == 0) and PET or PET_W, FABRIC)
			end
			part(m, BALL, Vector3.new(2.6, 1.6, 2.6), CFrame.new(top + Vector3.new(0, 3.2, 0)), CORE, FABRIC)
		else
			part(m, BALL, Vector3.new(1.6 * s, 1.2 * s, 1.6 * s), CFrame.new(top + Vector3.new(0, 2.6 * s, 0)), LEAF_L, GRASS)
		end
	end

	-- божья коровка на нижнем лепестке передней головы: в раме лепестка
	-- (+Y — верх пластины, −Z — кончик), сидит на его верхней грани
	if ladyFrame then
		local lf = ladyFrame * CFrame.new(0, 0.28 + 0.5 * ladyS, -ladyLen * 0.06)
		part(m, BALL, Vector3.new(2.0 * ladyS, 1.1 * ladyS, 2.4 * ladyS), lf, RED, FABRIC)
		part(m, BALL, Vector3.new(1.0 * ladyS, 0.7 * ladyS, 0.9 * ladyS), lf * CFrame.new(0, -0.1, -1.25 * ladyS), INK, FABRIC)
		vein(m, (lf * CFrame.new(0, 0.5 * ladyS, 0.95 * ladyS)).Position,
			(lf * CFrame.new(0.02, 0.5 * ladyS, -0.75 * ladyS)).Position, 0.22, INK, FABRIC)
		local spots = { { 0.55, 0.42, -0.3 }, { -0.55, 0.42, -0.3 }, { 0.6, 0.35, 0.55 }, { -0.6, 0.35, 0.55 }, { 0.3, 0.5, 0.1 }, { -0.3, 0.5, 0.1 } }
		for i = 1, many(#spots, 4) do
			local sp = spots[i]
			part(m, BALL, Vector3.new(0.42 * ladyS, 0.3 * ladyS, 0.42 * ladyS),
				lf * CFrame.new(sp[1] * ladyS, sp[2] * ladyS, sp[3] * ladyS), INK, FABRIC)
		end
	end

	-- бабочка над самой высокой головой: тельце, крылья буквой V и усики.
	-- Крылья наклонены вверх на 38° — сложенные плашмя они видны ребром
	if butterflyAt then
		local bf = CFrame.new(butterflyAt) * CFrame.Angles(0, math.rad(35), math.rad(-8))
		part(m, BALL, Vector3.new(0.9, 0.9, 3.6), bf, INK, FABRIC)
		part(m, BALL, Vector3.new(1.0, 1.0, 1.0), bf * CFrame.new(0, 0.1, -2.0), INK, FABRIC)
		for s = -1, 1, 2 do
			local wing = bf * CFrame.Angles(0, 0, s * math.rad(38))
			part(m, BALL, Vector3.new(4.6, 0.28, 3.6), wing * CFrame.new(s * 2.4, 0.1, -0.6), WING, FABRIC)
			part(m, BALL, Vector3.new(3.4, 0.28, 2.9), wing * CFrame.new(s * 1.8, 0.05, 1.8), WING, FABRIC)
			part(m, BALL, Vector3.new(1.4, 0.34, 1.2), wing * CFrame.new(s * 3.3, 0.14, -1.0), WING_D, FABRIC)
			part(m, BALL, Vector3.new(1.0, 0.34, 0.8), wing * CFrame.new(s * 2.3, 0.14, 2.2), WING_D, FABRIC)
			limb(m, (bf * CFrame.new(0, 0.3, -2.2)).Position, (bf * CFrame.new(s * 1.0, 1.6, -3.5)).Position, 0.16, INK, FABRIC)
		end
	end
end
