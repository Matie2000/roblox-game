--!nocheck
-- СТРОИТЕЛЬ ОГОРОДОВ. Запускается из командной строки Studio в режиме Edit,
-- один раз; результат живёт в самом месте и сохраняется вместе с ним.
--
-- ПОЧЕМУ НЕ В src/. Rojo владеет только тремя контейнерами (server, client,
-- shared) и при каждом Connect приводит их к диску. Workspace принадлежит
-- Studio, и добавлять его в default.project.json нельзя — это отняло бы
-- у Studio уровень и затирало ручные правки. Но и оставлять дизайн только
-- в бинарнике места неправильно: его нельзя ни прочитать, ни повторить,
-- ни увидеть в диффе. Отсюда эта папка: код в git, результат в месте.
--
-- ЧТО СОХРАНЯЕТСЯ НЕПРИКОСНОВЕННЫМ. Скрипт трогает только декорацию:
-- сносит детали, лежащие прямо в Plot, и папки Frame, Glass, Gate. Из щита
-- пересобирает ТОЛЬКО стену с калиткой — её проём обязан совпадать с тем,
-- что видно глазами. Атрибуты самого огорода (Index, Center, Width, Depth,
-- Side, SoilTop, Accent), папка Bugs и модели Tiers/Tier1..3 остаются
-- на месте — на них завязан сервер. У ярусов переписываются только границы посадки
-- MinX/MaxX/MinZ/MaxZ, потому что грядка сменила размер.
--
-- ПЕРЕКЛАДИНА ЗОВЁТСЯ Header, И ЭТО ИМЯ ИЩЕТ Plots.label. Табличка
-- владельца висит на ней — единственное место, где она стоит по центру
-- калитки и не тонет в кустах. Раньше правило было «первым ребёнком Gate»,
-- и оно не пережило первого сохранения места: порядок детей Roblox
-- не обещает.
--
-- ВТОРОЙ ПРОХОД (сентябрь 2026, владелец: «площадка под лазерами очень
-- мало детализирована, столбам больше деталей, светяшки по контуру базы
-- одного цвета на всех»). Вход — крыльцо: три каменные ступени во всю
-- ширину проёма, щёчные стенки с колпаками и фонарями по краям, ящики
-- с цветами на них, порог-плита со светящейся вставкой (её красит Defense),
-- двускатный козырёк над перекладиной, фонари на кронштейнах у стоек
-- проёма, мощёная дорожка от ступеней к аллее. Стойки: каменный цоколь,
-- два железных обруча, карниз под колпаком, СВЕТЯЩАЯСЯ ГОЛОВА-ФОНАРЬ
-- с крышкой и шариком. Контур — неоновая лента по верху стекла и лампочки
-- на ней через шесть студов, у ВСЕХ огородов один цвет (C.glow): цвет
-- огорода остался табличке, кнопке обороны и цветкам. Наружный декор
-- (модели фермы из tools/decor-variant-2.lua) не трогается: строитель
-- сносит в Decor только свои детали, а кусты и бочку кладёт лишь тогда,
-- когда моделей там нет.
local Plots = workspace.Map.Plots

