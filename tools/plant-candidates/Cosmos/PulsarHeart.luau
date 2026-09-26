--!nonstrict
-- КОСМОС · слот 8 · B · Pulsar Heart · Legendary
-- Замысел (docs/sky-cosmos.md): пульсирующее ядро на кристальной
-- подставке, два луча-Beam вращаются, лампа.
--
-- Что построено (сентябрь 2026). На насыпи космической пыли — обсидиановый
-- валун с бирюзовыми жилами, обросший ДРУЗОЙ стеклянных фиолетовых
-- призм (Kit.prism: шестигранник из трёх блоков, светящееся остриё),
-- по кромке кольцо мелких кристаллов; четыре высоких кристалла-КОГТЯ
-- наклонены внутрь и держат ЯДРО. Ядро — белый неоновый шар (в нём
-- ЕДИНСТВЕННАЯ ЛАМПА) в бирюзовой полупрозрачной оболочке и маджентовом
-- стеклянном ореоле, по коже плазменные прожилки и вспышки; от полюса
-- к полюсу — ДИПОЛЬНЫЕ СИЛОВЫЕ ЛИНИИ, восемь неоновых петель с бусинами
-- света; в экваторе — три обруча-ПУЛЬСА (трубки, к краю прозрачнее)
-- и плоский аккреционный диск с искрами. Ось пульсара наклонена на 32°
-- в плоскости XY: ДВА ЛУЧА-Beam из ядра — вверх в небо (расходящийся
-- конус с яркой сердцевиной) и вниз до ЛУЖИ СВЕТА на земле; вращение
-- лучей — дело игры, здесь они статичны. Вокруг ядра две орбиты-обруча
-- в разных наклонах с осколками обсидиана, между подставкой и ядром
-- ЛЕВИТИРУЮТ кристаллы, поднятые тягой пульсара (к ним от ядра нити
-- света), по кромке диска — кольцо света (две дуги Безье), вокруг
-- звёзды и искры. Насыпь Common.mound 10 (GroundY), кратеры, кольцо
-- упавших звёзд, парящие осколки.
--
-- Семечко — ЯЙЦО-ЗВЕЗДА: обсидиановое яйцо с бирюзово-белыми
-- светящимися трещинами, сквозь которые бьёт первый свет (у стыка
-- трещин — глазок), стоит в колыбели из четырёх мелких призм на камне,
-- вокруг первый обруч-пульс, сверху на макушке искра, в пыли кольцо
-- гальки и искры.
--
-- Правила: эллипсоиды через Common.part, огранка призмы — природа
-- кристалла (единственная угловатость), счётчики через Common.many
-- с полом (когтей ровно четыре, силовых линий не меньше четырёх —
-- с двумя ядро читалось бы в скобках), обручи — трубки, не цилиндры,
-- насыпь через Common.mound (GroundY), ScaleTo не зовётся, ОДНА
-- PointLight — в ядре; Beam на аттачментах ядра (в габарит не входят).
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, mound, ring, speck, rib, many, kernel, freckle, glow =
	Common.part, Common.tube, Common.mound, Common.ring, Common.speck, Common.rib, Common.many, Common.kernel, Common.freckle, Common.glow
local C = Common.C
local BALL = Common.BALL
local NEON, SLATE = Common.NEON, Common.SLATE
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad
local domeY = Kit.domeY

local M = {}

local ROCK, ROCK_L = Kit.OBSIDIAN, C(40, 36, 52)
local CRYS, CRYS_L, CRYS_M = C(96, 60, 210), C(150, 110, 245), C(200, 90, 230)
local SHELL_IN, SHELL_OUT = C(120, 240, 250), C(230, 90, 220)
local EGG, EGG_D, EGG_L = C(26, 24, 40), C(14, 12, 24), C(58, 54, 78)
-- наклон оси пульсара от вертикали, в плоскости XY: вверх-вправо
-- и вниз-влево, оба луча видны с +Z одной диагональю
local AXIS_TILT = rad(32)

local function attach(host, p)
	local a = Instance.new("Attachment")
	a.Position = host.CFrame:PointToObjectSpace(p)
	a.Parent = host
	return a
