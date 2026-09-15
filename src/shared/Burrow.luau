--!nonstrict
-- Нора с семечком. Базовая форма одинакова во всех биомах: диск потревоженной
-- почвы, тёмное жерло, трещины от обода и белое рваное свечение внутри. По ней
-- игрок узнаёт нору и её размер, поэтому трогать её стиль не имеет права.
--
-- Венец и то, что насыпано вокруг, задаёт стиль из BurrowStyles: у каждого
-- биома свой. Без стиля берётся "default" — глиняные осколки, то, что стоит
-- на карте с самого начала.
--
-- Две плотности. Стенд строит полную, карта — облегчённую: тот же силуэт,
-- примерно вдвое меньше деталей, потому что шесть десятков нор в полной
-- детализации в бюджет не влезают.
--
-- Из чего собрана, снаружи внутрь: диск потревоженной почвы, уступ, рваный
-- обод, ОТВАЛ (кольцо комьев с сухими макушками), вздыбленные плиты корки,
-- крошка, трещины, галька; в жерле — корни со стенок, галька по кромке,
-- венец биома, у средних и крупных белые нити света сквозь корку, искры
-- над жерлом и само рваное свечение.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.BurrowKit)
local Styles = require(ReplicatedStorage.Shared.BurrowStyles)

local Common = Kit.Common
local part = Common.part
local C, BALL, BLOCK, CYL = Common.C, Common.BALL, Common.BLOCK, Common.CYL
local NEON = Common.NEON
local GROUND = Enum.Material.Ground

local Burrow = {}
local LIGHT = Kit.LIGHT

