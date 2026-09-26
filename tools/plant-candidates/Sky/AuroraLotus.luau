--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 8 · B · Aurora Lotus · Legendary
-- Замысел (docs/sky-cosmos.md): лотос на облаке, лепестки — аврора
-- (Beam-занавесы), лампа.
--
-- Что построено (сентябрь 2026). Вместо пруда — ОБЛАЧНЫЙ ПЛОТ: плоская
-- облачная масса с лопастями по кромке и синеватым подбрюшьем, на нём
-- «кувшинки» из облака (плоские диски с лазурной кромкой, лопастями
-- и каплями росы). Главный цветок — четыре ранга лепестков ОДНОЙ рамой
-- `face` (+Y — нормаль), наклонённой на 30° к зрителю (+Z: туда смотрит
-- камера стенда и миниатюра); ранги идут по цветам авроры снаружи внутрь
-- (лаванда/лазурь → роза/персик → крем → белый), по каждому лепестку
-- золотая световая жилка. На кончике каждого ВНЕШНЕГО лепестка светящаяся
-- бусина, и из неё вверх встаёт ЗАНАВЕС АВРОРЫ — Beam с волновой
-- текстурой, глубокие бирюза/фиолет/роза, полупрозрачный и с гаснущим
-- верхом (на светлом небе полная эмиссия выбеливается в белую полосу —
-- правило столба тени). Два цветка поменьше и три бутона по плоту,
-- парящие капли и облачка вокруг, единственная лампа биома — в золотой
-- сердцевине. Всё ниже GroundY (насыпь Common.mound 10) тонет в грядке.
--
-- Семечко — плотно сомкнутый БУТОН в облачной люльке: лепестки-чешуи
-- тремя рангами в цветах авроры, из щели между ними три стеклянных
-- язычка света (листы, не шары), капли и искры. 15–20 студов.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, vein, ring, speck, many, mound = Common.part, Common.tube, Common.vein, Common.ring, Common.speck, Common.many, Common.mound
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL
local NEON, FABRIC = Common.NEON, Common.FABRIC
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad

-- цвета авроры: глубокие, под полупрозрачную ленту
local AUR_TEAL, AUR_VIOLET = C(70, 220, 190), C(140, 90, 255)
local AUR_ROSE, AUR_GREEN = C(255, 110, 200), C(110, 250, 150)
local AURORA = { AUR_TEAL, AUR_VIOLET, AUR_ROSE, AUR_GREEN }
local TEX_WAVES = "rbxassetid://14050889274"

-- Аттачмент на детали в точке мира. WorldPosition ДО парентинга — это
-- просто Position (правило с рулём велосипеда), поэтому точка переводится
-- в оси детали руками.
local function attach(host, p)
	local a = Instance.new("Attachment")
	a.Position = host.CFrame:PointToObjectSpace(p)
	a.Parent = host
	return a
end

-- Занавес авроры: лента между двумя точками, гранью к камере, с гаснущим
-- верхом. Полупрозрачная и с эмиссией 0.5, не 1: полная эмиссия на небе
-- складывается в белёсую полосу.
local function curtain(host, p0, p1, w0, w1, c0, c1, name)
	local b = Instance.new("Beam")
	b.Name = name or "Aurora"
	b.Attachment0, b.Attachment1 = attach(host, p0), attach(host, p1)
	b.Color = ColorSequence.new(c0, c1)
	b.Width0, b.Width1 = w0, w1
	b.FaceCamera = true
	b.LightEmission = 0.5
	b.LightInfluence = 0
	b.Texture = TEX_WAVES
	b.TextureMode = Enum.TextureMode.Wrap
	b.TextureLength = 5
	b.TextureSpeed = 0.35
	b.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.55, 0.5), NumberSequenceKeypoint.new(1, 1),
	})
	b.ZOffset = 0.2
	b.Parent = host
	return b
end

