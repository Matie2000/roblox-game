--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 1 · A · Cloud Puff · Common
-- Замысел (docs/sky-cosmos.md): куст из облачных клубков на тонких
-- стебельках, между ними капли.
--
-- Как собрано: розетка облачных листьев (округлая пластина с фестонами
-- по кромке — кромка облака, не ромашки) у земли, из неё одиннадцать
-- тонких стебельков разной высоты, на каждом облачный клубок
-- (Kit.cloudPuff, низ в лазурную тень — на белом полу стенда белое
-- облако без тени пропадало бы). Каждый клубок — маленькая тучка:
-- из-под него ДОЖДЬ — капли с хвостиком вверх висят на подбрюшье
-- и падают вниз со штрихом-следом, под самыми дождливыми лужицы
-- стекла у корней. Между стеблями и по бокам парят три свободных
-- облачка (облакам источник не нужен — они и есть небо), в воздухе
-- золотая пыль неоном: биом 9 светится золотом и лазурью. Всё тело
-- растения через Common.part (подъём цвета, CanCollide off), все
-- счётчики повторов — через Common.many, чтобы грядка (0.4) резала
-- честно, а силуэт — клубки на стеблях — оставался.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, mound = Common.part, Common.tube, Common.mound
local rib, ring, speck, tuft, many = Common.rib, Common.ring, Common.speck, Common.tuft, Common.many
local kernel, freckle = Common.kernel, Common.freckle
local C = Common.C
local BALL = Common.BALL
local GRASS, GLASS, NEON, PEBBLE = Common.GRASS, Common.GLASS, Common.NEON, Common.PEBBLE
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local cloudPuff, domeY = Kit.cloudPuff, Kit.domeY

local M = {}

-- Палитра: листва мятная с лазурной изнанкой (куст живёт над облаками,
-- а не на лугу), стебли бледные, капли — лазурное стекло.
local LEAF, LEAF_L, LEAF_U = C(122, 206, 128), C(160, 226, 150), C(150, 214, 206)
local RIB = C(104, 184, 126)
local STEM, STEM_D = C(150, 212, 128), C(112, 184, 104)
local DROP, DROP_L = C(176, 224, 255), C(236, 250, 255)
local GOLD, CLOUD, CREAM, ROSE = Kit.GOLD, Kit.CLOUD, Kit.CREAM, Kit.ROSE
local STONE, STONE_L = Kit.STONE, C(214, 214, 220)

-- КАПЛЯ ДОЖДЯ: стеклянный шарик, белёсое ядро и острый хвостик вверх.
-- Kit.dewDrop — круглая роса; у падающей капли есть верх, и без
-- хвостика она читается бусиной. Капли вертикальны всегда — рама
-- одна, мировая.
local function raindrop(m, at, r, tone)
	tone = tone or DROP
	local drop = part(m, BALL, V3(r * 2, r * 2, r * 2), CFrame.new(at), tone, GLASS)
	drop.Transparency = 0.22
	local core = part(m, BALL, V3(r * 1.0, r * 1.0, r * 1.0), CFrame.new(at + V3(0, -r * 0.1, 0)), DROP_L, SP)
	core.Transparency = 0.45
	local tail = part(m, BALL, V3(r * 0.9, r * 1.7, r * 0.9), CFrame.new(at + V3(0, r * 0.8, 0)), tone, GLASS)
	tail.Transparency = 0.22
	return drop
end

-- ЛУЖИЦА под дождливой тучкой: плоский стеклянный овал и светлое
-- пятно отражения на нём — без пятна лужа читалась серым блином.
local function puddle(m, at, rx, rz, rot)
	local p = part(m, BALL, V3(rx * 2, 0.26, rz * 2), CFrame.new(at) * CFrame.Angles(0, rot, 0), DROP, GLASS)
	p.Transparency = 0.28
	local q = part(m, BALL, V3(rx * 1.1, 0.2, rz * 0.9), CFrame.new(at + V3(rx * 0.15, 0.05, -rz * 0.1)) * CFrame.Angles(0, rot, 0), DROP_L, SP)
	q.Transparency = 0.55
end

