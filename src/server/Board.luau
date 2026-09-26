--!nonstrict
-- Две таблицы лидеров у входа в коридор: слева самые богатые, справа самые
-- быстрые. Стоят по обе стороны проёма, потому что мимо них проходят все
-- и всегда: и в коридор, и обратно с добычей.
--
-- ЧТО ИМЕННО СОРТИРУЕТСЯ. Не кошелёк. Деньги — это остаток, а не прогресс:
-- за полное прохождение уходит около 53 миллионов, и доска по кошельку
-- наказывала бы ровно за то, ради чего в игру и заходят — за то, что деньги
-- потрачены. Сортируется `earned`, заработанное за всё время. Скорость такой
-- правки не требует: очки растут и никогда не тратятся.
--
-- БЮДЖЕТ DataStore, шесть игроков. Ordered Write = 30 + игроки*5 = 60 в
-- минуту; пишем двенадцать раз (шесть игроков на две таблицы) на такте
-- автосохранения. Ordered List = 17 в минуту и это единственный настоящий
-- потолок: чаще раза в минуту таблицу читать нельзя именно из-за него.
-- GetSortedAsync тратит бюджет List, а не Read.
--
-- STUDIO НЕ ПИШЕТ В БОЕВУЮ ТАБЛИЦУ. Разведено не проверкой в коде, а именем
-- стора: в Studio это LB_*_v2_dev. Глухое `if IsStudio then return end`
-- в записи убило бы возможность проверить доску вообще — своей строки
-- не увидишь, ни сортировки, ни того, что SetAsync проходит. Имена
-- версионные: сбросить таблицу можно только бампом версии. _v1 → _v2
-- 15 сентября 2026: профили снесены перед выпуском (wipeall), а доски —
-- отдельные OrderedDataStore, и тестовые строки в них пережили чистку.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Config = require(ReplicatedStorage.Shared.Config)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Profile = require(script.Parent.Profile)

local Board = {}

local SUFFIX = RunService:IsStudio() and "_dev" or ""
local ROWS = 8              -- строк на доске
local PAGE = 10             -- берём с запасом: мёртвые аккаунты выпадут
local EVERY = 60            -- такт записи и чтения, секунд
local RETRY = 300           -- если API недоступен — не долбиться каждую минуту

local INK = Color3.fromRGB(14, 18, 26)
local PANEL = Color3.fromRGB(26, 32, 44)
local WELL = Color3.fromRGB(20, 25, 36)
local TEXT = Color3.fromRGB(240, 244, 250)
local DIM = Color3.fromRGB(126, 138, 158)
local MONEY = Color3.fromRGB(120, 232, 120)
local SPEED = Color3.fromRGB(250, 196, 72)

-- Доски стояли на плитке площади перед проёмом (±74, порог − 11, лицом
-- на площадь). С 21 сентября 2026 — У БОКОВЫХ СТЕН ПЛОЩАДИ, лицом внутрь
-- (владелец: «баннеры с топ-игроками слева и справа возле крайних
-- стенок»; у передней стены теперь ряд киосков): x ±222 — на верхней
-- плите площади (она до ±224), середина площади по Z, поворот на ±90°.
local BOARD_X = 222
local BOARD_Z = 472   -- середина площади 424…520
local BOARD_W, BOARD_H = 38, 28
-- Верх не выше g+34 намеренно: стена коридора 45 студов, и доска повыше
-- превратилась бы в ступеньку, по которой игрок выпрыгивает за карту.
-- Вся стойка вдобавок CanCollide = false, как камни тропы.
local BOARD_MID = 20

local KINDS = {
	{ key = "earned", store = "LB_Earned_v2", title = "TOP EARNED",  accent = MONEY, side = -1, glyph = "💰" },
	{ key = "speed",  store = "LB_Speed_v2",  title = "TOP SPEED",   accent = SPEED, side = 1,  glyph = "⚡" },
}

local stores: { [string]: OrderedDataStore } = {}
local rows: { [string]: any } = {}     -- key -> { {rank, name, value}, ... }
local names: { [number]: string } = {} -- кэш на сессию сервера
local last: { [number]: any } = {}     -- что уже записано: одно и то же не пишем дважды
-- Последнее, что видели у игрока живым. На выходе профиль может быть уже
-- снят: Profile.start подписался на PlayerRemoving раньше нас и успевает
-- освободить запись, а Profile.get вернуть nil. Без этой копии последняя
-- минута игры в таблицу не попадала бы вовсе.
local seen: { [number]: any } = {}
local live = true                      -- доступен ли API вообще
local offline = false                  -- рисуем ли по своему серверу