-- R — радиус норы, soil — пара цветов почвы биома, lean — облегчённая версия,
-- style — ключ венца из BurrowStyles.
function Burrow.build(R: number, seed: number, soil: { Color3 }?, lean: boolean?, style: string?): Model
	local m = Instance.new("Model")
	m.Name = "Burrow"
	local r = Random.new(seed)
	local s = R / 12
	local SOIL = (soil and soil[1]) or C(66, 46, 34)
	local SOIL_D = (soil and soil[2]) or C(46, 32, 24)
	-- Галька берёт цвет от почвы биома, а не из глиняной палитры: кремовые
	-- окатыши на чёрном базальте выдавали, что нора везде одна и та же.
	local PEBBLE_C = SOIL:Lerp(C(255, 255, 255), 0.22)

	-- Толщина диска и его подъём идут через s, как и всё остальное. Абсолютные
	-- 1.6 и 0.8 верны только для R=12: на мелкой лунке они делали чёрный столбик
	-- выше, чем сама лунка в ширину.
	part(m, CYL, Vector3.new(1.6 * s, R * 2.55, R * 2.55),
		CFrame.new(0, 0.8 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL, GROUND)

	-- средний уступ: кратер получает две ступени вместо одной плоской плиты
	part(m, CYL, Vector3.new(1.1 * s, R * 1.78, R * 1.78),
		CFrame.new(0, 1.18 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL_D, GROUND)

	-- рваный обод
	local NE = math.clamp(math.floor(R * 1.1) + 5, lean and 9 or 12, lean and 16 or 22)
	for k = 0, NE - 1 do
		local a = (k / NE) * math.pi * 2 + r:NextNumber(-0.08, 0.08)
		local d = R * r:NextNumber(1.12, 1.34)
		local sz = r:NextNumber(3.4, 6.4) * s
		-- комья, не кубы: блочный обод читался пиксельной шахматкой
		part(m, BALL, Vector3.new(sz, r:NextNumber(1.4, 2.4) * s, sz * r:NextNumber(0.7, 1.2)),
			CFrame.new(math.cos(a) * d, 1.1 * s, math.sin(a) * d) * CFrame.Angles(0, -a + r:NextNumber(-0.5, 0.5), 0),
			(k % 3 == 0) and SOIL_D or SOIL, GROUND)
	end

	-- Отвал: кольцо комьев вынутой земли за ободом. Без него нора читалась
	-- наклейкой на земле — рыхлый вал с сухими светлыми макушками даёт ей
	-- объём и говорит, что здесь копали. Комья круглые, а не осколки: осколки
	-- принадлежат венцу биома.
	local DRY = SOIL:Lerp(C(255, 255, 255), 0.26)
	local NB = math.clamp(math.floor(R * 1.3) + 7, lean and 9 or 12, lean and 18 or 26)
	for k = 0, NB - 1 do
		local a = (k / NB) * math.pi * 2 + r:NextNumber(-0.12, 0.12)
		local d = R * r:NextNumber(1.22, 1.48)
		local w = r:NextNumber(3.2, 6.2) * s
		local h = r:NextNumber(1.8, 3.4) * s
		part(m, BALL, Vector3.new(w, h, w * r:NextNumber(0.75, 1.05)),
			CFrame.new(math.cos(a) * d, 0.9 * s + h * 0.35, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(k % 3 == 0) and SOIL_D or SOIL, GROUND)
		if k % 3 == 1 then
			part(m, BALL, Vector3.new(w * 0.55, h * 0.4, w * 0.5),
				CFrame.new(math.cos(a) * d, 0.9 * s + h * 0.72, math.sin(a) * d), DRY, GROUND)
		end
	end

	-- Вздыбленная корка: плиты земли, отогнутые наружу, как будто её вскрыли
	-- изнутри. С крошечной норы снимаются — на ней плиты шире неё самой.
	if R >= 5 then
		local NPL = math.clamp(math.floor(R * 0.4) + 3, 4, lean and 7 or 9)
		for k = 0, NPL - 1 do
			local a = (k / NPL) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
			local d = R * r:NextNumber(1.12, 1.32)
			local w = r:NextNumber(3.0, 5.6) * s
			-- плита — сплюснутый эллипсоид, не блок: блок торчал углами
			part(m, BALL, Vector3.new(w, 0.7 * s, w * r:NextNumber(0.6, 0.9)),
				CFrame.new(math.cos(a) * d, 1.7 * s, math.sin(a) * d) * CFrame.Angles(0, -a, 0)
					* CFrame.Angles(0, 0, math.rad(r:NextNumber(-34, -14))),
				DRY, GROUND)
		end
	end

	-- Корни, торчащие из стенки жерла внутрь: два звена от обода к центру
	-- и вниз. На чёрном жерле они и делают его ямой, а не диском.
	local ROOT, ROOT_D = C(150, 112, 70), C(116, 84, 52)
	local NR = math.clamp(math.floor(R * 0.35) + 2, 3, lean and 5 or 7)
	for k = 0, NR - 1 do
		local a = (k / NR) * math.pi * 2 + r:NextNumber(-0.4, 0.4)
		local from = Vector3.new(math.cos(a) * R * 0.98, 1.5 * s, math.sin(a) * R * 0.98)
		local mid = Vector3.new(math.cos(a + 0.12) * R * 0.74, 1.15 * s, math.sin(a + 0.12) * R * 0.74)
		local tip = Vector3.new(math.cos(a - 0.1) * R * 0.58, 0.7 * s, math.sin(a - 0.1) * R * 0.58)
		local w = r:NextNumber(0.5, 0.9) * s
		part(m, CYL, Vector3.new((mid - from).Magnitude + w, w, w), CFrame.lookAt(from:Lerp(mid, 0.5), mid) * CFrame.Angles(0, math.rad(90), 0), ROOT, Common.WOOD)
		part(m, CYL, Vector3.new((tip - mid).Magnitude + w * 0.6, w * 0.6, w * 0.6), CFrame.lookAt(mid:Lerp(tip, 0.5), tip) * CFrame.Angles(0, math.rad(90), 0), ROOT_D, Common.WOOD)
	end

	-- Следы когтей: по три параллельные борозды, радиально, у обода.
	local NCL = lean and 2 or 3
	for k = 1, NCL do
		local a = r:NextNumber(0, 6.3)
		local d = R * r:NextNumber(1.05, 1.3)
		local base = CFrame.new(math.cos(a) * d, 1.62 * s, math.sin(a) * d) * CFrame.Angles(0, -a, 0)
		for j = -1, 1 do
			part(m, BLOCK, Vector3.new(r:NextNumber(2.4, 4.0) * s, 0.25 * s, 0.32 * s), base * CFrame.new(0, 0, j * 0.7 * s), SOIL_D, GROUND)
		end
	end

	-- выброшенная крошка дальше отвала: без неё край обрывается слишком чисто
	local ND = lean and math.clamp(math.floor(R * 0.6) + 3, 4, 9) or 12
	for _ = 1, ND do
		local a, d = r:NextNumber(0, 6.3), r:NextNumber(R * 1.5, R * 1.95)
		local sz = r:NextNumber(1.4, 3.0) * s
		part(m, BALL, Vector3.new(sz, 0.9 * s, sz * 0.8),
			CFrame.new(math.cos(a) * d, 0.5 * s, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0), SOIL_D, GROUND)
	end

	-- трещины от обода наружу
	local NC = math.clamp(math.floor(R * 0.7) + 4, 5, lean and 9 or 12)
	for k = 0, NC - 1 do
		local a = (k / NC) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
		Kit.crack(m, a, R * 1.14, r:NextNumber(4.0, 9.5) * s, r:NextNumber(0.7, 1.2) * s, 0.62 * s, SOIL_D)
	end

	-- галька вокруг: несколько окатышей, чтобы земля не была пустой
	local NP = math.clamp(math.floor(R * 0.5) + 2, 3, lean and 7 or 10)
	for _ = 1, NP do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(1.35, 2.0)
		local sz = r:NextNumber(1.2, 2.6) * s
		part(m, BALL, Vector3.new(sz, sz * r:NextNumber(0.45, 0.7), sz * r:NextNumber(0.8, 1.2)),
			CFrame.new(math.cos(a) * d, 0.5 * s, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			PEBBLE_C, Common.SLATE)
	end

	-- тёмное жерло, чтобы дыра читалась глубиной, а не наклейкой
	part(m, CYL, Vector3.new(2.2 * s, R * 1.12, R * 1.12),
		CFrame.new(0, 1.0 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(28, 20, 15), GROUND)

	-- галька, вросшая в самый обод жерла
	local NE2 = math.clamp(math.floor(R * 0.4) + 3, 4, lean and 7 or 10)
	for k = 0, NE2 - 1 do
		local a = (k / NE2) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
		local sz = r:NextNumber(0.9, 1.7) * s
		part(m, BALL, Vector3.new(sz, sz * 0.7, sz * 0.9),
			CFrame.new(math.cos(a) * R * 1.0, 1.6 * s, math.sin(a) * R * 1.0) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			PEBBLE_C, Common.SLATE)
	end

	-- венец биома
	local st = Styles.by[style or "default"] or Styles.by.default
	st.rim(m, { R = R, s = s, r = r, lean = lean, soil = SOIL, dark = SOIL_D, style = st.key })

	-- У средней норы и крупнее свет сочится сквозь трещины в корке вокруг
	-- жерла: белые нити от жерла к венцу. Белые — как и всё свечение норы,
	-- цвет остаётся мутации.
	if R >= 10 then
		local NLK = math.clamp(math.floor(R * 0.3) + 3, 4, lean and 6 or 9)
		for k = 0, NLK - 1 do
			local a = (k / NLK) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
			local d0, d1 = R * 0.58, R * r:NextNumber(0.8, 0.94)
			local mid = (d0 + d1) / 2
			local leak = part(m, BLOCK, Vector3.new(r:NextNumber(0.35, 0.6) * s, 0.3 * s, d1 - d0),
				CFrame.lookAt(Vector3.new(math.cos(a) * mid, 1.66 * s, math.sin(a) * mid), Vector3.new(0, 1.66 * s, 0)), LIGHT, NEON)
			leak.Transparency = 0.15
		end
	end

	-- Маяк: столб белого света из жерла в небо, чтобы нору было видно
	-- с другого конца локации. Beam, а не цилиндр: лента всегда повёрнута
	-- к камере, у неё есть градиент прозрачности к вершине и на ней нет
	-- швов. Высота и ширина растут с норой: колоссальная светит на семьдесят
	-- студов, крошечная — на двадцать. Белый, как и всё свечение норы:
	-- цвет остаётся мутации.
	local H = math.clamp(R * 3.4 + 16, 20, 72)
	local W = math.clamp(R * 0.45, 0.9, 6)
	local mast = part(m, BLOCK, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 1.2 * s, 0), LIGHT, NEON)
	mast.Name = "Mast"
	mast.Transparency = 1
	local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 0, 0); a0.Parent = mast
	local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, H, 0); a1.Parent = mast
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Color = ColorSequence.new(LIGHT)
	beam.Width0, beam.Width1 = W, W * 0.55
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.35, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = mast
	-- второй, узкий и ярче — сердцевина столба
	local core = Instance.new("Beam")
	core.Attachment0, core.Attachment1 = a0, a1
	core.Color = ColorSequence.new(LIGHT)
	core.Width0, core.Width1 = W * 0.35, W * 0.15
	core.FaceCamera = true
	core.LightEmission = 1
	core.LightInfluence = 0
	core.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.5, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	core.Parent = mast

	-- Искры, поднимающиеся из жерла: частицы, а не детали, — они летят
	-- и гаснут сами, ничего не тикая на сервере.
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(LIGHT)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = math.clamp(math.floor(R * 0.8) + 3, 3, 14)
	pe.Lifetime = NumberRange.new(1.4, 2.4)
	pe.Speed = NumberRange.new(2 + R * 0.15, 4 + R * 0.25)
	pe.SpreadAngle = Vector2.new(18, 18)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, 1.5, 0)
	local ps = math.clamp(R * 0.14 + 0.5, 0.6, 2.4)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, ps), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.RotSpeed = NumberRange.new(-60, 60)
	pe.Parent = mast
	-- у источника частиц нужен объём, из которого они вылетают
	mast.Size = Vector3.new(R * 0.9, 0.2, R * 0.9)

	-- Искры над жерлом: мелкие белые точки в воздухе — «здесь что-то есть».
	local NS = lean and math.clamp(math.floor(R * 0.3) + 2, 3, 5) or math.clamp(math.floor(R * 0.4) + 3, 4, 8)
	for _ = 1, NS do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(0.1, 0.5)
		local sz = r:NextNumber(0.25, 0.5) * s
		local sp = part(m, BALL, Vector3.new(sz, sz, sz),
			CFrame.new(math.cos(a) * d, r:NextNumber(2.4, 6.0) * s, math.sin(a) * d), LIGHT, NEON)
		sp.Transparency = 0.1
	end

	-- Свет рваным пятном, а не диском. Ровный круг читается лампой, вкрученной
	-- в землю; пролом даёт неровный контур. Пятно собирается из перекрывающихся
	-- эллипсоидов, их объединение и даёт эту неровность. Пяти ровных долек мало:
	-- выходит мультяшное облачко с одинаковыми буграми по кругу.
	--
	-- Свой генератор: иначе пятно менялось бы от того, сколько деталей потратил
	-- венец, и на стенде варианты нельзя было бы сравнивать между собой.
	local gr8 = Random.new(seed + 7777)
	local NG = math.clamp(math.floor(R * 0.35) + 7, 7, 11)
	local gr = R * 0.34
	for k = 0, NG - 1 do
		local a = (k / NG) * math.pi * 2 + gr8:NextNumber(-0.42, 0.42)
		local d = gr * gr8:NextNumber(0.26, 0.74)
		local w = gr * gr8:NextNumber(0.80, 1.60)
		local g = part(m, BALL, Vector3.new(w, R * 0.36, w * gr8:NextNumber(0.80, 1.26)),
			CFrame.new(math.cos(a) * d, 0.98 * s, math.sin(a) * d) * CFrame.Angles(0, gr8:NextNumber(0, 3), 0),
			LIGHT, NEON)
		g.Transparency = 0
	end

	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CastShadow = false
		end
	end
	return m
