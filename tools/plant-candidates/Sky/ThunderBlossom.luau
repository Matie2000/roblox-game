--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 6 · A · Thunder Blossom · Rare
-- Замысел (docs/sky-cosmos.md): цветок в форме тучки, из бутона
-- искры-молнии.
--
-- Что видно с тридцати студов: на тёмном бирюзовом стебле с зубчатыми
-- листьями раскрыта ГРОЗОВАЯ ТУЧКА — цветок из лавандово-серых
-- облачных долей в два ряда, тёмное подбрюшье, а в середине тёмный
-- бутон-ядро, из которого во все стороны бьют МОЛНИИ: ломаные неоновые
-- трубки с ветвлением, бело-лазурные, и рой искр над ними; ядро
-- светится сквозь трещину. Из-под тучки идёт ДОЖДЬ — стеклянные капли
-- висят под долями и падают вниз, под цветком лужи. Голова лицом
-- к зрителю (+Z: на стенде смотрят со стороны бо́льшего Z), вторая
-- тучка поменьше повёрнута влево, два грозовых бутона с искрой на
-- макушке. Парящее — два клочка тучи рядом с головой (оторвались
-- от неё) и искры в воздухе. Лампы нет: Rare, свет только материалом.
--
-- Все счётчики через Common.many: на грядке (0.4) долей шесть вместо
-- одиннадцати и молний пять вместо десяти, но тучка с молниями
-- остаётся тучкой с молниями.
--
-- Семечко — грозовое яйцо: тёмный облачный клубок-яйцо в лужице,
-- по нему неоновая трещина-молния, из-под приподнятой макушки светит
-- лазурное ядро, две искры уже выбились наружу.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, mound = Common.part, Common.tube, Common.mound
local arc, blade, rib, ring, speck, tuft, many = Common.arc, Common.blade, Common.rib, Common.ring, Common.speck, Common.tuft, Common.many
local C = Common.C
local V3 = Vector3.new
local BALL = Common.BALL
local GRASS, GLASS, NEON, PEBBLE = Common.GRASS, Common.GLASS, Common.NEON, Common.PEBBLE
local SP = Enum.Material.SmoothPlastic

local M = {}

-- Палитра: туча лавандово-серая, светлее сверху и тёмная снизу;
-- молнии белые с лазурью, ядро — глубокая лазурь (светлый неон
-- выбеливается в белый шар); стебель и листья тёмно-бирюзовые
-- с лавандовой изнанкой — растение грозы, не луга.
-- насыщенность тучи ниже 0.12: подъём цвета в Common.part почти-серое
-- не трогает, а лавандовая (158,164,198) поднималась в барвинок
local STORM, STORM_L, STORM_D, STORM_U = C(170, 172, 192), C(216, 216, 230), C(118, 118, 140), C(100, 100, 118)
local BOLT, BOLT_A, CORE = C(236, 246, 255), Kit.AZURE, C(96, 150, 255)
local STEM, STEM_D = C(92, 148, 132), C(66, 114, 106)
local LEAF, LEAF_L, LEAF_U, VEIN = C(108, 170, 150), C(142, 198, 176), Kit.LAVENDER, C(150, 204, 240)
local DROP, DROP_L = C(176, 224, 255), C(236, 250, 255)
local STONE, STONE_L = Kit.STONE, C(214, 214, 220)

