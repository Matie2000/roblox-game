--!nonstrict
-- Миниатюра растения: настоящая трёхмерная модель, отрисованная внутри
-- элемента интерфейса.
--
-- ПОЧЕМУ НЕ ФОТОГРАФИИ. Соседние игры действительно кладут в индекс снимки
-- питомцев, и это работает — но у нас шестьдесят три породы, и снимок
-- каждой стоил бы отдельной загрузки в Roblox с отдельной модерацией.
-- А главное: поправил модель растения — и все шестьдесят три снимка стали
-- враньём, причём молча. `ViewportFrame` рисует ту самую модель, которую
-- игрок увидит на грядке, и правка строителя доезжает до иконки сама.
--
-- ЦЕНА. Это настоящий рендер, а не картинка: взрослое растение при срезанной
-- плотности стоит 191–402 детали. Шестьдесят три сразу движок не потянет,
-- поэтому строится только ВИДИМОЕ — в индексе это восемь карточек одного
-- биома. Дальше работает кеш шаблонов: собрать модель заново дорого,
-- клонировать готовую дёшево.
--
-- ВРАЩАЕТСЯ КАМЕРА, А НЕ МОДЕЛЬ. `PivotTo` на трёхсот деталях каждый кадр —
-- это ровно та беда, из-за которой в проекте уже записано правило про
-- пересборку кластеров. Камера же это одна запись `CFrame` на миниатюру.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plants = require(ReplicatedStorage.Shared.Plants)

local Thumb = {}

-- Плотность крон для витрины. Единица — стенд, половина — грядка;
-- в миниатюре размером с ноготь разницы между 0.35 и 0.5 не видно,
-- а деталей на треть меньше.
local DETAIL = 0.35
-- Сколько шаблонов держим готовыми к клонированию. Восемь карточек одного
-- биома плюс запас на переключение вкладок туда-обратно.
local CACHE_MAX = 20

local FOV = 40
-- Небольшой запас, чтобы крона не упиралась в рамку гнезда.
local FIT = 1.12
local EYE = Vector3.new(0.45, 0.30, 1).Unit
local SPIN = 0.35            -- оборотов в секунду

-- Сколько деталей оставлять на МЕЛКОЙ карточке. В гнезде размером
-- с ноготь силуэт держится на самых крупных массах, а мелочь в три студа
-- не видна вовсе — зато стоит по детали за штуку. Взрослое растение
-- в рюкзаке иначе тащило бы четыре сотни, и полсотни карточек дали бы
-- двадцать тысяч.
local SMALL_PARTS = 44

-- "биом:слот:вид:потолок" -> готовая модель-шаблон
local cache: { [string]: Model } = {}
local order: { string } = {}

-- Оставляем самые крупные детали: тот же приём, что и у ноши в руках.
local function trim(model: Model, maxParts: number)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	if #parts <= maxParts then return end
	table.sort(parts, function(a, b)
		return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
	end)
	for i = maxParts + 1, #parts do parts[i]:Destroy() end
end

local function template(biome: number, slot: number, kind: string, cap: number?): Model?
	local key = ("%d:%d:%s:%s"):format(biome, slot, kind, tostring(cap or 0))
	local hit = cache[key]
	if hit then return hit end

	local set = Plants.biomes[biome]
	local spec
	for _, e in ipairs(set and set.order or {}) do
		if e.slot == slot then spec = e end
	end
	if not spec then return nil end

	local prev = Plants.Common.detail
	Plants.Common.detail = DETAIL
	local ok, model = pcall(Plants.build, biome,
		kind == "seed" and "seeds" or "plants",
		kind == "seed" and spec.seed or spec.plant)
	-- Рычаг возвращаем ВСЕГДА, даже если постройка упала: строители чистые,
	-- и забытая плотность испортила бы следующую модель.
	Plants.Common.detail = prev
	if not ok or typeof(model) ~= "Instance" then return nil end

	if cap then trim(model, cap) end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			d.CastShadow = false
		end
	end
	cache[key] = model
	table.insert(order, key)
	-- Кеш ограничен по числу шаблонов, а не по памяти: считать байты нечем,
	-- а сотня взрослых деревьев в памяти — это уже десятки тысяч деталей.
	while #order > CACHE_MAX do
		local oldest = table.remove(order, 1)
		local dead = cache[oldest]
		cache[oldest] = nil
		if dead then dead:Destroy() end
	end
	return model
