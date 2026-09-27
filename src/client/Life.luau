--!nonstrict
-- ЖИВОЙ ДЕКОР КАРТЫ — у себя на клиенте (22 сентября 2026; владелец:
-- «чтобы травка двигалась, клумбы как будто ветром раскачивало, деревья
-- на локациях качались со стороны в сторону, звёздочка на стене в локации
-- с водой крутилась — чтобы игра выглядела живой»).
--
-- Тот же приём, что у покачивания растений (`Sway.luau`) и декора над
-- локациями (`Overhead.luau`): ОДИН `Model:PivotTo` на модель в такт,
-- у себя на клиенте. Сервер про это не знает — двигать декор с сервера
-- значило бы реплицировать тысячи CFrame в секунду каждому игроку.
--
-- Отличие от Sway: декор карты СТАТИЧЕН (сервер его не трогает, ScaleTo
-- на нём никто не зовёт), и модели мелкие — дерево 4 детали, куст 3–6,
-- клумба 12, звезда 6. Поэтому вместо опорной детали и сверки с сервером
-- хватает запомненной базы, а активных можно держать не восемь, как
-- у растений в сотни деталей, а полсотни.
--
-- ЧТО ДВИЖЕТСЯ (по ИМЕНИ модели — тулы карты зовут их одинаково на базе,
-- огородах и всех десяти локациях):
--   sway — крен вокруг ОСНОВАНИЯ: деревья, пальмы, кусты, изгороди,
--          цветы и клумбы, грибы, бамбук, водоросли, кораллы, лозы,
--          бороды мха. Ветер общий: фаза берётся от координат, поэтому
--          по полю идёт ВОЛНА, а соседние кусты не качаются хором;
--          раз в несколько секунд — порыв (размах в полтора раза).
--   spin — вращение вокруг своей оси: морская звезда на стене, ветряк,
--          планета на кронштейне, орбита, солнце-барельеф, туманность.
--          Ось — самая ТОНКАЯ сторона коробки модели (звезда лежит
--          на стене плашмя, и крутиться должна в плоскости стены),
--          у «y»-записей — мировая вертикаль.
--   bob  — покачивание вверх-вниз: фонари на цепях, облачка, споровые
--          шапки. Плюс лёгкий крен у подвесов — фонарь качается, а не
--          ездит вверх-вниз.
--
-- ЦЕНА. Индекс локации строится ОДИН раз при входе в неё (обход ~200
-- детей папки `cartoon.Decor`, у базы — два уровня), дальше каждые
-- REFRESH секунд из него выбираются ближайшие к камере MAX_ACTIVE
-- в радиусе RANGE. Такт TICK (15 Гц), и сверх того — самоограничение
-- по замеру: если такты в среднем съедают больше BUDGET_SHARE кадра,
-- число активных режется, а отпускается назад по одному. В lite
-- (телефон) активных вчетверо меньше и радиус короче.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local ClientOptions = require(script.Parent.Options)

local Life = {}

local RANGE = 320            -- мелкий декор: куст, цветы, гриб
local RANGE_LITE = 200
local FAR_RANGE = 1500       -- КРУПНОЕ (мельница, маяк, планета, дерево):
local FAR_LITE = 900         -- видно за две локации, там и должно крутиться
local MAX_ACTIVE = 80
local MAX_LITE = 30
local MIN_ACTIVE = 6
local HEAVY_PARTS = 40      -- деталей, с которых модель считается тяжёлой
local HEAVY_MAX = 8         -- сколько тяжёлых двигаем разом
local HEAVY_LITE = 3
-- ЛЕНДМАРКИ — то, что видно за две локации и обязано двигаться оттуда:
-- мельница, луч маяка, диафрагма шлюза, планета, флюгер. Им дальний
-- радиус И ПЕРВАЯ ОЧЕРЕДЬ в наборе активных: первая версия пускала сюда
-- и деревья, их сотни, и мельница на горизонте не попадала в набор вовсе.
local LAND_NAMES = {
	Windmill = true, Beacon = true, Rotor = true, Vane = true, Planet = true,
	CloudIsle = true, SunRelief = true, OrbitBracket = true, NebulaPatch = true,
}
local LAND_MAX = 10         -- сколько лендмарков крутится разом
local BIG_SIZE = 40         -- просто крупная модель (дерево-великан, облако)
local BIG_RANGE = 620       -- ей радиус средний: не две локации, но далеко
local SLOW_AT = 420         -- дальше этого такт вдвое реже: рябь не видна
local TICK = 1 / 15
local REFRESH = 1.5
local RETRY = 3        -- как часто переспрашивать папку, где модели ещё пусты
local BUDGET_SHARE = 0.08
local GUST_EVERY = { 6, 13 }   -- как часто налетает порыв, с
local GUST_LEN = 2.2