end

-- Лента света между двумя точками мира, гранью к камере: alpha
-- у начала, к концу гаснет до alpha2.
local function beam(host, p0, p1, w0, w1, c0, c1, alpha, alpha2, name)
	local b = Instance.new("Beam")
	b.Name = name or "Light"
	b.Attachment0, b.Attachment1 = attach(host, p0), attach(host, p1)
	b.Color = ColorSequence.new(c0, c1 or c0)
	b.Width0, b.Width1 = w0, w1
	b.FaceCamera = true
	b.LightEmission = 0.55
	b.LightInfluence = 0
	b.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, alpha), NumberSequenceKeypoint.new(1, alpha2 or alpha),
	})
	b.ZOffset = 0.2
	b.Parent = host
	return b
end

-- КОЛЬЦО СВЕТА из двух полуокружностей Безье в раме `cf` — рецепт
-- GlintRing из Burrow (аттачменты на ±ρ по Z рамы, контрольные точки
-- по X аттачмента, CurveSize ∓4/3·ρ и ±4/3·ρ), см. CosmicTree.
local function lightRing(host, cf, rho, w, c0, c1, alpha, name)
	local att = {}
	for k = 0, 1 do
		local a = Instance.new("Attachment")
		a.Name = (name or "Ring") .. "Att" .. k
		a.CFrame = host.CFrame:ToObjectSpace(cf * CFrame.new(0, 0, (k == 0 and -1 or 1) * rho))
		a.Parent = host
		att[k] = a
	end
	local bend = rho * 4 / 3
	for k = 0, 1 do
		local b = Instance.new("Beam")
		b.Name = (name or "Ring") .. k
		b.Attachment0, b.Attachment1 = att[k], att[1 - k]
		local sign = k == 0 and -1 or 1
		b.CurveSize0, b.CurveSize1 = sign * bend, -sign * bend
		b.Segments = 16
		b.Color = ColorSequence.new(c0, c1 or c0)
		b.Width0, b.Width1 = w, w
		b.FaceCamera = true
		b.LightEmission = 0.5
		b.LightInfluence = 0
		b.Transparency = NumberSequence.new(alpha)
		b.ZOffset = 0.2
		b.Parent = host
	end
end

-- ОБРУЧ из трубки в раме `cf` (Kit.orbit кладёт 32 звена и свой
-- наклон; здесь нужны свои рамы и прозрачность к краю).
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

-- ЯДРО пульсара: три вложенных шара (неоновое ядро с лампой, бирюзовая
-- оболочка, маджентовый стеклянный ореол), плазменные прожилки по коже
-- оболочки, вспышки. Возвращает ядро — на него вешаются Beam.
local function core(m, at, rc, rng)
	local c = part(m, BALL, V3(rc * 2, rc * 2, rc * 2), CFrame.new(at), Kit.STAR_W, NEON)
	glow(c, C(200, 240, 255), 32, 1.4)
	local shell = part(m, BALL, V3(rc * 3.1, rc * 3.1, rc * 3.1), CFrame.new(at), SHELL_IN, SP)
	shell.Transparency = 0.55
	local outer = part(m, BALL, V3(rc * 4.2, rc * 4.2, rc * 4.2), CFrame.new(at), SHELL_OUT, Common.GLASS)
	Kit.glassy(outer, 0.72)
	-- прожилки плазмы по оболочке
	local rs = rc * 1.56
	for i = 1, many(14, 6) do
		local n0 = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
		local n1 = (n0 + V3(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5))).Unit
		local v = rib(m, at + n0 * rs, at + n1 * rs, rc * 0.14, (i % 3 == 0) and Kit.MAGENTA or ((i % 3 == 1) and Kit.STAR or Kit.CYAN), NEON)
		if v then
			v.Transparency = 0.25
		end
	end
	-- вспышки на коже ядра
	for _ = 1, many(8, 3) do
		local n = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
		local s = rc * rng:NextNumber(0.28, 0.5)
		part(m, BALL, V3(s, s, s * 0.5), CFrame.lookAt(at + n * (rc * 0.98), at + n * 3), Kit.STAR, NEON)
	end
	return c
