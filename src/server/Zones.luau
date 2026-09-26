--!nonstrict
-- Zone refill. Every cycle each zone shuts behind a white wall, the old
-- burrows are cleared and a fresh scatter is laid down, then the wall lifts.
--
-- The cycle is driven by workspace:GetServerTimeNow(), the same clock the HUD
-- countdown reads, so the wall drops exactly when the timer hits zero.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Burrow = require(ReplicatedStorage.Shared.Burrow)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local EventCatalog = require(ReplicatedStorage.Shared.EventCatalog)
local Events = require(script.Parent.Events)

local Zones = {}

local map = workspace:WaitForChild("Map", 30)
local rng = Random.new(os.clock() * 1e6)

-- Folders are resolved on every use rather than cached at startup. Studio's
-- console requires a module as its own instance, so anything stashed in an
-- upvalue by start() is invisible to a call made from the command bar, and
-- the module would only work in the one context that booted it.
local function folder(name: string): Folder
	local f = map:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = map
	end
	return f
end

local function spotsRoot(): Folder return folder("DigSpots") end
local function barrierRoot(): Folder return folder("ZoneBarriers") end

----------------------------------------------------------------
-- Corridor geometry, read from the map rather than hardcoded
----------------------------------------------------------------
local wallSegments: { { z0: number, z1: number, face: number } } = {}

local function readWalls()
	table.clear(wallSegments)
	local walls = map:FindFirstChild("Walls")
	if not walls then return end
	for _, p in ipairs(walls:GetDescendants()) do
		-- порог высоты: стены коридора 45 до ужатия, 36 после (×0.8) —
		-- при «> 40» после ужатия сегментов не находилось вовсе, halfWidth
		-- отдавал запасные 78 на всю карту, и норы ложились в стены
		-- (владелец: «семечки спавнятся на стенах»)
		if p:IsA("BasePart") and p.Size.Y > 30 and p.Position.X > 0 then
			table.insert(wallSegments, {
				z0 = p.Position.Z - p.Size.Z / 2,
				z1 = p.Position.Z + p.Size.Z / 2,
				face = p.Position.X - p.Size.X / 2,
			})
		end
	end
end

-- Inner face of the corridor at this Z. The corridor widens in steps toward
-- the far end, so one constant would bury decor at the near end and float it
-- at the far end.
local function halfWidth(z: number): number
	local best, bestDist = 52, math.huge
	for _, s in ipairs(wallSegments) do
		if z >= s.z0 and z <= s.z1 then return s.face end
		local d = math.min(math.abs(z - s.z0), math.abs(z - s.z1))
		if d < bestDist then bestDist, best = d, s.face end
	end
	return best
end

-- Ground height under a point, found by casting down through everything but
-- the burrows themselves.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

-- Декор и тропа для луча невидимы: нора ложится на ЗЕМЛЮ, а не на камень,
-- крышу грибного домика или плиту тропы (владелец: «лунки спавнились
-- на декорациях»). Море с мостом — тоже декор: в океане нора лежит на дне,
-- под водой и под досками. А чтобы нора не легла ВНУТРЬ декорации, стоящей
-- на земле, кандидат ещё проверяется на пересечение с декором — ниже.
local function ignoreList(): { Instance }
	local list: { Instance } = { spotsRoot(), barrierRoot() }
	local scenery = map:FindFirstChild("Scenery")
	if scenery then table.insert(list, scenery) end
	local path = map:FindFirstChild("Path")
	if path then table.insert(list, path) end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then table.insert(list, player.Character) end
	end
	return list
end

local function groundY(x: number, z: number): number?
	groundParams.FilterDescendantsInstances = ignoreList()
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -220, 0), groundParams)
	return hit and hit.Position.Y or nil
end

