--!nonstrict
-- Покачивание растений на грядках: мягкий крен «со стороны в сторону».
--
-- Владелец (18 сентября 2026): «попробуй анимацию подобавлять на растения,
-- мб чтобы они как-то двигались просто со стороны в сторону». Растение —
-- модель из сотен заякоренных деталей без костей и скиннинга, и качать
-- его можно только целиком: ОДИН Model:PivotTo на модель в такт, крен
-- ±1.5…2.5° вокруг ТОЧКИ ПОСАДКИ (не вокруг пивота: тот стоит на полвысоты,
-- и вращение вокруг него отрывало бы насыпь от земли). Синус с фазой
-- и периодом от позиции — соседние деревья не качаются хором, — плюс
-- редкие порывы: на две секунды размах сильнее на градус.
--
-- Рисует КЛИЕНТ, у себя. Сервер про это не знает и ничего не тикает:
-- двигать с сервера значило бы реплицировать по семь сотен CFrame на
-- модель много раз в секунду каждому. Цена ограничена тремя рычагами:
-- только модели в RANGE студах от камеры и в кадре, не больше MAX_ACTIVE
-- разом (в lite — MAX_LITE), обновление TICK раз в секунду, а не каждый
-- кадр; сверх того — самоограничение по ЗАМЕРУ: такты меряются os.clock,
-- и если их среднее на кадр выше BUDGET_SHARE от длины кадра, число
-- активных режется до двух, а отпускается назад по одному раз в пять
-- секунд. Бюджет — ДОЛЯ кадра, а не секунды на кадр: тактов на кадр
-- ложится пропорционально его длине (15 Гц × N моделей × dt), и плоский
-- порог в секундах на 20 кадрах в секунду резал бы вдвое строже, чем
-- на 60, — в Edit с его редким Heartbeat первая версия срезала шесть
-- моделей до двух при тех же 0.4 мс на модель. С долей потолок выходит
-- N ≤ share / (15 Гц × цена PivotTo): 0.05 / (15 × 0.4 мс) ≈ 8 на любом
-- FPS, а на устройстве с 1 мс на модель — три.
--
-- ПОЧЕМУ ТАК МАЛО. Замер в Edit (19 сентября 2026, площадка SW_Preview,
-- яблоня 606 деталей): PivotTo стоит 0.47 мс В ТОМ ЖЕ КАДРЕ, где модель
-- создана, 0.52 мс через кадр и 0.86–1.7 мс через полсекунды и дальше —
-- пока деталей нет в пространственных структурах (вставка отложена до
-- конца кадра), двигать их дёшево, и замер «сразу после постройки» врёт
-- втрое; настоящая цена — 1.5–2.5 мкс на деталь (в Studio с историей
-- правок; на живом клиенте, вероятно, чуть дешевле). BulkMoveTo
-- (1.4–1.5 мс на те же 606) и поштучная запись CFrame (2.5–3.7) дороже.
-- Двенадцать моделей по двадцать раз в секунду — это ~300 мс в секунду,
-- треть кадра на одно покачивание. Поэтому 15 Гц (крен в 2° за период
-- в 2.5 с — до 0.4° на такт, у макушки в 24 студа это 0.18 студа, ступеней
-- почти не видно), потолок восемь, а настоящий потолок выставляет бюджет:
-- в Edit это две модели, на живом ПК при 60 fps ожидаемо три-четыре,
-- на слабом телефоне — две (MIN_ACTIVE). Кто ближе к камере, тот качается.
--
-- Ловушка, ради которой половина кода: сервер ТОЖЕ двигает модель — на
-- такте роста Garden зовёт ScaleTo и PivotTo (settle), и все детали
-- приезжают с новыми CFrame. У Model нет сигнала на WorldPivot, а сам
-- WorldPivot на клиенте верить нельзя (у модели без PrimaryPart он может
-- быть автоматическим и не реплицироваться). Поэтому база берётся не
-- с пивота, а с ОПОРНОЙ ДЕТАЛИ: помним её CFrame относительно базы; после
-- своего PivotTo знаем, где она обязана стоять; стоит не там — сервер
-- тронул модель. Два такта подряд «не там и не движется» — пакет доехал
-- целиком, пересчитываем базу от опорной детали (масштаб — по её Size,
-- он реплицируется всегда). Один такт ждём намеренно: ScaleTo семи сотен
-- деталей может приехать не одним пакетом, и база, снятая с половины
-- модели, разорвала бы её.
--
-- И перед КАЖДЫМ своим PivotTo пивот выставляется руками в ту рамку, где
-- детали стоят по нашим данным (e.at: база или прошлая цель). PivotTo
-- двигает детали на разницу между текущим WorldPivot и целью, а текущий
-- WorldPivot — реплицируемое свойство: серверный PivotTo присылает его
-- отдельно от деталей, и если он приезжает кадром раньше них, наш такт
-- сдвинул бы детали на чужую разницу. Своя рамка — одна запись свойства
-- на такт, и реплицированное значение ни на что не влияет.
--
-- Семечко в земле не качается: ему нечем. Стадия у модели на клиенте
-- не видна (имя у семечка и ростка одно — Grown_<id>, атрибутов стадии
-- Garden не ставит), различаем по видимой высоте: семечко упирается в шов
-- SPROUT_H (4.4, Garden.place: base = min(SEED_SCALE, SPROUT_H / visible)),
-- росток с него стартует и растёт дальше — порог MIN_HEIGHT посередине.
-- Высоту pick читает ЖИВЬЁМ по Size опорной детали, а не из записи:
-- росток, адоптированный на 4.4, в такт не попадает, и запись сама
-- не обновится никогда — первая версия так и не качала ни один росток.
--
-- Ношу в руках и призрак посадки не трогает: они не в Growing.
--
-- Sway.previewOn(folder) — та же логика в Edit для площадки SW_Preview:
-- без LocalPlayer, без Options, модели — дети папки; живёт, пока папка
-- в мире, и пишет замеры в атрибуты папки — из песочницы MCP модуль
-- грузится loadstring-ом заново каждый вызов, и иначе до цикла не дотянуться.

