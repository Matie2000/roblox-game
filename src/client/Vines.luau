--!nonstrict
-- Оплетение на бегу. Пока несёшь семечко, оно прорастает НЕ только в руках —
-- лозы ползут по тебе снизу вверх, и по тому, докуда они доползли, время
-- видно без единой цифры. На половине срока ты по пояс в лозах, на исходе —
-- целиком, с листьями над головой. Дальше пять секунд корней и смерть.
--
-- Рисует КЛИЕНТ и только у себя. Детали заякорены, лежат в отдельной папке
-- и к персонажу не крепятся ничем: правило «сервер не трогает физику
-- персонажа» распространяется и на клиентскую косметику — приваренная
-- к торсу деталь входит в физическую сборку и тянет её за собой.
--
-- Кокон живёт ОТДЕЛЬНОЙ моделью, не внутри Held.
--   * Held пересобирает свою модель по ключу ноши и уничтожает её при любой
--     смене режима. Оплетение обязано пережить переход «несу» → «оплело»,
--     иначе на самом важном кадре лозы моргнут и пропадут.
--   * drawCarry каждый кадр обходит GetDescendants модели ноши, чтобы найти
--     макушку семечка под росток. Полсотни лоз в той же модели перетянули бы
--     макушку на плечи, и часы-росток уехали бы игроку на голову.
--
-- Кадровая цена — один PivotTo на несущего. Отдельные детали трогаются только
-- на такте роста, двенадцать раз в секунду: за такт покрытие сдвигается
-- на две сотых студа даже в самом коротком забеге, глазу этого хватает.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Audio = require(ReplicatedStorage.Shared.Audio)
local Seeds = require(ReplicatedStorage.Shared.Seeds)
local Options = require(script.Parent.Options)

local Vines = {}

----------------------------------------------------------------
-- Форма
----------------------------------------------------------------
local VINES = 4              -- четыре лозы: на трёх кокон читается решёткой
local SEGS = 14              -- звеньев в лозе
local TURNS = 1.6            -- оборотов вокруг тела на всю высоту
-- Считать надо не звенья и не обороты, а ТОЧКИ НА ОБОРОТ: 14/1.6 = 8.75.
-- Правило записано кровью на лозах карты — кольцо читается от семи точек
-- на оборот, на четырёх выходит зигзаг из палок, а не лоза. Первый заход
-- давал ровно пять с половиной, и кокон читался клеткой из брёвен.

-- Габарит тела, а не ноши. Лозы вьются по игроку, и от того, из какой норы
-- выкопано семечко, тело не растёт: масштабировать радиус нельзя.
local BOTTOM, TOP = -3.4, 2.6      -- от щиколоток до макушки, в осях торса
local RA, RB = 1.28, 0.86          -- эллипс: торс вдвое шире, чем глубже
local THICK0, THICK1 = 0.26, 0.15  -- у земли толще, к макушке тоньше
-- Звено удлиняется на пятую часть, чтобы стык закрывался без шара в каждом
-- сочленении. Шары стоили бы вдвое больше деталей ради того, что при
-- изломе в 36 градусов и так не видно.
local OVERLAP = 1.2
local LEAF_EVERY = 4               -- лист на каждом четвёртом сочленении

local RATE = 0.08                  -- такт роста, секунд
local FADE = 0.45                  -- за сколько тает, когда ноши не стало

-- Тиканье. Порог тревоги считается ОТ ДОЛИ, а не абсолютом: восемь секунд
-- из ста на вулкане и восемь из тридцати на лугу — это разная тревога.
-- Слышит только сам несущий: соседу чужие часы ни к чему.
local TICK_SLOW, TICK_FAST = 1.20, 0.24

-- Своему игроку кокон не должен закрывать обзор: камера сидит за плечом,
-- и глухая стена лоз на уровне головы превращает последние секунды забега
-- в бег вслепую. Чужим показываем целиком — со стороны это и есть зрелище.
local SELF_DIM_Y = 0.7
local SELF_DIM = 0.45