-- amp — размах в градусах (sway) или студах (bob), w — скорость, rad/с
local ACTIONS = {
	-- деревья и кусты
	Tree = { kind = "sway", amp = 4.0, w = 1.5 },
	JungleTree = { kind = "sway", amp = 3.4, w = 1.3 },
	Palm = { kind = "sway", amp = 6.0, w = 1.7 },
	DeadTree = { kind = "sway", amp = 2.4, w = 1.4 },
	Bush = { kind = "sway", amp = 5.2, w = 2.1 },
	Hedge = { kind = "sway", amp = 2.4, w = 1.8 },
	Bamboo = { kind = "sway", amp = 6.8, w = 1.9 },
	Cactus = { kind = "sway", amp = 1.8, w = 1.2 },
	-- цветы и трава
	Flowers = { kind = "sway", amp = 9.0, w = 2.6 },
	Flowerbed = { kind = "sway", amp = 4.4, w = 2.4 },
	GoldFlowers = { kind = "sway", amp = 8.0, w = 2.4 },
	Tufts = { kind = "sway", amp = 10.0, w = 3.0 },
	Grass = { kind = "sway", amp = 10.0, w = 3.0 },
	Clover = { kind = "sway", amp = 8.0, w = 2.8 },
	Hay = { kind = "sway", amp = 4.0, w = 2.2 },
	-- грибы и подлесок
	Mushroom = { kind = "sway", amp = 4.4, w = 2.0 },
	BigMushroom = { kind = "sway", amp = 2.8, w = 1.2 },
	SporePuffs = { kind = "bob", amp = 1.2, w = 1.1, tilt = 3.6 },
	LogFungi = { kind = "sway", amp = 2.0, w = 1.8 },
	-- вода
	Kelp = { kind = "sway", amp = 12.0, w = 1.2 },
	Seaweed = { kind = "sway", amp = 14.0, w = 1.4 },
	Coral = { kind = "sway", amp = 4.0, w = 1.0 },
	WallCoral = { kind = "sway", amp = 4.8, w = 1.1 },
	Anemone = { kind = "sway", amp = 8.0, w = 1.6 },
	-- лозы и бороды
	Vine = { kind = "sway", amp = 5.2, w = 1.1 },
	SkyVine = { kind = "sway", amp = 6.0, w = 1.0 },
	MossBeard = { kind = "sway", amp = 6.8, w = 0.9 },
	Stalactites = { kind = "bob", amp = 0.3, w = 0.8 },
	-- что крутится
	Starfish = { kind = "spin", w = 0.81 },
	WallStarfish = { kind = "spin", w = 0.9 },
	Windmill = { kind = "spin", w = 2.52 },
	Rotor = { kind = "spin", w = 0.9 },
	Beacon = { kind = "spin", w = 1.1, axis = "y" },
	Vane = { kind = "spin", w = 1.4, axis = "y" },
	Planet = { kind = "spin", w = 0.63, axis = "y" },
	OrbitBracket = { kind = "spin", w = 0.99 },
	SunRelief = { kind = "spin", w = 0.36 },
	NebulaPatch = { kind = "spin", w = 0.22 },
	MoonRock = { kind = "spin", w = 0.32, axis = "y" },
	-- что качается на подвесе
	Lantern = { kind = "bob", amp = 0.4, w = 1.3, tilt = 5.4 },
	LanternBracket = { kind = "bob", amp = 0.3, w = 1.5, tilt = 6.1 },
	Cloud = { kind = "bob", amp = 1.6, w = 0.6 },
	CloudIsle = { kind = "bob", amp = 1.3, w = 0.5, tilt = 2.2 },
	WallClouds = { kind = "bob", amp = 1.0, w = 0.5 },
	SkyCloud = { kind = "bob", amp = 1.8, w = 0.55 },
	Birdhouse = { kind = "bob", amp = 0.2, w = 1.1, tilt = 2.9 },
}