-- МОЛНИЯ: ломаная неоновая трубка от `from` вдоль `dir` на `len`,
-- звенья прыгают вбок всё меньше к острию, толщина сходит к нулю;
-- цвета звеньев чередуются — бело-лазурное мерцание. С `depth` > 0
-- из середины уходит ветка покороче. Возвращает точку острия.
local function bolt(m, from, dir, len, w, rng, depth)
	local d = dir.Unit
	local side = (math.abs(d.Y) < 0.9) and d:Cross(V3(0, 1, 0)).Unit or d:Cross(V3(1, 0, 0)).Unit
	local up2 = d:Cross(side).Unit
	local n = 4
	local pts = { from }
	local a = rng:NextNumber(0, math.pi * 2)
	for i = 1, n do
		local t = i / n
		local jit = (1 - t) * w * 1.9 + w * 0.3
		a += rng:NextNumber(1.8, 2.6)
		pts[i + 1] = from + d * (len * t) + (side * math.cos(a) + up2 * math.sin(a)) * jit
	end
	tube(m, pts, w, w * 0.28, BOLT, BOLT_A, NEON)
	if depth > 0 then
		local k = rng:NextInteger(2, 3)
		local bd = (d + (side * rng:NextNumber(-1, 1) + up2 * rng:NextNumber(-1, 1)) * 0.9).Unit
		bolt(m, pts[k], bd, len * 0.42, w * 0.6, rng, depth - 1)
	end
	return pts[#pts]
end

-- ДОЛЯ ТУЧКИ (лепесток) в раме `lf`: начало у цветоложа, −Z наружу,
-- +Y — верх. Пять клубков по убыванию к концу, ПЛОСКИХ (высота в
-- половину ширины): круглые клубки в два ряда собирались в шар-гортензию,
-- а не в цветок; пара бугорков сверху, тёмное плоское подбрюшье —
-- без него доля читалась гроздью шаров.
local function stormLobe(m, lf, k, seed)
	local r = Random.new(seed)
	-- клубки внахлёст на две трети: при шаге в радиус доля читалась
	-- цепочкой шаров, а не пальцем тучи
	local puffs = { { 0.0, 2.2, 0.0 }, { 1.7, 2.05, 0.25 }, { 3.4, 1.8, 0.25 }, { 5.0, 1.5, 0.1 }, { 6.4, 1.15, 0.0 }, { 7.5, 0.8, -0.1 } }
	for i, p in ipairs(puffs) do
		local rr = p[2] * k * r:NextNumber(0.92, 1.08)
		part(m, BALL, V3(rr * 2, rr * 1.05, rr * 1.8),
			lf * CFrame.new(r:NextNumber(-0.2, 0.2) * k, p[3] * k, -p[1] * k), (i % 2 == 0) and STORM_L or STORM, SP)
	end
	for i = 1, many(2, 1) do
		local z = (1.2 + i * 2.2) * k
		local rr = k * r:NextNumber(0.6, 0.9)
		part(m, BALL, V3(rr * 2, rr * 1.0, rr * 1.6),
			lf * CFrame.new(r:NextNumber(-1, 1) * k, (0.9 + r:NextNumber(0, 0.4)) * k, -z), STORM_L, SP)
	end
	part(m, BALL, V3(4.0 * k, 0.9 * k, 8.4 * k), lf * CFrame.new(0, -0.7 * k, -3.9 * k), STORM_U, SP)
end

-- КАПЛЯ ДОЖДЯ: стеклянный шарик с белёсым ядром и штрих-след вверх
-- к тому, с чего капает. Вертикальна всегда — рама мировая.
local function raindrop(m, at, r, fromY)
	local drop = part(m, BALL, V3(r * 2, r * 2.3, r * 2), CFrame.new(at), DROP, GLASS)
	drop.Transparency = 0.22
	local core = part(m, BALL, V3(r, r, r), CFrame.new(at + V3(0, -r * 0.1, 0)), DROP_L, SP)
	core.Transparency = 0.45
	local h = fromY - at.Y
	if h > 0.5 then
		local streak = part(m, BALL, V3(r * 0.5, h, r * 0.5), CFrame.new(at + V3(0, h * 0.5, 0)), DROP, GLASS)
		streak.Transparency = 0.5
	end
end

-- ГОЛОВА в раме `face` (+Y — нормаль): цветоложе с чашелистиками,
-- наружный и внутренний ряды долей, ядро-бутон с крышкой и светящейся
-- трещиной, молнии из ядра во все стороны, искры, дождь с подбрюшья
-- наружных долей, клочки тумана по кругу. `k` — масштаб.
local function stormHead(m, face, k, seed, rng)
	part(m, BALL, V3(5.2 * k, 2.6 * k, 5.2 * k), face * CFrame.new(0, -0.9 * k, 0), STEM_D, GRASS)
	for i = 0, 3 do
		local a = i * 1.571 + 0.4
		part(m, BALL, V3(1.4 * k, 0.4, 3.4 * k),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.8 * k, -2.6 * k) * CFrame.Angles(math.rad(-28), 0, 0), STEM, GRASS)
	end
	-- сплошная подложка тучи под долями: на грядке долей шесть, и без
	-- неё цветок читался ладонью из шести пальцев, а не тучкой
	part(m, BALL, V3(13.5 * k, 2.6 * k, 13.5 * k), face * CFrame.new(0, 0.2 * k, 0), STORM, SP)
	part(m, BALL, V3(12.5 * k, 1.4 * k, 12.5 * k), face * CFrame.new(0, -0.8 * k, 0), STORM_U, SP)
	local no = many(9, 6)
	for i = 0, no - 1 do
		local a = (i / no) * math.pi * 2 + 0.1
		local lf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -1.8 * k) * CFrame.Angles(math.rad(-6), 0, 0)
		stormLobe(m, lf, k * 0.95, seed + i)
	end
	local ni = many(5, 3)
	for i = 0, ni - 1 do
		local a = (i / ni) * math.pi * 2 + 0.45
		local lf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 1.3 * k, -1.2 * k) * CFrame.Angles(math.rad(18), 0, 0)
		stormLobe(m, lf, k * 0.6, seed + 20 + i)
	end
	-- ядро-бутон: тёмный шар, приподнятая крышка, светящаяся щель между
	local core = face * CFrame.new(0, 2.8 * k, 0)
	part(m, BALL, V3(4.4 * k, 3.6 * k, 4.4 * k), core, STORM_D, SP)
	part(m, BALL, V3(3.2 * k, 2.2 * k, 3.2 * k), core * CFrame.new(0.3 * k, 1.5 * k, -0.2 * k) * CFrame.Angles(math.rad(10), 0, math.rad(-8)), STORM, SP)
	part(m, BALL, V3(3.8 * k, 0.6 * k, 3.8 * k), core * CFrame.new(0, 0.9 * k, 0), BOLT, NEON)
	local glow = part(m, BALL, V3(5.6 * k, 4.8 * k, 5.6 * k), core, CORE, NEON)
	glow.Transparency = 0.6
	-- молнии из ядра: азимут по кругу, подъём над нормалью 22…70°
	local nb = many(10, 5)
	for i = 1, nb do
		local a = (i / nb) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local e = math.rad(rng:NextNumber(22, 70))
		local dl = V3(math.cos(a) * math.sin(e), math.cos(e), math.sin(a) * math.sin(e))
		local from = (core * CFrame.new(dl * 1.7 * k)).Position
		local tip = bolt(m, from, face:VectorToWorldSpace(dl), k * rng:NextNumber(5.5, 9.5), 0.5 * k, rng, 1)
		part(m, BALL, V3(0.7 * k, 0.7 * k, 0.7 * k), CFrame.new(tip), BOLT, NEON)
	end
	speck(m, (face * CFrame.new(0, 6.5 * k, 0)).Position, 6.5 * k, 3.2 * k, 18, 0.34 * k, { BOLT, BOLT_A, Kit.CLOUD }, seed + 40, NEON)
	-- дождь: капли под наружными долями, падают вертикально
	local nr = many(10, 5)
	for i = 1, nr do
		local a = (i / nr) * math.pi * 2 + 0.35
		local p = (face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.3 * k, -6.4 * k)).Position
		local d = rng:NextNumber(1.4, 4.2) * k
		raindrop(m, p - V3(0, d, 0), 0.42 * k, p.Y)
	end
	-- клочки тумана по кругу чуть ниже долей
	for i = 1, many(6, 3) do
		local a = (i / 6) * math.pi * 2 + 0.9
		local w = part(m, BALL, V3(3.0 * k, 1.1 * k, 1.8 * k),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(rng:NextNumber(-1, 1) * k, -0.4 * k, -10.4 * k), STORM_L, SP)
		w.Transparency = 0.35
	end