----------------------------------------------------------------
-- Цвет
----------------------------------------------------------------
-- Лоза в тон биому, из которого семечко: игрок должен узнавать по себе, куда
-- бегал. Мутация перекрашивает листья — редкая добыча видна издали.
local TINT = {
	[1] = { vine = Color3.fromRGB(88, 132, 58),  leaf = Color3.fromRGB(140, 206, 86) },
	[2] = { vine = Color3.fromRGB(96, 128, 52),  leaf = Color3.fromRGB(186, 214, 72) },
	[3] = { vine = Color3.fromRGB(58, 104, 52),  leaf = Color3.fromRGB(104, 174, 78) },
	[4] = { vine = Color3.fromRGB(52, 116, 122), leaf = Color3.fromRGB(96, 196, 190) },
	[5] = { vine = Color3.fromRGB(122, 92, 104), leaf = Color3.fromRGB(244, 168, 196) },
	[6] = { vine = Color3.fromRGB(104, 84, 118), leaf = Color3.fromRGB(196, 156, 226) },
	[7] = { vine = Color3.fromRGB(78, 104, 140), leaf = Color3.fromRGB(146, 202, 244) },
	[8] = { vine = Color3.fromRGB(96, 66, 56),   leaf = Color3.fromRGB(238, 122, 58) },
}

local bin = Instance.new("Folder")
bin.Name = "VineVisuals"

-- character -> { model, key, links, leaves, top, tick, dying }
local live: { [Model]: any } = {}