end

----------------------------------------------------------------
-- Живые миниатюры
----------------------------------------------------------------
-- Каждая держит свою камеру и угол. Оборот считается от общего времени,
-- поэтому все крутятся согласованно и не расходятся при перестройке сетки.
local live: { [ViewportFrame]: any } = {}
local started = false

local function spin()
	local t = os.clock()
	for vp, slot in pairs(live) do
		if not vp.Parent then
			live[vp] = nil
		elseif slot.spin then
			local a = t * SPIN * math.pi * 2
			local eye = slot.at + (CFrame.Angles(0, a, 0) * (EYE * slot.dist))
			slot.cam.CFrame = CFrame.lookAt(eye, slot.at)
		end
	end
end

-- Построить миниатюру. Возвращает ViewportFrame, уже вложенный в parent,
-- или nil, если вида нет в реестре.
-- opts: { spin = boolean, small = boolean, dark = boolean }
--   small — мелкая карточка: силуэт режется до четырёх десятков деталей
--   dark  — неоткрытый вид: рисуется тёмным силуэтом, как в коллекциях
function Thumb.make(parent: Instance, biome: number, slot: number, kind: string, opts: any?): ViewportFrame?
	opts = opts or {}
	local base = template(biome, slot, kind, opts.small and SMALL_PARTS or nil)
	if not base then return nil end

	local vp = Instance.new("ViewportFrame")
	vp.Name = "Thumb"
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundTransparency = 1
	-- Свет мягкий и сверху-сбоку: в лоб модель читается плоской наклейкой.
	vp.Ambient = Color3.fromRGB(200, 205, 220)
	vp.LightColor = Color3.fromRGB(255, 252, 244)
	vp.LightDirection = Vector3.new(-0.5, -1, -0.4)
	vp.Parent = parent

	local world = Instance.new("WorldModel")
	world.Parent = vp
	local model = base:Clone()
	if opts.dark then
		-- Неоткрытый вид — силуэт, а не пустая клетка: форму видно, породу
		-- нет. Ровно то, ради чего коллекцию и заполняют.
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Color = Color3.fromRGB(26, 30, 40)
				d.Material = Enum.Material.SmoothPlastic
				if d.Transparency > 0.05 then d.Transparency = 0.35 end
			end
		end
	end
	model.Parent = world

	local cf, size = model:GetBoundingBox()
	-- Кадрируем по САМОЙ ДЛИННОЙ стороне и через угол обзора, а не по
	-- диагонали: у высокого дерева диагональ вдвое больше высоты, и модель
	-- уезжает в точку посреди пустого гнезда.
	local big = math.max(size.X, size.Y, size.Z)
	local dist = (big * 0.5) / math.tan(math.rad(FOV / 2)) * FIT

	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.CFrame = CFrame.lookAt(cf.Position + EYE * dist, cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam

	live[vp] = { cam = cam, at = cf.Position, dist = dist, spin = opts.spin == true }
	if not started then
		started = true
		RunService.RenderStepped:Connect(function()
			local ok, err = pcall(spin)
			if not ok then warn("[Thumb] " .. tostring(err)) end
		end)
	end
	return vp
end

-- Сколько шаблонов сейчас в памяти. Нужно отладке, чтобы видеть,
-- не растёт ли кеш вопреки потолку.
function Thumb.cached(): number
	return #order
end

return Thumb