local C = {
	-- Пол СЕРЫЙ, а не белый: белая плита под яркостью 3 и блумом горела
	-- сплошным пятном, и кнопка в ней тонула.
	floor   = Color3.fromRGB(196, 200, 208),
	notch   = Color3.fromRGB(150, 154, 164),
	post    = Color3.fromRGB( 94,  66,  48),
	frame   = Color3.fromRGB( 72,  48,  34),
	cap     = Color3.fromRGB(240, 233, 214),
	lamp    = Color3.fromRGB(255, 252, 238),
	glass   = Color3.fromRGB(214, 238, 248),
	streak  = Color3.fromRGB(255, 255, 255),
	-- Земля и дерево ТЕПЛЕЕ, чем просятся на глаз в редакторе. Материал
	-- Ground кладёт поверх цвета серую крапчатую текстуру и съедает
	-- насыщенность: честный коричневый 112,78,56 на карте читался пыльно-
	-- серым. Растения свой подъём цвета получают в Common.part, а сюда он
	-- не достаёт — огород строится отдельно, и подъём ему вписан руками.
	rim     = Color3.fromRGB(168, 112,  60),
	divider = Color3.fromRGB(202, 142,  76),
	bedWall = Color3.fromRGB(104,  68,  42),
	soil    = Color3.fromRGB(128,  84,  50),
	bar     = Color3.fromRGB(255,  56,  52),
	mat     = Color3.fromRGB(255,  84,  24),
	leafA   = Color3.fromRGB( 74, 150,  56),
	leafB   = Color3.fromRGB( 98, 176,  72),
	wood    = Color3.fromRGB(128,  88,  54),
	band    = Color3.fromRGB( 66,  44,  30),
	-- ОДИН цвет контура на все шесть огородов: лента по верху стекла,
	-- лампочки на ней, головы стоек, фонари входа. Холодный, чтобы читался
	-- рядом с красными лазерами и оранжевым порогом, а не сливался с ними.
	glow    = Color3.fromRGB( 96, 205, 255),
	iron    = Color3.fromRGB( 58,  56,  64),
	stone   = Color3.fromRGB(168, 164, 158),
	stoneD  = Color3.fromRGB(128, 124, 120),
	stoneL  = Color3.fromRGB(198, 194, 186),
	slab    = Color3.fromRGB(188, 172, 146),   -- песчаник тропы базы
	slabD   = Color3.fromRGB(160, 144, 120),
	plank   = Color3.fromRGB(150, 104,  62),
	leafD   = Color3.fromRGB( 52, 118,  46),
	shade   = Color3.fromRGB( 40,  30,  24),
}
local SP, GL, NE, GR, WP = Enum.Material.SmoothPlastic, Enum.Material.Glass,
	Enum.Material.Neon, Enum.Material.Ground, Enum.Material.WoodPlanks

local FLOOR_TOP, GLASS_H = 2, 24
local GLASS_TOP = FLOOR_TOP + GLASS_H
local POST_H = 26
-- Дорожка между грядкой и стеклом. Без неё огород читается ящиком с землёй:
-- на референсе светлая полоса по краю и есть то, что делает его двором.
local END_WALK, SIDE_WALK = 10, 7
local NOTCH_R = 12               -- радиус выемки под кнопку обороны