local RunService = game:GetService("RunService")

local Sway = {}

local RANGE = 140            -- дальше крен в два градуса не читается
local MAX_ACTIVE = 8
local MIN_ACTIVE = 2         -- ниже бюджет не режет: два ближайших качаются всегда
local MAX_LITE = 4           -- телефон: четыре ближайших (бюджет ниже срежет сам)
local TICK = 1 / 15          -- обновление, с (20 Гц не по карману, см. шапку)
local SLOTS = 4              -- такты новых моделей разводятся по стольким кадрам
local PICK_EVERY = 0.5       -- пересмотр, кого качать
local MIN_HEIGHT = 5.5       -- ниже — семечко в земле (шов SPROUT_H 4.4)
local AMP_MIN, AMP_MAX = 3.2, 4.8      -- крен, градусы (было 1.5–2.5: владелец «почти не видно»)
local PERIOD_MIN, PERIOD_MAX = 2.5, 4  -- период, с
local SIDE = 0.35            -- доля второй, поперечной волны
local GUST_AMP, GUST_LEN = 2.2, 2      -- порыв: +два градуса на две секунды
local BOB_MIN, BOB_MAX = 0.012, 0.026  -- «дыхание» вверх-вниз, ДОЛЯ видимой высоты
local BOB_RATE = 0.62                  -- дыхание медленнее крена: свой ритм
local GUST_GAP_MIN, GUST_GAP_MAX = 7, 16
local BUDGET_SHARE = 0.05    -- доля кадра на такты в среднем; больше — режем число активных
local FADE = 0.6             -- с: крен набирается и гаснет плавно, а не щелчком
local MOVED = 0.02           -- на столько опорная деталь «не там» — сервер тронул
local MARKER_LIFT = 3        -- маркер стоит на soilY + 3 (Garden)
local SCREEN_MARGIN = 0.2    -- кадр с полем: крона у края экрана тоже качается

-- модель -> запись (все кандидаты, адоптированные хоть раз)
local entries: { [Model]: any } = {}
-- кандидаты: модели в Growing (или в папке превью), ещё не обязательно адоптированные
local candidates: { [Model]: Instance } = {}   -- модель -> её папка
local active: { any } = {}
local cap = MAX_ACTIVE
local costEma = 0            -- скользящее среднее стоимости тактов на кадр
local dtEma = 1 / 60         -- скользящее среднее длины кадра (Heartbeat dt)
local lastPick = 0
local lastEase = 0
local running = false
local conn: RBXScriptConnection? = nil
local conns: { RBXScriptConnection } = {}   -- слежение за папками и превью; stop() рвёт
local preview: Instance? = nil
local getLite: () -> boolean = function()
	return false
end