end

-- Самая нижняя точка модели в мировом Y. Считать по Size нельзя: лежащий диск
-- отдаёт свой диаметр как высоту, и модель улетает в небо.
-- ЦВЕТ МАЯКА (15 сентября 2026; владелец: «если спавнится легендарная
-- или секретная семечка — столбик света жёлто-оранжевый у легендарки
-- и чёрный у секретки»). Само свечение норы остаётся белым — цвет
-- мутации никуда не уехал, — красится только столб и искры. Чёрный
-- столб аддитивом невидим (LightEmission складывает с небом), поэтому
-- у тёмного маяка эмиссия ноль и лента плотнее.
function Burrow.tint(m: Model, color: Color3, dark: boolean?)
	local mast = m:FindFirstChild("Mast")
	if not mast then return end
	for _, d in ipairs(mast:GetDescendants()) do
		if d:IsA("Beam") then
			d.Color = ColorSequence.new(color)
			d.LightEmission = dark and 0 or 1
			if dark then
				d.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.1),
					NumberSequenceKeypoint.new(0.5, 0.35),
					NumberSequenceKeypoint.new(1, 1),
				})
			end
		elseif d:IsA("ParticleEmitter") then
			d.Color = ColorSequence.new(color)
			d.LightEmission = dark and 0 or 1
		end
	end
end

function Burrow.floorY(m: Model): number
	local lo = math.huge
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, sz = p.CFrame, p.Size
			local ex = math.abs(cf.RightVector.Y) * sz.X / 2
				+ math.abs(cf.UpVector.Y) * sz.Y / 2
				+ math.abs(cf.LookVector.Y) * sz.Z / 2
			lo = math.min(lo, cf.Position.Y - ex)
		end
	end
	return lo
end

-- Опускает модель так, чтобы её нижняя точка легла на groundY.
function Burrow.place(m: Model, x: number, groundY: number, z: number)
	local lift = groundY - Burrow.floorY(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Position = p.Position + Vector3.new(x, lift, z)
		end
	end
end

return Burrow