-- ОБЛАЧНЫЙ ЛИСТ: пластина, изнанка, жилка и фестоны по кромке — кромка
-- у листа облачная (полукруглые лопасти вплотную), не ромашкина.
-- `cf` стоит у черешка, −Z смотрит к кончику, +Y — верх пластины.
local function cloudLeaf(m, cf, len, wid, top, under)
	part(m, BALL, V3(wid, 0.8, len), cf * CFrame.new(0, 0, -len * 0.5), top, GRASS)
	part(m, BALL, V3(wid * 0.74, 0.5, len * 0.88), cf * CFrame.new(0, -0.34, -len * 0.5), under, GRASS)
	local n = many(3, 2)
	for j = 1, n do
		local t = 0.22 + (j - 1) / n * 0.62
		for s = -1, 1, 2 do
			local lobe = wid * 0.42
			part(m, BALL, V3(lobe, 0.66, lobe * 1.1),
				cf * CFrame.new(s * wid * 0.44, 0.02, -len * t), top, GRASS)
		end
	end
	-- круглый кончик — облако, а не остриё
	part(m, BALL, V3(wid * 0.62, 0.66, wid * 0.5), cf * CFrame.new(0, 0.02, -len * 0.98), top, GRASS)
	-- жилка круглая и УТОПЛЕНА в пластину: блок `vein` на 0.42 над
	-- центром листа целиком торчал над ним и с тридцати студов читался
	-- тёмным бруском, положенным на лист
	rib(m, (cf * CFrame.new(0, 0.24, -len * 0.06)).Position, (cf * CFrame.new(0.04, 0.24, -len * 0.86)).Position, 0.4, RIB:Lerp(top, 0.3), GRASS)
end

