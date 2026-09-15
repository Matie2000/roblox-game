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

-- StrawberryBush — растение луга. Строит в модель m; см. Kit и Common.
--
-- Пересобран с нуля (сентябрь 2026, владелец: «клубника очень сломана»).
-- Прежняя версия — плоская куча зелёных палок на земле и полусферы ягод
-- под ней. Теперь это куст: крона в центре насыпи, из неё веером черешки
-- под 20–40° к вертикали, на каждом ТРОЙЧАТЫЙ лист (три обратнояйцевидных
-- листочка с зубчатой кромкой), ягоды ВИСЯТ на дугах снаружи листвы —
-- это первое, что читается, — цветки на своих ножках над куполом, усы
-- ползут по земле к дочерним розеткам. Всё в раме куста: Y вверх,
-- радиус от оси; земля вне видимой шайбы насыпи — плоскость GROUND.
return function(m)
	local LEAF, LEAF_L, LEAF_D = C(66, 140, 58), C(98, 172, 76), C(46, 106, 52)
	local RIB, TOOTH = C(108, 170, 90), C(42, 98, 48)
	local STEMC, STEM_D = C(112, 162, 78), C(88, 138, 66)
	local RUNNER, RUNNER_L = C(178, 74, 62), C(202, 112, 84)
	local CROWN, STIPULE = C(138, 90, 68), C(186, 108, 92)
	local BERRY, BERRY_L, BERRY_D = C(216, 40, 48), C(230, 72, 66), C(172, 22, 36)
	local SHEEN, SEEDC = C(250, 138, 124), C(238, 206, 118)
	local UNRIPE, UNRIPE_L, UNRIPE_D, UNRIPE_S = C(230, 226, 184), C(240, 238, 206), C(196, 204, 148), C(140, 132, 80)
	local SEPAL, SEPAL_L = C(94, 160, 72), C(130, 192, 94)
	local PET, PET_D = C(252, 250, 246), C(232, 234, 238)
	local CORE, CORE_D, CORE_L = C(250, 214, 88), C(226, 172, 50), C(254, 236, 150)
	local MOSS, STONE = C(96, 158, 70), C(146, 144, 136)

	local RX = 11
	-- плоскость земли: насыпь тонет, снаружи видимой шайбы всё стоит на ней
	local GROUND = RX * (0.57 - Common.PAD)
	local CROWN_Y = 6.9
	local function groundAt(rr)
		return math.max(domeY(RX, rr), GROUND)
	end
	local r = Random.new(1310)

	mound(m, RX, C(98, 74, 54), C(80, 60, 44), GRASS)
	ring(m, Vector3.new(0, GROUND, 0), 8.6, 8, 1.6, { MOSS, STONE, LEAF_D }, 1302, PEBBLE, 0.4, 0.6)
	speck(m, Vector3.new(0, 27, 0), 12, 4, 8, 0.6, { PET, CORE_L, LEAF_L }, 1303)

	----------------------------------------------------------------
	-- Кирпичики
	----------------------------------------------------------------

	-- Черешок: выходит из кроны круче своей хорды и к листу отваливается
	-- наружу — дуга под весом листа. Отдаёт узел и направление.
	local function petiole(a, theta, len, d0, d1)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = Vector3.new(dir.X * 0.9, CROWN_Y, dir.Z * 0.9)
		local pts = { p }
		local segs = 3
		for i = 1, segs do
			local th = theta + math.rad(-12 + 24 * (i - 0.5) / segs)
			p = p + (dir * math.sin(th) + Vector3.new(0, math.cos(th), 0)) * (len / segs)
			pts[#pts + 1] = p
		end
		tube(m, pts, d0, d1, STEMC, STEM_D, GRASS)
		return p, dir
	end

	-- Листочек тройчатого листа. Рама смотрит своим −Z в кончик. Пластина
	-- из двух эллипсоидов: задний уже, передний шире и круглее — так листочек
	-- ОБРАТНОЯЙЦЕВИДНЫЙ, самое широкое место ближе к кончику, как у клубники.
	-- Зубчики стоят на самой кромке объединения двух эллипсов (rim), а не
	-- на числе, — иначе они плавают рядом с листом.
	local function leaflet(face, len, wid, top, under, small)
		part(m, BALL, Vector3.new(wid * 0.85, 0.9, len * 0.9), face * CFrame.new(0, 0, len * 0.05), top, GRASS)
		part(m, BALL, Vector3.new(wid, 0.85, len * 0.7), face * CFrame.new(0, 0.02, -len * 0.15), top, GRASS)
		part(m, BALL, Vector3.new(wid * 0.86, 0.6, len * 0.86), face * CFrame.new(0, -0.38, -len * 0.05), under, GRASS)
		vein(m, (face * CFrame.new(0, 0.48, len * 0.47)).Position,
			(face * CFrame.new(0.04, 0.5, -len * 0.44)).Position, small and 0.28 or 0.36, RIB)
		if small then return end
		local function rim(zz)
			local function e(w, l, zc)
				local u = (zz - zc) / (l * 0.5)
				return u * u < 1 and w * 0.5 * math.sqrt(1 - u * u) or 0
			end
			return math.max(e(wid * 0.85, len * 0.9, len * 0.05), e(wid, len * 0.7, -len * 0.15))
		end
		local nv = many(3, 2)
		for i = 1, nv do
			local s = (i % 2 == 0) and 1 or -1
			local z0 = len * (0.2 - (i - 0.5) / nv * 0.5)
			vein(m, (face * CFrame.new(0, 0.5, z0)).Position,
				(face * CFrame.new(s * rim(z0 - len * 0.18) * 0.9, 0.5, z0 - len * 0.18)).Position, 0.24, RIB)
		end
		local nt = many(3, 2)
		for j = 1, nt do
			local t = (j - 0.5) / nt
			local zz = len * (0.14 - 0.56 * t)
			local xr = rim(zz)
			for s = -1, 1, 2 do
				part(m, BALL, Vector3.new(1.1, 0.55, 1.4),
					face * CFrame.new(s * (xr + 0.15), 0.04, zz) * CFrame.Angles(0, s * 0.5, 0), TOOTH, GRASS)
			end
		end
	end

	-- Тройчатый лист на узле черешка: три листочка на коротких черешочках,
	-- средний продолжает черешок, боковые под ±54°, чуть приподняты
	-- к середине (чаша). droop — насколько кончики опущены (минус — вверх).
	local function trifoliate(hub, a, len, wid, top, under, droop, cup, small)
		part(m, BALL, Vector3.new(1.5, 1.2, 1.5), CFrame.new(hub), STEM_D, GRASS)
		for l = -1, 1 do
			local ly = a + l * 1.02
			local ldir = Vector3.new(math.cos(ly), 0, math.sin(ly))
			local ll = (l == 0) and len or len * 0.92
			local ww = (l == 0) and wid or wid * 0.94
			local stalkTo = hub + ldir * 1.4 + Vector3.new(0, -0.1, 0)
			limb(m, hub, stalkTo, 0.55, STEM_D, GRASS)
			local at = stalkTo + ldir * (ll * 0.47) + Vector3.new(0, -droop * ll * 0.5, 0)
			local face = CFrame.lookAt(at, at + ldir * 4 + Vector3.new(0, -droop * 4, 0))
				* CFrame.Angles(0, 0, math.rad(cup * l))
			leaflet(face, ll, ww, top, under, small)
		end
	end

	-- Цветок одной рамой: нормаль — локальный +Y, наклонён к dir на pitch
	-- (`Angles(0, π/2 − yaw, 0) * Angles(pitch, 0, 0)`, правило проекта).
	-- Пять лепестков в локальной XZ, зелёные чашелистики между ними видны
	-- из-под венчика, жёлтая сердцевина и тычинки — без них это бумажный диск.
	local function flower(at, yaw, pitch, s)
		local face = CFrame.new(at) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local np = many(5, 5)
		for p = 1, np do
			local pa = (p / np) * math.pi * 2
			part(m, BALL, Vector3.new(2.7 * s, 0.6, 3.1 * s),
				face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -1.75 * s) * CFrame.Angles(math.rad(9), 0, 0),
				(p % 2 == 0) and PET or PET_D, FABRIC)
		end
		local ns = many(5, 3)
		for p = 1, ns do
			local pa = (p / ns) * math.pi * 2 + math.pi / ns
			part(m, BALL, Vector3.new(1.1 * s, 0.4, 2.6 * s),
				face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -0.35, -1.9 * s) * CFrame.Angles(math.rad(-6), 0, 0),
				SEPAL, GRASS)
		end
		part(m, BALL, Vector3.new(2.0 * s, 1.0 * s, 2.0 * s), face * CFrame.new(0, 0.35 * s, 0), CORE, FABRIC)
		local nst = many(6, 3)
		for p = 1, nst do
			local pa = (p / nst) * math.pi * 2 + 0.4
			part(m, BALL, Vector3.new(0.6 * s, 0.6 * s, 0.6 * s),
				face * CFrame.new(math.cos(pa) * 1.25 * s, 0.75 * s, math.sin(pa) * 1.25 * s),
				(p % 2 == 0) and CORE_D or CORE_L, FABRIC)
		end
	end

	-- Ягода в своей раме bf: +Y к плодоножке, −Y к носику, +Z наружу от
	-- куста (туда смотрит блик). Конус — стопка эллипсоидов по профилю
	-- r(t) = R·(1 − t^1.6)^0.55: широкое плечо, тупой носик. Семянки
	-- сидят НА силуэте стопки (sil), а не на своём числе; воротник
	-- чашелистиков в два ряда, кончики наружного опущены на плечо.
	local function berry(top, a, tilt, s, tones, seedCol)
		local bf = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(-tilt, 0, 0)
		local H, R = 6.2 * s, 3.0 * s
		-- четыре эллипсоида ОДНОГО тона с большим перехлёстом: пять слоёв
		-- в три тона читались ульем — кольца по телу. Ниже плеча тон тёмный
		-- одной внутренней линзой, а не ярусом
		local layers = {
			{ t = 0.34, r = 1.0, h = 0.52 }, { t = 0.6, r = 0.8, h = 0.42 },
			{ t = 0.8, r = 0.55, h = 0.32 }, { t = 0.95, r = 0.3, h = 0.2 },
		}
		for _, l in ipairs(layers) do
			l.d, l.r, l.h = H * l.t, R * l.r, H * l.h
			part(m, BALL, Vector3.new(l.r * 2, l.h * 2, l.r * 2), bf * CFrame.new(0, -l.d, 0), tones[2])
		end
		part(m, BALL, Vector3.new(R * 1.7, H * 0.8, R * 1.7), bf * CFrame.new(0, -H * 0.42, -R * 0.2), tones[3])
		part(m, BALL, Vector3.new(R * 1.5, H * 0.34, R * 1.5), bf * CFrame.new(0, -H * 0.12, 0), tones[1])
		local function sil(d)
			local best = 0
			for _, l in ipairs(layers) do
				local u = (d - l.d) / l.h
				if u * u < 1 then best = math.max(best, l.r * math.sqrt(1 - u * u)) end
			end
			return best
		end
		-- блик на верхнем плече, снаружи, чуть сбоку — свет справа сверху
		part(m, BALL, Vector3.new(1.1 * s, 2.3 * s, 0.7 * s),
			bf * CFrame.new(0.35 * s, -1.7 * s, sil(1.7 * s) * 0.9) * CFrame.Angles(0, 0, math.rad(-8)), tones[4])
		local na = many(18, 9)
		for j = 0, na - 1 do
			local d = H * (0.14 + 0.74 * ((j % 4) + 0.5) / 4) + (j % 3) * 0.12 * s
			local phi = j * 2.399 + (j % 4) * 0.35
			local rr = sil(d) * 0.98
			local wp = bf:PointToWorldSpace(Vector3.new(math.cos(phi) * rr, -d, math.sin(phi) * rr))
			local nrm = bf:VectorToWorldSpace(Vector3.new(math.cos(phi), -0.4, math.sin(phi)))
			part(m, BALL, Vector3.new(0.5 * s, 0.42 * s, 0.3 * s), CFrame.lookAt(wp, wp + nrm), seedCol, FABRIC)
		end
		part(m, BALL, Vector3.new(1.4 * s, 0.9 * s, 1.4 * s), bf * CFrame.new(0, 0.1 * s, 0), SEPAL_L, GRASS)
		local ns = many(7, 4)
		for i = 1, ns do
			local phi = (i / ns) * math.pi * 2 + 0.3
			part(m, BALL, Vector3.new(1.25 * s, 0.45, 3.6 * s),
				bf * CFrame.Angles(0, -phi, 0) * CFrame.new(0, -0.1 * s, -1.9 * s) * CFrame.Angles(math.rad(-22), 0, 0),
				(i % 2 == 0) and SEPAL or SEPAL_L, GRASS)
		end
		local ni = many(5, 3)
		for i = 1, ni do
			local phi = (i / ni) * math.pi * 2 + 0.9
			part(m, BALL, Vector3.new(0.9 * s, 0.4, 2.4 * s),
				bf * CFrame.Angles(0, -phi, 0) * CFrame.new(0, 0.15 * s, -1.25 * s) * CFrame.Angles(math.rad(14), 0, 0),
				SEPAL_L, GRASS)
		end
	end

	----------------------------------------------------------------
	-- Крона
	----------------------------------------------------------------
	part(m, BALL, Vector3.new(3.6, 2.8, 3.6), CFrame.new(0, 6.6, 0), CROWN, WOOD)
	-- прилистники: бурые чешуйки веером вокруг кроны
	local nst = many(7, 4)
	for i = 1, nst do
		local a = (i / nst) * math.pi * 2 + 0.4
		part(m, BALL, Vector3.new(1.1, 0.5, 2.8),
			CFrame.new(math.cos(a) * 1.6, 7.0, math.sin(a) * 1.6) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(55), 0, 0),
			STIPULE, GRASS)
	end

	----------------------------------------------------------------
	-- Листья: три яруса черешков — наружный положе и короче, внутренний
	-- круче и длиннее, так купол выходит куполом, а не блином. Два молодых
	-- листа в центре, ещё сложенные, кончиками вверх — закрывают середину.
	----------------------------------------------------------------
	local nl = many(12, 7)
	for k = 0, nl - 1 do
		local a = (k / nl) * math.pi * 2 + 0.25 + r:NextNumber(-0.12, 0.12)
		local tier = k % 3
		local theta = ({ 40, 30, 20 })[tier + 1] + r:NextNumber(-4, 4)
		local len = ({ 15, 16.5, 18 })[tier + 1] + r:NextNumber(-1, 1)
		local hub = petiole(a, math.rad(theta), len, 1.25, 0.85)
		trifoliate(hub, a, 7.0, 5.2, (k % 2 == 0) and LEAF or LEAF_L, LEAF_D, 0.26 + tier * 0.06, 10)
	end
	local ny = many(2, 2)
	for k = 0, ny - 1 do
		local a = (k / ny) * math.pi * 2 + 0.9
		local hub = petiole(a, math.rad(12 + k * 5), 10.5 + k, 1.0, 0.7)
		trifoliate(hub, a, 4.8, 3.5, LEAF_L, LEAF_D, -0.45, 14)
	end

	----------------------------------------------------------------
	-- Ягоды: плодоножка выходит из кроны, поднимается под листвой, выгибается
	-- над кромкой и повисает снаружи — ягода висит за листьями, носиком
	-- к земле, и почти касается её. Две-три неспелые выше и ближе к кромке.
	----------------------------------------------------------------
	local nb = many(8, 5)
	for k = 0, nb - 1 do
		local a = (k / nb) * math.pi * 2 + 0.55 + r:NextNumber(-0.15, 0.15)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local reach = 18 + r:NextNumber(-1.0, 1.2)
		local s = 0.92 + r:NextNumber(-0.05, 0.1)
		local top = dir * reach + Vector3.new(0, GROUND + 6.9 * s + r:NextNumber(0, 0.8), 0)
		local rise = 15 + r:NextNumber(-1, 1)
		tube(m, {
			dir * 1.1 + Vector3.new(0, CROWN_Y + 0.3, 0),
			dir * (reach * 0.3) + Vector3.new(0, rise * 0.85, 0),
			dir * (reach * 0.62) + Vector3.new(0, rise, 0),
			dir * (reach * 0.88) + Vector3.new(0, rise - 1.4, 0),
			top + Vector3.new(0, 0.5, 0),
		}, 1.05, 0.75, STEMC, STEM_D, GRASS)
		berry(top, a, math.rad(r:NextNumber(6, 20)), s, { BERRY_L, BERRY, BERRY_D, SHEEN }, SEEDC)
	end
	local nu = many(3, 2)
	for k = 0, nu - 1 do
		local a = (k / nu) * math.pi * 2 + 1.35 + r:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local reach = 15 + k * 0.8
		local top = dir * reach + Vector3.new(0, 15.5 + k * 0.8, 0)
		tube(m, {
			dir * 1.1 + Vector3.new(0, CROWN_Y + 0.3, 0),
			dir * (reach * 0.35) + Vector3.new(0, 14, 0),
			dir * (reach * 0.75) + Vector3.new(0, 17.2, 0),
			top + Vector3.new(0, 0.5, 0),
		}, 0.95, 0.7, STEMC, STEM_D, GRASS)
		berry(top, a, math.rad(10 + k * 6), 0.74, { UNRIPE_L, UNRIPE, UNRIPE_D, UNRIPE_L }, UNRIPE_S)
	end

	----------------------------------------------------------------
	-- Цветки: на своих ножках сквозь листву, головки над куполом,
	-- наклонены наружу к зрителю на 28°; у каждого второго рядом бутон.
	----------------------------------------------------------------
	local nf = many(5, 3)
	for k = 0, nf - 1 do
		local a = (k / nf) * math.pi * 2 + 1.0 + r:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local reach = 5 + (k % 3) * 2.5
		local top = dir * reach + Vector3.new(0, 25.5 + (k % 2) * 2.2, 0)
		local pitch = math.rad(28)
		local normal = dir * math.sin(pitch) + Vector3.new(0, math.cos(pitch), 0)
		local knee = dir * (reach * 0.8) + Vector3.new(0, top.Y - 5, 0)
		tube(m, {
			dir * 1.0 + Vector3.new(0, CROWN_Y, 0),
			dir * (reach * 0.3) + Vector3.new(0, 13, 0),
			knee,
			top - normal * 0.8,
		}, 1.0, 0.7, STEMC, STEM_D, GRASS)
		flower(top, a, pitch, 1.0)
		if k % 2 == 1 then
			local bud = knee + dir * 2.6 + Vector3.new(0, 1.2, 0)
			tube(m, { knee, bud - Vector3.new(0, 0.9, 0) }, 0.7, 0.55, STEM_D, STEMC, GRASS)
			part(m, BALL, Vector3.new(1.3, 1.0, 1.3), CFrame.new(bud - Vector3.new(0, 0.7, 0)), SEPAL, GRASS)
			part(m, BALL, Vector3.new(1.6, 2.0, 1.6), CFrame.new(bud), PET_D, FABRIC)
		end
	end

	----------------------------------------------------------------
	-- Усы: красноватые плети из кроны по земле, чуть виляют, к концу
	-- дочерняя розетка — узелок и три листочка. Так куст читается живым
	-- и расползающимся, а не расставленным по кругу.
	----------------------------------------------------------------
	local nr = many(3, 2)
	for k = 0, nr - 1 do
		local a = (k / nr) * math.pi * 2 + 2.1 + r:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local reach = 14 + k * 1.2
		local pts = {}
		local nn = 6
		for i = 0, nn do
			local t = i / nn
			local rr = 1.2 + (reach - 1.2) * t
			local wob = (t > 0.1) and math.sin(t * math.pi * 2.2 + k) * 1.4 or 0
			local y = groundAt(rr) + 0.35 + math.sin(t * math.pi) * 0.35
			pts[i + 1] = dir * rr + side * wob + Vector3.new(0, y, 0)
		end
		tube(m, pts, 0.75, 0.55, RUNNER, RUNNER_L)
		local endAt = pts[#pts]
		part(m, BALL, Vector3.new(1.6, 1.2, 1.6), CFrame.new(endAt), RUNNER, GRASS)
		local nlf = many(3, 3)
		for l = 1, nlf do
			local la = a + (l - 2) * 1.1 + 0.3
			local ldir = Vector3.new(math.cos(la), 0, math.sin(la))
			local hub = endAt + ldir * 1.2 + Vector3.new(0, 1.6, 0)
			limb(m, endAt, hub, 0.45, STEM_D, GRASS)
			local at = hub + ldir * 1.9 + Vector3.new(0, 0.7, 0)
			leaflet(CFrame.lookAt(at, at + ldir * 3 + Vector3.new(0, 1.0, 0)), 3.8, 2.8, LEAF_L, LEAF_D, true)
		end
	end
end
