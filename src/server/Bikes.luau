--!nonstrict
-- Велосипед. Не транспорт, а тренажёр: он стоит на аллее перед твоей базой,
-- и пока ты на нём сидишь, капают уровни скорости. Чем дороже велосипед,
-- тем быстрее.
--
-- Уровень целый, а капает дробно, поэтому прогресс копится отдельным полем
-- и обращается в уровень при переходе через единицу. Иначе дешёвый велосипед
-- не давал бы вообще ничего: округление съедало бы весь прирост.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local ShopList = require(ReplicatedStorage.Shared.Shops)
local FX = require(ReplicatedStorage.Shared.FX)
local Profile = require(script.Parent.Profile)
local Plots = require(script.Parent.Plots)
local Carry = require(script.Parent.Carry)

local Bikes = {}

local TICK = 1
local INK = Color3.fromRGB(24, 26, 34)
local RUBBER = Color3.fromRGB(34, 34, 40)
local CHROME = Color3.fromRGB(196, 202, 214)

local seats: { [number]: Seat } = {}

-- Насколько шаблон растянут вдоль носа. Сначала «чуть длиннее, но не
-- больше» — 1.18; потом «слишком коротенькие, чуть-чуть длиннее» — 1.32;
-- и ещё раз то же слово — 1.45. С 15 сентября 2026 — по велосипеду
-- (владелец: «самурай и медуза коротковаты — чуть подлиннее; у тренажёра
-- детали не стыкуются»): самурай и медуза 1.65, тренажёр из Store НЕ
-- тянется вовсе (1.0) — эллиптический тренажёр из ста деталей стыкуется
-- только в своих пропорциях, остальные 1.45.
local STRETCH_DEFAULT = 1.45
local STRETCH_BY = { [0] = 1.0, [1] = 1.65, [2] = 1.65 }
-- У кого группы убранства позади корпуса подтягиваются к корме (самурай:
-- сасимоно и бахрома стояли в шаблоне на студ позади меша).
local ATTACH_REAR = { [1] = true }
-- КОРПУС ВШИТ КРИВО (18 сентября 2026; владелец: «сидушка не сходится
-- с моделькой велика»). Все шесть шаблонов лежат с корпусом, повёрнутым
-- на −14.41° вокруг Y: у пяти генераторных — сам MeshPart, у тренажёра
-- из Store — все 107 деталей корпуса. Промерено вершинами (EditableMesh):
-- в осях меша корпус симметричен относительно x = 0 по всей длине, значит
-- криво стоит ДЕТАЛЬ, а не меш. Седло, каретка, руль и всё убранство
-- при этом стоят прямо, по носу: седок сидел на раме, уходившей от седла
-- к рулю на полстуда вбок, и это читалось «сиденье не на месте».
-- Ниже каждая деталь с этой ошибкой рыскания доворачивается вокруг оси
-- шаблона; декор с нулевым рысканием (катана, сасимоно, коврик) не трогается.
local BODY_YAW = -14.41
local BODY_YAW_TOL = 0.5   -- кувагата самурая стоит на ±15.26 по замыслу — её не брать

-- Педали для позы седока: два аттачмента на оси каретки, которую крутит
-- клиент (`Pedals.luau`), поэтому у каждого клиента стопы едут по кругу
-- сами, без единой посылки. Левая нога седока — +X велосипеда: он сидит
-- лицом по +Z, и его правая рука смотрит в −X.
local function pedals(axle: BasePart, r: number)
	local l = Instance.new("Attachment"); l.Name = "PedalL"; l.Position = Vector3.new(0.6, r, 0); l.Parent = axle
	local rt = Instance.new("Attachment"); rt.Name = "PedalR"; rt.Position = Vector3.new(-0.6, -r, 0); rt.Parent = axle
end

-- Руль: две точки на седле (оно повёрнуто на 180, поэтому левая рука
-- седока — минус X седла). `at` — точка руля в осях велосипеда.
local function grips(seat: BasePart, base: CFrame, at: Vector3)
	for _, side in ipairs({ { "GripL", 1 }, { "GripR", -1 } }) do
		local a = Instance.new("Attachment"); a.Name = side[1]
		-- в осях седла, не WorldPosition: у аттачмента без родителя
		-- WorldPosition — это просто Position, и руль уезжал к нулю мира
		a.Position = seat.CFrame:PointToObjectSpace((base * CFrame.new(at.X + side[2] * 0.7, at.Y, at.Z)).Position)
		a.Parent = seat
	end
end

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- ВИДИМЫЕ ПЕДАЛИ (владелец, сентябрь 2026: «на некоторых великах не видно
-- педалей, и все педали должны крутиться»). У мешей генератора педали
-- впечены в корпус и стоят, а у тренажёра из Store их нет вовсе. Поэтому
-- в модель `Drive`, которую клиент крутит целиком (Pedals.luau), кладутся
-- настоящие: ось, звезда, два шатуна и две площадки — ровно там, где
-- аттачменты PedalL/PedalR, к которым тянутся стопы седока. Ось лежит
-- вдоль X велосипеда, цилиндр — вдоль своей X, поворот не нужен.
local function crank(drive: Model, axle: BasePart, spec, r: number)
	local base = axle.CFrame
	local dark = spec.color:Lerp(INK, 0.55)
	part(drive, Vector3.new(1.7, 0.28, 0.28), base, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)          -- ось
	part(drive, Vector3.new(0.14, 1.9, 1.9), base * CFrame.new(-0.42, 0, 0), dark, Enum.Material.Metal, Enum.PartType.Cylinder) -- звезда
	part(drive, Vector3.new(0.18, 1.4, 1.4), base * CFrame.new(-0.44, 0, 0), spec.color, Enum.Material.Metal, Enum.PartType.Cylinder)
	for _, side in ipairs({ 1, -1 }) do
		-- шатун от оси к педали: PedalL на (+0.6, +r), PedalR на (−0.6, −r)
		part(drive, Vector3.new(0.22, r + 0.2, 0.3), base * CFrame.new(side * 0.6, side * r / 2, 0), INK, Enum.Material.Metal)
		local pedal = part(drive, Vector3.new(0.7, 0.16, 0.5), base * CFrame.new(side * 0.95, side * r, 0), INK, Enum.Material.SmoothPlastic)
		pedal.Name = side == 1 and "PedalPlateL" or "PedalPlateR"
		part(drive, Vector3.new(0.5, 0.2, 0.2), base * CFrame.new(side * 0.75, side * r, 0), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder) -- ось педали
	end
end


-- Велосипед смотрит по +Z своего CFrame. Колёса — цилиндры, а цилиндр лежит
-- вдоль локальной X, поэтому для дисков, стоящих в плоскости YZ, поворот
-- не нужен вовсе.
--
-- Деталей около девяноста. Это дорого, но велосипед стоит на виду перед
-- калиткой, игрок садится на него вплотную и смотрит в упор: собранный
-- из десятка кубов он читается вешалкой. Шесть штук на сервер — полтысячи
-- деталей, влезает.
local WHEEL_R = 2.2          -- радиус колеса
local HUB_Y = 2.2            -- высота осей над землёй
local REAR_Z, FRONT_Z = -3.0, 3.0