function M.plant(m)
	local RX = 10
	-- земля сада ляжет на GroundY = 0.52·RX; всё, что ниже, тонет в грядке
	local G = RX * 0.52
	mound(m, RX, C(118, 190, 104), C(96, 166, 92), GRASS)
	ring(m, V3(0, domeY(RX, 8.2) - 0.5, 0), 8.2, 10, 1.7, { STONE_L, STONE, LEAF_U }, 9101, PEBBLE, 0.4, 0.6)

	local rng = Random.new(9102)

	-- розетка облачных листьев: стебли растут из листвы, а не из голой
	-- насыпи; листья чуть выше отметки земли и с подъёмом к кончику
	local rosette = many(12, 6)
	for k = 0, rosette - 1 do
		local yaw = (k / rosette) * math.pi * 2 + rng:NextNumber(-0.16, 0.16)
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local len = rng:NextNumber(7.5, 10)
		local base = dir * 1.4 + V3(0, G + 0.5, 0)
		local tip = base + dir * len + V3(0, 1.4 + rng:NextNumber(0, 1.4), 0)
		cloudLeaf(m, CFrame.lookAt(base, tip) * CFrame.Angles(0, 0, rng:NextNumber(-0.25, 0.25)),
			len, rng:NextNumber(3.2, 4.2), (k % 2 == 0) and LEAF or LEAF_L, LEAF_U)
	end
	-- пучки травы между листьями
	for k = 1, many(5, 2) do
		local a = k * 1.25 + 0.4
		local at = V3(math.cos(a) * 5.2, G + 0.2, math.sin(a) * 5.2)
		tuft(m, at, V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), 5, 2.8, 0.3, 0.7, { LEAF_L, LEAF }, 9110 + k, GRASS)
	end

	-- СТЕБЛИ С ТУЧКАМИ. Раскладка по золотому углу: в центре выше,
	-- к краю ниже, наклон наружу — куст читается фонтаном, не щёткой.
	-- Под каждым клубком свой дождь: капли на подбрюшье, капли в
	-- полёте со следом, у самых крупных — лужа внизу.
	local stems = many(13, 7)
	local puddles = {}
	for i = 1, stems do
		local a = i * 2.39996 + 0.7
		local rr = 0.8 + 4.2 * math.sqrt((i - 0.5) / stems)
		local dir = V3(math.cos(a), 0, math.sin(a))
		local side = V3(-dir.Z, 0, dir.X)
		-- высоты гуляют широко: при разбросе ±1.6 клубки ложились одним
		-- ярусом и сливались в крону
		local h = 20 - 8 * (rr / 5) + rng:NextNumber(-2.8, 2.8)
		local lean = 1.6 + 0.3 * h
		local base = dir * rr + V3(0, G - 0.4, 0)
		local top = base + dir * lean + V3(0, h, 0)
		local wob = side * rng:NextNumber(-1.4, 1.4)
		local pts = {
			base,
			base + dir * (lean * 0.25) + V3(0, h * 0.36, 0) + wob,
			base + dir * (lean * 0.7) + V3(0, h * 0.72, 0) - wob * 0.5,
			top,
		}
		-- стебельки ТОНКИЕ: при 0.9 они читались бамбуком с коленцами
		tube(m, pts, 0.62, 0.36, STEM, STEM_D, GRASS)
		-- пара листочков на стебле, вбок и вверх
		for l = 0, many(2, 1) - 1 do
			local at = pts[1 + l]:Lerp(pts[2 + l], 0.55)
			local sg = (l % 2 == 0) and 1 or -1
			local d = (dir * 0.4 + side * sg * 0.85 + V3(0, 0.6, 0)).Unit
			part(m, BALL, V3(1.4, 0.5, 3.0), CFrame.lookAt(at + d * 1.5, at + d * 4), (l == 0) and LEAF_L or LEAF, GRASS)
			part(m, BALL, V3(0.9, 0.44, 0.9), CFrame.new(at + d * 3.0), LEAF_L, GRASS)
		end

		-- тучка: радиус растёт с высотой стебля, стебель входит снизу.
		-- Клубки МЕЛКИЕ (1.7–2.4): при 2.6–3.5 соседние срастались
		-- в одну крону, и куст читался облачным деревом
		local r = 1.35 + 0.045 * h + rng:NextNumber(-0.12, 0.12)
		local at = top + V3(0, r * 0.5, 0)
		local tone = CLOUD
		if i % 4 == 1 then
			tone = CLOUD:Lerp(ROSE, 0.22)
		elseif i % 4 == 3 then
			tone = CLOUD:Lerp(CREAM, 0.35)
		end
		cloudPuff(m, at, r, tone, 9200 + i)
		-- ещё две лопасти назад и вбок: клубок Kit-а круглый в плане,
		-- тучка вытянута по ветру
		part(m, BALL, V3(r * 1.1, r * 0.8, r * 0.9), CFrame.new(at + side * (r * 0.75) + V3(0, r * 0.05, 0)), tone, SP)
		part(m, BALL, V3(r * 0.8, r * 0.6, r * 0.7), CFrame.new(at - side * (r * 0.7) - dir * (r * 0.2) + V3(0, -r * 0.1, 0)), tone:Lerp(Kit.CLOUD_D, 0.25), SP)

		-- ДОЖДЬ. Капли под подбрюшьем висят (хвостик в тучке), две-три
		-- падают ниже со штрихом-следом. Радиус капли от тучки
		local under = at.Y - r * 0.55
		local drops = many(3, 2)
		for d = 1, drops do
			local da = a + d * 2.1 + 0.4
			local dr = r * rng:NextNumber(0.25, 0.6)
			local dx, dz = math.cos(da) * dr, math.sin(da) * dr * 0.8
			local rad = 0.34 + r * 0.07
			-- висящая: макушка хвостика в облаке
			raindrop(m, V3(at.X + dx, under - rad * 0.4, at.Z + dz), rad)
			-- падающая: ниже на 2–4 радиуса тучки, штрих следа над ней
			if d <= 2 then
				local fy = under - r * rng:NextNumber(1.4, 2.6) - d * 0.8
				local fat = V3(at.X + dx * 1.15, fy, at.Z + dz * 1.15)
				raindrop(m, fat, rad * 0.9)
				local streak = part(m, BALL, V3(rad * 0.5, rad * 3.2, rad * 0.5), CFrame.new(fat + V3(0, rad * 2.6, 0)), DROP_L, GLASS)
				streak.Transparency = 0.62
			end
		end
		if r > 2.05 and #puddles < 3 then
			puddles[#puddles + 1] = { top.X * 0.8, top.Z * 0.8, r }
		end
	end
	-- лужи под самыми дождливыми тучками, на отметке земли
	for k, p in ipairs(puddles) do
		puddle(m, V3(p[1], G + 0.1, p[2]), 1.3 + p[3] * 0.32, 1.0 + p[3] * 0.26, k * 1.1)
	end

	-- СВОБОДНЫЕ ОБЛАЧКА по бокам: маленькие, ниже верхних тучек,
	-- чуть в стороне от куста — у облака источник не нужен
	local free = many(3, 2)
	for i = 1, free do
		local a = i * 2.05 + 1.1
		local d = 8.5 + i * 0.8
		local fr = 1.15 + 0.15 * (i % 2)
		local at = V3(math.cos(a) * d, G + 5.5 + i * 3.2, math.sin(a) * d)
		cloudPuff(m, at, fr, (i == 2) and CLOUD:Lerp(ROSE, 0.15) or CLOUD, 9300 + i)
		-- капелька и под ним
		raindrop(m, at + V3(0, -fr * 1.1, 0), 0.34)
	end

	-- золотая пыль в воздухе над кустом и роса на листьях
	speck(m, V3(0, 15, 0), 11, 8, 20, 0.42, { GOLD, C(255, 236, 170) }, 9401, NEON)
	speck(m, V3(0, 9, 0), 12, 4, 10, 0.5, { DROP_L, DROP }, 9402, GLASS)
	for k = 1, many(8, 4) do
		local a = k * 0.83 + 0.2
		local d = 4.2 + (k % 3) * 1.6
		Kit.dewDrop(m, V3(math.cos(a) * d, G + 1.05 + (k % 2) * 0.5, math.sin(a) * d), 0.42)
	end
end

-- СЕМЕЧКО: облачное яйцо — кремовая скорлупа в лазурный крап (яйцо
-- дрозда) лежит в облачной колыбели, из макушки уже выбился первый
-- облачный клубок на стебельке, с колыбели капает. Гладкий язык:
-- зерно, шов, крап, ничего ступенчатого. 15–18 студов в высоту.
function M.seed(m)
	local SHELL, SHELL_D, SHELL_L = C(250, 244, 226), C(222, 212, 190), C(255, 252, 244)
	local SPECKLE, SPECKLE_D = C(150, 196, 236), C(112, 160, 214)
	-- колыбель: облачный клубок, чуть шире яйца, лежит на земле
	-- колыбель шире яйца: при радиусе 4 её лопасти прятались внутри
	-- скорлупы, и облако читалось стопкой двух тарелок
	local cradle = V3(0, 1.9, 0)
	cloudPuff(m, cradle, 5.3, CLOUD, 9501)
	-- яйцо стоит тупым концом вниз, чуть завалено, низ утоплен в облако
	local base = CFrame.new(0.3, 7.0, 0) * CFrame.Angles(math.rad(6), math.rad(18), math.rad(-9))
	kernel(m, base, 4.6, 5.8, 4.4, SHELL, SHELL_D, SHELL_L, SP)
	part(m, BALL, V3(7.2, 6.4, 6.8), base * CFrame.new(0, 2.4, 0), SHELL, SP)
	-- блика на макушке нет: шар 4.0×3.6 на 5.2 торчал над скорлупой
	-- на студ, и яйцо читалось снеговиком с головой; блик даёт kernel
	-- шва нет: цепочка блоков `seam` на белой скорлупе читалась
	-- лесенкой. Крап мелкий и частый: крупный (0.9) — синие кляксы
	freckle(m, base, 4.6, 5.8, 4.4, 44, 0.42, { SPECKLE, SPECKLE_D, SHELL_D }, 9502, SP, { -0.5, 0.85 })
	-- трещинка у макушки, из неё росток; макушка скорлупы на 5.8,
	-- трещина и ножка ростка сидят В ней, а не над ней
	local topP = (base * CFrame.new(0, 5.5, 0)).Position
	part(m, BALL, V3(1.6, 0.9, 1.4), base * CFrame.new(0.2, 5.65, 0), SHELL_D, SP)
	local p1 = topP + V3(0.5, 1.0, -0.3)
	local p2 = p1 + V3(0.4, 1.1, -0.5)
	local p3 = p2 + V3(-0.2, 0.9, -0.2)
	tube(m, { topP, p1, p2, p3 }, 0.48, 0.3, STEM, STEM_D, GRASS)
	part(m, BALL, V3(1.0, 0.4, 2.0), CFrame.lookAt(p1 + V3(0.7, 0.3, 0.2), p1 + V3(2.2, 0.9, 0.6)), LEAF_L, GRASS)
	cloudPuff(m, p3 + V3(0, 0.8, 0), 1.35, CLOUD, 9503)
	raindrop(m, p3 + V3(0.8, -0.5, 0.4), 0.32)
	-- с колыбели капает: две капли на кромке и одна упавшая рядом
	raindrop(m, V3(4.6, 0.9, 1.8), 0.4)
	raindrop(m, V3(-3.4, 1.0, -2.6), 0.36)
	puddle(m, V3(5.6, 0.16, 3.6), 1.3, 1.0, 0.5)
	-- пух-искры золотой пыли, как у растения
	speck(m, V3(0, 9, 0), 6, 4, 6, 0.36, { GOLD, C(255, 236, 170) }, 9504, NEON)
	-- пёрышко, прилипшее к скорлупе
	-- пёрышко на правом плече, видно и с −Z, и с +Z
	Kit.feather(m, (base * CFrame.new(3.6, 1.2, 1.6)).Position, V3(0.7, 0.55, 0.45), 6.4, 2.6)
end

return M