type Entry = {
	model: Model,
	act: any,
	parts: number,
	base: CFrame,
	at: CFrame,
	pos: Vector3,
	foot: Vector3,     -- точка у земли, вокруг неё крен
	centre: Vector3,   -- центр коробки, вокруг него вращение
	axis: Vector3,
	phase: number,
	last: number,
	clock: number,     -- своё время движения: идёт, только пока модель активна
}

local index: { [Instance]: { list: { Entry }, kids: number, blank: number, at: number } } = {}
local active: { Entry } = {}
local cap = MAX_ACTIVE
local dtEma = 1 / 60
local costEma = 0
local lastRefresh = 0
local reported = false
local gustUntil, gustNext = 0, 0

local function thinAxis(size: Vector3): Vector3
	if size.X <= size.Y and size.X <= size.Z then
		return Vector3.xAxis
	elseif size.Y <= size.X and size.Y <= size.Z then
		return Vector3.yAxis
	end
	return Vector3.zAxis
end

local BASES: { [Instance]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
-- ГДЕ МОДЕЛЬ СТОИТ НА САМОМ ДЕЛЕ — последняя поза, поставленная PivotTo
-- (27 сентября 2026; владелец: «деревья на первой локации попадали»).
-- Индекс пересобирается при стриминге раз в несколько секунд, и новая
-- запись начинала с `at = base`, хотя дерево в этот миг было наклонено:
-- `WorldPivot = at` врал о позе, PivotTo двигал детали на разницу, и она
-- оставалась навсегда. Ошибка копилась с каждой пересборкой — к середине
-- игры деревья луга уезжали на 10–16 студов вбок и вверх (замер: сервер
-- −74.3/612.4 на земле, клиент −90.6/614.4 в пяти студах над ней).
local AT: { [Instance]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

local function entryFor(m: Instance): Entry?
	if not m:IsA("Model") then
		return nil
	end
	local act = ACTIONS[m.Name]
	if not act then
		return nil
	end
	-- ВНУТРИ ДВИЖУЩЕЙСЯ МОДЕЛИ ВТОРУЮ НЕ ДВИГАЕМ: облачко внутри
	-- островка ехало и с родителем, и само от своей базы — отсюда
	-- «плавно вниз, а вверх телепается» (владелец по локации неба)
	local up = m.Parent
	while up and up:IsA("Model") do
		if ACTIONS[up.Name] then
			return nil
		end
		up = up.Parent
	end
	local cf, size = m:GetBoundingBox()
	if size.Magnitude < 0.5 then
		return nil
	end
	-- БАЗА ЗАПОМИНАЕТСЯ ОДИН РАЗ НА МОДЕЛЬ. Индекс пересобирается при
	-- смене локации, и если модель в этот миг была отклонена, база
	-- бралась с отклонённой позы: покачивание уползало вниз с каждой
	-- пересборкой, а возврат в базу читался рывком вверх.
	-- ВРАЩЕНИЕ — ТОЛЬКО ВОКРУГ СВОЕЙ ОСИ (27 сентября 2026; владелец: «мельница
	-- на первой локации не работает, улетает куда-то»). StreamingEnabled
	-- привозит модель по кускам: пока ось (PrimaryPart, у мельницы Hub) не
	-- приехала, GetPivot отдаёт WorldPivot у земли, база запоминалась там —
	-- и мельница крутилась вокруг чужой точки, улетая по кругу радиусом 60.
	-- Модель, у которой на сервере есть ось, а у нас ещё нет, пропускается
	-- до следующего переспроса (Landmark в месте ещё и Atomic).
	if act.kind == "spin" and m.PrimaryPart == nil and m:GetAttribute("HasHub") then
		return nil
	end
	local base = BASES[m]
	if not base then
		base = m:GetPivot()
		BASES[m] = base
	end
	-- коробка снята с ТЕКУЩЕЙ позы; центр и основание нужны в базовой
	local at = AT[m] or base
	local centre = (base * at:Inverse() * CFrame.new(cf.Position)).Position
	-- цена модели: PivotTo стоит по детали, и постройка у стены (мельница,
	-- диафрагма) тянет столько же, сколько два десятка кустов
	local parts = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	local axis = Vector3.yAxis
	if act.kind == "spin" then
		-- ОСЬ ПЕРЕВОДИТСЯ В МИРОВЫЕ (22 сентября 2026; владелец: «вентили
		-- должны крутиться, а не качаться вперёд-назад»): `thinAxis` даёт
		-- ось в осях САМОЙ модели, а `fromAxisAngle` крутит вокруг МИРОВОЙ.
		-- У ветряка, повёрнутого на случайный угол, колесо от этого
		-- кивало вместо вращения в своей плоскости.
		axis = (act.axis == "y") and Vector3.yAxis or cf:VectorToWorldSpace(thinAxis(size)).Unit
	end
	local land = LAND_NAMES[m.Name] == true
	local big = size.Magnitude >= BIG_SIZE
	return {
		model = m,
		act = act,
		land = land,
		big = big,
		parts = parts,
		base = base,
		at = at,
		pos = centre,
		foot = centre - Vector3.new(0, size.Y / 2, 0),
		centre = centre,
		axis = axis,
		phase = (centre.X + centre.Z * 1.7) * 0.03,
		last = 0,
		clock = 0,
	}
end

-- Индекс папки строится один раз: дети (и внуки — у базы декор лежит
-- в подпапках Trees/Flowers/…), только те, чьё имя есть в ACTIONS.
-- СТРИМИНГ: индекс нельзя кешировать навсегда. Место с StreamingEnabled
-- отдаёт клиенту дерево по частям, и папка, проиндексированная в первую
-- секунду входа, была ПУСТОЙ — список запоминался пустым, и декор базы
-- не качался вовсе (замер: 27 моделей в радиусе, активных 0). Теперь
-- вместе со списком помнится число детей папки, и при его смене папка
-- индексируется заново.
local function indexOf(folder: Instance): { Entry }
	local got = index[folder]
	local kids = #folder:GetChildren()
	-- кеш годен, пока у папки столько же детей И в прошлый раз не встретилось
	-- ПУСТЫХ моделей: при стриминге модель приезжает раньше своих деталей,
	-- коробка у неё нулевая, и запись не создаётся. Пока такие есть, папка
	-- переспрашивается раз в RETRY секунд.
	if got and got.kids == kids and (got.blank == 0 or os.clock() - got.at < RETRY) then
		return got.list
	end
	local blank = 0
	local list: { Entry } = {}
	local function scan(node: Instance, depth: number)
		for _, ch in ipairs(node:GetChildren()) do
			local e = entryFor(ch)
			if e then
				table.insert(list, e)
			elseif ACTIONS[ch.Name] then
				blank += 1
			elseif depth > 0 and (ch:IsA("Model") or ch:IsA("Folder")) then
				scan(ch, depth - 1)
			end
		end
	end
	scan(folder, 2)
	index[folder] = { list = list, kids = kids, blank = blank, at = os.clock() }
	return list
end

local function zoneFolders(z: number): { Instance }
	local map = workspace:FindFirstChild("Map")
	local scenery = map and map:FindFirstChild("Scenery")
	if not scenery then
		return {}
	end
	local out = {}
	if z < Config.threshold then
		local base = scenery:FindFirstChild("0_base")
		local cartoon = base and base:FindFirstChild("cartoon")
		if cartoon then
			table.insert(out, cartoon)
			-- деревья на шапке стены и на террасах: владелец смотрит на них
			-- с аллеи, и они должны качаться вместе с остальным
			for _, name in ipairs({ "Cliffs", "Terraces", "Trees" }) do
				local sub = cartoon:FindFirstChild(name)
				if sub then
					table.insert(out, sub)
				end
			end
		end
		local plots = map:FindFirstChild("Plots")
		if plots then
			table.insert(out, plots)
		end
	end
	for _, zone in ipairs(Config.zones) do
		-- соседняя локация берётся тоже: на шве видно обе
		if z >= zone.z0 - FAR_RANGE and z < zone.z1 + FAR_RANGE then
			local f = scenery:FindFirstChild(zone.id .. "_" .. zone.theme)
			local cartoon = f and f:FindFirstChild("cartoon")
			local decor = cartoon and cartoon:FindFirstChild("Decor")
			if decor then
				table.insert(out, decor)
			elseif cartoon then
				table.insert(out, cartoon)
			end
			-- ПОСТРОЙКИ У СТЕН: мельница, маяк, диафрагма станции — их движки
			-- лежат в wallworks/Landmarks/Landmark, до них индекс не доходил,
			-- и всё это стояло мёртвым (владелец: «чтобы мельницы крутились,
			-- свет на маяках тоже крутился и пропеллеры на космосе»)
			local ww = f and f:FindFirstChild("wallworks")
			local lands = ww and ww:FindFirstChild("Landmarks")
			if lands then
				for _, land in ipairs(lands:GetChildren()) do
					table.insert(out, land)
				end
			end
		end
	end
	return out
end

local function refresh(now: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	local plr = Players.LocalPlayer
	local ch = plr and plr.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local at = root and root.Position or eye
	local lite = ClientOptions.get("lite") == true
	local range = lite and RANGE_LITE or RANGE
	local farRange = lite and FAR_LITE or FAR_RANGE
	local limit = math.min(cap, lite and MAX_LITE or MAX_ACTIVE)
	local heavyMax = lite and HEAVY_LITE or HEAVY_MAX

	-- три очереди с разными радиусами: лендмарк видно за две локации,
	-- крупное — за полторы сотни метров, куст — только вблизи
	local lands: { Entry } = {}
	local bigs: { Entry } = {}
	local smalls: { Entry } = {}
	for _, folder in ipairs(zoneFolders(at.Z)) do
		if folder.Parent then
			for _, e in ipairs(indexOf(folder)) do
				if e.model.Parent then
					local d = (e.pos - eye).Magnitude
					if e.land then
						if d <= farRange then
							e.dist = d
							table.insert(lands, e)
						end
					elseif e.big then
						if d <= math.max(range, BIG_RANGE * (lite and 0.6 or 1)) then
							e.dist = d
							table.insert(bigs, e)
						end
					elseif d <= range then
						e.dist = d
						table.insert(smalls, e)
					end
				end
			end
		end
	end
	local byDist = function(a, b)
		return a.dist < b.dist
	end
	table.sort(lands, byDist)
	table.sort(bigs, byDist)
	table.sort(smalls, byDist)

	-- ЛЕНДМАРКИ ИДУТ ПЕРВЫМИ и не считаются «тяжёлыми»: ради них всё
	-- и затевалось, а мельница стоит как двадцать кустов. Дальше крупное,
	-- потом мелочь до потолка; тяжёлых из последних двух очередей —
	-- не больше heavyMax (пять мельниц разом съедали весь бюджет такта).
	local near: { Entry } = {}
	for _, e in ipairs(lands) do
		if #near >= LAND_MAX then
			break
		end
		table.insert(near, e)
	end
	local heavy = 0
	local function fill(list)
		for _, e in ipairs(list) do
			if #near >= limit then
				return
			end
			if e.parts > HEAVY_PARTS then
				if heavy < heavyMax then
					heavy += 1
					table.insert(near, e)
				end
			else
				table.insert(near, e)
			end
		end
	end
	fill(bigs)
	fill(smalls)

	-- БЕСШОВНО (26 сентября 2026; владелец: «анимация должна быть
	-- зацикленной, чтобы не крутилась в одну сторону, а потом тэпалась
	-- обратно»). Выпавшая из списка модель раньше прыгала в базу, а при
	-- возврате поза считалась от мировых часов — мельница поворачивалась
	-- и рывком вставала на место. Теперь выпавшая ЗАМИРАЕТ, где была,
	-- а у каждой модели своё время (`clock`), которое идёт только пока
	-- она активна: вернулась — продолжает с того же угла.
	local was = {}
	for _, e in ipairs(active) do
		was[e] = true
	end
	active = {}
	for i = 1, math.min(#near, limit) do
		local e = near[i]
		if not was[e] then
			e.last = now - TICK + (i % 6) * (TICK / 6)
		end
		table.insert(active, e)
	end
	-- служебная строка для проверки глазами и из консоли (клиентская,
	-- на сервер не уезжает): сколько нашлось и сколько качается
	workspace:SetAttribute("LifeStat", Life.stat())
end

local function pose(e: Entry, t: number, gust: number): CFrame
	local act = e.act
	if act.kind == "spin" then
		local a = t * act.w + e.phase
		return CFrame.fromAxisAngle(e.axis, a) * (e.base - e.centre) + e.centre
	end
	local s = math.sin(t * act.w + e.phase)
	if act.kind == "bob" then
		local up = Vector3.new(0, s * act.amp * gust, 0)
		local cf = e.base + up
		if act.tilt then
			local a = math.rad(act.tilt * gust) * math.sin(t * act.w * 0.9 + e.phase * 1.3)
			local top = e.centre + Vector3.new(0, (e.centre - e.foot).Y, 0)
			cf = CFrame.new(top) * CFrame.Angles(0, 0, a) * CFrame.new(-top) * cf
		end
		return cf
	end
	-- sway: крен вокруг основания, вторая ось вчетверо слабее — движение
	-- не по прямой, а по восьмёрке
	local ax = math.rad(act.amp * gust) * s
	local az = math.rad(act.amp * gust * 0.25) * math.sin(t * act.w * 0.7 + e.phase * 2.1)
	return CFrame.new(e.foot) * CFrame.Angles(az, 0, ax) * CFrame.new(-e.foot) * e.base
end

local function step(dt: number)
	dtEma = dtEma + (dt - dtEma) * 0.1
	local now = os.clock()
	if now - lastRefresh >= REFRESH then
		lastRefresh = now
		refresh(now)
	end
	-- порыв ветра: раз в несколько секунд размах в полтора раза
	if now >= gustNext then
		gustNext = now + math.random() * (GUST_EVERY[2] - GUST_EVERY[1]) + GUST_EVERY[1]
		gustUntil = now + GUST_LEN
	end
	local gust = 1
	if now < gustUntil then
		gust = 1 + 0.5 * math.sin((GUST_LEN - (gustUntil - now)) / GUST_LEN * math.pi)
	end

	local t0 = os.clock()
	local moved = 0
	for _, e in ipairs(active) do
		local due = (e.dist and e.dist > SLOW_AT) and TICK * 2 or TICK
		if e.model.Parent and now - e.last >= due then
			-- шаг своих часов не длиннее четверти секунды: после паузы
			-- (модель вернулась в список) движение продолжается, а не прыгает
			e.clock += math.min(now - e.last, 0.25)
			e.last = now
			local target = pose(e, e.clock, gust)
			e.model.WorldPivot = e.at
			e.model:PivotTo(target)
			e.at = target
			AT[e.model] = target
			moved += 1
		end
	end
	if moved > 0 then
		local cost = os.clock() - t0
		costEma = costEma + (cost - costEma) * 0.2
		local budget = dtEma * BUDGET_SHARE
		if costEma > budget and cap > MIN_ACTIVE then
			cap = math.max(MIN_ACTIVE, cap - 2)
		elseif costEma < budget * 0.5 and cap < MAX_ACTIVE then
			cap = math.min(MAX_ACTIVE, cap + 1)
		end
	end
end

function Life.start()
	RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok and not reported then
			reported = true
			warn("[Life] " .. tostring(err))
			workspace:SetAttribute("LifeError", tostring(err))
		end
	end)
end

-- Для отчёта и проверки: сколько нашлось и сколько качается
function Life.stat(): string
	local total = 0
	for _, rec in pairs(index) do
		local list = rec.list
		total += #list
	end
	return string.format("в индексе %d, активных %d, потолок %d, такт %.2f мс", total, #active, cap, costEma * 1000)
end

return Life