-- Облачная кувшинка: плоский диск облака с лопастями по кромке, лазурная
-- кайма, вырез к центру и капли росы сверху.
-- Диск кувшинки ЧУТЬ ЛАЗУРНЫЙ: белый на белом плоту с тридцати студов
-- не читался вовсе, плот был сплошной облачной массой без листьев.
local PAD = Kit.CLOUD:Lerp(Kit.AZURE, 0.22)
local function cloudPad(m, at, r, seed)
	local rng = Random.new(seed)
	part(m, BALL, V3(r * 2, 1.1, r * 1.9), CFrame.new(at), PAD, SP)
	part(m, BALL, V3(r * 1.5, 0.9, r * 1.4), CFrame.new(at + V3(0, -0.5, 0)), Kit.CLOUD_D:Lerp(Kit.AZURE, 0.4), SP)
	local n = many(7, 4)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local s = r * rng:NextNumber(0.32, 0.5)
		part(m, BALL, V3(s * 1.3, s * 0.7, s),
			CFrame.new(at + V3(math.cos(a) * r * 0.82, 0.15, math.sin(a) * r * 0.78)) * CFrame.Angles(0, -a, 0),
			(i % 2 == 0) and PAD or PAD:Lerp(Kit.CLOUD, 0.5), SP)
	end
	-- лазурная кайма: кольцо мелких бусин по кромке, размер гуляет
	ring(m, at + V3(0, 0.4, 0), r * 0.94, 11, 0.5, { Kit.AZURE:Lerp(Kit.CLOUD, 0.35), Kit.AZURE:Lerp(Kit.CLOUD, 0.6) }, seed + 3, SP, 0.1, 0.5)
	-- вырез к центру, как у настоящей кувшинки
	local na = rng:NextNumber(0, math.pi * 2)
	part(m, BALL, V3(r * 0.34, 1.4, r * 0.9),
		CFrame.new(at + V3(math.cos(na) * r * 0.62, 0, math.sin(na) * r * 0.62)) * CFrame.Angles(0, -na, 0),
		Kit.AZURE:Lerp(Kit.CLOUD_D, 0.4), SP)
	for i = 1, many(2, 1) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = r * rng:NextNumber(0.2, 0.55)
		Kit.dewDrop(m, at + V3(math.cos(a) * d, 0.55 + 0.35 * i, math.sin(a) * d), rng:NextNumber(0.5, 0.85))
	end
end