-- Дуга из плоских сегментов вокруг оси колеса: крыло, а не кольцо целиком.
-- Ось колеса лежит вдоль мировой X, поэтому сегмент поворачивается вокруг
-- локальной X и отодвигается от центра по +Y.
-- `radius` крыла и `hub` — высота оси: у низкого шасси (Phoenix, Comet,
-- Seraph, см. LOW ниже) колёса меньше, ось ниже; без аргумента — прежние.
local function fender(m, base, z, from, to, count, radius, color, hub)
	hub = hub or HUB_Y
	for i = 0, count do
		local a = math.rad(from + (to - from) * i / count)
		local p = part(m, Vector3.new(1.15, 0.16, 1.05),
			base * CFrame.new(0, hub, z) * CFrame.Angles(a, 0, 0) * CFrame.new(0, radius, 0),
			color, Enum.Material.SmoothPlastic)
		p.Name = "Fender"
	end
end

-- `r` — радиус колеса; ось стоит на той же высоте (у прежнего запасного
-- велосипеда HUB_Y = WHEEL_R, у низкого шасси то же правило).
local function wheel(m, base, z, spec, r)
	local R = r or WHEEL_R
	local H = r or HUB_Y
	-- покрышка, обод, втулка
	part(m, Vector3.new(0.62, R * 2, R * 2), base * CFrame.new(0, H, z), RUBBER, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder).Name = "Tire"
	part(m, Vector3.new(0.66, R * 1.72, R * 1.72), base * CFrame.new(0, H, z), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder).Name = "Rim"
	part(m, Vector3.new(0.70, R * 1.52, R * 1.52), base * CFrame.new(0, H, z), RUBBER, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder).Name = "Rim"
	part(m, Vector3.new(0.86, 0.9, 0.9), base * CFrame.new(0, H, z), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder).Name = "Hub"
	-- спицы: пять полос через центр читаются десятью лучами
	for k = 0, 4 do
		local a = (k / 5) * math.pi
		part(m, Vector3.new(0.26, 0.16, R * 1.66),
			base * CFrame.new(0, H, z) * CFrame.Angles(a, 0, 0), CHROME, Enum.Material.Metal).Name = "Spoke"
	end
	-- протектор: восемь колодок по ободу, чтобы покрышка не была гладким бубликом
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2
		part(m, Vector3.new(0.74, 0.22, 0.5),
			base * CFrame.new(0, H, z) * CFrame.Angles(a, 0, 0) * CFrame.new(0, R - 0.08, 0),
			Color3.fromRGB(20, 20, 24)).Name = "Tread"
	end
	-- катафот в спицах
	part(m, Vector3.new(0.5, 0.34, 0.34), base * CFrame.new(0.42, H + R * 0.55, z), spec.color, Enum.Material.Neon).Name = "Reflector"
end

-- Цилиндр от a до b (в осях base); цилиндр лежит вдоль своей X.
local function rodBetween(m, base: CFrame, a: Vector3, b: Vector3, d: number, color: Color3, material, name: string?)
	local len = (b - a).Magnitude
	local cf = base * (CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, math.pi / 2, 0))
	local p = part(m, Vector3.new(len, d, d), cf, color, material or Enum.Material.Metal, Enum.PartType.Cylinder)
	if name then p.Name = name end
	return p
end

-- Табличка «чей велосипед» над седлом. Одна на оба пути постройки.
local function label(seat: Seat, spec)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 44)
	-- Низко и намеренно: над головой сидящего висит счётчик тренировки,
	-- и две подписи на одной высоте читаются кашей.
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0)
	-- AlwaysOnTop не ставим: с ним билборд в этом месте не рисуется вовсе.
	gui.AlwaysOnTop = false
	gui.MaxDistance = 140
	gui.Parent = seat
	local lbl = Instance.new("TextLabel")
	lbl.Size, lbl.BackgroundTransparency, lbl.TextScaled = UDim2.fromScale(1, 1), 1, true
	lbl.Font, lbl.TextColor3 = Enum.Font.FredokaOne, Color3.new(1, 1, 1)
	lbl.Text = ("%s  ·  sit to train"):format(spec.name)
	lbl.Parent = gui
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize, cap.MinTextSize = 20, 9
	cap.Parent = lbl
	local st = Instance.new("UIStroke"); st.Thickness = 3; st.Color = INK; st.Parent = lbl
end