-- Есть ли декор в коробке норы: пол-высоты в 12 студов от земли, ширина
-- в диаметр норы с запасом. Море исключено (иначе в океане не легла бы
-- ни одна), а значит и мост — норы под мостом задуманы. Стенной декор
-- выше двенадцати студов коробкой не задевается: нора у стены разрешена,
-- она и так держит от неё wallMargin.
local clutterParams = OverlapParams.new()
clutterParams.FilterType = Enum.RaycastFilterType.Include
local function clutterList(): { Instance }
	local list: { Instance } = {}
	local scenery = map:FindFirstChild("Scenery")
	for _, ch in ipairs(scenery and scenery:GetChildren() or {}) do
		if ch.Name ~= "Sea" then table.insert(list, ch) end
	end
	local path = map:FindFirstChild("Path")
	if path then table.insert(list, path) end
	return list
end
-- Плоское на земле — не помеха: борозды расчёсанного песка и круги
-- сакуры лежат по всей локации слоем в десятую студа, и с ними как
-- с декором сакура клала 6 нор вместо 14–18 (397 точек из 400 были
-- «заняты»). Мерится вертикальный габарит детали В МИРЕ, а не Size.Y:
-- круг — плита, повёрнутая набок, у неё Size.Y 36, а высота 0.1.
local function worldHeight(p: BasePart): number
	local cf, sz = p.CFrame, p.Size
	return math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z
end
-- ПОЛЕ ВОКРУГ НОРЫ (22 сентября 2026; владелец: «сделай так, чтобы норки
-- с семечками не спавнились в местах, где декорации, а только на пустых»).
-- Было R*2 + 6 при высоте 12: нора вставала вплотную к кусту и подныривала
-- под кроны и карнизы построек. Теперь поле 11 студов вокруг обода и
-- коробка от земли до 26 — под свисающее (ветки, полки, лозы) нора тоже
-- не лезет.
local function clutterAt(x: number, y: number, z: number, R: number): boolean
	if #clutterParams.FilterDescendantsInstances == 0 then return false end
	local w = R * 2 + 22
	local hits = workspace:GetPartBoundsInBox(CFrame.new(x, y + 12, z), Vector3.new(w, 26, w), clutterParams)
	for _, h in ipairs(hits) do
		if worldHeight(h) > 0.6 then return true end
	end
	return false
end

----------------------------------------------------------------
-- Scatter
----------------------------------------------------------------
-- legendary — положить первой нору с ЛЕГЕНДАРНЫМ семечком: событие
-- раскладки (Config.legendary), в обычный бросок она не входит. Размер
-- у неё СЛУЧАЙНЫЙ, все пять поровну (владелец: «не должна спауниться
-- колоссальной сразу, с таким же шансом большой и небольшой»): после
-- объявления её надо искать, а колоссальная читалась бы с другого конца
-- локации. Начинка — Seeds.rollTop: секрет или легендарка, от размера
-- не зависит; сама колоссальная нора теперь — один случай из пяти.
-- РАСКЛАДКА ЛОМТЯМИ (16 сентября 2026; владелец: «почему игра лагает?»).
-- Замер: снести 27 000 деталей старых нор и построить 28 000 новых одним
-- куском — 1 085 + 416 мс без единого yield, и на эту секунду замирал
-- весь сервер: педали, подсказки, движение у всех игроков, раз в четыре
-- минуты и при старте. Теперь после каждой норы (и каждой снесённой)
-- проверяется бюджет такта: потрачено больше SLICE_MS — уступаем кадр.
-- Вся раскладка растягивается на ~2–3 с внутри тех же десяти секунд
-- белого блока, залп репликации размазывается вместе с ней. Картинка
-- не меняется: коридор накрыт, и никто не видит, как норы ложатся.
local SLICE_MS = 6
local sliceStart = os.clock()
local function slice()
	if (os.clock() - sliceStart) * 1000 >= SLICE_MS then
		task.wait()
		sliceStart = os.clock()
	end
end

-- Доля нор, которые берутся из прошлой раскладки, а не строятся заново
-- (Burrow.reset + Burrow.move). Не все: пятая часть каждый раз свежая,
-- чтобы набор форм в локации не застывал навсегда.
local REUSE = 0.8