end

-- ГРОЗОВОЙ БУТОН: ножка от `from` к `to`, тёмный клубок-кулак из
-- лепестков-клубков, светлая макушка и одна искра, уже выбившаяся.
local function stormBud(m, from, to, k, seed)
	local r = Random.new(seed)
	tube(m, { from, from:Lerp(to, 0.5) + V3(0.4, 0.2, 0), to }, 0.7 * k, 0.5 * k, STEM, STEM_D, GRASS)
	local c = to + V3(0, 1.3 * k, 0)
	part(m, BALL, V3(3.6 * k, 2.8 * k, 3.2 * k), CFrame.new(c), STORM_D, SP)
	local n = many(5, 3)
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local rr = k * r:NextNumber(0.9, 1.3)
		part(m, BALL, V3(rr * 2, rr * 1.5, rr * 1.8),
			CFrame.new(c + V3(math.cos(a) * 1.4 * k, r:NextNumber(0, 0.8) * k, math.sin(a) * 1.2 * k)), (i % 2 == 0) and STORM or STORM_L, SP)
	end
	part(m, BALL, V3(2.0 * k, 1.4 * k, 2.0 * k), CFrame.new(c + V3(0, 1.7 * k, 0)), STORM_L, SP)
	for i = 0, 2 do
		local a = i * 2.094 + seed * 0.2
		part(m, BALL, V3(1.1 * k, 0.4, 2.4 * k),
			CFrame.new(c + V3(math.cos(a) * 1.3 * k, -1.0 * k, math.sin(a) * 1.3 * k)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-40), 0, 0), STEM, GRASS)
	end
	local rng = Random.new(seed + 1)
	local tip = bolt(m, c + V3(0, 1.9 * k, 0), V3(0.3, 1, 0.2), 2.8 * k, 0.28 * k, rng, 0)
	part(m, BALL, V3(0.45 * k, 0.45 * k, 0.45 * k), CFrame.new(tip), BOLT, NEON)