local function part(parent, name, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material = mat or SP
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = parent
	return p
end
local function at(x, y, z) return CFrame.new(x, y, z) end

local function bush(parent, x, z, accent, scale)
	local k = scale or 1
	part(parent, "Bush", Vector3.new(6.4 * k, 5.4 * k, 6.4 * k), at(x, FLOOR_TOP + 1.9 * k, z), C.leafA, SP,
		{ Shape = Enum.PartType.Ball })
	part(parent, "Bush", Vector3.new(4.4 * k, 3.8 * k, 4.4 * k), at(x + 1.7 * k, FLOOR_TOP + 3.6 * k, z - 1.2 * k),
		C.leafB, SP, { Shape = Enum.PartType.Ball })
	if accent then
		part(parent, "Bloom", Vector3.new(1.5 * k, 1.5 * k, 1.5 * k),
			at(x + 1.7 * k, FLOOR_TOP + 5.4 * k, z - 1.2 * k), accent, NE, { Shape = Enum.PartType.Ball })
	end
end

local function rebuild(plot)
	local c = plot:GetAttribute("Center")
	local W = plot:GetAttribute("Width") or 150
	local D = plot:GetAttribute("Depth") or 90
	local s = plot:GetAttribute("Side") or 1
	local A = plot:GetAttribute("Accent") or Color3.fromRGB(250, 214, 92)
	local x0, x1 = c.X - W / 2, c.X + W / 2
	local z0, z1 = c.Z - D / 2, c.Z + D / 2
	local gx = c.X + s * W / 2            -- торец с калиткой смотрит в аллею
	local soilHalfZ = D / 2 - SIDE_WALK
	local soilLen = W - 2 * END_WALK
	local tierLen = soilLen / 3
	local span, zspan = W / 5, D / 3

	for _, ch in ipairs(plot:GetChildren()) do
		if ch:IsA("BasePart") then ch:Destroy()
		elseif ch.Name == "Frame" or ch.Name == "Glass" or ch.Name == "Gate" or ch.Name == "Lock" then ch:Destroy() end
	end
	local fence = Instance.new("Folder"); fence.Name = "Frame"; fence.Parent = plot
	local glass = Instance.new("Folder"); glass.Name = "Glass"; glass.Parent = plot
	local gate  = Instance.new("Folder"); gate.Name  = "Gate";  gate.Parent  = plot
	local decor = plot:FindFirstChild("Decor")
	if not decor then decor = Instance.new("Folder"); decor.Name = "Decor"; decor.Parent = plot end
	-- Сносятся только свои детали; модели наружного декора остаются.
	local hasModels = false
	for _, ch in ipairs(decor:GetChildren()) do
		if ch:IsA("BasePart") then ch:Destroy() else hasModels = true end
	end

	part(plot, "Floor", Vector3.new(W, 2, D), at(c.X, 1, c.Z), C.floor, SP, { CanCollide = true })

	-- ОДНА ГРЯДКА, а не три отдельных: ярусы идут подряд без зазоров, от калитки
	-- вглубь, и разделены сверху деревянными перемычками. Модели Tier остаются
	-- тремя — на них завязаны границы посадки, — но глазу это одно поле.
	for k = 1, 3 do
		local tier = plot.Tiers:FindFirstChild("Tier" .. k)
		if tier then
			tier:ClearAllChildren()
			local near = gx - s * (END_WALK + (k - 1) * tierLen)
			local far  = gx - s * (END_WALK + k * tierLen)
			local mid  = (near + far) / 2
			part(tier, "Bed", Vector3.new(tierLen, 1.2, soilHalfZ * 2), at(mid, 2.6, c.Z), C.bedWall, GR,
				{ CanCollide = true })
			part(tier, "Soil", Vector3.new(tierLen, 0.9, soilHalfZ * 2 - 0.6), at(mid, 3.35, c.Z), C.soil, GR,
				{ CanCollide = true })
			-- Дальний ярус отступает от выемки под кнопку: сажать на кнопку нельзя.
			if k == 3 then far = far + s * (NOTCH_R + 2) end
			tier:SetAttribute("MinX", math.min(near, far))
			tier:SetAttribute("MaxX", math.max(near, far))
			tier:SetAttribute("MinZ", c.Z - soilHalfZ)
			tier:SetAttribute("MaxZ", c.Z + soilHalfZ)
		end
	end

	for _, side in ipairs({ -1, 1 }) do
		part(decor, "Rim", Vector3.new(soilLen + 5, 2.2, 2.6), at(c.X, 3.5, c.Z + side * (soilHalfZ + 1.3)), C.rim, WP)
	end
	-- Передний обод целый, задний — из двух кусков вокруг выемки под кнопку.
	part(decor, "Rim", Vector3.new(2.6, 2.2, soilHalfZ * 2 + 5), at(c.X + s * (soilLen / 2 + 1.3), 3.5, c.Z), C.rim, WP)
	local rimLen = soilHalfZ + 2.5 - NOTCH_R
	for _, side in ipairs({ -1, 1 }) do
		part(decor, "Rim", Vector3.new(2.6, 2.2, rimLen),
			at(c.X - s * (soilLen / 2 + 1.3), 3.5, c.Z + side * (NOTCH_R + rimLen / 2)), C.rim, WP)
	end
	for k = 1, 2 do
		part(decor, "Divider", Vector3.new(2.4, 0.5, soilHalfZ * 2), at(gx - s * (END_WALK + k * tierLen), 4.05, c.Z),
			C.divider, WP)
	end

	-- Стойка = каменный цоколь, тёмный столб с двумя железными обручами,
	-- карниз, кремовый колпак и ГОЛОВА-ФОНАРЬ: светящийся куб под тёмной
	-- крышкой с шариком. Колпак НЕ неоновый: неон на всём объёме
	-- выбеливается в белый куб и читается фонарём размером с бочку; куб
	-- фонаря вдвое меньше колпака, и его выбеливание — это и есть свет.
	-- Стойки проёма (у калитки) толще и несут кронштейны с фонарями.
	local function post(x, z, big)
		local w = big and 3.6 or 3.0
		part(fence, "Plinth", Vector3.new(w + 1.6, 1.3, w + 1.6), at(x, FLOOR_TOP + 0.65, z), C.stone, SP)
		part(fence, "Plinth", Vector3.new(w + 0.8, 0.5, w + 0.8), at(x, FLOOR_TOP + 1.55, z), C.stoneL, SP)
		part(fence, "Post", Vector3.new(w, POST_H, w), at(x, FLOOR_TOP + POST_H / 2, z), C.post, SP)
		for _, h in ipairs({ 7.5, 17 }) do
			part(fence, "Band", Vector3.new(w + 0.5, 0.7, w + 0.5), at(x, FLOOR_TOP + h, z), C.iron, SP)
		end
		part(fence, "Cornice", Vector3.new(w + 1.0, 0.7, w + 1.0), at(x, FLOOR_TOP + POST_H - 0.35, z), C.band, SP)
		part(fence, "Cap", Vector3.new(w + 0.8, 1.6, w + 0.8), at(x, FLOOR_TOP + POST_H + 0.8, z), C.cap, SP)
		part(fence, "Lamp", Vector3.new(2.0, 2.0, 2.0), at(x, FLOOR_TOP + POST_H + 2.6, z), C.glow, NE)
		part(fence, "Roof", Vector3.new(2.9, 0.45, 2.9), at(x, FLOOR_TOP + POST_H + 3.8, z), C.shade, SP)
		part(fence, "Finial", Vector3.new(0.9, 0.9, 0.9), at(x, FLOOR_TOP + POST_H + 4.45, z), C.glow, NE,
			{ Shape = Enum.PartType.Ball })
	end
	for i = 0, 5 do post(x0 + i * span, z0); post(x0 + i * span, z1) end
	for j = 1, 2 do
		post(x0, z0 + j * zspan, math.abs(x0 - gx) < 0.01)
		post(x1, z0 + j * zspan, math.abs(x1 - gx) < 0.01)
	end

	-- Косая белая полоса на каждой панели — то, по чему стекло читается стеклом,
	-- а не просто дырой в заборе.
	local function pane(size, cf, ssize, scf)
		part(glass, "Pane", size, cf, C.glass, GL, { Transparency = 0.62, CanCollide = true })
		part(glass, "Streak", ssize, scf, C.streak, SP, { Transparency = 0.62 })
	end
	for i = 0, 4 do
		local mx = x0 + i * span + span / 2
		for _, z in ipairs({ z0, z1 }) do
			pane(Vector3.new(span, GLASS_H, 0.7), at(mx, FLOOR_TOP + GLASS_H / 2, z),
				Vector3.new(span * 1.1, 1.2, 0.25),
				at(mx, FLOOR_TOP + GLASS_H / 2, z) * CFrame.Angles(0, 0, math.rad(-19)))
		end
	end
	for j = 0, 2 do
		local mz = z0 + j * zspan + zspan / 2
		for _, x in ipairs({ x0, x1 }) do
			-- средняя панель торца с калиткой — это и есть проём
			if not (math.abs(x - gx) < 0.01 and j == 1) then
				pane(Vector3.new(0.7, GLASS_H, zspan), at(x, FLOOR_TOP + GLASS_H / 2, mz),
					Vector3.new(0.25, 1.2, zspan * 1.1),
					at(x, FLOOR_TOP + GLASS_H / 2, mz) * CFrame.Angles(math.rad(19), 0, 0))
			end
		end
	end

	-- Контур: лента по верху стекла и лампочки на ней через шесть студов,
	-- одним цветом у всех огородов. Лампочки не ставятся там, где стоит
	-- стойка, и по краям — там их закрывает голова стойки.
	for _, z in ipairs({ z0, z1 }) do
		part(fence, "Rail", Vector3.new(W + 0.8, 0.55, 0.85), at(c.X, GLASS_TOP + 0.4, z), C.glow, NE)
	end
	for _, x in ipairs({ x0, x1 }) do
		part(fence, "Rail", Vector3.new(0.85, 0.55, D + 0.8), at(x, GLASS_TOP + 0.4, c.Z), C.glow, NE)
	end
	local function bulb(x, z)
		part(fence, "Bulb", Vector3.new(1.3, 1.3, 1.3), at(x, GLASS_TOP + 1.1, z), C.glow, NE,
			{ Shape = Enum.PartType.Ball })
	end
	local function onPost(x, z)
		for i = 0, 5 do
			if math.abs(x - (x0 + i * span)) < 2.5 and (math.abs(z - z0) < 2.5 or math.abs(z - z1) < 2.5) then return true end
		end
		for j = 1, 2 do
			if math.abs(z - (z0 + j * zspan)) < 2.5 and (math.abs(x - x0) < 2.5 or math.abs(x - x1) < 2.5) then return true end
		end
		return false
	end
	for x = x0 + 6, x1 - 3, 6 do
		if not onPost(x, z0) then bulb(x, z0) end
		if not onPost(x, z1) then bulb(x, z1) end
	end
	for z = z0 + 6, z1 - 3, 6 do
		if not onPost(x0, z) then bulb(x0, z) end
		if not onPost(x1, z) then bulb(x1, z) end
	end

	part(gate, "Header", Vector3.new(2.2, 1.5, zspan), at(gx, 24.4, c.Z), C.frame, SP)
	part(gate, "Sill", Vector3.new(2.2, 0.9, zspan), at(gx, 2.75, c.Z), C.frame, SP)
	for i = 1, 11 do
		local t = (i - 0.5) / 11
		part(gate, "Bar", Vector3.new(0.42, 20.0, 0.42), at(gx, 13.5, z0 + zspan + t * zspan), C.bar, NE,
			{ Transparency = 0.05 })
	end
	-- ПОРОГ — плита тёмного сланца с врезанной светящейся полосой (Mat
	-- красит Defense: оранжевая при лазерах, тусклая без), а не одна
	-- неоновая пластина, висящая на полу.
	part(gate, "Threshold", Vector3.new(10.4, 0.36, zspan - 1.6), at(gx, FLOOR_TOP + 0.18, c.Z), C.iron, SP)
	part(gate, "Threshold", Vector3.new(9.6, 0.1, zspan - 2.4), at(gx, FLOOR_TOP + 0.41, c.Z), C.stoneD, SP)
	part(gate, "Mat", Vector3.new(8.2, 0.24, zspan - 3.6), at(gx, FLOOR_TOP + 0.5, c.Z), C.mat, NE,
		{ Transparency = 0.12 })
	-- Лента под перекладиной освещает проём.
	part(gate, "Lintel", Vector3.new(2.6, 0.5, zspan - 1), at(gx, 23.45, c.Z), C.glow, NE)
	-- КОЗЫРЁК над перекладиной: конёк и два ската, свесы шире проёма.
	part(gate, "Ridge", Vector3.new(3.2, 0.9, zspan + 6), at(gx, 26.6, c.Z), C.frame, SP)
	for _, side in ipairs({ -1, 1 }) do
		part(gate, "Slope", Vector3.new(3.6, 0.5, zspan + 8),
			at(gx + side * 1.25, 26.0, c.Z) * CFrame.Angles(0, 0, math.rad(-side * 34)), C.plank, WP)
		part(gate, "Fascia", Vector3.new(0.4, 0.9, zspan + 8), at(gx + side * 2.55, 25.05, c.Z), C.shade, SP)
	end
	-- ФОНАРИ на кронштейнах у стоек проёма, снаружи, лицом в аллею.
	for _, side in ipairs({ -1, 1 }) do
		local pz = c.Z + side * zspan / 2
		local ax = gx + s * 2.6
		part(gate, "Bracket", Vector3.new(3.4, 0.5, 0.5), at(gx + s * 1.3, 13.2, pz), C.iron, SP)
		part(gate, "Bracket", Vector3.new(0.5, 2.2, 0.5), at(ax, 12.2, pz), C.iron, SP)
		part(gate, "Lantern", Vector3.new(1.9, 0.4, 1.9), at(ax, 11.0, pz), C.shade, SP)
		part(gate, "Lantern", Vector3.new(1.4, 1.8, 1.4), at(ax, 9.9, pz), C.glow, NE)
		part(gate, "Lantern", Vector3.new(1.9, 0.4, 1.9), at(ax, 8.8, pz), C.shade, SP)
		for _, k in ipairs({ -1, 1 }) do
			part(gate, "Lantern", Vector3.new(0.25, 2.0, 0.25), at(ax + k * 0.85, 9.9, pz + k * 0.85), C.iron, SP)
			part(gate, "Lantern", Vector3.new(0.25, 2.0, 0.25), at(ax + k * 0.85, 9.9, pz - k * 0.85), C.iron, SP)
		end
	end
	-- КРЫЛЬЦО: три ступени во всю ширину проёма от пола огорода (Y=2)
	-- к аллее (Y=0), сверху вниз 1.5 / 1.0 / 0.5.
	local porchW = zspan + 4
	for i, h in ipairs({ 1.5, 1.0, 0.5 }) do
		local px = gx + s * ((i - 0.5) * 3.4)
		part(gate, "Step", Vector3.new(3.4, h, porchW), at(px, h / 2, c.Z), C.stone, SP, { CanCollide = true })
		part(gate, "Nosing", Vector3.new(3.5, 0.18, porchW + 0.2), at(px, h + 0.09, c.Z), C.stoneL, SP)
	end
	-- ЩЁЧНЫЕ СТЕНКИ по краям ступеней с колпаками, столбиком и фонарём
	-- на конце, ящик с цветами у калитки.
	for _, side in ipairs({ -1, 1 }) do
		local wz = c.Z + side * (porchW / 2 + 0.9)
		local wx = gx + s * 5.6
		part(gate, "Wing", Vector3.new(11.2, 2.6, 1.8), at(wx, 1.3, wz), C.stoneD, SP, { CanCollide = true })
		part(gate, "Wing", Vector3.new(11.6, 0.4, 2.2), at(wx, 2.8, wz), C.stoneL, SP, { CanCollide = true })
		local px = gx + s * 10.4
		part(gate, "Pillar", Vector3.new(2.4, 4.0, 2.4), at(px, 4.8, wz), C.stone, SP, { CanCollide = true })
		part(gate, "Pillar", Vector3.new(2.9, 0.5, 2.9), at(px, 7.05, wz), C.stoneL, SP)
		part(gate, "Lamp", Vector3.new(1.5, 1.5, 1.5), at(px, 8.05, wz), C.glow, NE, { Shape = Enum.PartType.Ball })
		local bx = gx + s * 3.2
		part(gate, "Planter", Vector3.new(4.2, 1.5, 2.0), at(bx, 3.75, wz), C.plank, WP)
		part(gate, "Planter", Vector3.new(3.8, 0.5, 1.6), at(bx, 4.4, wz), C.soil, GR)
		for k, dx in ipairs({ -1.3, 0, 1.3 }) do
			part(gate, "Leaf", Vector3.new(1.5, 1.1, 1.5), at(bx + s * dx, 4.9, wz), k == 2 and C.leafB or C.leafD, SP,
				{ Shape = Enum.PartType.Ball })
			part(gate, "Bloom", Vector3.new(0.8, 0.8, 0.8), at(bx + s * dx, 5.5, wz + (k - 2) * 0.3), A, NE,
				{ Shape = Enum.PartType.Ball })
		end
	end
	-- ДОРОЖКА от нижней ступени к аллее: плиты песчаника тропы, вразбежку.
	for i = 0, 4 do
		local dx = 12.6 + i * 3.9
		local dz = (i % 2 == 0) and -1.1 or 1.1
		part(gate, "Flag", Vector3.new(3.4, 0.4, 4.6), at(gx + s * dx, 0.2, c.Z + dz) * CFrame.Angles(0, math.rad((i % 3 - 1) * 7), 0),
			(i % 2 == 0) and C.slab or C.slabD, Enum.Material.Sandstone)
	end

	-- ПОЛЕ ЛАЗЕРОВ — один невидимый триггер во весь проём, а не одиннадцать
	-- прутьев с Touched на каждом. Прутья только рисуют; кого пускать, решает
	-- сервер по одной детали. CanCollide выключен намеренно: физически проём
	-- открыт всегда, а чужака, тронувшего включённое поле, убивает Defense.
	part(gate, "Field", Vector3.new(1.2, 20, zspan - 1), at(gx, 13.5, c.Z), C.bar, SP,
		{ Transparency = 1, CanTouch = true })

	-- КНОПКА ОБОРОНЫ — ВЫЕМКА В ГРЯДКЕ у задней стены. Серый круг в двадцать
	-- четыре студа врезан в дальний край земли: половина лежит на грядке
	-- и читается полукруглым вырезом, половина — ступенькой над дорожкой,
	-- под ней серый подступенок, чтобы не висела. На круге — та же кнопка,
	-- что перед лавками, только в два с половиной раза крупнее: обод цвета
	-- огорода, белая кайма, заливка. Заливку красит сервер: серая, пока
	-- лазеры держатся, красная, когда можно нажать.
	--
	-- Первая версия стояла на дорожке диском в пять студов и тонула
	-- в засвете белого пола. Кнопку, ради которой бегут домой, должно быть
	-- видно с калитки.
	local lock = Instance.new("Folder"); lock.Name = "Lock"; lock.Parent = plot
	local bx = c.X - s * W / 2
	-- Центр на два студа глубже края земли: так круг касается задней стены
	-- ровно, а не торчит сквозь стекло наружу.
	local padTop = 3.9                            -- вровень с землёй (SoilTop 3.8)
	local padAt = Vector3.new(bx + s * NOTCH_R, padTop, c.Z)
	local padCF = CFrame.new(padAt) * CFrame.Angles(0, 0, math.rad(90))
	-- подступенок под наружной половиной круга: от пола до земли
	part(lock, "Step", Vector3.new(END_WALK, padTop - FLOOR_TOP - 0.1, 2 * NOTCH_R),
		at(bx + s * END_WALK / 2, (FLOOR_TOP + padTop - 0.1) / 2, c.Z), C.notch, SP, { CanCollide = true })
	part(lock, "Well", Vector3.new(0.2, 2 * NOTCH_R, 2 * NOTCH_R), padCF * CFrame.new(0.0, 0, 0),
		C.notch, SP, { Shape = Enum.PartType.Cylinder, CanCollide = true })
	part(lock, "Rim", Vector3.new(0.14, 19.5, 19.5), padCF * CFrame.new(0.17, 0, 0), A, NE,
		{ Shape = Enum.PartType.Cylinder, Transparency = 0.45 })
	part(lock, "Ring", Vector3.new(0.16, 16, 16), padCF * CFrame.new(0.32, 0, 0),
		Color3.new(1, 1, 1), NE, { Shape = Enum.PartType.Cylinder, Transparency = 0.7 })
	part(lock, "Pad", Vector3.new(0.2, 11.5, 11.5), padCF * CFrame.new(0.5, 0, 0),
		Color3.fromRGB(120, 124, 132), NE, { Shape = Enum.PartType.Cylinder, Transparency = 0.25 })
	lock:SetAttribute("Spot", padAt)

	-- НЕВИДИМАЯ СТЕНА ОБЯЗАНА СОВПАДАТЬ С ПРОЁМОМ, И ЭТО НЕ МЕЛОЧЬ.
	-- Щит калитки остался от прежней раскладки: открыт был на 20 студов
	-- и только до Y=17, тогда как новый проём 30 студов и высотой под
	-- перекладину. Игрок упирался в пустоту по пять студов с каждого края
	-- и не проходил в собственную калитку — снаружи ничего не видно,
	-- изнутри непонятно, что сломано. Пересобираем ровно три детали стены
	-- с калиткой, остальные пять щита не трогаем.
	local shield = plot:FindFirstChild("Shield")
	if shield then
		for _, p in ipairs(shield:GetChildren()) do
			if p:IsA("BasePart") and math.abs(p.Position.X - gx) < 1 then p:Destroy() end
		end
		local lintel = 24.4 - 1.5 / 2      -- низ перекладины калитки
		local function wall(size, cf)
			local p = Instance.new("Part")
			p.Name, p.Size, p.CFrame = "Part", size, cf
			p.Transparency, p.CanCollide, p.Anchored, p.CastShadow = 1, true, true, false
			p.Parent = shield
		end
		wall(Vector3.new(1, 83, zspan), at(gx, 43.5, z0 + zspan / 2))
		wall(Vector3.new(1, 83, zspan), at(gx, 43.5, z1 - zspan / 2))
		wall(Vector3.new(1, 85 - lintel, zspan), at(gx, (85 + lintel) / 2, c.Z))
	end

	-- Кусты и бочка — запасной наружный декор для огорода без моделей;
	-- на живых огородах снаружи стоит ферма из decor-variant-2.
	if not hasModels then
		for _, dz in ipairs({ -36, -25, 25, 36 }) do bush(decor, gx + s * 6, c.Z + dz, dz == -25 and A or nil) end
		for _, dx in ipairs({ -52, -26, 0, 26, 52 }) do
			bush(decor, c.X + dx, z0 - 5.5, dx == 0 and A or nil, 0.9)
			bush(decor, c.X + dx, z1 + 5.5, dx == 26 and A or nil, 0.9)
		end
		-- Цилиндр лежит вдоль локальной X, стоймя его ставит поворот на 90.
		local bcf = at(gx + s * 8, FLOOR_TOP + 1.9, c.Z - 21) * CFrame.Angles(0, 0, math.rad(90))
		part(decor, "Barrel", Vector3.new(4.4, 3.8, 3.8), bcf, C.wood, SP, { Shape = Enum.PartType.Cylinder })
		part(decor, "Hoop", Vector3.new(0.9, 4.1, 4.1), bcf, C.band, SP, { Shape = Enum.PartType.Cylinder })
	end
end

local n, total = 0, 0
for _, p in ipairs(Plots:GetChildren()) do
	if p:GetAttribute("Center") then rebuild(p); n += 1 end
end
for _, p in ipairs(Plots:GetChildren()) do
	for _, d in ipairs(p:GetDescendants()) do if d:IsA("BasePart") then total += 1 end end
end
return ("пересобрано: %d огородов, %d деталей"):format(n, total)