----------------------------------------------------------------
-- Хэш от позиции: у каждого растения своя фаза, период и ось
----------------------------------------------------------------
local function frac(x: number): number
	return x - math.floor(x)
end

local function near(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < MOVED
		and a.LookVector:Dot(b.LookVector) > 0.9998
		and a.UpVector:Dot(b.UpVector) > 0.9998
end

-- Один проход по деталям: макушка и низ осевой коробки, центр по XZ,
-- опорная деталь. Без GetBoundingBox — та следует за ориентацией пивота,
-- а пивот на клиенте может стоять как угодно. Высота повёрнутого блока
-- по Y — сумма проекций полуосей; низ считается ТАК ЖЕ, а не через
-- Size.Magnitude: тот у широкой шляпки мухомора занижал низ на семь
-- студов, высота выходила 33 вместо 26, и ужатый до 4.7 «росток»
-- в превью продолжал качаться (порог 5.5 не срабатывал).
local function scan(model: Model): (number, number, number, number, BasePart?, number)
	local top, bottom = -math.huge, math.huge
	local sx, sz = 0, 0
	local ref: BasePart? = nil
	local refMag = 0
	local count = 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			count += 1
			local cf, size = p.CFrame, p.Size
			local _, _, _, _, _, _, r10, r11, r12 = cf:GetComponents()
			local half = (math.abs(r10) * size.X + math.abs(r11) * size.Y + math.abs(r12) * size.Z) * 0.5
			local y = cf.Position.Y
			if y + half > top then
				top = y + half
			end
			if y - half < bottom then
				bottom = y - half
			end
			sx += cf.Position.X
			sz += cf.Position.Z
			-- опорная — самая крупная: по её Size точнее всего читается масштаб
			local mag = size.Magnitude
			if mag > refMag then
				refMag, ref = mag, p
			end
		end
	end
	if count == 0 then
		return 0, 0, 0, 0, nil, 0
	end
	return top, bottom, sx / count, sz / count, ref, count
end

-- Точка посадки: маркер Garden стоит ровно на ней (soilY + 3), это
-- единственное на клиенте, что знает землю без лучей. Нет маркера
-- (превью без него, гонка первого кадра) — низ модели по деталям
-- плюс утопленная насыпь (Sink из Plants.build, в масштабе модели).
local function markerGround(model: Model, folder: Instance): Vector3?
	local id = model.Name:match("^Grown_(%d+)$")
	local marker = id and folder:FindFirstChild("Marker_" .. id)
	if marker and marker:IsA("BasePart") then
		return marker.Position - Vector3.new(0, MARKER_LIFT, 0)
	end
	return nil
end

----------------------------------------------------------------
-- Запись
----------------------------------------------------------------
local function adopt(model: Model, folder: Instance)
	local top, bottom, cx, cz, ref, count = scan(model)
	if not ref then return nil end
	local ground = markerGround(model, folder)
	if not ground then
		local sink = (tonumber(model:GetAttribute("Sink")) or 0) * model:GetScale()
		ground = Vector3.new(cx, bottom + sink, cz)
	end
	local base = model:GetPivot()
	local x, z = ground.X, ground.Z
	local e = {
		model = model,
		ground = ground,
		ref = ref,
		refSize = ref.Size,
		refMag0 = ref.Size.Magnitude,
		refRel0 = base:ToObjectSpace(ref.CFrame),   -- при масштабе адопции
		refRel = base:ToObjectSpace(ref.CFrame),
		base = base,
		at = base,                  -- рамка, в которой детали стоят сейчас (по нашим данным)
		expected = ref.CFrame,      -- где опорная обязана стоять после нашего такта
		pending = nil,              -- чужой CFrame, увиденный тактом раньше
		pendingSize = nil,
		visible0 = top - ground.Y,  -- при масштабе адопции
		visible = top - ground.Y,
		count = count,
		tilted = false,
		last = 0,
		tickAt = 0,     -- время прошлого такта (pick переписывает при взятии в работу)
		want = false,   -- выбрана ли в этот пересмотр
		weight = 0,     -- доля крена 0…1: набирается и гаснет за FADE
		-- своя волна: фаза, период, размах и ось крена — от позиции.
		-- Множители не круглые намеренно: при 0.37 два дерева с шагом 25
		-- по X (25·4·0.37 = 37 ровно) качались в одной фазе — на площадке
		-- превью 1-е и 5-е, 2-е и 6-е шли хором; посадка по сетке
		-- (randomSpot, GRID_STEP) дала бы то же на грядке.
		phase = frac(x * 0.3719 + z * 0.5323) * math.pi * 2,
		period = PERIOD_MIN + (PERIOD_MAX - PERIOD_MIN) * frac(x * 0.1307 + z * 0.7121),
		amp = math.rad(AMP_MIN + (AMP_MAX - AMP_MIN) * frac(x * 0.6113 + z * 0.2309)),
		axis = frac(x * 0.2917 + z * 0.1723) * math.pi,
		bob = BOB_MIN + (BOB_MAX - BOB_MIN) * frac(x * 0.8317 + z * 0.4111),
		gustAt = os.clock() + GUST_GAP_MIN + (GUST_GAP_MAX - GUST_GAP_MIN) * frac(x * 0.4327 + z * 0.1907),
	}
	entries[model] = e
	return e
end

-- Пересчёт базы от опорной детали после того, как её тронул сервер.
-- Детали уже в серверном (ровном) положении; масштаб — по Size опорной.
local function rebase(e)
	local ref = e.ref
	local k = ref.Size.Magnitude / e.refMag0
	local rel0 = e.refRel0
	e.refRel = CFrame.new(rel0.Position * k) * rel0.Rotation
	e.base = ref.CFrame * e.refRel:Inverse()
	e.refSize = ref.Size
	e.visible = e.visible0 * k
	e.expected = ref.CFrame
	e.at = e.base       -- детали стоят ровно, в серверной базе
	e.pending = nil
	e.tilted = false
end

-- Свой PivotTo: сначала пивот в рамку, где детали стоят по нашим данным,
-- потом сдвиг в цель (см. шапку про реплицируемый WorldPivot).
local function moveTo(e, target: CFrame)
	local model = e.model
	model.WorldPivot = e.at
	model:PivotTo(target)
	e.at = target
	e.expected = target * e.refRel
end

-- Вернуть модель в базу (вышла из кадра, из радиуса, из лимита).
local function restore(e)
	if not e.tilted then return end
	if e.model.Parent and near(e.ref.CFrame, e.expected) then
		moveTo(e, e.base)
	end
	e.tilted = false
end

----------------------------------------------------------------
-- Такт одной модели
----------------------------------------------------------------
local function tick(e, now: number)
	local model, ref = e.model, e.ref
	if not model.Parent or not ref.Parent then return end

	-- Сервер тронул модель? Опорная не там, где мы её оставили.
	local refCF = ref.CFrame
	if not near(refCF, e.expected) or ref.Size ~= e.refSize then
		if e.pending and near(refCF, e.pending) and ref.Size == e.pendingSize then
			rebase(e)   -- два такта подряд стоит на месте — пакет доехал
		else
			e.pending, e.pendingSize = refCF, ref.Size
			return      -- ждём следующего такта
		end
	end

	-- Плавный вход и выход: модель, вошедшая в кадр, не дёргается
	-- на полный крен, а выбывшая гаснет до нуля и лишь потом встаёт в базу.
	local dt = now - e.tickAt
	e.tickAt = now
	e.weight = math.clamp(e.weight + (e.want and dt or -dt) / FADE, 0, 1)

	local t = now
	local w = math.pi * 2 / e.period
	local amp = e.amp * e.weight
	-- порыв: размах на GUST_AMP сильнее по синусоидальной огибающей
	local since = t - e.gustAt
	if since >= 0 then
		if since < GUST_LEN then
			amp += math.rad(GUST_AMP) * e.weight * math.sin(math.pi * since / GUST_LEN)
		else
			e.gustAt = t + GUST_GAP_MIN + (GUST_GAP_MAX - GUST_GAP_MIN) * math.random()
		end
	end
	local a1 = amp * math.sin(w * t + e.phase)
	local a2 = amp * SIDE * math.sin(w * 1.83 * t + e.phase * 1.7)
	local ax = Vector3.new(math.cos(e.axis), 0, math.sin(e.axis))
	local az = Vector3.new(-ax.Z, 0, ax.X)
	local rot = CFrame.fromAxisAngle(ax, a1) * CFrame.fromAxisAngle(az, a2)
	-- ДЫХАНИЕ: модель чуть поднимается и оседает, своим ритмом и своей
	-- долей от высоты — у колоссального дерева ход крупнее, чем у куста.
	-- Цена нулевая: тот же PivotTo, только цель сдвинута по мировой Y.
	local bob = e.bob * e.visible * e.weight * math.sin(w * BOB_RATE * t + e.phase * 0.7)
	-- крен вокруг точки посадки в мировых осях: пивот может стоять как угодно
	local g = e.ground
	moveTo(e, CFrame.new(0, bob, 0) * CFrame.new(g) * rot * CFrame.new(-g) * e.base)
	e.tilted = true
	if preview then
		model:SetAttribute("SwayDeg", math.deg(a1))
	end
end

----------------------------------------------------------------
-- Кого качать: ближайшие в кадре, не семечки, не больше cap
----------------------------------------------------------------
local function pick(camera: Camera)
	-- Превью: глаз задаётся атрибутом папки — камера в общей Studio
	-- не наша, её двигают чужие снимки; с ним «в кадре» всё.
	local fixedEye = preview and preview:GetAttribute("SwayEye")
	local eye = typeof(fixedEye) == "Vector3" and fixedEye or camera.CFrame.Position
	local vp = camera.ViewportSize
	local chosen = {}
	for model, folder in pairs(candidates) do
		if not model.Parent then
			candidates[model] = nil
			entries[model] = nil
		else
			local e = entries[model]
			-- дешёвая отсечка до адопции: по маркеру, без прохода по деталям
			local at = e and e.ground or markerGround(model, folder) or model:GetPivot().Position
			local dist = (at - eye).Magnitude
			if dist <= RANGE then
				if not e then
					e = adopt(model, folder)
				end
				-- высота — по Size опорной детали ПРЯМО СЕЙЧАС: запись
				-- обновляет только такт, а до такта росток не допущен
				local visible = e and e.visible0 * (e.ref.Size.Magnitude / e.refMag0) or 0
				if e and visible >= MIN_HEIGHT then
					local mid = e.ground + Vector3.new(0, visible * 0.5, 0)
					local p = camera:WorldToViewportPoint(mid)
					local m = SCREEN_MARGIN
					local inFrame = p.Z > 0 and p.X > -vp.X * m and p.X < vp.X * (1 + m)
						and p.Y > -vp.Y * m and p.Y < vp.Y * (1 + m)
					if inFrame or fixedEye then
						table.insert(chosen, { e = e, dist = dist })
					end
				end
			end
		end
	end
	table.sort(chosen, function(a, b)
		return a.dist < b.dist
	end)
	local limit = math.min(cap, getLite() and MAX_LITE or MAX_ACTIVE)
	local was = {}
	for _, e in ipairs(active) do
		was[e] = true
		e.want = false
	end
	local now = os.clock()
	for i = 1, math.min(limit, #chosen) do
		local e = chosen[i].e
		e.want = true
		if not was[e] then
			-- новые — вразнобой по кадрам: иначе все PivotTo ложатся в один
			-- кадр каждые четыре, и кадр с ними вчетверо дороже соседних
			e.last = now - TICK + (i % SLOTS) * (TICK / SLOTS)
			e.tickAt = now
			table.insert(active, e)
		end
	end
	-- выбывшие остаются в active, пока их крен гаснет (см. frame)
end

----------------------------------------------------------------
-- Цикл
----------------------------------------------------------------
local function frame(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local now = os.clock()
	dtEma = dtEma * 0.9 + math.clamp(dt, 1 / 240, 0.25) * 0.1
	if now - lastPick >= PICK_EVERY then
		lastPick = now
		pick(camera)
		if preview then
			preview:SetAttribute("SwayStats", ("active=%d cap=%d tickMs=%.3f frameMs=%.1f"):format(#active, cap, costEma * 1000, dtEma * 1000))
		end
	end
	local t0 = os.clock()
	local wanted = 0
	for i = #active, 1, -1 do
		local e = active[i]
		if not e.model.Parent then
			table.remove(active, i)   -- снесена сервером: гасить нечего
		elseif e.want then
			wanted += 1
		end
		if e.model.Parent and now - e.last >= TICK then
			e.last = now
			tick(e, now)
			-- погасла — в базу и вон из списка
			if not e.want and e.weight <= 0 then
				restore(e)
				table.remove(active, i)
			end
		end
	end
	-- Самоограничение: такты дороже бюджета — качаем меньше моделей.
	-- Среднее скользящее, чтобы один кадр с пиком не ронял всё. Назад
	-- отпускаем по одной и только если ЕЩЁ ОДНА по замеру влезет:
	-- иначе потолок ходил бы 2↔3 каждые пять секунд, и третье дерево
	-- то качалось, то гасло.
	local cost = os.clock() - t0
	costEma = costEma * 0.95 + cost * 0.05
	-- превью: бюджет (с на кадр) можно задать атрибутом — отпустить, чтобы
	-- увидеть все модели разом, или зажать, чтобы увидеть, как режется
	local budget = preview and tonumber(preview:GetAttribute("SwayBudget")) or dtEma * BUDGET_SHARE
	if costEma > budget and cap > MIN_ACTIVE then
		cap -= 1
		costEma = budget * 0.7
	elseif cap < MAX_ACTIVE and now - lastEase > 5 then
		local perModel = wanted > 0 and costEma / wanted or 0
		if perModel * (wanted + 1) < budget * 0.8 then
			lastEase = now
			cap += 1
		end
	end
end

local function watch(folder: Instance)
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and m.Name:match("^Grown_") then
			candidates[m] = folder
		end
	end
	table.insert(conns, folder.ChildAdded:Connect(function(m)
		if m:IsA("Model") and m.Name:match("^Grown_") then
			candidates[m] = folder
		end
	end))
	-- Снесена сервером (сбор, кража, пересборка на ростке) — забыть сразу,
	-- не дожидаясь пересмотра: ни записи, ни ссылки на её детали.
	table.insert(conns, folder.ChildRemoved:Connect(function(m)
		candidates[m] = nil
		local e = entries[m]
		if e then
			entries[m] = nil
			for i, a in ipairs(active) do
				if a == e then
					table.remove(active, i)
					break
				end
			end
		end
	end))
end

local function run()
	if running then return end
	running = true
	conn = RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(frame, dt)
		if not ok then
			warn("[Sway] " .. tostring(err))
		end
	end)
end

-- Остановка целиком: цикл, слежение за папками, все модели в базу.
-- В игре не зовётся; превью зовёт при выключении и перед повторным входом.
local function stop()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	running = false
	for _, c in ipairs(conns) do
		c:Disconnect()
	end
	conns = {}
	for _, e in ipairs(active) do
		e.want = false
		e.weight = 0
		restore(e)
	end
	active = {}
end

----------------------------------------------------------------
-- Вход в игре
----------------------------------------------------------------
function Sway.start()
	-- Options грузится тут, а не в шапке: превью в Edit обходится без него
	local Options = require(script.Parent.Options)
	getLite = function()
		return Options.get("lite") == true
	end
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		local plots = map and map:WaitForChild("Plots", 30)
		if not plots then return end
		local function plot(p: Instance)
			local growing = p:FindFirstChild("Growing")
			if growing then
				watch(growing)
			else
				-- папка Growing создаётся сервером при первой посадке
				p.ChildAdded:Connect(function(c)
					if c.Name == "Growing" then
						watch(c)
					end
				end)
			end
		end
		for _, p in ipairs(plots:GetChildren()) do
			plot(p)
		end
		plots.ChildAdded:Connect(plot)
		run()
	end)
end

----------------------------------------------------------------
-- Превью в Edit: модели Grown_* — дети папки, маркеры рядом
----------------------------------------------------------------
function Sway.previewOn(folder: Instance)
	stop()
	entries, candidates = {}, {}
	cap, costEma = MAX_ACTIVE, 0
	preview = folder
	getLite = function()
		return folder:GetAttribute("SwayLite") == true
	end
	watch(folder)
	run()
	-- живёт, пока папка в мире: удалить папку — остановить цикл
	table.insert(conns, folder.AncestryChanged:Connect(function()
		if not folder:IsDescendantOf(game) then
			Sway.previewOff()
		end
	end))
	table.insert(conns, folder:GetAttributeChangedSignal("SwayStop"):Connect(function()
		if folder:GetAttribute("SwayStop") then
			Sway.previewOff()
		end
	end))
end

function Sway.previewOff()
	stop()
	preview = nil
end

-- Замер: стоимость одного PivotTo на модели (для отчёта и бюджета)
function Sway.measure(model: Model, n: number?): number
	local pivot = model:GetPivot()
	local reps = n or 20
	local t0 = os.clock()
	for _ = 1, reps do
		model:PivotTo(pivot * CFrame.Angles(0, 0, 0.0001))
		model:PivotTo(pivot)
	end
	return (os.clock() - t0) / (reps * 2)
end

return Sway