-- Место под нору радиуса R в локации: sc.tries попыток, каждая проверяет
-- стену, соседей (placed), землю и декор в коробке. zMax — потолок по Z
-- (стартовые норы луга у входа). nil — не нашлось. Общее для раскладки
-- и для метеора (Zones.dropOne).
local function pickSpot(zone, placed, R: number, zMax: number?): (number?, number?)
	local sc = Config.scatter
	for _ = 1, sc.tries do
		local tz = rng:NextNumber(zone.z0 + sc.edgeMargin, math.min(zone.z1 - sc.edgeMargin, zMax or math.huge))
		local limit = halfWidth(tz) - sc.wallMargin - R
		if limit > 8 then
			local tx = rng:NextNumber(-limit, limit)
			local okHere = true
			for _, o in ipairs(placed) do
				local need = sc.minGap + R + o.r
				if (Vector2.new(tx - o.x, tz - o.z)).Magnitude < need then okHere = false break end
			end
			-- земля под кандидатом и декор в его коробке — здесь же,
			-- иначе нора на камне бралась бы с первой попытки
			if okHere then
				local gy = groundY(tx, tz)
				if gy and not clutterAt(tx, gy, tz, R) then return tx, tz end
			end
		end
	end
	return nil, nil
end

-- Одна нора с начинкой на месте (x, z): свечение и маяк в цвет редкости,
-- радуга при мутации, атрибуты. Общее для раскладки и метеора.
local function dress(m: Model, zone, i: number, R: number, x: number, z: number, sizeIndex: number, seed)
	m:SetAttribute("HX", x)
	m:SetAttribute("HZ", z)
	m.Name = "Spot" .. i
	m:SetAttribute("Zone", zone.id)
	m:SetAttribute("Theme", zone.theme)
	m:SetAttribute("Radius", R)
	m:SetAttribute("Index", i)
	-- Начинка решается здесь, при раскладке, а не при выкапывании:
	-- сервер должен знать, что лежит в норе, до того как к ней подойдут.
	m:SetAttribute("Size", sizeIndex)
	m:SetAttribute("Slot", seed.slot)
	m:SetAttribute("Mutation", seed.mutation)
	-- Свечение И МАЯК — в цвет редкости (владелец: «редкая — синим,
	-- обычная — белым, каждая своим», потом «столб света тоже
	-- пусть горит цветом редкости»); обычная остаётся белой как
	-- есть. Прежнее правило маяка «оранжевый легендарке, чёрный
	-- секрету» снято: секрет теперь красный, как и его свет
	-- в жерле. Мутацию цвет не выдаёт.
	if Seeds.rarity[seed.slot] ~= "Common" then
		local color = Seeds.glowFor(seed.slot)
		Burrow.glow(m, color)
		-- секрет — чёрный столб без эмиссии (чёрный аддитив невидим)
		Burrow.tint(m, color, seed.slot >= 9)
	end
	-- Мутация ЕСТЬ — радуга по маяку и над жерлом; какая — не видно
	-- (17 сентября 2026; владелец: «должно показываться, что
	-- на семечке есть мутация, но не какая»)
	if seed.mutation and seed.mutation ~= "none" then
		Burrow.mark(m)
	end
end