end

function M.plant(m)
	local RX = 10
	local GROUND = RX * (0.57 - Common.PAD)
	local function groundAt(rr)
		return math.max(domeY(RX, rr), GROUND)
	end
	local rng = Random.new(8301)

	----------------------------------------------------------------
	-- Земля: пыль, галька, кратеры, упавшие звёзды, парящие осколки
	----------------------------------------------------------------
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	ring(m, V3(0, GROUND, 0), 7.8, 16, 1.2, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 8302, SLATE, 0.4, 0.6)
	ring(m, V3(0, GROUND + 0.25, 0), 6.4, 10, 0.5, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 8303, NEON, 0.2, 0.9)
	Kit.crater(m, V3(6.4, GROUND, 4.0), 1.3, Kit.DUST_L, Kit.INK, 8304)
	Kit.crater(m, V3(-3.0, GROUND, 7.0), 1.0, Kit.DUST_L, Kit.INK, 8305)
	Kit.crater(m, V3(5.5, GROUND, -5.5), 0.9, Kit.DUST_L, Kit.INK, 8306)
	Kit.crater(m, V3(-6.6, GROUND, -3.6), 1.1, Kit.DUST_L, Kit.INK, 8307)
	Kit.crater(m, V3(-7.0, GROUND, 2.6), 0.8, Kit.DUST_L, Kit.INK, 8308)
	for i = 1, many(6, 3) do
		local a = i * 1.05 + 0.9
		Kit.shard(m, V3(math.cos(a) * 9.2, GROUND + 2.6 + i * 1.5, math.sin(a) * 8.8), 2.4 + (i % 3) * 0.6, 0.85,
			Kit.OBSIDIAN, (i % 2 == 0) and Kit.MAGENTA or Kit.CYAN, nil, 8306 + i)
	end

	----------------------------------------------------------------
	-- Подставка: обсидиановый валун с жилами, друза призм, кольцо
	-- мелких кристаллов, четыре когтя к ядру
	----------------------------------------------------------------
	local PED = GROUND + 2.4
	part(m, BALL, V3(11.0, 5.2, 10.0), CFrame.new(0, GROUND + 0.4, 0) * CFrame.Angles(0, 0.4, 0), ROCK, SLATE)
	part(m, BALL, V3(8.0, 4.6, 7.4), CFrame.new(1.2, GROUND + 1.6, -0.8) * CFrame.Angles(0, -0.5, 0), ROCK_L, SLATE)
	part(m, BALL, V3(6.2, 3.6, 6.6), CFrame.new(-1.4, GROUND + 2.0, 1.0), ROCK, SLATE)
	-- бирюзовые жилы по валуну
	for i = 1, many(10, 4) do
		local a = rng:NextNumber(0, math.pi * 2)
		local p0 = V3(math.cos(a) * 4.6, GROUND + rng:NextNumber(0.6, 2.4), math.sin(a) * 4.2)
		local p1 = p0 + V3(rng:NextNumber(-1.5, 1.5), rng:NextNumber(0.4, 1.4), rng:NextNumber(-1.5, 1.5))
		local v = rib(m, p0, p1, 0.2, (i % 2 == 0) and Kit.CYAN or Kit.VIOLET_L, NEON)
		if v then
			v.Transparency = 0.2
		end
	end
	-- друза: крупные призмы по валуну, наклон наружу
	local nd = many(20, 8)
	for i = 1, nd do
		local a = (i / nd) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local d = rng:NextNumber(2.0, 4.2)
		local w = rng:NextNumber(1.1, 1.9)
		local h = rng:NextNumber(3.0, 5.6)
		local base = V3(math.cos(a) * d, GROUND + 1.6 + (4.2 - d) * 0.35, math.sin(a) * d)
		local cf = CFrame.new(base) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-rng:NextNumber(10, 34))) * CFrame.Angles(0, rng:NextNumber(0, 1), 0)
		Kit.prism(m, cf, w, h, (i % 3 == 0) and CRYS_L or CRYS, (i % 4 == 0) and Kit.MAGENTA or Kit.CYAN, 0.3)
	end
	-- кольцо мелких кристаллов по кромке насыпи
	local ns = many(26, 8)
	for i = 1, ns do
		local a = (i / ns) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local d = rng:NextNumber(5.4, 7.2)
		local w = rng:NextNumber(0.5, 0.9)
		local h = rng:NextNumber(1.2, 2.4)
		local base = V3(math.cos(a) * d, groundAt(d) - 0.2, math.sin(a) * d)
		local cf = CFrame.new(base) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-rng:NextNumber(0, 40)))
		Kit.prism(m, cf, w, h, (i % 2 == 0) and CRYS or CRYS_M, (i % 3 == 0) and Kit.MAGENTA or Kit.CYAN, 0.25)
	end
	-- четыре когтя: высокие призмы от валуна внутрь, остриями к ядру.
	-- Призма растёт по +Y своей рамы, lookAt смотрит −Z в цель: +Y → −Z
	-- даёт Angles(−90°, 0, 0); с +90° коготь рос бы ОТ ядра
	local CORE = V3(0, GROUND + 15.5, 0)
	local RC = 2.2
	for k = 1, 4 do
		local a = (k / 4) * math.pi * 2 + 0.6
		local base = V3(math.cos(a) * 4.6, PED, math.sin(a) * 4.6)
		local tip = CORE + V3(math.cos(a) * 3.3, -RC * 2.1 * 0.62, math.sin(a) * 3.3)
		local len = (tip - base).Magnitude
		local cf = CFrame.lookAt(base, tip) * CFrame.Angles(rad(-90), 0, 0)
		Kit.prism(m, cf, 1.5, len * 0.78, CRYS, Kit.CYAN, 0.28)
		-- нить света от острия когтя в оболочку: коготь не просто
		-- подпирает ядро, а держит его
		local arc = rib(m, base:Lerp(tip, 0.9), CORE + (tip - CORE).Unit * (RC * 1.5), 0.2, Kit.STAR_W, NEON)
		if arc then
			arc.Transparency = 0.35
		end
		-- у основания когтя два мелких кристалла-спутника
		for j = 1, many(2, 1) do
			local b2 = base + V3(math.cos(a + j * 0.5) * 1.2, 0, math.sin(a + j * 0.5) * 1.2)
			Kit.prism(m, CFrame.new(b2) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-20 - j * 10)), 0.7, 1.8, CRYS_L, Kit.CYAN, 0.3)
		end
	end
	-- венец мелких призм на макушке валуна между когтями
	for k = 1, many(8, 4) do
		local a = (k / 8) * math.pi * 2 + 1.0
		local base = V3(math.cos(a) * 2.4, PED + 0.3, math.sin(a) * 2.2)
		Kit.prism(m, CFrame.new(base) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-8 - (k % 3) * 8)), 0.55 + (k % 2) * 0.15, 1.4 + (k % 3) * 0.4, (k % 2 == 0) and CRYS_M or CRYS, Kit.CYAN, 0.3)
	end
	-- россыпь крошечных кристаллов по насыпи между кольцом и валуном
	for k = 1, many(12, 5) do
		local a = k * 1.9 + 0.3
		local d = 4.9 + (k % 3) * 0.7
		local base = V3(math.cos(a) * d, groundAt(d) - 0.15, math.sin(a) * d)
		Kit.prism(m, CFrame.new(base) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, rad(-(k % 4) * 12)), 0.36 + (k % 2) * 0.12, 0.8 + (k % 3) * 0.3, (k % 3 == 0) and CRYS_M or CRYS_L, (k % 2 == 0) and Kit.MAGENTA or Kit.CYAN, 0.25)
	end

	----------------------------------------------------------------
	-- Ядро, силовые линии, пульс-обручи, аккреционный диск
	----------------------------------------------------------------
	local coreP = core(m, CORE, RC, rng)
	-- рама пульсара: +Y вдоль оси (наклон в плоскости XY)
	local rotEq = CFrame.Angles(0, 0, -AXIS_TILT)
	local AX = rotEq:VectorToWorldSpace(V3(0, 1, 0))
	-- дипольные силовые линии: петли от полюса к полюсу, бусины света
	local nl = many(6, 4)
	for k = 1, nl do
		local phi = (k / nl) * math.pi * 2 + 0.2
		local L = 6.2 + (k % 2) * 1.2
		local pts = {}
		local np = many(9, 6)
		for i = 0, np do
			local th = 0.14 * math.pi + (i / np) * 0.72 * math.pi
			pts[i + 1] = CORE + rotEq:VectorToWorldSpace(V3(L * math.sin(th) * math.cos(phi), RC * 2.25 * math.cos(th), L * math.sin(th) * math.sin(phi)))
		end
		local before = #m:GetChildren()
		tube(m, pts, 0.42, 0.26, (k % 2 == 0) and Kit.MAGENTA or Kit.CYAN, (k % 2 == 0) and Kit.MAGENTA or Kit.CYAN, NEON)
		local kids = m:GetChildren()
		for i = before + 1, #kids do
			kids[i].Transparency = 0.45
		end
		for j = 1, many(2, 1) do
			local p = pts[math.clamp(2 + j * 2, 1, #pts)]
			part(m, BALL, V3(0.62, 0.62, 0.62), CFrame.new(p), Kit.STAR_W, NEON)
		end
	end
	-- три обруча-пульса в экваторе, к краю прозрачнее и тоньше
	for i, r in ipairs({ 5.6, 7.9, 10.4 }) do
		hoop(m, CFrame.new(CORE) * rotEq, r, 0.5 - i * 0.08, 28, (i % 2 == 0) and Kit.CYAN or Kit.MAGENTA, 0.25 + i * 0.13)
	end
	-- аккреционный диск: плоский полупрозрачный эллипсоид в экваторе,
	-- искры в нём и кольцо света по кромке
	local disc = part(m, BALL, V3(15.0, 0.9, 15.0), CFrame.new(CORE) * rotEq, Kit.VIOLET_L, SP)
	disc.Transparency = 0.6
	local disc2 = part(m, BALL, V3(9.0, 1.4, 9.0), CFrame.new(CORE) * rotEq, SHELL_OUT, SP)
	disc2.Transparency = 0.65
	for _ = 1, many(30, 10) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(4.8, 7.6)
		local s = rng:NextNumber(0.2, 0.42)
		local p = CORE + rotEq:VectorToWorldSpace(V3(math.cos(a) * d, rng:NextNumber(-0.4, 0.4), math.sin(a) * d))
		part(m, BALL, V3(s, s, s), CFrame.new(p), (d > 6.5) and Kit.CYAN or Kit.STAR, NEON)
	end
	lightRing(coreP, CFrame.new(CORE) * rotEq, 7.7, 1.6, Kit.MAGENTA, Kit.CYAN, 0.5, "Rim")

	----------------------------------------------------------------
	-- Два луча пульсара: вверх в небо и вниз до лужи света на земле
	----------------------------------------------------------------
	local up = CORE + AX * (RC * 2.1)
	beam(coreP, up, CORE + AX * 22, 2.2, 6.0, Kit.CYAN, Kit.VIOLET_L, 0.25, 0.95, "JetUp")
	beam(coreP, up, CORE + AX * 18, 0.8, 2.0, Kit.STAR_W, Kit.CYAN, 0.05, 0.9, "JetUpCore")
	local tdown = (CORE.Y - GROUND) / math.cos(AXIS_TILT)
	local pool = CORE - AX * tdown
	beam(coreP, CORE - AX * (RC * 2.1), pool, 2.2, 5.0, Kit.CYAN, Kit.VIOLET_L, 0.25, 0.7, "JetDown")
	beam(coreP, CORE - AX * (RC * 2.1), pool, 0.8, 1.8, Kit.STAR_W, Kit.CYAN, 0.05, 0.6, "JetDownCore")
	local pl = part(m, BALL, V3(7.4, 0.3, 6.8), CFrame.new(pool + V3(0, 0.12, 0)), Kit.CYAN, NEON)
	pl.Transparency = 0.55
	local pl2 = part(m, BALL, V3(3.6, 0.36, 3.2), CFrame.new(pool + V3(0, 0.14, 0)), Kit.STAR_W, NEON)
	pl2.Transparency = 0.3
	ring(m, pool + V3(0, 0.1, 0), 3.4, 10, 0.42, { Kit.CYAN, Kit.STAR_W }, 8320, NEON, 0.15, 0.7)

	----------------------------------------------------------------
	-- Орбиты с осколками, левитирующие кристаллы, нити света
	----------------------------------------------------------------
	local rotA = Kit.orbit(m, CORE, 12.4, CFrame.Angles(rad(70), 0, rad(20)), Kit.CYAN, 0.3)
	for i = 1, many(7, 3) do
		local a = i * 0.9 + 0.3
		local p = CORE + rotA:VectorToWorldSpace(V3(math.cos(a) * 12.4, 0, math.sin(a) * 12.4))
		Kit.shard(m, p, 1.8 + (i % 2) * 0.6, 0.7, Kit.OBSIDIAN, (i % 2 == 0) and Kit.CYAN or Kit.MAGENTA, nil, 8330 + i)
	end
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.8
		local p = CORE + rotA:VectorToWorldSpace(V3(math.cos(a) * 12.4, 0, math.sin(a) * 12.4))
		local s = 0.7 + (i % 2) * 0.3
		part(m, BALL, V3(s, s, s), CFrame.new(p), (i % 2 == 0) and Kit.STAR_W or Kit.DUST_L, (i % 2 == 0) and NEON or SLATE)
	end
	-- левитирующие кристаллы между подставкой и ядром, тянутся к ядру
	local nlv = many(10, 4)
	for i = 1, nlv do
		local a = (i / nlv) * math.pi * 2 + 0.9
		local d = 6.4 + (i % 3) * 1.1
		local y = GROUND + 6.0 + (i % 4) * 1.6
		local base = V3(math.cos(a) * d, y, math.sin(a) * d)
		local toCore = (CORE - base).Unit
		local cf = CFrame.lookAt(base, base + toCore) * CFrame.Angles(rad(-90), 0, 0)
		local w = 0.6 + (i % 2) * 0.3
		Kit.prism(m, cf, w, 2.0 + (i % 3) * 0.6, (i % 3 == 0) and CRYS_M or CRYS_L, (i % 2 == 0) and Kit.CYAN or Kit.MAGENTA, 0.3)
		-- нить света от ядра к кристаллу
		if i % 2 == 0 then
			local v = rib(m, CORE + toCore * (-RC * 2.0), base + toCore * 1.2, 0.16, Kit.STAR_W, NEON)
			if v then
				v.Transparency = 0.5
			end
		end
	end

	----------------------------------------------------------------
	-- Звёзды и искры
	----------------------------------------------------------------
	for i = 1, many(6, 3) do
		local a = i * 1.5 + 0.4
		Kit.star(m, CORE + V3(math.cos(a) * 13.0, 5.0 - i * 2.0, math.sin(a) * 12.0), 0.32, (i % 2 == 0) and Kit.CYAN or Kit.STAR, 3)
	end
	speck(m, CORE, 14, 8, many(70, 10), 0.34, { Kit.STAR, Kit.CYAN, Kit.VIOLET_L, Kit.MAGENTA }, 8341, NEON)
	speck(m, V3(0, GROUND + 1.0, 0), 8.6, 0.8, many(8, 3), 0.5, { Kit.DUST_L, Kit.IRON }, 8342, SLATE)
end

function M.seed(m)
	-- пыль, галька, камень-подушка
	part(m, BALL, V3(12, 1.4, 11), CFrame.new(0, 0.4, 0), Kit.DUST, SLATE)
	ring(m, V3(0, 0.6, 0), 5.2, 7, 1.1, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 8402, SLATE, 0.3, 0.55)
	part(m, BALL, V3(7.0, 2.6, 6.4), CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0.5, 0), ROCK, SLATE)
	part(m, BALL, V3(4.6, 2.0, 4.2), CFrame.new(0.8, 2.2, -0.4), ROCK_L, SLATE)

	-- яйцо-звезда: обсидиановое зерно, стоит на носу с наклоном
	local RXn, RYn, RZn = 3.7, 5.2, 3.7
	local cf = CFrame.new(0, 7.9, 0) * CFrame.Angles(rad(-12), 0.5, rad(10))
	kernel(m, cf, RXn, RYn, RZn, EGG, EGG_D, EGG_L, SP)
	freckle(m, cf, RXn, RYn, RZn, 8, 0.5, { EGG_L, Kit.IRON }, 8403, SP, { -0.75, 0.2 })
	-- светящиеся трещины: ЛОМАНЫЕ, случайным ходом по коже яйца (ровные
	-- меридианы читались полосами краски), на стыках звеньев искры
	local rng = Random.new(8404)
	local function skin(a, e)
		local el = math.asin(math.clamp(e, -0.9, 0.9))
		local ce = math.cos(el)
		return (cf * CFrame.new(math.cos(a) * ce * RXn * 1.04, math.sin(el) * RYn * 1.04, math.sin(a) * ce * RZn * 1.04)).Position
	end
	for k = 1, many(6, 4) do
		local a = k * 1.05 + 0.2
		local e = rng:NextNumber(-0.55, 0.15)
		local prev = skin(a, e)
		local col = (k % 3 == 0) and Kit.STAR_W or Kit.CYAN
		for i = 1, many(5, 3) do
			a += rng:NextNumber(-0.42, 0.42)
			e += rng:NextNumber(0.12, 0.3)
			local p = skin(a, e)
			local v = rib(m, prev, p, 0.36 - i * 0.03, col, NEON)
			if v then
				v.Transparency = 0.08
			end
			if i % 2 == 0 then
				local n = (p - cf.Position).Unit
				part(m, BALL, V3(0.4, 0.4, 0.4), CFrame.new(p + n * 0.15), Kit.STAR, NEON)
			end
			prev = p
		end
	end
	-- глазок света у стыка трещин: сквозь скорлупу бьёт первый луч
	local eyeN = V3(0.55, 0.35, 0.76).Unit
	local eyeAt = cf:PointToWorldSpace(V3(eyeN.X * RXn, eyeN.Y * RYn, eyeN.Z * RZn))
	local eyeOut = cf:VectorToWorldSpace(eyeN)
	part(m, BALL, V3(1.5, 1.1, 0.5), CFrame.lookAt(eyeAt, eyeAt + eyeOut), Kit.STAR, NEON)
	local eyeHalo = part(m, BALL, V3(2.6, 2.0, 0.9), CFrame.lookAt(eyeAt + eyeOut * 0.1, eyeAt + eyeOut * 3), Kit.CYAN, SP)
	eyeHalo.Transparency = 0.6
	-- колыбель из четырёх призм на камне, остриями к яйцу
	for k = 1, 4 do
		local a = (k / 4) * math.pi * 2 + 0.4
		local base = V3(math.cos(a) * 3.4, 2.4, math.sin(a) * 3.2)
		local tip = cf.Position + V3(math.cos(a) * 3.4, -1.6, math.sin(a) * 3.4)
		local pcf = CFrame.lookAt(base, tip) * CFrame.Angles(rad(-90), 0, 0)
		Kit.prism(m, pcf, 0.9 + (k % 2) * 0.2, (tip - base).Magnitude * 0.8, (k % 2 == 0) and CRYS or CRYS_L, (k % 2 == 0) and Kit.MAGENTA or Kit.CYAN, 0.3)
	end
	-- первый обруч-пульс вокруг яйца и искра на макушке
	local orot = CFrame.Angles(rad(24), 0, rad(-12))
	hoop(m, CFrame.new(cf.Position + V3(0, 0.4, 0)) * orot, 6.8, 0.3, 12, Kit.MAGENTA, 0.3)
	local topP = (cf * CFrame.new(0, RYn * 1.02, 0)).Position
	Kit.star(m, topP + V3(0, 1.2, 0), 0.5, Kit.STAR_W, 2)
	speck(m, cf.Position + V3(0, 2, 0), 5.0, 3.0, many(6, 3), 0.28, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 8410, NEON)
end

return M