----------------------------------------------------------------
-- Имена
----------------------------------------------------------------
-- Пять уровней отката, и отрицательный результат тоже кладётся в кэш:
-- иначе мёртвый аккаунт долбится в сервис каждую минуту.
local function resolveNames(ids: { number })
	local want = {}
	for _, id in ipairs(ids) do
		if not names[id] then
			local player = Players:GetPlayerByUserId(id)
			if player then
				names[id] = player.DisplayName
			else
				table.insert(want, id)
			end
		end
	end
	if #want == 0 then return end
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(want)
	end)
	if ok and type(infos) == "table" then
		for _, info in ipairs(infos) do
			names[info.Id] = info.DisplayName ~= "" and info.DisplayName or info.Username
		end
	end
	for _, id in ipairs(want) do
		if not names[id] then
			local ok2, name = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
			names[id] = (ok2 and name) or ("Player " .. tostring(id))
		end
	end
end

----------------------------------------------------------------
-- Запись
----------------------------------------------------------------
local function valueOf(data, key: string): number
	local raw = key == "earned" and (data.earned or 0) or (data.speedPoints or 0)
	-- Целое обязательно: доход капает с плавающей точкой, а нецелое значение
	-- OrderedDataStore отвергает ошибкой, а не округляет. Потолок точности
	-- у числа с плавающей точкой — 2^53, отсюда и верхняя граница.
	return math.clamp(math.floor(raw), 0, 9e15)
end

local function writeOne(player: Player)
	if not live then return end
	local data = Profile.get(player)
	local shot = seen[player.UserId]
	if data then
		shot = {}
		for _, kind in ipairs(KINDS) do shot[kind.key] = valueOf(data, kind.key) end
		seen[player.UserId] = shot
	end
	if not shot then return end
	local mine = last[player.UserId] or {}
	for _, kind in ipairs(KINDS) do
		local value = shot[kind.key]
		if mine[kind.key] ~= value then
			local store = stores[kind.key]
			local ok, err = pcall(function()
				store:SetAsync(tostring(player.UserId), value)
			end)
			if ok then
				mine[kind.key] = value
			else
				warn("[Board] запись " .. kind.store .. ": " .. tostring(err))
			end
		end
	end
	last[player.UserId] = mine
end

----------------------------------------------------------------
-- Чтение
----------------------------------------------------------------
-- Одна страница на десять записей. AdvanceToNextPageAsync не зовём вообще:
-- вторая страница стоит ещё одного List-запроса, а на доску всё равно
-- не попадёт.
local function readOne(kind): boolean
	local store = stores[kind.key]
	local ok, pages = pcall(function() return store:GetSortedAsync(false, PAGE) end)
	if not ok then
		warn("[Board] чтение " .. kind.store .. ": " .. tostring(pages))
		return false
	end
	local page = pages:GetCurrentPage()
	local ids = {}
	for _, entry in ipairs(page) do
		local id = tonumber(entry.key)
		if id then table.insert(ids, id) end
	end
	resolveNames(ids)
	local out = {}
	for i, entry in ipairs(page) do
		if i > ROWS then break end
		local id = tonumber(entry.key) or 0
		table.insert(out, { name = names[id] or ("Player " .. tostring(id)), value = entry.value })
	end
	rows[kind.key] = out
	return true
end

-- Запасной путь: в Studio без доступа к API и на упавшем сервисе доска
-- не должна быть пустой. Рисуем то, что видно отсюда, и честно подписываем
-- в подвале, что это не настоящий топ.
local function readLocal(kind)
	local out = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local data = Profile.get(player)
		if data then
			table.insert(out, { name = player.DisplayName, value = valueOf(data, kind.key) })
		end
	end
	table.sort(out, function(a, b) return a.value > b.value end)
	while #out > ROWS do table.remove(out) end
	rows[kind.key] = out
end

----------------------------------------------------------------
-- Геометрия
----------------------------------------------------------------
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundY(x: number, z: number, ignore: Instance?): number
	local list = {}
	if ignore then table.insert(list, ignore) end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(list, pl.Character) end
	end
	groundParams.FilterDescendantsInstances = list
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -200, 0), groundParams)
	return hit and hit.Position.Y or 0