-- mods — правки события раскладки (EventCatalog.scatterMods): countMult,
-- sizeWeights, noneShare, rarity.
local function scatter(zone, legendary: boolean?, mods)
	local root = spotsRoot()
	sliceStart = os.clock()
	-- ПУЛ ПРОШЛОЙ РАСКЛАДКИ: старая папка переименовывается (пока она
	-- разбирается, новая уже лежит под тем же именем), её норы
	-- раскладываются по размеру и ждут переноса; что не пригодилось —
	-- сносится по норе в конце.
	local pool: { [number]: { Model } } = {}
	local old = root:FindFirstChild(zone.id .. "_" .. zone.theme)
	if old then
		old.Name = old.Name .. "_old"
		for _, m in ipairs(old:GetChildren()) do
			local sz = m:IsA("Model") and m:GetAttribute("Size")
			if sz and m:GetAttribute("HX") ~= nil and not m:GetAttribute("Dug") then
				pool[sz] = pool[sz] or {}
				table.insert(pool[sz], m)
			else
				m:Destroy()
				slice()
			end
		end
	end
	local function takePooled(sizeIndex: number): Model?
		local list = pool[sizeIndex]
		if not list or #list == 0 or rng:NextNumber() > REUSE then return nil end
		return table.remove(list)
	end
	local function drainPool()
		for _, list in pairs(pool) do
			for _, m in ipairs(list) do
				m:Destroy()
				slice()
			end
		end
		table.clear(pool)
		if old then old:Destroy() end
	end
	local bin = Instance.new("Folder")
	bin.Name = zone.id .. "_" .. zone.theme
	bin:SetAttribute("Zone", zone.id)
	bin:SetAttribute("Theme", zone.theme)
	bin.Parent = root

	local want = rng:NextInteger(zone.spots[1], zone.spots[2])
	if mods and mods.countMult then want = math.floor(want * mods.countMult + 0.5) end
	local sc = Config.scatter
	local soil = Config.themeSoil[zone.theme]
	local placed: { { x: number, z: number, r: number } } = {}
	local topSlot = nil   -- слот легендарной норы события: ≥ 9 — секрет
	clutterParams.FilterDescendantsInstances = clutterList()

	local function findSpot(R: number, zMax: number?): (number?, number?)
		return pickSpot(zone, placed, R, zMax)
	end

	for i = 1, want do
		local pick, sizeIndex = Config.rollSpot(rng, mods and mods.sizeWeights or nil)
		local top = legendary and i == 1
		local x, z
		if top then
			-- Легендарная нора обязана лечь: размер бросается поровну,
			-- а не нашлось места под крупную — пробуем на размер меньше,
			-- до крошечной. Раньше колоссальная, не найдя места (сакура
			-- с её камнями), тихо пропадала — объявление врало.
			sizeIndex = rng:NextInteger(1, #Config.spotSizes)
			for si = sizeIndex, 1, -1 do
				pick = Config.spotSizes[si]
				x, z = findSpot(pick.r)
				if x then sizeIndex = si; break end
			end
		elseif sc.starter and zone.id == sc.starter.zone and i <= sc.starter.count then
			-- СТАРТ НОВИЧКА: первые норы луга — в первых `depth` студах
			-- от входа, чтобы первое семечко доносилось на базовой скорости
			x, z = findSpot(pick.r, zone.z0 + sc.starter.depth)
			if not x then x, z = findSpot(pick.r) end
		else
			x, z = findSpot(pick.r)
		end
		local R = pick.r
		if x then
			local gy = groundY(x, z)
			if gy then
				local m = takePooled(sizeIndex)
				if m then
					Burrow.reset(m)
					Burrow.move(m, m:GetAttribute("HX"), m:GetAttribute("HZ"), x, gy + 0.1, z, rng:NextNumber(0, 6.283))
				else
					m = Burrow.build(R, rng:NextInteger(1, 1e6), soil, true, zone.style)
					Burrow.place(m, x, gy + 0.1, z)
				end
				local seed = Seeds.roll(zone.id, sizeIndex, rng, false, mods)
				if top then
					seed.slot = Seeds.rollTop(zone.id, rng)
					topSlot = seed.slot
				end
				dress(m, zone, i, R, x, z, sizeIndex, seed)
				m.Parent = bin
				table.insert(placed, { x = x, z = z, r = R })
			end
		end
		slice()
	end
	drainPool()
	return #placed, topSlot
end

-- МЕТЕОР: одна нора посреди цикла (Events.meteorShower). Соседи —
-- живые норы папки (HX/HZ/Radius), место тем же pickSpot, нора строится
-- свежая (пула у метеора нет), начинка — обычный бросок с долей мутаций
-- события. Возвращает модель и точку — Events рисует по ней след.
function Zones.dropOne(zoneId: number, sizeIndex: number, noneShare: number?): (Model?, Vector3?)
	local zone = Config.zoneById(zoneId)
	if not zone then return nil, nil end
	local root = spotsRoot()
	local bin = root:FindFirstChild(zone.id .. "_" .. zone.theme)
	if not bin then return nil, nil end
	local placed = {}
	local maxIndex = 0
	for _, m in ipairs(bin:GetChildren()) do
		local hx, hz, r = m:GetAttribute("HX"), m:GetAttribute("HZ"), m:GetAttribute("Radius")
		if hx and hz and r then table.insert(placed, { x = hx, z = hz, r = r }) end
		maxIndex = math.max(maxIndex, tonumber(m:GetAttribute("Index")) or 0)
	end
	clutterParams.FilterDescendantsInstances = clutterList()
	sizeIndex = math.clamp(sizeIndex, 1, #Config.spotSizes)
	-- не нашлось места под этот размер — на размер меньше, до крошечной
	for si = sizeIndex, 1, -1 do
		local pick = Config.spotSizes[si]
		local x, z = pickSpot(zone, placed, pick.r)
		if x then
			local gy = groundY(x, z)
			if not gy then return nil, nil end
			local m = Burrow.build(pick.r, rng:NextInteger(1, 1e6), Config.themeSoil[zone.theme], true, zone.style)
			Burrow.place(m, x, gy + 0.1, z)
			local seed = Seeds.roll(zone.id, si, rng, false, noneShare and { noneShare = noneShare } or nil)
			dress(m, zone, maxIndex + 1, pick.r, x, z, si, seed)
			m.Parent = bin
			return m, Vector3.new(x, gy, z)
		end
	end
	return nil, nil
end

----------------------------------------------------------------
-- The wall that shuts a zone while it refills
----------------------------------------------------------------
-- A solid white block filling the whole zone, not two panes at the ends.
-- Half the point is that nobody sees where the new burrows land.
local function closeZone(zone, nextEvent)
	local w = math.max(halfWidth(zone.z0), halfWidth(zone.z1)) + 10
	local p = Instance.new("Part")
	p.Name = "Barrier" .. zone.id
	p.Anchored = true
	p.CanCollide = true
	p.CastShadow = false
	p.Size = Vector3.new(w * 2, 70, zone.z1 - zone.z0)
	p.CFrame = CFrame.new(0, 33, (zone.z0 + zone.z1) / 2)
	p.Color = Color3.fromRGB(250, 251, 255)
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	-- ОТСЧЁТ НА БЛОКЕ (16 сентября 2026; владелец: «на том белом
	-- прямоугольнике писалось отсчёт этих 10 сек»). На обеих торцевых
	-- гранях — к базе (Front = −Z) и в глубь коридора (Back): с базы видна
	-- только первая, но у бездомного спавн внутри, а сидящий на велосипеде
	-- смотрит куда угодно. Текст переписывает refillAll раз в четверть
	-- секунды; шестнадцать надписей на десять секунд — копейки.
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Countdown"
		gui.Face = face
		-- Не FixedSize: холст 1200×420 растягивался под грань 124×70 и текст
		-- сплющивался и не влезал (владелец: «чуть сожми надпись — не влазит»).
		-- Пиксели по студам — надпись в любой локации того же пропорционального
		-- вида, поля по 8 % с боков.
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 8
		gui.LightInfluence = 0
		gui.AlwaysOnTop = false
		local big = Instance.new("TextLabel")
		big.Name = "Seconds"
		big.BackgroundTransparency = 1
		big.Size = UDim2.fromScale(0.84, 0.5)
		big.Position = UDim2.fromScale(0.08, 0.1)
		big.Font = Enum.Font.FredokaOne
		big.TextScaled = true
		big.TextColor3 = Color3.fromRGB(40, 44, 58)
		big.Text = tostring(Config.zoneCloseSeconds)
		big.Parent = gui
		local sub = Instance.new("TextLabel")
		sub.Name = "Caption"
		sub.BackgroundTransparency = 1
		sub.Size = UDim2.fromScale(0.84, 0.14)
		sub.Position = UDim2.fromScale(0.08, 0.66)
		sub.Font = Enum.Font.FredokaOne
		sub.TextScaled = true
		sub.TextColor3 = Color3.fromRGB(90, 96, 118)
		sub.Text = ("SEEDS RESPAWNING  ·  GARDENS GROW x%d"):format(Config.resetGrowMult or 1)
		-- третья строка: какое событие начнётся, когда блок упадёт
		if nextEvent then
			sub.Text = ("SEEDS RESPAWNING  ·  GROW x%d  ·  NEXT: %s"):format(Config.resetGrowMult or 1, nextEvent.name)
		end
		sub.Parent = gui
		gui.Parent = p
	end
	p.Parent = barrierRoot()
	return p
end

-- Everyone out of the corridor before the block appears, otherwise they end
-- up sealed inside it. Каждого возвращает к его собственному огороду, и только
-- бездомного — на общий спавн.
local function evacuate()
	local first = Config.zones[1]
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	local fallback = spawn and CFrame.new(spawn.Position + Vector3.new(0, 5, 0)) or CFrame.new(0, 8, 0)
	local Plots = require(script.Parent.Plots)
	local moved = 0
	local Carry = require(script.Parent.Carry)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- Граница ровно та же, по какой Carry считает порог. Раньше здесь
		-- стояло first.z0 - 6 = 504, и в полосу [504, 506) попадал игрок,
		-- уже перешагнувший порог: у него отбирали честно донесённое.
		if hrp and hrp.Position.Z > Config.threshold - 4 then
			-- Ношу отнимаем ДО телепорта. Иначе через четверть секунды
			-- Carry.tick видит игрока дома, считает это доставкой и кладёт
			-- семечко в рюкзак: достаточно было выкопать колоссальную нору
			-- в вулкане за десять секунд до перераскладки — а таймер до неё
			-- нарисован в HUD, — и добыча приезжала домой бесплатно.
			-- Это отменяло перенос, то есть главный риск игры.
			Carry.lose(player, "The zone reset — the seed is gone")
			local plot = Plots.of(player)
			hrp.CFrame = plot and Plots.doorway(plot) or fallback
			moved += 1
		end
	end
	return moved
end

----------------------------------------------------------------
-- Cycle
----------------------------------------------------------------
local function refillBody()
	if #wallSegments == 0 then readWalls() end
	-- СОБЫТИЕ ЦИКЛА: прошлое кончается до эвакуации, следующее известно
	-- до раскладки — его правки (шторм, большие норы, звёзды) идут в scatter,
	-- а начнётся оно, когда упадут блоки (Events.beginCycle ниже).
	-- полсекунды вперёд: такт цикла просыпается ровно на границе, и без
	-- запаса номер цикла мог бы оказаться прошлым
	local cycle = Events.cycleOf(workspace:GetServerTimeNow() + 0.5)
	Events.endCycle()
	local eventId = Events.upcoming(cycle)
	local nextEvent = EventCatalog.get(eventId)
	local mods = EventCatalog.scatterMods(eventId)
	evacuate()
	local barriers = {}
	for _, zone in ipairs(Config.zones) do
		table.insert(barriers, closeZone(zone, nextEvent))
	end
	-- Срок блока считается от закрытия, а не от конца раскладки: прежде
	-- десять секунд отсчитывались ПОСЛЕ построения нор, и блок стоял
	-- 11–12 с. Отсчёт на торцах ведёт свой поток, пока норы ложатся
	-- ломтями; РОСТ ×10 (ResetUntil, читает Garden) идёт все десять секунд.
	local closeUntil = workspace:GetServerTimeNow() + Config.zoneCloseSeconds
	barrierRoot():SetAttribute("ResetUntil", closeUntil)
	task.spawn(function()
		while true do
			local left = closeUntil - workspace:GetServerTimeNow()
			if left <= 0 then break end
			local text = tostring(math.ceil(left))
			for _, f in ipairs(barriers) do
				for _, gui in ipairs(f:GetChildren()) do
					local big = gui:FindFirstChild("Seconds")
					if big and big:IsA("TextLabel") then big.Text = text end
				end
			end
			task.wait(math.min(0.25, left))
		end
	end)
	task.wait(0.35)
	-- Легендарное семечко: с шансом Config.legendary.chance ОДНА случайная
	-- локация получает колоссальную нору, и всем на сервере объявляется,
	-- какая локация — но не какая лунка.
	local lucky = nil
	local legendaryChance = (mods and mods.legendaryChance) or (Config.legendary and Config.legendary.chance) or 0
	if rng:NextNumber() < legendaryChance then
		lucky = rng:NextInteger(1, #Config.zones)
	end
	local total = 0
	local luckySlot = nil
	for _, zone in ipairs(Config.zones) do
		local n, slot = scatter(zone, zone.id == lucky, mods)
		total += n
		if zone.id == lucky then luckySlot = slot end
	end
	if lucky then
		-- Событие прокнуло — второй бросок внутри (Seeds.rollTop,
		-- Seeds.secretShare): секрет или легендарка. Владелец (15 сентября
		-- 2026): «сначала шанс на легендарку, потом с шансом 10 % секретка,
		-- и чтобы написало, что именно секретка».
		local zone = Config.zones[lucky]
		local secret = luckySlot ~= nil and luckySlot >= 9
		Net.event("Banner"):FireAllClients(
			(secret and "A SECRET seed appeared in the %s!" or "A LEGENDARY seed appeared in the %s!"):format(zone.title or zone.theme),
			Config.legendary.bannerSeconds or 5, secret and "secret" or "legendary")
		print(("[Zones] %s нора: %s"):format(secret and "секретная" or "легендарная", zone.theme))
	end
	-- Выпавшие семечки гибнут вместе со старыми норами: коридор накрыт.
	require(script.Parent.Carry).clearLoose()
	-- Дождаться конца блока (раскладка обычно укладывается в первые
	-- две-три секунды из десяти); отсчёт на торцах ведёт поток выше.
	local left = closeUntil - workspace:GetServerTimeNow()
	if left > 0 then task.wait(left) end
	barrierRoot():SetAttribute("ResetUntil", nil)
	for _, f in ipairs(barriers) do
		f:Destroy()
	end
	-- блоки упали — событие цикла начинается (объявление, чип, погода)
	Events.beginCycle(cycle, eventId)
	return total
end

-- Раскладка теперь уступает кадры (см. scatter), и второй вызов поверх
-- первого — из Debug или такта цикла — наложил бы две раскладки: пока
-- одна идёт, другая не начинается. Флаг снимается и при падении.
local refilling = false
local function refillAll()
	if refilling then return 0 end
	refilling = true
	local ok, res = pcall(refillBody)
	refilling = false
	if not ok then error(res) end
	return res
end

-- Exposed so a refill can be forced without waiting out the cycle: used for
-- testing now, and it is the hook an admin command would call later.
function Zones.refill(): number
	return refillAll()
end

function Zones.start()
	-- the burrows saved in the place are replaced by the live scatter
	spotsRoot():ClearAllChildren()
	barrierRoot():ClearAllChildren()
	readWalls()

	-- События: метеорам нужна нора по требованию и знание, идёт ли
	-- раскладка; Zones требует Events, обратно нельзя — поля.
	Events.dropOne = Zones.dropOne
	Events.busy = function() return refilling end
	local cycle = Events.cycleOf()
	local eventId = Events.upcoming(cycle)
	local mods = EventCatalog.scatterMods(eventId)
	local first = 0
	for _, zone in ipairs(Config.zones) do
		first += scatter(zone, false, mods)
	end
	print(("[Zones] первая раскладка: %d лунок"):format(first))
	Events.beginCycle(cycle, eventId)

	task.spawn(function()
		while true do
			-- wake up exactly when the shared countdown reaches zero
			local now = workspace:GetServerTimeNow()
			local wait = Config.zoneCycle - (now % Config.zoneCycle)
			task.wait(wait)
			local n = refillAll()
			print(("[Zones] перераскладка: %d лунок"):format(n))
		end
	end)
end

return Zones
