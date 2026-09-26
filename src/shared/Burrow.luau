--!nonstrict
-- Нора с семечком. Базовая форма одинакова во всех биомах: диск потревоженной
-- почвы, тёмное жерло, трещины от обода и рваное свечение внутри — белое
-- у обычного семечка и в цвет редкости у остальных (Burrow.glow). По ней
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
local SP = Enum.Material.SmoothPlastic

local Burrow = {}
local LIGHT = Kit.LIGHT

-- R — радиус норы, soil — пара цветов почвы биома, lean — облегчённая версия,
-- style — ключ венца из BurrowStyles.
-- ПЛОТНОСТЬ КАРТЫ (17 сентября 2026; владелец: «плотность нор точно так же
-- оптимизируем, не сильно»): в облегчённой версии счётчики мусора вокруг
-- норы — отвал, корни, крошка, трещины, галька — множатся на LEAN_DENSITY.
-- Силуэт (обод, плиты корки, жерло, венец, свет, маяк) не трогается:
-- это то, по чему нора узнаётся и меряется. 0.8 — минус ~10 % деталей.
Burrow.leanDensity = 0.8

function Burrow.build(R: number, seed: number, soil: { Color3 }?, lean: boolean?, style: string?): Model
	local m = Instance.new("Model")
	m.Name = "Burrow"
	local r = Random.new(seed)
	local s = R / 12
	-- счётчик мусора с учётом плотности облегчённой версии, не ниже floor
	local function dense(count: number, floor: number): number
		if not lean then return count end
		return math.max(floor, math.floor(count * Burrow.leanDensity + 0.5))
	end
	-- МУЛЬТЯШНАЯ ПАЛИТРА (22 сентября 2026; владелец: «переделай норки так,
	-- чтобы подходили под наш дизайн карты»). Цвета почвы локаций писаны
	-- под прежнюю фактурную землю и на плоском SmoothPlastic читаются
	-- грязью: тон поднимается в HSV (яркость ×1.85, насыщенность как есть),
	-- тёмный выводится из него же — так почва каждой локации узнаётся,
	-- но светится как вся остальная карта.
	local function toon(col: Color3): Color3
		local h, sa, v = col:ToHSV()
		return Color3.fromHSV(h, math.min(0.92, sa), math.clamp(v * 1.85 + 0.06, 0, 0.95))
	end
	local SOIL = toon((soil and soil[1]) or C(66, 46, 34))
	local SOIL_D = (function()
		local h, sa, v = SOIL:ToHSV()
		return Color3.fromHSV(h, math.min(0.95, sa * 1.12), v * 0.72)
	end)()
	local SOIL_L = SOIL:Lerp(C(255, 252, 244), 0.30)

	-- ДВЕ ПЛОСКИЕ СТУПЕНИ вместо фактурного диска: тёмная шире, светлая
	-- поверх и чуть выше — так же устроены плиты дорожек и площадки
	-- на карте. Цилиндр в плане круглый, острого ребра на виду нет.
	part(m, CYL, Vector3.new(1.5 * s, R * 2.55, R * 2.55),
		CFrame.new(0, 0.75 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL_D, SP)
	part(m, CYL, Vector3.new(1.3 * s, R * 2.02, R * 2.02),
		CFrame.new(0, 1.15 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL, SP)
	-- светлая кромка по краю верхней ступени — «пунктир» плит карты
	local lip = part(m, CYL, Vector3.new(0.5 * s, R * 2.16, R * 2.16),
		CFrame.new(0, 1.5 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL_L, SP)
	lip.Transparency = 0.15

	-- ВАЛ ИЗ КОМЬЕВ: крупные окатанные комья вплотную друг к другу, два тона
	-- через один, у каждого второго светлая макушка. Мелкой крошки, трещин,
	-- следов когтей и гальки больше нет: на плоском цвете они читались
	-- мусором, а карта живёт крупными массами.
	-- ВЫСОТА КОМЬЕВ (22 сентября 2026; владелец: «детали больше в размерах,
	-- потому что очень плоско выходит»): ком был вдвое шире своей высоты
	-- и читался блином. Теперь высота 0.44–0.60 ширины, поверх вала второй
	-- ярус комьев поменьше — вал стал насыпью с силуэтом, а не кольцом.
	local NB = dense(math.clamp(math.floor(R * 0.55) + 6, lean and 7 or 9, lean and 11 or 14), 7)
	local topY = {}
	for k = 0, NB - 1 do
		local a = (k / NB) * math.pi * 2 + r:NextNumber(-0.06, 0.06)
		local d = R * r:NextNumber(1.12, 1.24)
		local w = R * r:NextNumber(0.46, 0.62)
		local h = w * r:NextNumber(0.56, 0.78)
		local cf = CFrame.new(math.cos(a) * d, 1.2 * s + h * 0.34, math.sin(a) * d)
			* CFrame.Angles(0, -a + r:NextNumber(-0.25, 0.25), math.rad(r:NextNumber(-8, 8)))
		part(m, BALL, Vector3.new(w, h, w * r:NextNumber(0.82, 1.0)), cf,
			(k % 2 == 0) and SOIL or SOIL_D, SP)
		if k % 2 == 0 then
			part(m, BALL, Vector3.new(w * 0.52, h * 0.44, w * 0.44),
				cf * CFrame.new(-w * 0.14, h * 0.42, 0), SOIL_L, SP)
		end
		topY[k] = { a = a, d = d, y = 1.2 * s + h * 0.84, w = w }
	end
	-- второй ярус: комья на плечах вала, ближе к жерлу — насыпь получает
	-- объём, а не остаётся плоским ожерельем
	local NT = dense(math.clamp(math.floor(NB * 0.55), 3, 7), 3)
	for k = 0, NT - 1 do
		local src = topY[math.floor(k * NB / NT)]
		if src then
			local w = src.w * r:NextNumber(0.52, 0.70)
			local h = w * r:NextNumber(0.62, 0.84)
			local a = src.a + r:NextNumber(-0.16, 0.16)
			local d = src.d * r:NextNumber(0.86, 0.96)
			part(m, BALL, Vector3.new(w, h, w * 0.9),
				CFrame.new(math.cos(a) * d, src.y + h * 0.28, math.sin(a) * d)
					* CFrame.Angles(0, r:NextNumber(0, 3), math.rad(r:NextNumber(-10, 10))),
				(k % 2 == 0) and SOIL_D or SOIL, SP)
		end
	end
	-- редкие комья снаружи вала: вал не обрывается по линейке
	local NO = dense(math.clamp(math.floor(R * 0.3) + 3, 3, lean and 5 or 7), 3)
	for k = 0, NO - 1 do
		local a = (k / NO) * math.pi * 2 + r:NextNumber(-0.4, 0.4)
		local d = R * r:NextNumber(1.48, 1.74)
		local w = R * r:NextNumber(0.24, 0.36)
		local h = w * r:NextNumber(0.62, 0.84)
		part(m, BALL, Vector3.new(w, h, w * r:NextNumber(0.8, 1.05)),
			CFrame.new(math.cos(a) * d, 0.95 * s + h * 0.3, math.sin(a) * d)
				* CFrame.Angles(0, r:NextNumber(0, 3), 0), (k % 2 == 0) and SOIL_D or SOIL, SP)
	end

	-- КОРНИ: три толстых окатанных корня из стенки жерла, по два звена
	-- с шаром в стыке — тот же язык, что у стволов мультяшных растений.
	local ROOT, ROOT_L = C(150, 104, 66), C(178, 132, 88)
	local NR = dense(math.clamp(math.floor(R * 0.2) + 2, 2, lean and 3 or 4), 2)
	for k = 0, NR - 1 do
		local a = (k / NR) * math.pi * 2 + r:NextNumber(-0.4, 0.4)
		local from = Vector3.new(math.cos(a) * R * 1.02, 1.55 * s, math.sin(a) * R * 1.02)
		local mid = Vector3.new(math.cos(a + 0.16) * R * 0.78, 1.1 * s, math.sin(a + 0.16) * R * 0.78)
		local tip = Vector3.new(math.cos(a - 0.1) * R * 0.6, 0.6 * s, math.sin(a - 0.1) * R * 0.6)
		local w = R * r:NextNumber(0.10, 0.14)
		part(m, CYL, Vector3.new((mid - from).Magnitude + w, w, w),
			CFrame.lookAt(from:Lerp(mid, 0.5), mid) * CFrame.Angles(0, math.rad(90), 0), ROOT, SP)
		part(m, BALL, Vector3.new(w * 1.12, w * 1.12, w * 1.12), CFrame.new(mid), ROOT_L, SP)
		part(m, CYL, Vector3.new((tip - mid).Magnitude + w * 0.7, w * 0.7, w * 0.7),
			CFrame.lookAt(mid:Lerp(tip, 0.5), tip) * CFrame.Angles(0, math.rad(90), 0), ROOT, SP)
	end

	-- ЖЕРЛО: тёмный диск в тон почвы, а не чёрная дыра — на плоской карте
	-- чистый чёрный читается провалом текстуры; под ним светлый ободок,
	-- а по кромке — тёмная стенка, чтобы дыра читалась ямой, а не наклейкой.
	local MOUTH = SOIL_D:Lerp(C(38, 30, 46), 0.62)
	part(m, CYL, Vector3.new(0.8 * s, R * 1.26, R * 1.26),
		CFrame.new(0, 1.66 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL_L, SP)
	part(m, CYL, Vector3.new(2.6 * s, R * 1.16, R * 1.16),
		CFrame.new(0, 1.3 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL_D, SP)
	part(m, CYL, Vector3.new(2.2 * s, R * 1.02, R * 1.02),
		CFrame.new(0, 1.05 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), MOUTH, SP)

	-- венец биома
	local st = Styles.by[style or "default"] or Styles.by.default
	st.rim(m, { R = R, s = s, r = r, lean = lean, soil = SOIL, dark = SOIL_D, style = st.key })

	-- У средней норы и крупнее свет сочится из-под вала: короткие
	-- окатанные лучи от жерла к кромке. Белые — цвет остаётся редкости.
	if R >= 10 then
		local NLK = math.clamp(math.floor(R * 0.2) + 3, 4, lean and 5 or 7)
		for k = 0, NLK - 1 do
			local a = (k / NLK) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
			local d0, d1 = R * 0.6, R * r:NextNumber(0.86, 1.0)
			local mid = (d0 + d1) / 2
			local leak = part(m, BALL, Vector3.new(r:NextNumber(0.5, 0.8) * s, 0.5 * s, d1 - d0),
				CFrame.lookAt(Vector3.new(math.cos(a) * mid, 1.7 * s, math.sin(a) * mid), Vector3.new(0, 1.7 * s, 0)), LIGHT, NEON)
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
	core.Name = "Core"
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
		sp.Name = "Spark"   -- Burrow.mark красит их радугой у мутировавшего семечка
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
-- ЦВЕТНОЙ МАЯК — ПЛОТНЕЕ И ТУСКЛЕЕ БЕЛОГО (15 сентября 2026; владелец:
-- «столб света тоже пусть горит цветом редкости»). На полной эмиссии
-- синяя и зелёная лента на фоне неба складывались с ним в белёсую
-- полосу — проверено рядом из шести нор с сотни студов. Эмиссия 0.35
-- и лента плотнее у основания: цвет кроет небо, а не складывается с ним.
function Burrow.tint(m: Model, color: Color3, dark: boolean?)
	local mast = m:FindFirstChild("Mast")
	if not mast then return end
	for _, d in ipairs(mast:GetDescendants()) do
		-- радуга мутации (Burrow.mark) — свой знак, редкость её не красит
		local rainbow = d.Name:sub(1, 5) == "Glint"
		if d:IsA("Beam") and not rainbow then
			d.Color = ColorSequence.new(color)
			d.LightEmission = dark and 0 or 0.35
			local core = d.Name == "Core"
			d.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, core and 0.05 or 0.15),
				NumberSequenceKeypoint.new(0.45, core and 0.3 or 0.4),
				NumberSequenceKeypoint.new(1, 1),
			})
		elseif d:IsA("ParticleEmitter") and not rainbow then
			d.Color = ColorSequence.new(color)
			d.LightEmission = dark and 0 or 1
		end
	end
end

-- ЦВЕТ СВЕЧЕНИЯ — РЕДКОСТЬ СЕМЕЧКА (15 сентября 2026; владелец: «редкая —
-- синим, обычная — белым, и каждая своим, чтобы игрок заранее знал»).
-- Красится всё, что светилось белым: рваное пятно в жерле, нити сквозь
-- корку, искры над жерлом и белый свет венца (пластинки грибов, крест
-- плиты майя). Маяк и его частицы не трогает — у них своё правило
-- (Burrow.tint). Белое узнаётся по цвету, а не по имени: деталей света
-- полсотни, и все идут через один Common.part, который почти-белое
-- не поднимает — LIGHT доезжает как есть. Обычной норе цвет не нужен,
-- она и так белая: Zones зовёт glow только для редкости выше Common.
function Burrow.glow(m: Model, color: Color3)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == NEON and d.Name ~= "Mast" then
			local c = d.Color
			if c.R > 0.96 and c.G > 0.96 and c.B > 0.94 then
				d.Color = color
				d:SetAttribute("Glow", true)   -- Burrow.reset вернёт белый
			end
		end
	end
end

-- НОРА ПЕРЕИСПОЛЬЗУЕТСЯ (17 сентября 2026; владелец: «оптимизируем норы,
-- не сильно»). Раскладка каждые четыре минуты сносила 28 000 деталей
-- и строила столько же новых — залп репликации каждому на сервере.
-- Теперь Zones.scatter берёт нору того же размера из прошлой раскладки
-- той же локации и ПЕРЕСТАВЛЯЕТ её: reset снимает всё, что зависит от
-- семечка (цвет редкости, маяк, радуга мутации, подсказка копания),
-- move переносит и поворачивает вокруг вертикали — на новом месте
-- под новым углом нора не узнаётся. Перенос — по одной записи CFrame
-- на деталь вместо создания детали со всеми свойствами.
function Burrow.reset(m: Model)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			if d:GetAttribute("Glow") then
				d.Color = LIGHT
				d:SetAttribute("Glow", nil)
			elseif d.Name == "Spark" then
				d.Color = LIGHT
			end
		end
	end
	local prompt = m:FindFirstChild("Prompt")
	if prompt then
		prompt:Destroy()
	end
	local mast = m:FindFirstChild("Mast")
	if not mast then return end
	for _, d in ipairs(mast:GetDescendants()) do
		if d.Name:sub(1, 5) == "Glint" then
			-- всё, что кладёт Burrow.mark: столб, обруч с его аттачментами,
			-- звёзды, пульс — узнаётся по префиксу, а не по списку имён,
			-- чтобы новая деталь метки не пережила переиспользование
			d:Destroy()
		elseif d:IsA("Beam") then
			d.Color = ColorSequence.new(LIGHT)
			d.LightEmission = 1
			local core = d.Name == "Core"
			d.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, core and 0.1 or 0.35),
				NumberSequenceKeypoint.new(core and 0.5 or 0.35, core and 0.5 or 0.6),
				NumberSequenceKeypoint.new(1, 1),
			})
		elseif d:IsA("ParticleEmitter") then
			d.Color = ColorSequence.new(LIGHT)
			d.LightEmission = 1
		end
	end