-- ВЕЛОСИПЕД ИЗ ШАБЛОНА. Владелец выбрал шесть моделей на стенде (зальный
-- тренажёр из Creator Store и пять мешей из генератора по своим концептам);
-- они лежат в месте, `ServerStorage.BikeMeshes.bike<id>`, носом по +Z,
-- низом на y=0, центром XZ в нуле. Атрибут `SeatOffset` на шаблоне —
-- где седло в его же осях: меряется лучами при вшивании, у каждой модели
-- своё. Сиденье — невидимый Seat поверх седла меша (сажать на MeshPart
-- нельзя, а ставить мешу сиденьем весь корпус — значит сажать в раму).
--
-- Привод с педалями у меша не крутится: педали впечены в сам меш. Клиент
-- (`Pedals.luau`) ищет модель `Drive` с PrimaryPart ради звука цепи
-- и вращения, поэтому ему отдаётся невидимая ось: звук играет, а крутить
-- нечего. Если папки шаблонов нет (сборка одним `rojo build`), строится
-- прежний велосипед из деталей — запасной путь ниже.
local function fromTemplate(spec, base: CFrame): Model?
	local folder = ServerStorage:FindFirstChild("BikeMeshes")
	-- имя шаблона — `spec.template` (скорпион теперь id 8, а его меш в месте
	-- по-прежнему `bike5`), без него — «bike<id>», как раньше
	local tpl = folder and folder:FindFirstChild(spec.template or ("bike" .. tostring(spec.id)))
	if not tpl then return nil end
	local m = tpl:Clone()
	m.Name = "Bike"
	m:PivotTo(base)
	local STRETCH = STRETCH_BY[spec.id] or STRETCH_DEFAULT
	-- ЧУТЬ ДЛИННЕЕ, НО НЕ БОЛЬШЕ (владелец): растягивается только длина,
	-- вдоль носа велосипеда, высота и ширина те же. У детали, чьи оси
	-- совпадают с осями велосипеда, тянется размер по этой оси (MeshPart
	-- при неравном Size честно вытягивается), повёрнутые детали — хвост
	-- скорпиона, кисти на рогах — только переезжают, чтобы не кривить.
	--
	-- ПЕРЕЕЗД КУСОЧНЫЙ (сентябрь 2026; владелец: «некоторые велосипеды
	-- поломались»). Прежде каждая деталь ехала на z·1.45, и всё, что
	-- торчит ЗА корпусом — клешни скорпиона перед рулём, крылья
	-- валькирии и щупальца медузы позади седла, — раздвигалось по звеньям:
	-- цепочка из мелких деталей растягивалась на 45 % без роста самих
	-- звеньев, и между ними открывались щели. Теперь тянется только
	-- то, что лежит в пределах корпуса (меш `body_geom` или коробка
	-- самой модели без Decor2); всё за его кромкой едет целиком на сдвиг
	-- этой кромки и сохраняет свои расстояния.
	-- Рыскание детали — по той её оси, что лежит ближе всего к горизонтали
	-- (у стоячих цилиндров и консоли тренажёра LookVector почти вертикален,
	-- и atan2 по нему шумит на градусы); ошибка берётся по модулю 90°,
	-- чтобы деталь, повёрнутая на 90 + (−14.41), тоже узнавалась.
	local function yawError(rel: CFrame): number
		local axis, best = rel.LookVector, -1
		for _, v in ipairs({ rel.RightVector, rel.UpVector, rel.LookVector }) do
			local flat = math.sqrt(v.X * v.X + v.Z * v.Z)
			if flat > best then
				best, axis = flat, v
			end
		end
		local yaw = math.deg(math.atan2(axis.X, axis.Z))
		return ((yaw + 45) % 90) - 45
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and not d:GetAttribute("Decor2") then
			local rel = base:ToObjectSpace(d.CFrame)
			local err = yawError(rel)
			if math.abs(err - BODY_YAW) < BODY_YAW_TOL then
				-- вокруг оси шаблона, не вокруг своего центра: у тренажёра
				-- консоль и площадки стоят в стороне от оси и едут по дуге
				d.CFrame = base * CFrame.Angles(0, -math.rad(err), 0) * rel
			end
		end
	end
	local body = m:FindFirstChild("body_geom", true)
	local zMin, zMax
	if body then
		local rel = base:ToObjectSpace(body.CFrame)
		local half = body.Size / 2
		zMin, zMax = math.huge, -math.huge
		for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
			local c = rel:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
			zMin, zMax = math.min(zMin, c.Z), math.max(zMax, c.Z)
		end end end
	else
		zMin, zMax = math.huge, -math.huge
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and not d:GetAttribute("Decor2") then
				local z = base:ToObjectSpace(d.CFrame).Z
				zMin, zMax = math.min(zMin, z - d.Size.Z / 2), math.max(zMax, z + d.Size.Z / 2)
			end
		end
	end
	local function mapZ(z: number): number
		if z > zMax then return z + zMax * (STRETCH - 1) end
		if z < zMin then return z + zMin * (STRETCH - 1) end
		return z * STRETCH
	end
	-- Деталь по старому правилу: внутри корпуса тянется размер вдоль оси,
	-- совпавшей с носом, центр едет по mapZ.
	local function stretchPart(d: BasePart)
		local rel = base:ToObjectSpace(d.CFrame)
		local zl = rel.Rotation:VectorToObjectSpace(Vector3.zAxis)
		local size = d.Size
		if rel.Z >= zMin and rel.Z <= zMax then
			if math.abs(zl.X) > 0.95 then size = Vector3.new(size.X * STRETCH, size.Y, size.Z)
			elseif math.abs(zl.Y) > 0.95 then size = Vector3.new(size.X, size.Y * STRETCH, size.Z)
			elseif math.abs(zl.Z) > 0.95 then size = Vector3.new(size.X, size.Y, size.Z * STRETCH) end
		end
		d.Size = size
		d.CFrame = base * CFrame.new(rel.X, rel.Y, mapZ(rel.Z)) * rel.Rotation
	end
	-- УБРАНСТВО ЕДЕТ ГРУППАМИ (15 сентября 2026; владелец: «у самурая,
	-- медузы и тренажёра детали не стыкуются»). Кусочная растяжка двигала
	-- каждую деталь убранства по своему центру, и всё, что собрано из
	-- нескольких деталей внутри корпуса — катана вдоль рамы, кисти,
	-- бахрома, обод купола, — расползалось на 45 % без роста звеньев.
	-- Теперь детали убранства (всё, что не корпус) собираются в группы
	-- по касанию коробок (зазор 0.3), и каждая группа переезжает ЦЕЛИКОМ
	-- по своему центру — стыки внутри группы сохраняются, тянется только
	-- корпус. То же правило, что у растяжки коридора: компактное едет.
	local bodyParts, decor = {}, {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CastShadow = true, false, false
			if body and d ~= body then decor[#decor + 1] = d else bodyParts[#bodyParts + 1] = d end
		end
	end
	for _, d in ipairs(bodyParts) do stretchPart(d) end
	if #decor > 0 and STRETCH ~= 1 then
		local boxes = {}
		for i, d in ipairs(decor) do
			local rel = base:ToObjectSpace(d.CFrame)
			local h = Vector3.new(
				math.abs(rel.RightVector.X) * d.Size.X + math.abs(rel.UpVector.X) * d.Size.Y + math.abs(rel.LookVector.X) * d.Size.Z,
				math.abs(rel.RightVector.Y) * d.Size.X + math.abs(rel.UpVector.Y) * d.Size.Y + math.abs(rel.LookVector.Y) * d.Size.Z,
				math.abs(rel.RightVector.Z) * d.Size.X + math.abs(rel.UpVector.Z) * d.Size.Y + math.abs(rel.LookVector.Z) * d.Size.Z
			) / 2
			boxes[i] = { lo = rel.Position - h, hi = rel.Position + h, z = rel.Position.Z }
		end
		local parent = {}
		for i = 1, #decor do parent[i] = i end
		local function find(i: number): number
			while parent[i] ~= i do parent[i] = parent[parent[i]]; i = parent[i] end
			return i
		end
		local PAD = 0.3
		for i = 1, #decor do
			for j = i + 1, #decor do
				local a, b = boxes[i], boxes[j]
				if a.lo.X <= b.hi.X + PAD and b.lo.X <= a.hi.X + PAD
					and a.lo.Y <= b.hi.Y + PAD and b.lo.Y <= a.hi.Y + PAD
					and a.lo.Z <= b.hi.Z + PAD and b.lo.Z <= a.hi.Z + PAD then
					parent[find(i)] = find(j)
				end
			end
		end
		local groups = {}
		for i = 1, #decor do
			local r = find(i)
			local g = groups[r]
			if not g then g = { members = {}, zmin = math.huge, zmax = -math.huge, sum = 0 }; groups[r] = g end
			table.insert(g.members, i)
			g.zmin, g.zmax = math.min(g.zmin, boxes[i].lo.Z), math.max(g.zmax, boxes[i].hi.Z)
			g.sum += boxes[i].z
		end
		-- Все группы едут ЦЕЛИКОМ: длинную (катана вдоль рамы) тянуть по
		-- деталям значило бы снова разорвать её на звенья — короче корпуса
		-- на треть она читается лучше, чем разорванная.
		local rear = zMin * STRETCH
		for _, g in pairs(groups) do
			local cz = g.sum / #g.members
			local dz = mapZ(cz) - cz
			-- Группа ЗА кормой корпуса (сасимоно самурая стояло на студ позади
			-- шаблона и висело в воздухе): подтянуть к кромке, чтобы касалась.
			if ATTACH_REAR[spec.id] and g.zmax + dz < rear - 0.05 then
				dz = rear + 0.15 - g.zmax
			end
			for _, i in ipairs(g.members) do
				local d = decor[i]
				local rel = base:ToObjectSpace(d.CFrame)
				d.CFrame = base * CFrame.new(rel.X, rel.Y, rel.Z + dz) * rel.Rotation
			end
		end
	end
	local off = tpl:GetAttribute("SeatOffset") or Vector3.new(0, 5, -1)
	off = Vector3.new(off.X, off.Y, mapZ(off.Z))
	-- ДЕКОР КОДОМ (15 сентября 2026): у самого дорогого велосипеда детали
	-- из шаблона стыковались хуже всех (владелец), поэтому его убранство
	-- собирается здесь, в мировых осях уже растянутого корпуса — BikeDecor.
	-- Строитель сносит Decor2 шаблона у своего велосипеда и кладёт своё;
	-- велосипеды без строителя остаются как в шаблоне.
	do
		local BikeDecor = require(script.Parent.BikeDecor)
		local bodyBox = { zMin = zMin * STRETCH, zMax = zMax * STRETCH }
		if body then
			local rel = base:ToObjectSpace(body.CFrame)
			bodyBox.center = rel.Position
			bodyBox.size = body.Size
		end
		BikeDecor.apply(spec, m, base, off, bodyBox, part)
	end
	local seat = Instance.new("Seat")
	seat.Name = "Saddle"
	seat.Size = Vector3.new(1.8, 0.5, 2.2)
	-- Разворот на 180 обязателен: гуманоид смотрит по МИНУС Z сиденья,
	-- а шаблон стоит носом по плюс Z.
	seat.CFrame = base * CFrame.new(off) * CFrame.Angles(0, math.pi, 0)
	seat.Transparency = 1
	seat.Anchored, seat.CanCollide = true, true
	seat.Parent = m
	m.PrimaryPart = seat
	local drive = Instance.new("Model")
	drive.Name = "Drive"
	-- Каретка ближе к седлу, чем у настоящего велосипеда (−2.0, не −2.6),
	-- и круг педали 0.6: нога R15 от бедра до стопы около 2.6, и нижняя
	-- точка круга должна оставаться в её досягаемости, иначе IK тянет ногу
	-- струной (замер: при −2.3 и 0.7 стопа не доставала на 0.9).
	-- У шаблона может быть свой `PedalOffset` (в осях шаблона, от седла):
	-- у тренажёра из Store педали-площадки стоят выше и дальше обычной
	-- каретки, и стопы на генерном −2.0 уходили в корпус.
	local pedalOff = tpl:GetAttribute("PedalOffset") or Vector3.new(0, -2.0, 0.8)
	local axle = part(drive, Vector3.new(0.4, 0.4, 0.4), base * CFrame.new(off + Vector3.new(pedalOff.X, pedalOff.Y, pedalOff.Z * STRETCH)), INK)
	axle.Name = "Axle"
	axle.Transparency = 1
	drive.PrimaryPart = axle
	drive.Parent = m
	-- Педали и руль для позы седока: педали на оси, которую крутит клиент,
	-- руль — там, где у шаблона верх в двух студах перед седлом (луч
	-- вниз по самой модели; нет попадания — на полстуда выше седла).
	pedals(axle, 0.6)
	crank(drive, axle, spec, 0.6)
	-- Руль в досягаемости руки: от центра плеча до кисти около 2.4, плечо
	-- сидящего на 2.65 выше седла. Точка на 1.3 вперёд и 1.0 вверх от седла
	-- лежит в 2.1 — рука согнута, как на настоящем руле; на 1.9 вперёд
	-- и 0.6 вверх было 2.66, и кисть не доставала на студ.
	local by = off.Y + 1.0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { m }
	local from = base * CFrame.new(0, off.Y + 3.2, off.Z + 1.3)
	local hit = workspace:Raycast(from.Position, Vector3.new(0, -4.5, 0), params)
	if hit then by = math.clamp(hit.Position.Y - base.Position.Y, off.Y + 0.4, off.Y + 1.4) end
	grips(seat, base, Vector3.new(0, by, off.Z + 1.3))
	label(seat, spec)
	-- аура: частицы на седле, выключены; включает клиент, пока кто-то сидит
	FX.bikeAura(m, seat, spec)
	return m
end

-- ВЕЛОСИПЕДЫ ИЗ ДЕТАЛЕЙ (20 сентября 2026; владелец: «добавим ещё три
-- велосипеда, дизайн покрасивее прошлых»). У Phoenix, Comet и Seraph
-- (id 6–8) мешей-шаблонов нет и не будет — генератор Roblox из песочницы
-- недоступен, — поэтому они целиком собираются кодом: НИЗКОЕ ШАССИ отсюда
-- (рама, колёса, седло, привод, руль — в цвет спека) и убранство поверх
-- из `BikeDecor.BUILD[id]`. Шасси намеренно не прежний запасной велосипед:
-- у того седло на 5.5 (на него надо запрыгивать), а у мешей после выверки
-- по вершинам седло стоит на 3.4–5.15, у скорпиона 3.85 — «на уровне
-- груди, садится касанием». Седло здесь на 4.0, колёса меньше (R 1.75),
-- каретка и руль — по тем же числам, что у шаблонов (каретка на 2.0 ниже
-- и 0.8 впереди седла, кисти на 1.3 вперёд и 1.0 вверх): досягаемость ног
-- и рук промерена там живьём, повторять нечего. Руль здесь настоящий,
-- загнутый назад к седоку: концы рукояток стоят ровно там, куда IK кладёт
-- кисти, а не в четырёх студах впереди, как у мешей.
-- Все координаты — в осях base: нос по +Z, низ на y=0, левая нога
-- седока — +X.
local PART_BIKES = { [5] = true, [6] = true, [7] = true }   -- Phoenix, Comet, Seraph (скорпион — id 8, меш)
local LOW = {
	R = 1.75,                               -- радиус колеса, ось на той же высоте
	seat = Vector3.new(0, 4.0, -1.3),       -- центр сиденья (толщина 0.5, верх на 4.25)
	rear = Vector3.new(0, 1.75, -3.6),      -- втулки
	front = Vector3.new(0, 1.75, 3.4),
	bb = Vector3.new(0, 2.0, -0.5),         -- каретка = seat + (0, −2, +0.8)
	cluster = Vector3.new(0, 3.35, -1.15),  -- верх подседельной трубы
	headTop = Vector3.new(0, 4.3, 2.3),     -- рулевая колонка
	headBot = Vector3.new(0, 3.0, 2.75),
	bar = Vector3.new(0, 4.75, 1.9),        -- центр перекладины руля
	grip = Vector3.new(0.8, 4.95, -0.25),   -- конец рукоятки (правая — −X); кисти IK на (±0.7, 5.0, 0.0) — на рукоятке, не за её торцом
}
Bikes.LOW = LOW

local function fromParts(spec, base: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Bike"
	local frame = spec.color
	local dark = spec.color:Lerp(INK, 0.45)
	local L = LOW
	local R = L.R

	wheel(m, base, L.rear.Z, spec, R)
	wheel(m, base, L.front.Z, spec, R)
	fender(m, base, L.rear.Z, -40, 66, 5, R + 0.4, dark, R)
	fender(m, base, L.front.Z, -56, 36, 5, R + 0.4, dark, R)

	-- рама: треугольник низко, задний треугольник к втулке, рулевая колонка
	local function tube(a: Vector3, b: Vector3, d: number, color: Color3?, name: string?)
		return rodBetween(m, base, a, b, d, color or frame, Enum.Material.Metal, name or "Tube")
	end
	tube(L.bb, L.headBot, 0.5)                                        -- нижняя труба
	tube(L.cluster, L.headTop, 0.44)                                  -- верхняя труба
	tube(L.bb, L.cluster, 0.48)                                       -- подседельная
	tube(L.headBot + Vector3.new(0, -0.2, 0.07), L.headTop + Vector3.new(0, 0.25, -0.08), 0.6) -- рулевая колонка
	for side = -1, 1, 2 do
		tube(L.bb + Vector3.new(side * 0.42, 0, 0), L.rear + Vector3.new(side * 0.42, 0, 0), 0.28)      -- нижние перья
		tube(L.cluster + Vector3.new(side * 0.36, 0, 0), L.rear + Vector3.new(side * 0.42, 0, 0), 0.26) -- подкосы
		tube(L.headBot + Vector3.new(side * 0.45, 0, 0), L.front + Vector3.new(side * 0.45, 0, 0), 0.3, CHROME, "Fork") -- вилка
	end
	-- узлы: без утолщений трубы стыкуются в воздухе
	for _, j in ipairs({ { L.bb, 0.7 }, { L.cluster, 0.62 }, { L.headBot, 0.72 }, { L.headTop, 0.68 } }) do
		part(m, Vector3.new(j[2], j[2], j[2]), base * CFrame.new(j[1]), dark, Enum.Material.Metal, Enum.PartType.Ball).Name = "Joint"
	end
	part(m, Vector3.new(1.5, 0.36, 0.42), base * CFrame.new(L.headBot + Vector3.new(0, -0.05, 0.1)), CHROME, Enum.Material.Metal).Name = "Fork" -- корона вилки

	-- руль: вынос от колонки, перекладина, дуги назад к седоку, рукоятки
	tube(L.headTop, L.bar, 0.36, CHROME, "Stem")
	part(m, Vector3.new(1.7, 0.34, 0.34), base * CFrame.new(L.bar), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder).Name = "Bar"
	for side = -1, 1, 2 do
		local m3 = Vector3.new(side, 1, 1)
		local corner = Vector3.new(0.8, L.bar.Y, L.bar.Z) * m3
		local tip = L.grip * m3
		tube(corner, tip, 0.3, CHROME, "Bar")
		part(m, Vector3.new(0.54, 0.54, 0.54), base * CFrame.new(corner), CHROME, Enum.Material.Metal, Enum.PartType.Ball).Name = "Bar"
		-- рукоятка: последний студ дуги, толще и тёмная
		rodBetween(m, base, corner:Lerp(tip, 0.42), tip, 0.5, INK, Enum.Material.SmoothPlastic, "Grip")
		-- тормозная ручка
		rodBetween(m, base, corner:Lerp(tip, 0.5) + Vector3.new(0, -0.15, 0), corner:Lerp(tip, 0.5) + Vector3.new(0, -0.35, 0.8), 0.14, CHROME, Enum.Material.Metal, "Lever")
	end
	-- фара на колонке: цилиндр лежит вдоль X, вперёд — поворот вокруг Y
	local ahead = CFrame.Angles(0, math.rad(90), 0)
	part(m, Vector3.new(0.7, 0.62, 0.62), base * CFrame.new(L.headTop + Vector3.new(0, -0.35, 0.55)) * ahead, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder).Name = "Lamp"
	part(m, Vector3.new(0.2, 0.54, 0.54), base * CFrame.new(L.headTop + Vector3.new(0, -0.35, 0.92)) * ahead, Color3.fromRGB(255, 244, 200), Enum.Material.Neon, Enum.PartType.Cylinder).Name = "Lamp"

	-- цепь и задняя звёздочка (справа от седока, −X), статичные
	local cx = -0.42
	part(m, Vector3.new(0.14, 1.0, 1.0), base * CFrame.new(L.rear + Vector3.new(cx, 0, 0)), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder).Name = "Chain"
	rodBetween(m, base, L.bb + Vector3.new(cx, 0.92, 0), L.rear + Vector3.new(cx, 0.48, 0), 0.16, Color3.fromRGB(28, 30, 36), Enum.Material.Metal, "Chain")
	rodBetween(m, base, L.bb + Vector3.new(cx, -0.92, 0), L.rear + Vector3.new(cx, -0.48, 0), 0.16, Color3.fromRGB(28, 30, 36), Enum.Material.Metal, "Chain")

	-- седло: сиденье невидимое (как у шаблонов), видимая подушка эллипсоидом
	local seat = Instance.new("Seat")
	seat.Name = "Saddle"
	seat.Size = Vector3.new(1.7, 0.5, 2.2)
	-- Разворот на 180 обязателен: гуманоид смотрит по МИНУС Z сиденья,
	-- а велосипед построен носом по плюс Z.
	seat.CFrame = base * CFrame.new(L.seat) * CFrame.Angles(0, math.pi, 0)
	seat.Transparency = 1
	seat.Anchored, seat.CanCollide = true, true
	seat.Parent = m
	m.PrimaryPart = seat
	local function cushion(size: Vector3, at: Vector3, color: Color3)
		local p = part(m, size, base * CFrame.new(at), color, Enum.Material.SmoothPlastic)
		p.Name = "Saddle"
		local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = p
		return p
	end
	cushion(Vector3.new(1.8, 0.56, 2.4), L.seat + Vector3.new(0, -0.02, 0), INK)
	cushion(Vector3.new(0.95, 0.42, 1.6), L.seat + Vector3.new(0, -0.06, 1.0), INK)
	tube(L.cluster, L.seat + Vector3.new(0, -0.15, 0), 0.34, CHROME, "SeatPost")

	-- привод: ось каретки, педали и шатуны — крутит клиент (Pedals.luau)
	local drive = Instance.new("Model")
	drive.Name = "Drive"
	local axle = part(drive, Vector3.new(0.4, 0.4, 0.4), base * CFrame.new(L.bb), INK)
	axle.Name = "Axle"
	axle.Transparency = 1
	drive.PrimaryPart = axle
	drive.Parent = m
	pedals(axle, 0.6)
	crank(drive, axle, spec, 0.6)

	-- Убранство: птица, комета, серафим — BikeDecor.BUILD[id]; ему отдаются
	-- ориентиры шасси (`low`), чтобы крылья и головы садились на трубы,
	-- а не на числа, переписанные вторым разом. ДО ауры: аура ищет
	-- аттачменты убранства по имени (гребень, глаза, ядро, нимб), как
	-- жало скорпиона.
	do
		local BikeDecor = require(script.Parent.BikeDecor)
		local bodyBox = {
			zMin = L.rear.Z - R, zMax = L.front.Z + R,
			center = Vector3.new(0, 2.5, 0), size = Vector3.new(1.4, 5.0, (L.front.Z + R) - (L.rear.Z - R)),
			low = L,
		}
		BikeDecor.apply(spec, m, base, L.seat, bodyBox, part)
	end

	grips(seat, base, Vector3.new(0, L.seat.Y + 1.0, L.seat.Z + 1.3))
	label(seat, spec)
	FX.bikeAura(m, seat, spec)
	return m
end

local function build(spec, base: CFrame): Model
	local ready = fromTemplate(spec, base)
	if ready then return ready end
	if PART_BIKES[spec.id] then return fromParts(spec, base) end
	local m = Instance.new("Model")
	m.Name = "Bike"
	local frame = spec.color
	local dark = spec.color:Lerp(INK, 0.45)

	wheel(m, base, REAR_Z, spec)
	wheel(m, base, FRONT_Z, spec)
	fender(m, base, REAR_Z, -34, 62, 5, WHEEL_R + 0.42, dark)
	fender(m, base, FRONT_Z, -52, 40, 5, WHEEL_R + 0.42, dark)

	----------------------------------------------------------------
	-- Рама: замкнутый треугольник плюс задние перья, иначе это не велосипед
	----------------------------------------------------------------
	part(m, Vector3.new(0.52, 0.52, 4.6), base * CFrame.new(0, 2.42, 1.0) * CFrame.Angles(math.rad(-4), 0, 0), frame, Enum.Material.Metal)     -- нижняя труба
	part(m, Vector3.new(0.46, 0.46, 3.9), base * CFrame.new(0, 4.55, 0.7) * CFrame.Angles(math.rad(6), 0, 0), frame, Enum.Material.Metal)     -- верхняя труба
	part(m, Vector3.new(0.5, 3.1, 0.5), base * CFrame.new(0, 3.85, -0.9) * CFrame.Angles(math.rad(-15), 0, 0), frame, Enum.Material.Metal)    -- подседельная
	part(m, Vector3.new(0.54, 2.5, 0.54), base * CFrame.new(0, 4.05, 2.55) * CFrame.Angles(math.rad(16), 0, 0), frame, Enum.Material.Metal)   -- рулевая
	for side = -1, 1, 2 do
		part(m, Vector3.new(0.3, 0.3, 3.3), base * CFrame.new(side * 0.42, 2.26, -1.55), frame, Enum.Material.Metal)                          -- нижние перья
		-- Подкос идёт от верха подседельной трубы вниз-назад к задней втулке.
		-- Наклон положительный: при отрицательном он уходил вперёд, в раму.
		part(m, Vector3.new(0.28, 2.6, 0.28), base * CFrame.new(side * 0.38, 3.75, -2.05) * CFrame.Angles(math.rad(34), 0, 0), frame, Enum.Material.Metal)
	end
	-- узлы рамы: без утолщений трубы стыкуются в воздухе
	part(m, Vector3.new(0.72, 0.72, 0.72), base * CFrame.new(0, 2.3, 0.15), dark, Enum.Material.Metal)
	part(m, Vector3.new(0.66, 0.66, 0.66), base * CFrame.new(0, 5.25, -1.55), dark, Enum.Material.Metal)
	part(m, Vector3.new(0.7, 0.7, 0.7), base * CFrame.new(0, 5.2, 2.9), dark, Enum.Material.Metal)

	----------------------------------------------------------------
	-- Передняя вилка и руль
	----------------------------------------------------------------
	for side = -1, 1, 2 do
		part(m, Vector3.new(0.3, 3.0, 0.3), base * CFrame.new(side * 0.5, 3.6, 2.86) * CFrame.Angles(math.rad(14), 0, 0), CHROME, Enum.Material.Metal)
	end
	part(m, Vector3.new(1.5, 0.4, 0.4), base * CFrame.new(0, 5.05, 3.16), CHROME, Enum.Material.Metal)   -- корона вилки
	part(m, Vector3.new(0.42, 0.9, 0.42), base * CFrame.new(0, 5.7, 2.78), CHROME, Enum.Material.Metal)  -- вынос
	part(m, Vector3.new(3.6, 0.38, 0.38), base * CFrame.new(0, 6.05, 2.66), CHROME, Enum.Material.Metal) -- руль
	for side = -1, 1, 2 do
		part(m, Vector3.new(0.8, 0.56, 0.56), base * CFrame.new(side * 1.55, 6.05, 2.66), INK, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder) -- грипсы
		part(m, Vector3.new(0.9, 0.2, 0.2), base * CFrame.new(side * 1.0, 5.86, 2.9) * CFrame.Angles(0, math.rad(side * 18), 0), CHROME, Enum.Material.Metal) -- тормозные ручки
		part(m, Vector3.new(0.16, 0.16, 1.6), base * CFrame.new(side * 0.75, 5.75, 3.3), Color3.fromRGB(24, 26, 34)) -- тросы
	end
	-- Цилиндр лежит вдоль локальной X: чтобы фара смотрела вперёд, ось
	-- кладём на Z поворотом на 90 вокруг Y.
	local ahead = CFrame.Angles(0, math.rad(90), 0)
	part(m, Vector3.new(0.9, 0.7, 0.7), base * CFrame.new(0, 5.55, 3.35) * ahead, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)
	part(m, Vector3.new(0.24, 0.62, 0.62), base * CFrame.new(0, 5.55, 3.78) * ahead, Color3.fromRGB(255, 244, 200), Enum.Material.Neon, Enum.PartType.Cylinder)
	part(m, Vector3.new(0.5, 0.5, 0.5), base * CFrame.new(0.8, 6.28, 2.66), spec.color, Enum.Material.Metal) -- звонок

	----------------------------------------------------------------
	-- Привод: звёзды, шатуны, педали, цепь
	----------------------------------------------------------------
	part(m, Vector3.new(0.22, 2.3, 2.3), base * CFrame.new(0.36, 2.3, 0.15), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)  -- передняя звезда
	part(m, Vector3.new(0.2, 1.1, 1.1), base * CFrame.new(0.36, HUB_Y, REAR_Z), CHROME, Enum.Material.Metal, Enum.PartType.Cylinder) -- задняя
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		part(m, Vector3.new(0.3, 0.2, 0.34), base * CFrame.new(0.36, 2.3, 0.15) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 1.05, 0), INK, Enum.Material.Metal)
	end
	-- цепь двумя ветвями: верхняя натянута, нижняя чуть провисает
	for _, run in ipairs({ { 3.28, 0.0 }, { 2.94, -0.34 } }) do
		part(m, Vector3.new(0.2, 0.24, 3.25), base * CFrame.new(0.36, run[1] - 0.85, -1.45), Color3.fromRGB(28, 30, 36), Enum.Material.Metal)
	end
	-- Шатуны строго напротив друг друга: 62 и 242 градуса. На ±62 они оба
	-- уходили вперёд, и велосипед читался со сломанной кареткой.
	--
	-- Привод лежит в СВОЕЙ модели с осью в центре каретки: так его можно
	-- крутить одним PivotTo, пока игрок сидит. Крутит клиент — серверная
	-- анимация означала бы репликацию CFrame каждый кадр на каждый велосипед.
	local drive = Instance.new("Model")
	drive.Name = "Drive"
	local axleCF = base * CFrame.new(0, 2.3, 0.15)
	local axle = part(drive, Vector3.new(0.9, 0.32, 0.32), axleCF, CHROME, Enum.Material.Metal, Enum.PartType.Cylinder)
	axle.Name = "Axle"
	drive.PrimaryPart = axle
	for side = -1, 1, 2 do
		local ang = math.rad(side == 1 and 62 or 242)
		local crank = axleCF * CFrame.Angles(ang, 0, 0)
		part(drive, Vector3.new(0.26, 1.9, 0.36), crank * CFrame.new(0, 0.85, 0), CHROME, Enum.Material.Metal)
		local pedal = crank * CFrame.new(0, 1.7, 0)
		part(drive, Vector3.new(1.5, 0.3, 0.9), pedal * CFrame.new(side * 0.55, 0, 0), INK)
		part(drive, Vector3.new(1.5, 0.12, 0.34), pedal * CFrame.new(side * 0.55, 0.2, 0), Color3.fromRGB(190, 60, 60))
	end
	drive.Parent = m
	-- Педали седока — на самих шатунах: левая нога седока — это +X
	-- велосипеда (седок смотрит по +Z, его правая рука — −X)
	do
		local l = Instance.new("Attachment"); l.Name = "PedalL"
		l.Position = CFrame.Angles(math.rad(62), 0, 0):PointToWorldSpace(Vector3.new(0.55, 1.7, 0)); l.Parent = axle
		local r = Instance.new("Attachment"); r.Name = "PedalR"
		r.Position = CFrame.Angles(math.rad(242), 0, 0):PointToWorldSpace(Vector3.new(-0.55, 1.7, 0)); r.Parent = axle
	end

	----------------------------------------------------------------
	-- Мелочь, по которой велосипед читается обжитым
	----------------------------------------------------------------
	part(m, Vector3.new(0.42, 1.5, 0.42), base * CFrame.new(0, 5.0, -1.25) * CFrame.Angles(math.rad(-15), 0, 0), CHROME, Enum.Material.Metal) -- подседельный штырь
	-- Стоймя: ось цилиндра переводится с X на Y поворотом на 90 вокруг Z.
	local upright = CFrame.Angles(0, 0, math.rad(90))
	part(m, Vector3.new(1.4, 0.62, 0.62), base * CFrame.new(-0.72, 3.05, 1.4) * upright, Color3.fromRGB(228, 232, 240), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	part(m, Vector3.new(0.32, 0.5, 0.5), base * CFrame.new(-0.72, 3.9, 1.4) * upright, spec.color, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	part(m, Vector3.new(0.24, 1.5, 0.24), base * CFrame.new(0.9, 1.2, -2.6) * CFrame.Angles(math.rad(0), 0, math.rad(18)), CHROME, Enum.Material.Metal) -- подножка
	part(m, Vector3.new(1.9, 0.34, 2.6), base * CFrame.new(0, 5.15, -3.1), dark, Enum.Material.Metal)  -- багажник
	part(m, Vector3.new(0.7, 0.34, 0.34), base * CFrame.new(0, 4.9, -4.3), Color3.fromRGB(230, 60, 60), Enum.Material.Neon) -- задний катафот
	for side = -1, 1, 2 do
		part(m, Vector3.new(0.2, 1.6, 0.2), base * CFrame.new(side * 0.85, 4.4, -3.6) * CFrame.Angles(math.rad(26), 0, 0), dark, Enum.Material.Metal) -- стойки багажника
	end

	local seat = Instance.new("Seat")
	seat.Name = "Saddle"
	seat.Size = Vector3.new(1.7, 0.55, 2.8)
	-- Разворот на 180 обязателен: гуманоид смотрит по МИНУС Z сиденья,
	-- а велосипед построен носом по плюс Z. Без него игрок садится спиной
	-- к рулю и крутит педали затылком вперёд.
	seat.CFrame = base * CFrame.new(0, 5.5, -1.5) * CFrame.Angles(0, math.pi, 0)
	seat.Color = INK
	seat.Material = Enum.Material.SmoothPlastic
	seat.Anchored, seat.CanCollide = true, true
	seat.TopSurface, seat.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	seat.Parent = m
	m.PrimaryPart = seat
	part(m, Vector3.new(1.3, 0.3, 1.2), base * CFrame.new(0, 5.28, -0.6), INK)  -- нос седла
	grips(seat, base, Vector3.new(0, 6.3, 0.2))   -- в досягаемости руки, см. fromTemplate
	label(seat, spec)
	-- аура: частицы на седле, выключены; включает клиент, пока кто-то сидит
	FX.bikeAura(m, seat, spec)

	return m
end

----------------------------------------------------------------
-- Где стоит велосипед
----------------------------------------------------------------
-- ПЕРЕД базой, на аллее, а не внутри огорода. Раньше он стоял в самом
-- огороде рядом с калиткой — то есть прямо в лазерах на входе, занимал
-- грядку и был не виден снаружи. Огород 150 вглубь по X, значит его край
-- на c.X + side*75; отступаем ещё двенадцать студов на аллею шириной 110.
--
-- Смещение по Z уводит его от створа калитки, чтобы не загораживать вход,
-- а поворот оставлен нулевым: игрок выходит из калитки поперёк аллеи и видит
-- велосипед строго сбоку — единственный ракурс, на котором он читается
-- велосипедом, а не мешаниной труб.
local bikeParams = RaycastParams.new()
bikeParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundY(x: number, z: number, ignore: { Instance }): number
	bikeParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -220, 0), bikeParams)
	return hit and hit.Position.Y or 0
end

local function yard(): Folder
	local map = workspace:FindFirstChild("Map")
	local f = map and map:FindFirstChild("Bikes")
	if not f and map then
		f = Instance.new("Folder")
		f.Name = "Bikes"
		f.Parent = map
	end
	return f
end

local function stand(plot: Instance): CFrame
	local c = Plots.center(plot)
	local side = plot:GetAttribute("Side") or 1
	local width = plot:GetAttribute("Width") or 150
	-- Шестнадцать наружу и двадцать четыре вбок: крыльцо калитки теперь
	-- в 34 ширины и 10 глубины, с колпаком-фонарём на углу, и прежняя точка
	-- (12, 16) стояла бы на нижней ступени. Ферма у калитки считает от этой
	-- точки семь студов запаса (tools/decor-variant-2.lua).
	-- ×0.8 с картой: было 16 и 24
	local x = c.X + side * (width * 0.5 + 13)
	local z = c.Z + 19
	-- Луч вниз надёжнее записанной константы: уровень правится руками.
	local ignore = {}
	local f = yard()
	if f then table.insert(ignore, f) end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then table.insert(ignore, pl.Character) end
	end
	return CFrame.new(x, groundY(x, z, ignore), z)
end

local function mine(player: Player): Model?
	local f = yard()
	for _, m in ipairs(f and f:GetChildren() or {}) do
		if m:GetAttribute("Owner") == player.UserId then return m :: Model end
	end
	return nil
end

----------------------------------------------------------------
-- Поза седока
----------------------------------------------------------------
-- Единственная анимация езды, которая не стоит загрузки: четыре IKControl
-- на гуманоиде — стопы к педалям, кисти к рулю. Педали едут по кругу
-- у каждого клиента сами (`Pedals.luau` крутит ось), IK у каждого клиента
-- решается сам, поэтому все видят одно и то же, а сервер только ставит
-- инстансы по событию «сел» и снимает по «слез». Строит СЕРВЕР: IKControl,
-- созданный на клиенте, до соседей не доехал бы (то же, что `Pose.luau`).
-- Штатная поза «сидя» остаётся снизу: IK правит только концы цепей.
local RIDE = {
	{ "RideLegL", "LeftUpperLeg", "LeftFoot", "PedalL" },
	{ "RideLegR", "RightUpperLeg", "RightFoot", "PedalR" },
	{ "RideArmL", "LeftUpperArm", "LeftHand", "GripL" },
	{ "RideArmR", "RightUpperArm", "RightHand", "GripR" },
}
local ridden: { [Model]: Humanoid } = {}

local function unride(bike: Model)
	local hum = ridden[bike]
	ridden[bike] = nil
	if not hum then return end
	for _, spec in ipairs(RIDE) do
		local ik = hum:FindFirstChild(spec[1])
		if ik then ik:Destroy() end
	end
end

local function ride(bike: Model, hum: Humanoid)
	unride(bike)
	local char = hum.Parent
	if not char or not hum:FindFirstChildWhichIsA("Animator") then return end
	local seat = bike.PrimaryPart
	local drive = bike:FindFirstChild("Drive")
	local axle = drive and drive.PrimaryPart
	if not seat or not axle then return end
	for _, spec in ipairs(RIDE) do
		local root, eff = char:FindFirstChild(spec[2]), char:FindFirstChild(spec[3])
		local holder = spec[4]:sub(1, 5) == "Pedal" and axle or seat
		local target = holder:FindFirstChild(spec[4])
		if root and eff and target then
			local ik = Instance.new("IKControl")
			ik.Name = spec[1]
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = root
			ik.EndEffector = eff
			ik.Target = target
			ik.SmoothTime = 0.06
			ik.Weight = 1
			ik.Parent = hum
		end
	end
	ridden[bike] = hum
end

function Bikes.give(player: Player)
	local data = Profile.get(player)
	local plot = Plots.of(player)
	if not data or not plot then return end

	Bikes.clear(player)
	local spec = ShopList.bike(data.bike)
	if not spec then return end

	local m = build(spec, stand(plot))
	m.Name = ("Bike_%d"):format(player.UserId)
	m:SetAttribute("Owner", player.UserId)
	m.Parent = yard()
	local seat = m.PrimaryPart :: Seat
	seats[player.UserId] = seat
	-- ТРЕНАЖЁР ИМЕННОЙ, САДЯТСЯ ПРЫЖКОМ. Сиденье включено, как штатное:
	-- подошёл, прыгнул на седло — сел (владелец, сентябрь 2026: «на E
	-- неудобно, хочу прыгать на него»). Прежде оно было выключено,
	-- а хозяина сажала подсказка «Ride» по E. Сиденье по игрокам не
	-- разводится, поэтому чужого, севшего касанием, ссаживает тот же
	-- обработчик Occupant с тостом «That's X's bike» — правило «только
	-- на свой» держится им. Случайное усаживание мимоходом принято:
	-- велосипед стоит у калитки, и на него надо именно прыгнуть.
	seat.Disabled = false
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = seat.Occupant
		local rider = hum and hum.Parent and Players:GetPlayerFromCharacter(hum.Parent)
		if hum and rider and rider ~= player then
			hum.Sit = false
			hum.Jump = true
			Net.event("Notify"):FireClient(rider, ("That's %s's bike"):format(player.DisplayName), "bad")
		elseif hum and rider == player then
			ride(m, hum)
		elseif not hum then
			unride(m)
		end
	end)
end

function Bikes.clear(player: Player)
	seats[player.UserId] = nil
	local old = mine(player)
	if old then unride(old); old:Destroy() end
	-- Заодно подбираем старую раскладку: до этой версии велосипед лежал
	-- внутри огорода и назывался просто Bike.
	local plot = Plots.of(player)
	local stale = plot and plot:FindFirstChild("Bike")
	if stale then stale:Destroy() end
end

-- Кто сейчас крутит педали. Нужна, чтобы ставить и снимать атрибуты
-- на персонаже по СОБЫТИЮ, а не каждый такт: атрибут реплицируется всем,
-- и переписывать его раз в секунду ради неизменного числа незачем.
local riding: { [number]: boolean } = {}
-- Когда последний раз слали слепок сидящему: очки на клиенте дотикиваются
-- по атрибуту, но настоящее число обязано доезжать регулярно.
local pushedAt: { [number]: number } = {}
local PUSH_EVERY = 4

local function mark(player: Player, gain: number?, level: number?)
	local character = player.Character
	if not character then return end
	character:SetAttribute("TrainGain", gain)
	character:SetAttribute("TrainLevel", level)
end

local function tick(dt: number)
	for _, player in ipairs(Players:GetPlayers()) do
		local seat = seats[player.UserId]
		local data = Profile.get(player)
		local hum = seat and seat.Occupant
		local rider = hum and hum.Parent and Players:GetPlayerFromCharacter(hum.Parent)
		-- на чужом велосипеде очки не капают: тренажёр именной
		local sitting = data ~= nil and rider == player

		if not sitting then
			if riding[player.UserId] then
				riding[player.UserId] = nil
				mark(player, nil, nil)
				-- СЛЕЗ — СЛЕПОК И СКОРОСТЬ СРАЗУ. Раньше слепок шёл только на сдвиге
				-- скорости в 0.05 студа, а с растянутой кривой это часы сидения:
				-- клиент терял атрибут, откатывался к старому числу, и очки
				-- «пропадали» — хотя на сервере лежали целыми.
				Carry.refresh(player)
				Profile.push(player)
				pushedAt[player.UserId] = nil
			end
		else
			-- Ставка с поправкой на глубину: за опорной грибов в 1.3 раза
			-- медленнее (Shops.trainGain). Пересчитывается каждый такт:
			-- порог переходится прямо в седле.
			local gain = ShopList.trainGain(data)
			local was = ShopList.walkSpeed(data.speedPoints, ShopList.tierMult(data.speedTier))
			if not riding[player.UserId] then
				riding[player.UserId] = true
				mark(player, gain, math.floor(data.speedPoints or 0))
			end
			if gain > 0 then
				-- Копятся очки. Уровней больше нет: они набирались за три часа
				-- сидения на самом дешёвом велосипеде, и вся прогрессия
				-- закрывалась за вечер AFK.
				data.speedPoints = (data.speedPoints or 0) + gain * dt
				local now = ShopList.walkSpeed(data.speedPoints, ShopList.tierMult(data.speedTier))
				-- Скорость правим только когда она реально сдвинулась:
				-- кривая пологая, и писать WalkSpeed каждую секунду незачем.
				if now - was > 0.05 then
					Carry.refresh(player)
					mark(player, gain, math.floor(data.speedPoints))
				end
				-- Слепок раз в четыре секунды, а не только на сдвиге скорости:
				-- между слепками клиент дотикивает по атрибуту TrainGain, но
				-- настоящее число обязано доезжать, иначе после слезания
				-- счётчик откатывается на всё время сидения.
				local t = os.clock()
				if t - (pushedAt[player.UserId] or 0) >= PUSH_EVERY then
					pushedAt[player.UserId] = t
					mark(player, gain, math.floor(data.speedPoints))
					Profile.push(player)
				end
			end
		end
	end
end

function Bikes.start()
	-- Шаблоны нужны и клиенту: картинки велосипедов в лавке (Panels,
	-- Thumb.fromModel) строятся из них же. Копия в ReplicatedStorage,
	-- как у гира (Gear.start и GearMeshes).
	local store = ServerStorage:FindFirstChild("BikeMeshes")
	if store and not ReplicatedStorage:FindFirstChild("BikeMeshes") then
		local copy = store:Clone()
		copy.Parent = ReplicatedStorage
	end
	-- Картинки Phoenix, Comet и Seraph для лавки (Panels.pictureOf берёт
	-- ReplicatedStorage.BikeMeshes.bike<id>): шаблонов у них нет, поэтому
	-- в ту же папку кладётся ВИДИМАЯ ЧАСТЬ велосипеда, построенного кодом
	-- в нуле: без сиденья, таблички, аттачментов, эмиттеров и ламп —
	-- во вьюпорте они не рисуются, а Seat в картинке лишний. Педали
	-- (Drive) остаются. Папки нет вовсе (сборка одним `rojo build`) —
	-- она создаётся ради этих трёх.
	local pics = ReplicatedStorage:FindFirstChild("BikeMeshes")
	if not pics then
		pics = Instance.new("Folder")
		pics.Name = "BikeMeshes"
		pics.Parent = ReplicatedStorage
	end
	for id in pairs(PART_BIKES) do
		local spec = ShopList.bike(id)
		local name = spec and (spec.template or ("bike" .. tostring(id))) or ("bike" .. tostring(id))
		if spec and not pics:FindFirstChild(name) then
			local ok, m = pcall(build, spec, CFrame.new())
			if ok and m then
				m.Name = name
				m.PrimaryPart = nil
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("Seat") or d:IsA("Attachment") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("Beam") then
						d:Destroy()
					elseif d:IsA("BasePart") then
						d.Anchored, d.CanCollide = true, false
					end
				end
				m.Parent = pics
			else
				warn("[Bikes] picture " .. name .. ": " .. tostring(m))
			end
		end
	end
	local function hook(player: Player)
		task.spawn(function()
			Profile.wait(player, 12)
			task.wait(0.5)
			Bikes.give(player)
		end)
	end
	for _, player in ipairs(Players:GetPlayers()) do hook(player) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(player)
		riding[player.UserId] = nil
		Bikes.clear(player)
	end)

	task.spawn(function()
		while true do
			local dt = task.wait(TICK)
			local ok, err = pcall(tick, dt)
			if not ok then warn("[Bikes] " .. tostring(err)) end
		end
	end)
end

-- Служебный вход для превью в Edit (сёдла выверяются глазами на площадке:
-- тот же строитель, что и на сервере, без раздачи, ремоутов и профиля).
-- Побочных эффектов нет: модель возвращается без родителя.
Bikes._fromTemplate = fromTemplate
-- То же для велосипедов из деталей (Phoenix, Comet, Seraph): полный
-- строитель, шаблон → детали, без раздачи.
Bikes._build = build

return Bikes