end

local function slab(parent, size: Vector3, cf: CFrame, color: Color3, material)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Метки собираются ОДИН раз, а на обновлении переписывается только .Text.
-- Пересобирать восемь строк каждую минуту значит гонять по сети три десятка
-- инстансов ради тридцати символов.
local function face(panel: BasePart, kind): any
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.Parent = panel

	local head = Instance.new("Frame")
	head.Size = UDim2.new(1, 0, 0, 88)
	head.BackgroundColor3 = kind.accent
	head.BorderSizePixel = 0
	head.Parent = gui
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.Text = ("%s  %s"):format(kind.glyph, kind.title)
	title.TextColor3 = INK
	title.TextScaled = true
	title.Parent = head
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 64
	cap.Parent = title

	local out = { rows = {} }
	for i = 1, ROWS do
		local strip = Instance.new("Frame")
		strip.Size = UDim2.fromOffset(744, 52)
		strip.Position = UDim2.fromOffset(8, 96 + (i - 1) * 56)
		strip.BackgroundColor3 = WELL
		strip.BorderSizePixel = 0
		strip.Parent = gui
		local edge = Instance.new("Frame")
		edge.Size = UDim2.new(1, 0, 0, 2)
		edge.BackgroundColor3 = PANEL
		edge.BorderSizePixel = 0
		edge.Parent = strip

		-- Кегль ЗАДАН ЧИСЛОМ, без TextScaled: у восьми строк длина имени
		-- разная, и автоподбор сделал бы короткое имя вдвое крупнее длинного.
		local function cell(x: number, w: number, align, color: Color3): TextLabel
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromOffset(w, 52)
			t.Position = UDim2.fromOffset(x, 0)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextSize = 38
			t.TextColor3 = color
			t.TextXAlignment = align
			t.Text = ""
			t.Parent = strip
			return t
		end
		out.rows[i] = {
			rank = cell(10, 64, Enum.TextXAlignment.Center, DIM),
			name = cell(82, 400, Enum.TextXAlignment.Left, TEXT),
			value = cell(490, 246, Enum.TextXAlignment.Right, kind.accent),
		}
		out.rows[i].name.TextTruncate = Enum.TextTruncate.AtEnd
	end

	local foot = Instance.new("TextLabel")
	foot.Size = UDim2.fromOffset(744, 16)
	foot.Position = UDim2.fromOffset(8, 544)
	foot.BackgroundTransparency = 1
	foot.Font = Enum.Font.FredokaOne
	foot.TextSize = 13
	foot.TextColor3 = DIM
	foot.Text = ""
	foot.Parent = gui
	out.foot = foot
	return out
end

local faces: { [string]: any } = {}

local function buildBoard(parent: Instance, kind)
	local x = BOARD_X * kind.side
	local g = groundY(x, BOARD_Z, parent)
	local model = Instance.new("Model")
	model.Name = "Board_" .. kind.key
	model.Parent = parent

	-- Грань Front смотрит по локальному минус Z; поворот на ±90° кладёт
	-- её внутрь площади: западная доска смотрит на +X, восточная на −X.
	local mid = CFrame.new(x, g + BOARD_MID, BOARD_Z) * CFrame.Angles(0, kind.side * math.pi / 2, 0)
	local frame = slab(model, Vector3.new(BOARD_W + 2.4, BOARD_H + 2.4, 0.5),
		mid * CFrame.new(0, 0, 0.6), kind.accent)
	frame.Material = Enum.Material.SmoothPlastic
	local panel = slab(model, Vector3.new(BOARD_W, BOARD_H, 1.0), mid, PANEL)
	slab(model, Vector3.new(BOARD_W + 2.4, 1.6, 2.4), mid * CFrame.new(0, BOARD_H / 2 + 1.6, 0.6), INK)
	for _, sx in ipairs({ -16, 16 }) do
		slab(model, Vector3.new(2.2, BOARD_MID - 3, 2.2),
			mid * CFrame.new(sx, -BOARD_MID + (BOARD_MID - 3) / 2, 1.4), INK)
	end
	faces[kind.key] = face(panel, kind)
end