-- Цветок лотоса в раме `face` (+Y — нормаль). `s` — масштаб, `ranks` —
-- число рангов снаружи внутрь, `beads` — светящиеся бусины на кончиках
-- внешнего ранга (возвращает их точки и цвет авроры под занавес).
local function bloom(m, face, s, ranks, beads, seed)
	local rng = Random.new(seed)
	local tips = {}
	-- ЧАША, а не тарелка: наклон лепестка растёт к центру (18° → 62°), и
	-- каждый ранг сидит выше прежнего; тона соседних лепестков близкие —
	-- при лаванде через лазурь цветок читался вертушкой
	local RANK = {
		{ n = 14, ln = 13, wid = 5.2, pitch = 18, lift = 0, colA = Kit.LAVENDER, colB = C(224, 214, 255), tip = Kit.AZURE },
		{ n = 11, ln = 11.5, wid = 4.8, pitch = 32, lift = 1.5, colA = C(255, 214, 232), colB = Kit.ROSE, tip = C(240, 150, 190) },
		{ n = 9, ln = 9.5, wid = 4.2, pitch = 48, lift = 3.0, colA = Kit.CREAM, colB = C(255, 250, 240), tip = Kit.GOLD },
		{ n = 7, ln = 7.5, wid = 3.4, pitch = 62, lift = 4.2, colA = C(255, 255, 255), colB = Kit.CREAM, tip = Kit.GOLD },
	}
	for rank = 0, ranks - 1 do
		local R = RANK[rank + 1]
		-- пол две трети: при шести внешних лепестках между ними зияли
		-- просветы, и чаша читалась вертушкой
		local n = many(R.n, math.ceil(R.n * 0.66))
		local ln, wid = R.ln * s, R.wid * s
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + rank * 0.37 + rng:NextNumber(-0.05, 0.05)
			local pf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, R.lift * s, -ln * 0.5)
				* CFrame.Angles(rad(R.pitch + rng:NextNumber(-3, 3)), 0, 0)
			local col = (k % 2 == 0) and R.colA or R.colB
			part(m, BALL, V3(wid, 1.1 * s, ln), pf, col, FABRIC)
			-- острый кончик: узкий эллипсоид, выступающий за пластину, —
			-- без него лепесток лотоса ложка; румянец ВНУТРИ силуэта
			-- кончик в тон румянца, а не пятно на пластине: отдельная точка
			-- цвета на лепестке читалась горошиной
			part(m, BALL, V3(wid * 0.46, 0.9 * s, ln * 0.5), pf * CFrame.new(0, 0.05 * s, -ln * 0.42), col:Lerp(R.tip, 0.45), FABRIC)
			part(m, BALL, V3(wid * 0.62, 1.15 * s, ln * 0.7), pf * CFrame.new(0, 0.12 * s, -ln * 0.02), col:Lerp(C(255, 255, 255), 0.4), FABRIC)
			-- световая жилка: тонкая, бледное золото, полупрозрачная —
			-- толстая и яркая красила цветок в жёлтые полосы
			local v = vein(m, (pf * CFrame.new(0, 0.62 * s, ln * 0.3)).Position, (pf * CFrame.new(0, 0.62 * s, -ln * 0.36)).Position, 0.2 * s, C(255, 236, 176), NEON)
			if v then
				v.Transparency = 0.4
			end
			if beads and rank == 0 then
				local tp = (pf * CFrame.new(0, 0.3 * s, -ln * 0.62)).Position
				local colr = AURORA[(k % #AURORA) + 1]
				local bead = part(m, BALL, V3(1.0 * s, 1.0 * s, 1.0 * s), CFrame.new(tp), colr, NEON)
				bead.Transparency = 0.1
				tips[#tips + 1] = { at = tp, out = (tp - face.Position).Unit, color = colr, k = k }
			end
		end
	end
	-- сердцевина: золотой босс, светлая макушка, венок тычинок двумя кольцами
	local boss = part(m, BALL, V3(4.4 * s, 3.0 * s, 4.4 * s), face * CFrame.new(0, 1.6 * s, 0), C(250, 214, 110), FABRIC)
	part(m, BALL, V3(2.6 * s, 2.0 * s, 2.6 * s), face * CFrame.new(0, 2.8 * s, 0), C(255, 240, 176), NEON)
	local ns = many(22, 11)
	for k = 0, ns - 1 do
		local a = (k / ns) * math.pi * 2 + 0.3
		local sf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 1.4 * s, -2.6 * s) * CFrame.Angles(rad(48), 0, 0)
		part(m, BALL, V3(0.6 * s, 0.6 * s, 3.6 * s), sf, C(250, 226, 140), FABRIC)
		part(m, BALL, V3(1.0 * s, 1.0 * s, 1.0 * s), sf * CFrame.new(0, 0, -1.9 * s), (k % 3 == 0) and Kit.AZURE or Kit.GOLD, NEON)
	end
	local ni = many(9, 5)
	for k = 0, ni - 1 do
		local a = (k / ni) * math.pi * 2 + 0.7
		local sf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 2.4 * s, -1.4 * s) * CFrame.Angles(rad(64), 0, 0)
		part(m, BALL, V3(0.5 * s, 0.5 * s, 2.6 * s), sf, C(250, 226, 140), FABRIC)
		part(m, BALL, V3(0.8 * s, 0.8 * s, 0.8 * s), sf * CFrame.new(0, 0, -1.4 * s), C(255, 240, 176), NEON)
	end
	-- чашечка: воротник лазурных чашелистиков ПОД цветком
	local nc = many(6, 4)
	for k = 0, nc - 1 do
		local a = (k / nc) * math.pi * 2 + 0.2
		part(m, BALL, V3(3.4 * s, 0.9 * s, 7.5 * s),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.6 * s, -3.4 * s) * CFrame.Angles(rad(-4), 0, 0),
			(k % 2 == 0) and C(150, 214, 200) or C(120, 190, 190), FABRIC)
	end
	return boss, tips