local function torsoOf(character: Model): BasePart?
	return (character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
end

----------------------------------------------------------------
-- Постройка
----------------------------------------------------------------
-- Всё строится в осях торса вокруг начала координат. Модели ставится
-- WorldPivot в единичный CFrame, поэтому кадровое движение — это один
-- PivotTo(torso.CFrame), а не полсотни записей CFrame.
local function build(biome: number, mutation: string?, mine: boolean)
	local tint = TINT[biome] or TINT[1]
	local mut = Seeds.mutation(mutation)
	local leafColor = (mutation and mutation ~= "none") and mut.color or tint.leaf

	local model = Instance.new("Model")
	model.Name = "Cocoon"

	local links, leaves = {}, {}
	local span = TOP - BOTTOM

	for v = 1, VINES do
		local phase = (v - 1) / VINES * math.pi * 2
		local prev
		for s = 0, SEGS do
			local f = s / SEGS
			local y = BOTTOM + span * f
			local a = phase + f * TURNS * math.pi * 2
			local at = Vector3.new(math.cos(a) * RA, y, math.sin(a) * RB)

			if prev then
				local dir = at - prev
				local len = dir.Magnitude
				local axis = dir.Unit
				local d = THICK0 + (THICK1 - THICK0) * f
				local part = Instance.new("Part")
				part.Name = "Link"
				part.Shape = Enum.PartType.Cylinder
				part.Size = Vector3.new(len * OVERLAP, d, d)
				part.Color = tint.vine
				part.Material = Enum.Material.Grass
				part.Anchored, part.CanCollide, part.CanQuery = true, false, false
				part.CanTouch, part.CastShadow = false, false
				part.Transparency = 1
				part.Parent = model
				-- Цилиндр лежит вдоль ЛОКАЛЬНОЙ X. Поворот на 90° по Y кладёт
				-- локальную X на направление взгляда: тогда «от» и «до» —
				-- это концы детали, а не её бока.
				local aim = CFrame.lookAt(prev, at) * CFrame.Angles(0, math.rad(90), 0)
				table.insert(links, {
					part = part, y0 = prev.Y, y1 = at.Y, len = len, axis = axis,
					from = prev, aim = aim.Rotation,
					dim = (mine and at.Y > SELF_DIM_Y) and SELF_DIM or 0,
					state = -1,
				})
			end

			if s > 0 and s % LEAF_EVERY == 0 then
				-- Наружу от тела: нормаль эллипса, а не радиус-вектор, иначе
				-- лист у бока торчит вбок, а у груди уходит в неё.
				local out = Vector3.new(math.cos(a) / RA, 0, math.sin(a) / RB).Unit
				local big = 0.46 + f * 0.36
				local part = Instance.new("Part")
				part.Name = "Leaf"
				-- Узкий и длинный, а не круглый: эллипсоид с отношением
				-- сторон меньше двух читается зелёной тарелкой, приклеенной
				-- к лозе, а не листом.
				part.Size = Vector3.new(big * 1.9, big * 0.13, big * 0.62)
				part.Color = leafColor
				part.Material = Enum.Material.Grass
				part.Anchored, part.CanCollide, part.CanQuery = true, false, false
				part.CanTouch, part.CastShadow = false, false
				part.Transparency = 1
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
				part.Parent = model
				table.insert(leaves, {
					part = part, y = at.Y,
					-- Лист поднят к небу и повёрнут в свою сторону: одинаковый
					-- наклон у всех двенадцати читается штампом.
					cf = CFrame.lookAt(at + out * big * 0.8, at + out * 2)
						* CFrame.Angles(0, math.rad(90), 0)
						* CFrame.Angles(0, 0, math.rad(26 + f * 22))
						* CFrame.Angles(math.rad((v % 2 == 0) and 34 or -30), 0, 0),
					dim = (mine and at.Y > SELF_DIM_Y) and SELF_DIM or 0,
					shown = false,
				})
			end
			prev = at
		end
	end

	model.Parent = bin
	model.WorldPivot = CFrame.new()
	return { model = model, links = links, leaves = leaves, top = -1, tick = 0 }
end

----------------------------------------------------------------
-- Рост
----------------------------------------------------------------
-- Покрытие едет снизу вверх. Звено ниже границы стоит целиком, выше —
-- спрятано, а то единственное, на котором граница сейчас, ужимается.
--
-- Ужимать надо CFrame ВМЕСТЕ с Size: цилиндр сжимается симметрично от своего
-- центра, и одна правка длины оторвала бы звено от предыдущего на половину
-- разницы. Основание держится на месте, растёт только кончик.
local function grow(slot, t: number)
	local yTop = BOTTOM + (TOP - BOTTOM) * t
	for _, l in ipairs(slot.links) do
		local state
		if l.y1 <= yTop then
			state = 1
		elseif l.y0 >= yTop then
			state = 0
		else
			state = math.clamp((yTop - l.y0) / math.max(0.001, l.y1 - l.y0), 0, 1)
		end
		if l.state ~= state then
			l.state = state
			if state == 0 then
				l.part.Transparency = 1
			else
				local len = l.len * (state == 1 and OVERLAP or math.max(0.08, state))
				l.part.Transparency = l.dim
				l.part.Size = Vector3.new(len, l.part.Size.Y, l.part.Size.Z)
				slot.pending = slot.pending or {}
				table.insert(slot.pending, {
					part = l.part,
					cf = CFrame.new(l.from + l.axis * (len / 2)) * l.aim,
				})
			end
		end
	end
	for _, f in ipairs(slot.leaves) do
		local on = f.y <= yTop
		if on ~= f.shown then
			f.shown = on
			f.part.Transparency = on and f.dim or 1
			if on then
				slot.pending = slot.pending or {}
				table.insert(slot.pending, { part = f.part, cf = f.cf })
			end
		end
	end
end

local function drop(character: Model)
	local slot = live[character]
	if not slot or slot.dying then return end
	slot.dying = true
	local model = slot.model
	if slot.hum then slot.hum:Stop(); slot.hum:Destroy(); slot.hum = nil end
	live[character] = nil
	-- Не гаснет мгновенно: ноша уходит в рюкзак ровно на пороге базы, и лозы,
	-- пропавшие в один кадр, читаются сбоем, а не спасением.
	local info = TweenInfo.new(FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			TweenService:Create(d, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(FADE + 0.05, function() model:Destroy() end)
end

----------------------------------------------------------------
-- Кадровый цикл
----------------------------------------------------------------
local function step()
	local now = workspace:GetServerTimeNow()
	local me = Players.LocalPlayer

	-- LOW DETAIL: чужие коконы не рисуем вовсе. Это 68 деталей и один PivotTo
	-- в кадр на каждого чужого несущего — самая крупная косметика, которая
	-- нам принадлежит. Настоящее качество рендера нам недоступно: и
	-- Lighting.Technology, и SavedQualityLevel закрыты от игровых скриптов.
	local lean = Options.detail() < 0.5

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local biome = character and character:GetAttribute("CarryBiome")
		local torso = character and torsoOf(character)
		if lean and player ~= me then biome = nil end
		-- Краденое растение не прорастает — лоз на нём нет: часы у него
		-- не идут, и кокон, растущий от несуществующего срока, врал бы.
		if character and character:GetAttribute("CarryKind") == "plant" then biome = nil end

		if character and biome and torso then
			local key = ("%s:%s"):format(tostring(biome), tostring(character:GetAttribute("CarryMutation")))
			local slot = live[character]
			if not slot or slot.key ~= key then
				if slot then drop(character) end
				slot = build(biome, character:GetAttribute("CarryMutation"), player == me)
				slot.key = key
				live[character] = slot
			end

			-- Доля времени: на половине срока по пояс, на исходе целиком.
			-- Оплело — держим полное покрытие, независимо от часов.
			local t
			if character:GetAttribute("Rooted") then
				t = 1
			else
				local ends = character:GetAttribute("CarrySproutAt")
				local life = character:GetAttribute("CarryLife") or 1
				local left = ends and (ends - now) or 0
				t = math.clamp(1 - left / math.max(1, life), 0, 1)
			end

			if os.clock() - slot.tick >= RATE then
				slot.tick = os.clock()
				grow(slot, t)
			end

			if player == me then
				if character:GetAttribute("Rooted") then
					-- Пять секунд паралича без единого звука читаются
					-- поломкой движка, а не сюжетом. Гул идёт всё время,
					-- пока стоишь корнями.
					if not slot.hum then slot.hum = Audio.loop("root_hum") end
				else
					local wait = TICK_SLOW + (TICK_FAST - TICK_SLOW) * t ^ 1.5
					if os.clock() - (slot.beat or 0) >= wait then
						slot.beat = os.clock()
						Audio.play("carry_tick", { pitch = 1.0 + t * 0.38 })
					end
				end
			end

			slot.model:PivotTo(torso.CFrame)
			-- Позиции звеньев, изменённых на такте роста, пишутся ПОСЛЕ
			-- PivotTo: тот двигает всё жёстко от старого пивота, и правка
			-- до него уехала бы вместе со всеми.
			if slot.pending then
				for _, p in ipairs(slot.pending) do
					p.part.CFrame = torso.CFrame * p.cf
				end
				slot.pending = nil
			end
		elseif character and live[character] then
			drop(character)
		end
	end

	for character in pairs(live) do
		if not character.Parent then drop(character) end
	end
end

-- Смотреть кокон можно только в забеге, а снимок экрана Studio делает только
-- в режиме Edit. Отсюда дверь: собрать кокон на месте, довести до доли t
-- и посмотреть. В игре не зовётся ниоткуда.
function Vines.preview(biome: number, t: number, at: CFrame?)
	bin.Parent = workspace
	local slot = build(biome or 1, nil, false)
	grow(slot, math.clamp(t or 1, 0, 1))
	local cf = at or CFrame.new(0, 6, 0)
	slot.model:PivotTo(cf)
	for _, p in ipairs(slot.pending or {}) do
		p.part.CFrame = cf * p.cf
	end
	slot.pending = nil
	return slot.model
end

function Vines.start()
	bin.Parent = workspace
	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok then warn("[Vines] " .. tostring(err)) end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then drop(player.Character) end
	end)
end

return Vines