end

-- ЗУБЧАТЫЙ ЛИСТ: пластина желобом с лавандовой изнанкой, по кромке
-- пары зубцов наружу-вперёд, лазурная жилка по хребту и боковые.
local function leaf(m, base, yaw, len, wid, seed)
	local r = Random.new(seed)
	local pts, dir, side = arc(base, yaw, len, len * 0.32, len * 0.3, 4, r:NextNumber(-0.25, 0.25))
	blade(m, pts, wid, 12, LEAF, LEAF_L, LEAF_U, GRASS)
	local n = #pts
	for i = 2, n - 1 do
		local t = (i - 1) / (n - 1)
		local w = wid * math.sin(t * math.pi * 0.94) ^ 0.55
		for s = -1, 1, 2 do
			local at = pts[i] + side * (s * w * 0.5)
			local d = (dir * 0.6 + side * (s * 0.8)).Unit
			part(m, BALL, V3(wid * 0.22, 0.6, wid * 0.42), CFrame.lookAt(at + d * (wid * 0.15), at + d * 2), (i % 2 == 0) and LEAF or LEAF_L, GRASS)
		end
	end
	for i = 1, n - 1 do
		rib(m, pts[i] + V3(0, 0.4, 0), pts[i + 1] + V3(0, 0.4, 0), 0.26, VEIN, SP)
	end
	for i = 2, n - 1 do
		local t = (i - 1) / (n - 1)
		local w = wid * math.sin(t * math.pi * 0.94) ^ 0.55
		for s = -1, 1, 2 do
			rib(m, pts[i] + V3(0, 0.35, 0), pts[i] + V3(0, 0.35, 0) + (dir * 0.5 + side * (s * 1)).Unit * (w * 0.45), 0.16, VEIN, SP)
		end
	end
end

-- ЛУЖА: плоский стеклянный овал и светлое пятно отражения на нём.
local function puddle(m, at, rx, rz, rot)
	local p = part(m, BALL, V3(rx * 2, 0.26, rz * 2), CFrame.new(at) * CFrame.Angles(0, rot, 0), DROP, GLASS)
	p.Transparency = 0.25
	part(m, BALL, V3(rx * 0.7, 0.12, rz * 0.5), CFrame.new(at + V3(rx * 0.2, 0.12, -rz * 0.2)) * CFrame.Angles(0, rot, 0), DROP_L, SP)
end