end

-- Закрытый бутон на стебле: капля в чешуях, макушка чуть приоткрыта.
local function bud(m, at, s, seed)
	local rng = Random.new(seed)
	part(m, BALL, V3(3.0 * s, 5.4 * s, 3.0 * s), CFrame.new(at + V3(0, 2.6 * s, 0)), Kit.LAVENDER, FABRIC)
	local n = many(7, 5)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local cf = CFrame.new(at + V3(0, 2.2 * s, 0)) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -1.25 * s) * CFrame.Angles(rad(-8), 0, 0)
		part(m, BALL, V3(2.0 * s, 0.8 * s, 4.4 * s), cf * CFrame.new(0, 0, 0) * CFrame.Angles(rad(-70), 0, 0),
			(k % 2 == 0) and Kit.ROSE or C(178, 216, 255), FABRIC)
	end
	-- свет из щели на макушке
	local glint = part(m, BALL, V3(1.2 * s, 1.6 * s, 1.2 * s), CFrame.new(at + V3(0, 5.2 * s, 0)), AUR_TEAL, NEON)
	glint.Transparency = 0.2
	ring(m, at + V3(0, 0.8 * s, 0), 1.4 * s, 5, 1.6 * s, { C(150, 214, 200), C(120, 190, 190) }, seed + 1, FABRIC, 0.2, 0.55)
end

local M = {}