local function paint()
	for _, kind in ipairs(KINDS) do
		local f = faces[kind.key]
		local list = rows[kind.key] or {}
		if not f then continue end
		for i = 1, ROWS do
			local r = f.rows[i]
			local e = list[i]
			if e then
				r.rank.Text = "#" .. i
				r.rank.TextColor3 = i <= 3 and kind.accent or DIM
				r.name.Text = e.name
				if kind.key == "speed" then
					-- Только очки, как в углу экрана. Студы в секунду не показываем
					-- нигде: цифра «27.7» рядом с миллиардами выдавала бы, что скорости
					-- на самом деле немного.
					r.value.Text = Seeds.count(e.value)
				else
					r.value.Text = "$" .. Seeds.cash(e.value)
				end
			else
				-- Пустая строка — прочерк, а не чёрная плашка: свежий стор
				-- иначе читается поломкой.
				r.rank.Text, r.rank.TextColor3 = "—", DIM
				r.name.Text, r.value.Text = "", ""
			end
		end
		f.foot.Text = offline and "this server only · offline data" or "updated every minute"
	end
end

----------------------------------------------------------------
-- Строит доски и рисует их по тому, что лежит в rows.
local function raise(parent: Instance)
	for _, kind in ipairs(KINDS) do
		local ok, err = pcall(buildBoard, parent, kind)
		if not ok then warn("[Board] " .. tostring(err)) end
	end
	paint()
end

-- Смотреть доски можно только в игре: строит их сервер при старте. А снимок
-- экрана Studio умеет делать только в режиме Edit. Отсюда и эта дверь:
-- собрать доски прямо в Edit с выдуманными строками, посмотреть и снести.
-- В игру не входит и сама себя не зовёт.
function Board.preview(parent: Instance?)
	local host = parent or workspace
	local old = host:FindFirstChild("Boards")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Boards"
	folder.Parent = host
	local fake = {
		{ name = "DonCarleone", value = 48213960 },
		{ name = "MegaFarmer2011", value = 12045300 },
		{ name = "seedgoblin", value = 3390120 },
		{ name = "VolcanoRunner", value = 880450 },
		{ name = "quiet_gardener", value = 214008 },
		{ name = "NewGuy", value = 9600 },
	}
	rows.earned = fake
	rows.speed = {
		{ name = "VolcanoRunner", value = 19742407 },
		{ name = "DonCarleone", value = 7842187 },
		{ name = "MegaFarmer2011", value = 1701132 },
		{ name = "seedgoblin", value = 254129 },
		{ name = "NewGuy", value = 7076 },
	}
	offline = true
	raise(folder)
	return folder
end

function Board.start()
	-- превью досок из Edit (Board.preview → workspace.Boards) сносится,
	-- сервер ставит свои
	local preview = workspace:FindFirstChild("Boards")
	if preview then preview:Destroy() end
	for _, kind in ipairs(KINDS) do
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(kind.store .. SUFFIX)
		end)
		if ok then stores[kind.key] = store else live = false end
	end

	local map = workspace:WaitForChild("Map", 30)
	if not map then return end
	local old = map:FindFirstChild("Boards")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Boards"
	folder.Parent = map
	raise(folder)

	Players.PlayerRemoving:Connect(function(player)
		if live then pcall(writeOne, player) end
		last[player.UserId] = nil
		seen[player.UserId] = nil
	end)
	-- Выключение сервера: движок отпускает тридцать секунд, Profile из них
	-- уже берёт две. Двенадцать записей укладываются с запасом.
	game:BindToClose(function()
		if not live then return end
		for _, player in ipairs(Players:GetPlayers()) do
			pcall(writeOne, player)
		end
	end)

	task.spawn(function()
		-- Первое чтение со сдвигом: сто серверов не должны стучаться
		-- в одну и ту же секунду.
		task.wait(2 + math.random() * 18)
		while true do
			if live then
				for _, player in ipairs(Players:GetPlayers()) do
					local ok, err = pcall(writeOne, player)
					if not ok then warn("[Board] " .. tostring(err)) end
					task.wait(0.3)
				end
			end
			local good = true
			for _, kind in ipairs(KINDS) do
				if live then
					if not readOne(kind) then good = false end
				end
				if not live or not good then readLocal(kind) end
			end
			offline = not (live and good)
			if not good then
				warn("[Board] таблицы недоступны. Game Settings → Security → "
					.. "Enable Studio Access to API Services")
			end
			paint()
			task.wait(offline and RETRY or EVERY)
		end
	end)
	print(("[Board] таблицы лидеров подняты (%s)"):format(SUFFIX == "" and "боевые" or "Studio"))
end

return Board