end

-- Перенос уже стоящей норы: центр жерла с (fromX, fromZ) на (x, z),
-- низ на groundY, поворот вокруг вертикали на yaw.
function Burrow.move(m: Model, fromX: number, fromZ: number, x: number, groundY: number, z: number, yaw: number)
	local lift = groundY - Burrow.floorY(m)
	local origin = CFrame.new(fromX, 0, fromZ)
	local to = CFrame.new(x, lift, z) * CFrame.Angles(0, yaw, 0)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CFrame = to * origin:ToObjectSpace(p.CFrame)
		end
	end
end

-- МУТАЦИЯ ВИДНА, НО НЕ КАКАЯ (17 сентября 2026; владелец: «на территории
-- не видно, мутирующая семечка или нет; должно показываться, что мутация
-- есть, но не какая — чтобы игрок заранее знал, какую вырывать»). Цвет
-- норы занят редкостью, поэтому знак мутации — РАДУГА: она не совпадает
-- ни с одной мутацией (у каждой свой один цвет) и ни с одной редкостью.
-- Какая именно мутация — по-прежнему узнаётся только в руках.
--
-- ВТОРОЙ ПРОХОД (18 сентября 2026; владелец в игре метку не увидел).
-- Первая версия — лента звёздочек по столбу маяка и девять искр в секунду —
-- на цветном столбе читалась тремя белёсыми крапинками даже вплотную:
-- звёздочки на полной эмиссии складывались с цветом столба в белое,
-- а радужная лента шла ПО столбу, то есть в каждой точке высоты была
-- одноцветной и терялась в цвете редкости. Теперь четыре знака, все
-- радужные — то есть несколько цветов ОДНОВРЕМЕННО, — и все масштабом
-- от R норы:
--   GlintRing  — обруч на земле вокруг отвала: ДВЕ полуокружности Безье
--                по двум аттачментам (не восемь хорд: дуга с CurveSize
--                4/3·ρ отклоняется от круга на 1.7 %, под шевронами
--                не видно), спектр разложен ПО КРУГУ — половина на дугу;
--                сверху — кольцо, с земли — полоса; шевроны бегут по кругу.
--   Glint      — столб вчетверо шире маяка ПОЗАДИ него (ZOffset < 0):
--                сплошная мягкая лента (wideBar, та же, что у лучей FX)
--                спектром по высоте — это дальний план, со 120 студов
--                крошечная нора читается только им (шевроны ажурны:
--                с такого расстояния от них оставалась белая палочка);
--                сердцевина остаётся цветом редкости.
--   GlintChev  — поверх ореола бегущие вверх шевроны — ближний план.
--   GlintStars — крупные четырёхлучевые звёзды (текстура из галереи
--                владельца, 244221535), радуга по времени жизни: звёзды
--                на разной высоте — разного цвета.
--   GlintPulse — мягкое кольцо (8271495905; толстые кольца 8099292743
--                и 1084991215 из той же галереи — с непрозрачным чёрным
--                фоном, рисовались квадратом), расходящееся от жерла
--                по земле раз в секунду, цвет плывёт по спектру.
-- Звёзды и пульс — частицы, и в снимках Edit они НЕ РИСУЮТСЯ (пробный
-- эмиттер на 30 частиц/с за три секунды не дал в кадре ни одной);
-- смотреть их можно только в Play. Столб и обруч — ленты, они в Edit
-- видны, по ним и выверено.
-- Плюс искры над жерлом — по кругу оттенков. Ламп нет: нор двести.
-- Эмиссия цветных лент ≤ 0.5 и глубокие тона — правило маяка: аддитив
-- на фоне неба выбеливается. Всё сидит на мачте под префиксом Glint:
-- Burrow.reset снимает по нему, Burrow.tint по нему же обходит.
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255,  50,  50)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 180,  30)),
	ColorSequenceKeypoint.new(0.34, Color3.fromRGB( 60, 230,  60)),
	ColorSequenceKeypoint.new(0.51, Color3.fromRGB( 40, 200, 255)),
	ColorSequenceKeypoint.new(0.68, Color3.fromRGB( 90,  80, 255)),
	ColorSequenceKeypoint.new(0.85, Color3.fromRGB(235,  50, 235)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255,  50,  50)),
})
-- текстуры из галереи владельца (VFXPacks, проверены на загрузку)
local TEX_STAR = "rbxassetid://244221535"    -- жирная четырёхлучевая звезда с обводкой
local TEX_RING = "rbxassetid://8271495905"   -- мягкое кольцо (у 8099292743 и 1084991215 фон непрозрачный — квадрат)
local TEX_CHEV = "rbxassetid://14051022203"  -- шевроны «»»» — бегут вдоль ленты
local TEX_BAR = "rbxassetid://3517446796"    -- широкая мягкая полоса (FX.wideBar, лучи гира)
-- кусок спектра от t0 до t1 (доли оборота) в семь ключей — под дугу обруча
local function spectrum(t0: number, t1: number): ColorSequence
	local keys = {}
	for k = 0, 6 do
		local t = k / 6
		keys[k + 1] = ColorSequenceKeypoint.new(t, Color3.fromHSV((t0 + (t1 - t0) * t) % 1, 0.85, 1))
	end
	return ColorSequence.new(keys)
