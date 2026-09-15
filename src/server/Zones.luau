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
local function clutterAt(x: number, y: number, z: number, R: number): boolean
	if #clutterParams.FilterDescendantsInstances == 0 then return false end
	local w = R * 2 + 6
	local hits = workspace:GetPartBoundsInBox(CFrame.new(x, y + 6, z), Vector3.new(w, 12, w), clutterParams)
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
local function scatter(zone, legendary: boolean?)
	local root = spotsRoot()
	local old = root:FindFirstChild(zone.id .. "_" .. zone.theme)
	if old then old:Destroy() end
	local bin = Instance.new("Folder")
	bin.Name = zone.id .. "_" .. zone.theme
	bin:SetAttribute("Zone", zone.id)
	bin:SetAttribute("Theme", zone.theme)
	bin.Parent = root

	local want = rng:NextInteger(zone.spots[1], zone.spots[2])
	local sc = Config.scatter
	local soil = Config.themeSoil[zone.theme]
	local placed: { { x: number, z: number, r: number } } = {}
	local topSlot = nil   -- слот легендарной норы события: ≥ 9 — секрет
	clutterParams.FilterDescendantsInstances = clutterList()

	-- Место под нору радиуса R: sc.tries попыток, каждая проверяет стену,
	-- соседей, землю и декор в коробке. nil — не нашлось.
	local function findSpot(R: number): (number?, number?)
		for _ = 1, sc.tries do
			local tz = rng:NextNumber(zone.z0 + sc.edgeMargin, zone.z1 - sc.edgeMargin)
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

	for i = 1, want do
		local pick, sizeIndex = Config.rollSpot(rng)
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
		else
			x, z = findSpot(pick.r)
		end
		local R = pick.r
		if x then
			local gy = groundY(x, z)
			if gy then
				local m = Burrow.build(R, rng:NextInteger(1, 1e6), soil, true, zone.style)
				Burrow.place(m, x, gy + 0.1, z)
				m.Name = "Spot" .. i
				m:SetAttribute("Zone", zone.id)
				m:SetAttribute("Theme", zone.theme)
				m:SetAttribute("Radius", R)
				m:SetAttribute("Index", i)
				-- Начинка решается здесь, при раскладке, а не при выкапывании:
				-- сервер должен знать, что лежит в норе, до того как к ней подойдут.
				m:SetAttribute("Size", sizeIndex)
				local seed = Seeds.roll(zone.id, sizeIndex, rng)
				if top then
					seed.slot = Seeds.rollTop(zone.id, rng)
					topSlot = seed.slot
				end
				m:SetAttribute("Slot", seed.slot)
				m:SetAttribute("Mutation", seed.mutation)
				-- Маяк выдаёт редкость (владелец): легендарка — оранжевый
				-- столб, секрет — чёрный; тихая колоссальная из броска тоже.
				if seed.slot >= 9 then
					Burrow.tint(m, Color3.fromRGB(18, 10, 24), true)
				elseif seed.slot >= 8 then
					Burrow.tint(m, Color3.fromRGB(255, 176, 40))
				end
				m.Parent = bin
				table.insert(placed, { x = x, z = z, r = R })
			end
		end
	end
	return #placed, topSlot
end

----------------------------------------------------------------
-- The wall that shuts a zone while it refills
----------------------------------------------------------------
-- A solid white block filling the whole zone, not two panes at the ends.
-- Half the point is that nobody sees where the new burrows land.
local function closeZone(zone)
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
local function refillAll()
	if #wallSegments == 0 then readWalls() end
	evacuate()
	local barriers = {}
	for _, zone in ipairs(Config.zones) do
		table.insert(barriers, closeZone(zone))
	end
	task.wait(0.35)
	-- Легендарное семечко: с шансом Config.legendary.chance ОДНА случайная
	-- локация получает колоссальную нору, и всем на сервере объявляется,
	-- какая локация — но не какая лунка.
	local lucky = nil
	if Config.legendary and rng:NextNumber() < Config.legendary.chance then
		lucky = rng:NextInteger(1, #Config.zones)
	end
	local total = 0
	local luckySlot = nil
	for _, zone in ipairs(Config.zones) do
		local n, slot = scatter(zone, zone.id == lucky)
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
	task.wait(math.max(0, Config.zoneCloseSeconds - 0.35))
	for _, f in ipairs(barriers) do
		f:Destroy()
	end
	return total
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

	local first = 0
	for _, zone in ipairs(Config.zones) do
		first += scatter(zone)
	end
	print(("[Zones] первая раскладка: %d лунок"):format(first))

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