function M.plant(m)
	local RX = 10
	-- насыпь облачного тона: всё ниже её макушки тонет в грядке
	mound(m, RX, Kit.CLOUD_D, Kit.CLOUD_D:Lerp(Kit.AZURE, 0.2), SP)
	local G = RX * (0.57 - Common.PAD)

	----------------------------------------------------------------
	-- Облачный плот
	----------------------------------------------------------------
	local raft = part(m, BALL, V3(38, 4.2, 34), CFrame.new(0, G + 1.4, 0), Kit.CLOUD, SP)
	part(m, BALL, V3(32, 3.0, 29), CFrame.new(0, G + 0.3, 0), Kit.CLOUD_D:Lerp(Kit.AZURE_D, 0.28), SP)
	local rr = Random.new(9801)
	-- лопасти по кромке: размер, вынос и высота гуляют — ровное кольцо
	-- читалось бы гроздью
	local lobes = many(18, 8)
	for i = 1, lobes do
		local a = (i / lobes) * math.pi * 2 + rr:NextNumber(-0.16, 0.16)
		local d = rr:NextNumber(14.5, 17.5)
		local s = rr:NextNumber(3.2, 5.0)
		part(m, BALL, V3(s * 1.25, s * 0.8, s), CFrame.new(V3(math.cos(a) * d, G + 1.6 + rr:NextNumber(-0.3, 0.9), math.sin(a) * d * 0.9)) * CFrame.Angles(0, -a, 0),
			(i % 3 == 0) and Kit.CREAM:Lerp(Kit.CLOUD, 0.6) or Kit.CLOUD, SP)
	end
	for i = 1, 4 do
		local a = i * 1.57 + 0.5
		Kit.cloudPuff(m, V3(math.cos(a) * 12.5, G + 2.6, math.sin(a) * 11.5), 4.2, Kit.CLOUD, 9810 + i)
	end
	-- бледная лазурная кайма по верхней кромке плота: облако подсвечено
	-- снизу небом
	ring(m, V3(0, G + 3.3, 0), 16.5, 26, 0.7, { Kit.AZURE:Lerp(Kit.CLOUD, 0.45), Kit.AZURE:Lerp(Kit.CLOUD, 0.7) }, 9815, SP, 0.3, 0.6)
	-- пряди тумана, стекающие с кромки: тонкие вытянутые эллипсоиды
	for i = 1, many(14, 5) do
		local a = i * 0.45 + 0.2
		local d = rr:NextNumber(16, 19)
		local at = V3(math.cos(a) * d, G + rr:NextNumber(-0.2, 1.2), math.sin(a) * d * 0.9)
		local wisp = part(m, BALL, V3(1.4, 0.8, rr:NextNumber(5, 8)), CFrame.new(at) * CFrame.Angles(0, -a + rr:NextNumber(-0.3, 0.3), rad(rr:NextNumber(-8, 8))), Kit.CLOUD, SP)
		wisp.Transparency = 0.35
	end

	-- кувшинки из облака по плоту
	local pads = { { 10, 3, 4.6 }, { -11, -2, 5.0 }, { 4, -11, 4.2 }, { -5, 11, 4.4 }, { 13, -8, 3.6 }, { -13, 7, 3.8 }, { -1, 15.5, 3.2 }, { 16, 9, 3.0 }, { -15, -9, 3.0 }, { 6, 14, 2.8 } }
	for i, p in ipairs(pads) do
		if i <= many(#pads, 5) then
			cloudPad(m, V3(p[1], G + 3.6, p[2]), p[3], 9820 + i * 7)
		end
	end

	----------------------------------------------------------------
	-- Стебли и цветы
	----------------------------------------------------------------
	local STEM, STEM_D = C(150, 214, 200), C(120, 190, 190)
	local function stemTo(x, z, h, s, seed)
		local rng = Random.new(seed)
		local sway = V3(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		tube(m, { V3(x, G + 0.5, z), V3(x, G + 0.5 + h * 0.45, z) + sway, V3(x, G + 0.5 + h * 0.8, z) + sway * 0.4, V3(x, G + 0.5 + h, z) }, 2.6 * s, 1.8 * s, STEM_D, STEM, FABRIC)
		-- облачное «кольцо ряби» там, где стебель входит в плот
		ring(m, V3(x, G + 3.0, z), 2.2 * s + 0.6, 7, 1.4, { Kit.CLOUD, Kit.CREAM:Lerp(Kit.CLOUD, 0.6) }, seed + 2, SP, 0.4, 0.7)
		-- шипики по стеблю, как у настоящего лотоса
		for pk = 1, many(6, 3) do
			local t = pk / 7
			local pa = pk * 2.3
			part(m, BALL, V3(0.55, 0.55, 0.55), CFrame.new(x + math.cos(pa) * 1.3 * s, G + 3 + t * (h - 3), z + math.sin(pa) * 1.3 * s), STEM_D, FABRIC)
		end
		return V3(x, G + 0.5 + h, z)
	end

	-- главный цветок: нормаль на 30° к зрителю (+Z)
	local top = stemTo(0, 0, 21, 1.0, 9830)
	local face = CFrame.new(top) * CFrame.Angles(rad(30), 0, 0)
	local boss, tips = bloom(m, face, 1.0, 4, true, 9831)
	-- единственная лампа биома — в сердцевине, мягкая, сиреневая
	Common.glow(boss, C(214, 196, 255), 28, 1.3)
	-- занавесы авроры из бусин внешнего ранга: вверх и чуть наружу,
	-- цвет снизу — цвет бусины, вверху — следующий по кругу
	for i, tp in ipairs(tips) do
		local out = V3(tp.out.X, 0, tp.out.Z)
		out = out.Magnitude > 0.05 and out.Unit or V3(0, 0, 1)
		local p1 = tp.at + V3(0, 15 + (i % 3) * 2.5, 0) + out * 3.5
		curtain(boss, tp.at, p1, 3.4, 5.8, tp.color, AURORA[((tp.k + 1) % #AURORA) + 1])
	end

	-- два цветка поменьше, каждый повёрнут в свою сторону и к зрителю
	local side = { { -11.5, 4.5, 14, 0.62, -0.5 }, { 9.5, -7, 11.5, 0.5, 0.6 } }
	for i, sd in ipairs(side) do
		local t2 = stemTo(sd[1], sd[2], sd[3], sd[4], 9840 + i)
		local yaw = math.pi / 2 + sd[5]
		local f2 = CFrame.new(t2) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(rad(34), 0, 0)
		bloom(m, f2, sd[4], 3, false, 9845 + i)
	end
	-- бутоны у кромки плота
	local buds = { { 14, 1, 7, 0.75 }, { -6, -13, 8.5, 0.7 }, { -14, 12, 6, 0.65 } }
	for i, b in ipairs(buds) do
		if i <= many(#buds, 2) then
			local bt = stemTo(b[1], b[2], b[3], b[4] * 0.8, 9850 + i)
			bud(m, bt, b[4], 9855 + i)
		end
	end

	----------------------------------------------------------------
	-- Парящее: капли, облачка, пёрышки, искры
	----------------------------------------------------------------
	local fr = Random.new(9860)
	for i = 1, many(16, 6) do
		local a = fr:NextNumber(0, math.pi * 2)
		local d = fr:NextNumber(9, 16)
		Kit.dewDrop(m, V3(math.cos(a) * d, 12 + fr:NextNumber(0, 20), math.sin(a) * d), fr:NextNumber(0.4, 0.75),
			(i % 3 == 0) and C(220, 200, 255) or C(200, 236, 255))
	end
	for i = 1, many(3, 2) do
		local a = i * 2.1 + 0.8
		Kit.cloudPuff(m, V3(math.cos(a) * 17, 16 + i * 4, math.sin(a) * 15), 2.3, Kit.CLOUD, 9870 + i)
	end
	for i = 1, many(3, 1) do
		local a = i * 2.2 + 0.4
		local at = V3(math.cos(a) * 13, 22 + i * 4, math.sin(a) * 12)
		Kit.feather(m, at, V3(math.cos(a + 1.2), 0.35, math.sin(a + 1.2)), 5.5, 2.3, Kit.CLOUD, Kit.ROSE, Kit.LAVENDER, Kit.GOLD_D)
	end
	-- искры: золото и аврора вокруг цветка, лазурь у плота
	speck(m, V3(0, 26, 0), 13, 9, 26, 0.5, { Kit.GOLD, C(255, 255, 255), AUR_TEAL, AUR_VIOLET }, 9880, NEON)
	speck(m, V3(0, G + 4, 0), 17, 2, 12, 0.42, { Kit.AZURE, C(255, 255, 255) }, 9881, NEON)
	-- капли света, падающие с плота вниз: облако дождит светом
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.3
		local d = fr:NextNumber(15, 17.5)
		local drop = part(m, BALL, V3(0.32, 0.9, 0.32), CFrame.new(math.cos(a) * d, G + 0.6 - fr:NextNumber(0, 0.3), math.sin(a) * d * 0.9), Kit.AZURE:Lerp(Kit.CLOUD, 0.3), NEON)
		drop.Transparency = 0.45
	end
	-- ссылка на плот, чтобы линтер не считал его лишним: кромка плота
	-- служит хостом искрам под плотом
	speck(m, raft.Position - V3(0, 1.2, 0), 15, 0.6, 6, 0.4, { Kit.AZURE_D, Kit.AZURE }, 9882, NEON)
end

function M.seed(m)
	-- облачная люлька: диск и три клубка кольцом
	part(m, CYL, V3(1.0, 11, 11), CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, rad(90)), Kit.CLOUD_D, SP)
	for i = 1, 3 do
		local a = i * 2.1 + 0.3
		Kit.cloudPuff(m, V3(math.cos(a) * 3.8, 2.0, math.sin(a) * 3.6), 2.6, Kit.CLOUD, 9890 + i)
	end
	-- бутон: капля в трёх рангах чешуй-лепестков, цвета авроры снаружи внутрь
	local cy = 3.6
	part(m, BALL, V3(5.2, 9.6, 5.2), CFrame.new(0, cy + 4.8, 0), Kit.CREAM, FABRIC)
	-- чешуи СОМКНУТЫ: положительный lean клонит макушку к оси, и бутон
	-- читается закрытым, а не тюльпаном нараспашку
	local RANK = { { n = 7, ln = 9.2, wid = 3.6, y = 0.6, lean = 7, colA = Kit.LAVENDER, colB = C(224, 214, 255) },
		{ n = 6, ln = 8.6, wid = 3.1, y = 1.8, lean = 11, colA = C(255, 214, 232), colB = Kit.ROSE },
		{ n = 5, ln = 7.6, wid = 2.6, y = 3.2, lean = 15, colA = C(255, 255, 255), colB = Kit.CREAM } }
	for r, R in ipairs(RANK) do
		local n = many(R.n, math.ceil(R.n * 0.7))
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + r * 0.45
			-- чешуя стоит почти вертикально, обнимая ядро; наружные чуть
			-- отогнуты (lean), внутренние сомкнуты
			local cf = CFrame.new(0, cy + R.y, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(0, R.ln * 0.5, -(2.7 - r * 0.45))
				* CFrame.Angles(rad(R.lean), 0, 0)
			local col = (k % 2 == 0) and R.colA or R.colB
			part(m, BALL, V3(R.wid, R.ln, 1.1), cf, col, FABRIC)
			part(m, BALL, V3(R.wid * 0.45, R.ln * 0.5, 0.9), cf * CFrame.new(0, R.ln * 0.4, 0), col, FABRIC)
			local v = vein(m, (cf * CFrame.new(0, -R.ln * 0.35, -0.6)).Position, (cf * CFrame.new(0, R.ln * 0.4, -0.6)).Position, 0.18, C(255, 236, 176), NEON)
			if v then
				v.Transparency = 0.4
			end
		end
	end
	-- макушка: острый носик бутона, из щели между чешуями — три язычка
	-- света листами, не шарами
	part(m, BALL, V3(2.2, 4.2, 2.2), CFrame.new(0, cy + 11.2, 0), C(255, 255, 255), FABRIC)
	for i = 1, 3 do
		local a = i * 2.1
		local sheet = part(m, BALL, V3(1.2, 3.6, 0.3), CFrame.new(math.cos(a) * 1.1, cy + 13.6, math.sin(a) * 1.1) * CFrame.Angles(0, -a, rad(math.cos(a) * 12)), AURORA[i], NEON)
		sheet.Transparency = 0.4
	end
	part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(0, cy + 13.4, 0), C(255, 240, 176), NEON)
	-- чашечка: чашелистики ложатся на люльку
	local nc = many(6, 4)
	for k = 0, nc - 1 do
		local a = (k / nc) * math.pi * 2 + 0.2
		part(m, BALL, V3(2.6, 0.8, 5.8), CFrame.new(0, cy + 0.3, 0) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -3.0) * CFrame.Angles(rad(22), 0, 0),
			(k % 2 == 0) and C(150, 214, 200) or C(120, 190, 190), FABRIC)
	end
	-- короткий стебелёк в люльку
	tube(m, { V3(0, 0.8, 0), V3(0, cy + 0.6, 0) }, 1.6, 1.3, C(120, 190, 190), C(150, 214, 200), FABRIC)
	-- капли на люльке и искры
	for i = 1, many(4, 2) do
		local a = i * 1.6 + 0.9
		Kit.dewDrop(m, V3(math.cos(a) * 4.6, 2.9, math.sin(a) * 4.4), 0.7)
	end
	speck(m, V3(0, cy + 7, 0), 5.5, 6, 14, 0.42, { Kit.GOLD, C(255, 255, 255), AUR_TEAL }, 9899, NEON)
end

return M