function M.plant(m)
	local RX = 9.5
	mound(m, RX, C(104, 176, 118), C(84, 150, 104), GRASS)
	-- видимая земля: макушка купола минус шайба (см. Common.mound)
	local G = RX * (0.57 - Common.PAD)
	local rng = Random.new(9800)

	----------------------------------------------------------------
	-- Земля: галька, лужи после дождя, пучки, упавшая искра
	----------------------------------------------------------------
	ring(m, V3(0, G - 0.4, 0), 7.8, 10, 1.6, { STONE_L, STONE, STORM_L }, 9801, PEBBLE, 0.3, 0.6)
	puddle(m, V3(4.6, G + 0.05, 5.2), 2.6, 1.8, 0.5)
	puddle(m, V3(-5.4, G + 0.05, 3.4), 2.0, 1.5, 2.2)
	puddle(m, V3(1.2, G + 0.05, -6.0), 1.8, 1.3, 1.1)
	for k = 1, many(4, 2) do
		local a = k * 1.55 + 0.7
		local dd = rng:NextNumber(4.2, 6.4)
		tuft(m, V3(math.cos(a) * dd, G - 0.2, math.sin(a) * dd), V3(math.cos(a) * 0.25, 1, math.sin(a) * 0.25),
			5, 2.4, 0.3, 0.7, { LEAF_L, LEAF }, 9810 + k, GRASS)
	end
	do
		local tip = bolt(m, V3(-3.2, G + 0.4, 6.4), V3(0.8, 0.05, 0.4), 3.4, 0.3, Random.new(9815), 0)
		part(m, BALL, V3(0.4, 0.4, 0.4), CFrame.new(tip), BOLT, NEON)
	end

	----------------------------------------------------------------
	-- Стебель к голове: голова лицом к зрителю (+Z) и вверх
	----------------------------------------------------------------
	local top = V3(0, 21.5, 2.2)
	local yaw, pitch = math.pi / 2, math.rad(38)
	local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local nrm = face.UpVector
	local stem = {
		V3(0, G - 0.8, 0), V3(0.6, 6.0, 0.2), V3(-0.5, 12.0, 0.6), V3(0.3, 17.0, 1.2),
		top - nrm * 4.0, top - nrm * 1.4,
	}
	tube(m, stem, 1.9, 1.1, STEM, STEM_D, GRASS)
	local function stemAt(y)
		for i = 1, #stem - 1 do
			local a, b = stem[i], stem[i + 1]
			if y <= b.Y or i == #stem - 1 then
				return a:Lerp(b, math.clamp((y - a.Y) / math.max(0.01, b.Y - a.Y), 0, 1))
			end
		end
		return stem[#stem]
	end
	-- листья по спирали вверх, нижние крупнее
	local leaves = { { 4.2, 0.4, 8.6, 3.6 }, { 6.8, 2.6, 8.0, 3.4 }, { 9.6, 4.6, 7.0, 3.0 }, { 12.4, 1.3, 6.2, 2.7 }, { 15.0, 3.5, 5.0, 2.3 }, { 17.4, 5.6, 4.2, 2.0 } }
	for li = 1, many(#leaves, 4) do
		local l = leaves[li]
		local base = stemAt(l[1]) + V3(math.cos(l[2]) * 0.7, 0, math.sin(l[2]) * 0.7)
		leaf(m, base, l[2], l[3] * rng:NextNumber(0.92, 1.08), l[4], 9820 + li)
	end

	----------------------------------------------------------------
	-- Голова, вторая тучка и бутоны
	----------------------------------------------------------------
	stormHead(m, face, 1.0, 9830, rng)
	local top2 = V3(-8.4, 14.0, 3.6)
	local yaw2 = 2.35
	local face2 = CFrame.new(top2) * CFrame.Angles(0, math.pi / 2 - yaw2, 0) * CFrame.Angles(math.rad(46), 0, 0)
	local nrm2 = face2.UpVector
	tube(m, { V3(-0.2, 7.0, 0.3), V3(-3.2, 9.6, 1.4), V3(-6.2, 12.2, 2.6), top2 - nrm2 * 2.4, top2 - nrm2 * 0.9 }, 1.2, 0.8, STEM, STEM_D, GRASS)
	stormHead(m, face2, 0.58, 9850, rng)
	stormBud(m, V3(0.3, 10.5, 0.5), V3(5.8, 14.6, -1.4), 1.0, 9870)
	stormBud(m, V3(0.2, 14.0, 0.9), V3(4.2, 18.4, 3.2), 0.8, 9872)

	----------------------------------------------------------------
	-- Парящее: два клочка тучи рядом с головой, искры в воздухе
	----------------------------------------------------------------
	for i = 1, many(2, 1) do
		local s = (i == 1) and -1 or 1
		local at = V3(s * 13.5, 24 + i * 2, -1 + i * 2.5)
		-- клубки повыше и подбрюшье потолще: плоские читались с земли
		-- тарелками в воздухе
		for j = 1, 3 do
			local rr = 1.7 - j * 0.3
			part(m, BALL, V3(rr * 2.2, rr * 1.6, rr * 1.8), CFrame.new(at + V3(s * j * 1.5, (j % 2) * 0.5, j * 0.3)), (j == 2) and STORM_L or STORM, SP)
		end
		part(m, BALL, V3(4.2, 1.4, 2.8), CFrame.new(at + V3(s * 2.0, -0.9, 0.4)), STORM_U, SP)
	end
	speck(m, V3(0, 27, 3), 12, 5, 12, 0.36, { BOLT, BOLT_A }, 9890, NEON)
end

-- СЕМЕЧКО: грозовое яйцо. Тёмный клубок-яйцо из облачных долек стоит
-- в лужице, по боку неоновая трещина-молния снизу вверх, макушка
-- приподнята — в щели светит лазурное ядро, — две искры уже выбились
-- и висят над яйцом. 15–17 в высоту.
function M.seed(m)
	local rng = Random.new(9901)
	puddle(m, V3(0, 0.3, 0.6), 4.6, 3.6, 0.3)
	local c = V3(0.2, 6.0, 0)
	local egg = CFrame.new(c) * CFrame.Angles(math.rad(-6), math.rad(14), math.rad(8))
	part(m, BALL, V3(6.8, 9.2, 6.4), egg, STORM_D, SP)
	-- дольки по всей коже внахлёст: яйцо ИЗ клубков, а не яйцо с клубками —
	-- редкие шарики на гладком теле читались горошком, тёмное ядро
	-- проглядывает только в щелях
	local n = many(18, 9)
	for i = 1, n do
		local a = i * 2.39996
		local t = (i - 0.5) / n
		local yy = -3.6 + t * 7.0
		local rad = 3.2 * math.sqrt(math.max(0.15, 1 - (yy / 5.0) ^ 2))
		local rr = 1.9 + 0.6 * math.sin(t * math.pi)
		part(m, BALL, V3(rr * 2, rr * 1.5, rr * 1.9), egg * CFrame.new(math.cos(a) * rad, yy, math.sin(a) * rad) * CFrame.Angles(0, -a, 0),
			(i % 4 == 0) and STORM_L or STORM, SP)
	end
	-- тёмное подбрюшье и приподнятая макушка
	part(m, BALL, V3(7.4, 2.4, 7.0), egg * CFrame.new(0, -4.2, 0), STORM_U, SP)
	part(m, BALL, V3(5.0, 2.8, 4.8), egg * CFrame.new(0.4, 5.5, -0.3) * CFrame.Angles(math.rad(14), 0, math.rad(-10)), STORM_L, SP)
	-- ядро светит в щели под макушкой
	local glow = part(m, BALL, V3(4.2, 1.8, 4.2), egg * CFrame.new(0, 4.5, 0), CORE, NEON)
	glow.Transparency = 0.15
	-- трещина-молния по боку к зрителю (+Z): ломаная ПОВЕРХ клубков
	local pts = {}
	local zig = { { -0.8, -3.4 }, { 1.0, -1.6 }, { -0.5, 0.3 }, { 1.2, 2.0 }, { 0.1, 3.6 } }
	for i, z in ipairs(zig) do
		local yy = z[2]
		-- радиус за кожей клубков (3.2 + 2.2): на 4.6 трещина тонула в них
		local rad = 5.5 * math.sqrt(math.max(0.15, 1 - (yy / 5.4) ^ 2))
		pts[i] = (egg * CFrame.new(z[1], yy, rad)).Position
	end
	tube(m, pts, 0.7, 0.3, BOLT, BOLT_A, NEON)
	-- искры наружу: две короткие молнии от щели и россыпь точек
	for i = 1, many(2, 1) do
		local tip = bolt(m, (egg * CFrame.new((i == 1) and 1.4 or -1.6, 5.2, 0.4)).Position, V3((i == 1) and 0.5 or -0.4, 1, 0.3), 3.2, 0.26, rng, 0)
		part(m, BALL, V3(0.5, 0.5, 0.5), CFrame.new(tip), BOLT, NEON)
	end
	speck(m, V3(0.2, 13.5, 0.5), 3.4, 1.6, 7, 0.3, { BOLT, BOLT_A }, 9902, NEON)
end

return M