end
function Burrow.mark(m: Model)
	local mast = m:FindFirstChild("Mast")
	if not mast or mast:FindFirstChild("Glint") then return end
	local R = m:GetAttribute("Radius") or (mast:IsA("BasePart") and mast.Size.X / 0.9) or 6
	local s = R / 12
	local a0, a1 = nil, nil
	for _, a in ipairs(mast:GetChildren()) do
		-- только штатные аттачменты маяка, по имени: свои зовутся Glint*
		if a:IsA("Attachment") and a.Name == "Attachment" then
			if a.Position.Y > 0.5 then
				a1 = a
			else
				a0 = a
			end
		end
	end
	if not (a0 and a1) then return end
	local W = math.clamp(R * 0.45, 0.9, 6)

	-- столб. Attachment0 — ВЕРХНИЙ: шевроны текстуры смотрят к Attachment0,
	-- и положительный TextureSpeed гонит текстуру к нему же (промерено
	-- пробной лентой: 4 студа/с при длине 80 — за 2.5 с сдвиг к нулевому
	-- концу), так шевроны и смотрят вверх, и бегут вверх. Ширина — у Width1,
	-- то есть внизу.
	local function column(name: string, tex: string, wTop: number, wBot: number, texLen: number, speed: number, z: number, aTop: number, aBot: number): Beam
		local b = Instance.new("Beam")
		b.Name = name
		b.Attachment0, b.Attachment1 = a1, a0
		b.Texture = tex
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = texLen
		b.TextureSpeed = speed
		b.Color = RAINBOW
		b.Width0, b.Width1 = wTop, wBot
		b.FaceCamera = true
		b.LightEmission = 0.45
		b.LightInfluence = 0
		b.ZOffset = z
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, aTop),
			NumberSequenceKeypoint.new(1, aBot),
		})
		b.Parent = mast
		return b
	end
	-- Нижний предел ширины — не от W: у крошечной норы W = 0.9, и ореол
	-- в 3.8 студа со 120 студов читался лишь оттенком; 5.5 — уже столб.
	local halo = math.max(W * 4.2, 5.5)
	local chev = math.max(W * 3.2, 4)
	column("Glint", TEX_BAR, halo * 0.55, halo, halo * 1.4, 0, -0.5, 0.5, 0.25)
	column("GlintChev", TEX_CHEV, chev * 0.6, chev, chev, 1.2, -0.3, 0.45, 0.2)

	-- обруч на земле: две полуокружности по двум аттачментам, спектр
	-- по кругу. Рецепт — рунический круг из галереи владельца (RNG-Aura-01):
	-- аттачменты БЕЗ поворота на ±ρ по Z, CurveSize ∓4/3·ρ у одной дуги
	-- и ±4/3·ρ у встречной. Контрольные точки Безье у Beam идут по оси X
	-- аттачмента (RightVector), а не по LookVector: первая проба ставила
	-- аттачменты lookAt-ом вдоль касательной, и дуги гнулись в небо
	-- аркой, а сверху читались прямой (промерено четырьмя пробными
	-- кольцами). Мачта стоит на 1.2·s над землёй (местный ноль модели —
	-- земля), лента шириной w лежит центром на половине своей ширины над
	-- землёй. FaceCamera здесь не нужен: и без него кольцо сверху —
	-- круг, с земли — полоса.
	local rho = R * 1.75
	local w = math.clamp(R * 0.7, 1.1, 6)
	local ringY = w * 0.5 + 0.15 - 1.2 * s
	local ringAtt = {}
	for k = 0, 1 do
		local a = Instance.new("Attachment")
		a.Name = "GlintAtt" .. k
		a.Position = Vector3.new(0, ringY, (k == 0 and -1 or 1) * rho)
		a.Parent = mast
		ringAtt[k] = a
	end
	local bend = rho * 4 / 3   -- кубическая Безье полуокружности, отклонение 1.7 %
	for k = 0, 1 do
		local b = Instance.new("Beam")
		b.Name = "GlintRing" .. k
		b.Attachment0, b.Attachment1 = ringAtt[k], ringAtt[1 - k]
		local sign = k == 0 and -1 or 1
		b.CurveSize0, b.CurveSize1 = sign * bend, -sign * bend
		b.Segments = 12
		b.Color = spectrum(k / 2, (k + 1) / 2)
		b.Width0, b.Width1 = w, w
		b.Texture = TEX_CHEV
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = w * 1.6
		b.TextureSpeed = 0.6
		b.LightEmission = 0.45
		b.LightInfluence = 0
		b.ZOffset = 0.3
		b.Transparency = NumberSequence.new(0.1)
		b.Parent = mast
	end

	-- звёзды: крупные, всплывают из жерла, цвет плывёт по спектру за жизнь
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "GlintStars"
	pe.Texture = TEX_STAR
	pe.Color = RAINBOW
	pe.LightEmission = 0.5
	pe.LightInfluence = 0
	pe.Rate = math.clamp(math.floor(R * 0.5) + 4, 4, 12)
	pe.Lifetime = NumberRange.new(2.4, 3.4)
	pe.Speed = NumberRange.new(2 + R * 0.12, 4 + R * 0.25)
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Acceleration = Vector3.new(0, 1.0, 0)
	local ps = math.clamp(R * 0.3 + 1.5, 1.7, 6)
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, ps * 0.5), NumberSequenceKeypoint.new(0.3, ps), NumberSequenceKeypoint.new(1, 0),
	})
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.RotSpeed = NumberRange.new(-90, 90)
	pe.Rotation = NumberRange.new(-45, 45)
	pe.Parent = mast

	-- пульс: кольцо расходится от жерла по земле. Эмиттер на своём
	-- аттачменте, а не на мачте: из объёма мачты кольцо рождалось бы
	-- не по центру, а сама мачта сидит на 1.2·s — ВНУТРИ диска почвы
	-- (0…1.6·s) и жерла (до 2.1·s), у колоссальной норы кольцо так и не
	-- вылезло бы из земли. Точка на 2.4·s — над диском и жерлом.
	-- Плашмя — VelocityPerpendicular при скорости вверх.
	local pulseAt = Instance.new("Attachment")
	pulseAt.Name = "GlintPulseAt"
	pulseAt.Position = Vector3.new(0, 1.2 * s, 0)
	pulseAt.Parent = mast
	local pulse = Instance.new("ParticleEmitter")
	pulse.Name = "GlintPulse"
	pulse.Texture = TEX_RING
	pulse.Color = RAINBOW
	pulse.LightEmission = 0.45
	pulse.LightInfluence = 0
	pulse.Rate = 0.9
	pulse.Lifetime = NumberRange.new(1.5, 1.5)
	pulse.Speed = NumberRange.new(0.25, 0.25)
	pulse.SpreadAngle = Vector2.new(0, 0)
	pulse.EmissionDirection = Enum.NormalId.Top
	pulse.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	pulse.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, rho * 0.6),
		NumberSequenceKeypoint.new(1, rho * 2.6),
	})
	pulse.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.6, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	pulse.ZOffset = 0.2
	pulse.Parent = pulseAt

	-- искры над жерлом — по кругу оттенков
	local i, n = 0, 0
	for _, d in ipairs(m:GetChildren()) do
		if d.Name == "Spark" then
			n += 1
		end
	end
	for _, d in ipairs(m:GetChildren()) do
		if d.Name == "Spark" and d:IsA("BasePart") then
			d.Color = Color3.fromHSV(i / math.max(1, n), 0.85, 1)
			i += 1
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
