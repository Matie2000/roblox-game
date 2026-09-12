--!nocheck
-- ВНЕШНИЙ ДЕКОР ОГОРОДА, ВАРИАНТ 3 — «СКАЗОЧНЫЙ САД».
--
-- Запускается из командной строки Studio в режиме Edit через loadstring:
--   local build = loadstring(src)()
--   local n = build(plot, Common)
-- где plot — модель огорода из Workspace.Map.Plots, а Common — модуль
-- ReplicatedStorage.Shared.Plants.Common. Каждая деталь рождается через
-- Common.part, поэтому подъём цвета, Anchored, CanCollide=false и
-- CastShadow=false достаются ей даром, как и растениям.
--
-- Файл ЗАМЕНЯЕТ кусты и бочку из хвоста tools/build-plots.lua. Строит только
-- в plot.Decor и только СНАРУЖИ стекла: ярусы, стойки, стекло, калитку, щит
-- и кнопку обороны не трогает. Обод грядки и перемычки, которые build-plots
-- тоже кладёт в Decor, остаются на месте — сносится только наружное.
--
-- ЧТО СТОИТ ВОКРУГ. Топиарии в терракотовых горшках трёх фигур — шар
-- на ножке, спираль-конус и капля с лентой цвета огорода, — у каждого
-- кольцо гальки. Между ними каменные фонарики с тёплым окошком. У ног
-- конусов и капель семейки мухоморов в крапинку. Над проёмом калитки арка
-- из лозы с розами цвета огорода. На розах и ромашках сидят бабочки.
-- В дальнем углу пруд с каменным ободом, кувшинками, лотосом, лягушкой
-- и камышом.
--
-- ПРАВИЛА, ПО КОТОРЫМ СОБРАНО.
-- * Ничего не висит: фигуры растут из горшка, лоза из холмика, фонарь стоит
--   на плите, бабочки сидят на цветках, а не летают.
-- * Никаких кубов-пикселей: эллипсоиды, цилиндры и сужающиеся трубки.
--   Единственные бруски — два неоновых окошка в фонаре, крестом сквозь
--   корпус. Это единственный неон вообще: на объёмах он выбеливается.
-- * Высота земли берётся ЛУЧОМ в каждой точке, не константой: пол огорода
--   лежит на Y=2, а аллея и земля вокруг — где лежат.
-- * Проём калитки (30 студов по Z) свободен, замок арки на 16.5 студах,
--   площадка велосипеда на аллее (7 студов вокруг c.Z+16) пуста.
-- * Всё в пределах 12 студов от контура огорода.
-- * Цвет огорода — на лентах и бантах капель, на розах арки, на лентах
--   горшков, на ромашках, лотосе и крыльях части бабочек: свой двор
--   узнаётся и снаружи.
-- * Бюджет около 650 деталей при Common.detail = 1, потолок 700.
--
-- Возвращает число построенных деталей.

return function(plot, Common)
	local part, tube, foliage, ring, limb = Common.part, Common.tube, Common.foliage, Common.ring, Common.limb
	local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
	local SP, NE, GL, SL, WD = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass,
		Enum.Material.Slate, Enum.Material.Wood
	local C, rad, PI = Color3.fromRGB, math.rad, math.pi

	----------------------------------------------------------------
	-- Геометрия огорода
	----------------------------------------------------------------
	local c = plot:GetAttribute("Center")
	local W = plot:GetAttribute("Width") or 150
	local D = plot:GetAttribute("Depth") or 90
	local s = plot:GetAttribute("Side") or 1
	local A = plot:GetAttribute("Accent") or C(250, 214, 92)
	local idx = plot:GetAttribute("Index") or 1
	local gx = c.X + s * W / 2          -- торец с калиткой, смотрит в аллею
	local fx = c.X - s * W / 2          -- дальний торец, смотрит в стену базы
	local FLOOR_TOP = 2                 -- запасная высота земли, если луч ничего не нашёл
	local OUT = 6.0                     -- отступ станции от стекла
	local function xg(k) return c.X + s * k end   -- вдоль огорода: +k к калитке, −k вглубь

	-- Два оттенка цвета огорода: тень для сердцевины розы и узла банта,
	-- блик для её серединки. Общий подъём цвета в Common.part ляжет поверх.
	local ah, asat, aval = A:ToHSV()
	local A_lo = Color3.fromHSV(ah, math.min(1, asat + 0.18), aval * 0.70)
	local A_hi = Color3.fromHSV(ah, asat * 0.55, math.min(1, aval * 1.08))

	----------------------------------------------------------------
	-- Папка и уборка
	----------------------------------------------------------------
	local decor = plot:FindFirstChild("Decor")
	if not decor then
		decor = Instance.new("Folder"); decor.Name = "Decor"; decor.Parent = plot
	end
	-- В Decor лежит и ВНУТРЕННЕЕ: обод грядки (Rim) и две перемычки (Divider)
	-- из build-plots.lua. Их не трогаем. Сносим старые кусты, бочку и всё,
	-- что построил прошлый прогон этого файла.
	for _, ch in ipairs(decor:GetChildren()) do
		if ch.Name ~= "Rim" and ch.Name ~= "Divider" then ch:Destroy() end
	end

	----------------------------------------------------------------
	-- Земля
	----------------------------------------------------------------
	-- Высота земли ЛУЧОМ, а не константой: пол огорода лежит на Y=2, а аллея
	-- и земля вокруг — где лежат, и ступенька у калитки намекает, что ниже.
	-- Все огороды с их щитами и декором из луча исключены; декор без коллизий
	-- луч не ловит (RespectCanCollide), так что и свои детали не мешают.
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { plot.Parent }
	local map = workspace:FindFirstChild("Map")
	local bikes = map and map:FindFirstChild("Bikes")
	if bikes then table.insert(skip, bikes) end
	ray.FilterDescendantsInstances = skip
	ray.RespectCanCollide = true
	local function ground(x, z)
		local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -80, 0), ray)
		return hit and hit.Position.Y or FLOOR_TOP
	end

	----------------------------------------------------------------
	-- Кирпичики
	----------------------------------------------------------------
	local function P(name, shape, size, cf, color, mat)
		local p = part(decor, shape, size, cf, color, mat)
		p.Name = name
		return p
	end
	-- Цилиндр Roblox лежит вдоль локальной X; стоймя его ставит поворот на 90 по Z.
	local function upright(x, y, z) return CFrame.new(x, y, z) * CFrame.Angles(0, 0, rad(90)) end

	local K = {
		leaf    = C( 72, 152,  58),
		leafHi  = C(104, 186,  74),
		leafLo  = C( 54, 118,  44),
		vine    = C( 88, 134,  50),
		vineHi  = C(112, 162,  62),
		wood    = C(118,  82,  50),
		pot     = C(198, 100,  60),
		potHi   = C(222, 126,  80),
		soil    = C( 96,  62,  40),
		soilHi  = C(122,  84,  54),
		stone   = C(166, 168, 176),
		stoneHi = C(198, 200, 206),
		stoneLo = C(132, 134, 142),
		pebA    = C(206, 206, 210),
		pebB    = C(174, 176, 182),
		pebC    = C(228, 226, 220),
		moss    = C( 96, 168,  70),
		capRed  = C(226,  62,  54),
		capOrg  = C(240, 150,  46),
		spot    = C(250, 246, 234),
		stalk   = C(240, 228, 200),
		flame   = C(255, 196, 104),
		water   = C( 84, 172, 240),
		waterLo = C( 40, 110, 170),
		pad     = C( 66, 150,  66),
		padHi   = C( 96, 180,  84),
		reed    = C( 90, 150,  60),
		cattail = C(120,  74,  40),
		frog    = C(110, 196,  74),
		eye     = C(250, 250, 244),
		pupil   = C( 30,  28,  32),
		body    = C( 44,  36,  40),
		petalW  = C(250, 248, 240),
		daisyC  = C(252, 208,  64),
	}

	-- Кольцо гальки у подножия. Радиус и размер гуляют внутри Common.ring:
	-- ровное кольцо одинаковых шариков читается шестерёнкой, а не природой.
	local function pebbles(x, g, z, radius, n, seed)
		ring(decor, Vector3.new(x, g + 0.15, z), radius, n, 0.9, { K.pebA, K.pebB, K.pebC }, seed, SP, 0, 0.55)
	end

	-- Терракотовый горшок: тулово, отогнутый венчик, тёмная земля сверху и,
	-- если просят, лента по тулову. Возвращает высоту земли в горшке
	-- и высоту грунта под ним.
	local function pot(x, z, dia, band)
		local g = ground(x, z)
		local h = dia * 0.55
		P("Pot", CYL, Vector3.new(h, dia, dia), upright(x, g + h / 2, z), K.pot, SP)
		P("PotRim", CYL, Vector3.new(0.7, dia * 1.14, dia * 1.14), upright(x, g + h - 0.35, z), K.potHi, SP)
		P("PotSoil", CYL, Vector3.new(0.3, dia * 0.92, dia * 0.92), upright(x, g + h + 0.05, z), K.soil, SP)
		if band then
			P("PotBand", CYL, Vector3.new(0.6, dia * 1.06, dia * 1.06), upright(x, g + h * 0.42, z), band, SP)
		end
		return g + h + 0.2, g
	end

	----------------------------------------------------------------
	-- Топиарии
	----------------------------------------------------------------
	-- Шар на ножке. Ножка — деревянный столбик, крона — Common.foliage:
	-- перекрывающиеся массы плюс отдельные листья по коже, чтобы шар
	-- читался кустом, а не мячом. Горшок с лентой цвета огорода.
	local function topiaryBall(x, z, seed)
		local top, g = pot(x, z, 4.6, A)
		pebbles(x, g, z, 3.5, 6, seed)
		local stemH, rx, ry = 3.0, 3.0, 2.8
		P("Stem", CYL, Vector3.new(stemH + 1.2, 0.9, 0.9), upright(x, top + stemH / 2 + 0.2, z), K.wood, WD)
		foliage(decor, Vector3.new(x, top + stemH + ry * 0.85, z), rx, ry,
			{ K.leaf, K.leafHi, K.leafLo }, 4, 6, 2.2, 1.4, seed + 11, SP)
	end

	-- Спираль-конус. Сердцевина — пять эллипсоидов стопкой, каждый уже
	-- предыдущего, с перекрытием больше половины высоты, чтобы швов не было.
	-- Спираль — десять шишек посветлее по винтовой линии в полтора с лишним
	-- оборота, каждая наполовину утоплена в сердцевину: читается гребнем,
	-- вырезанным садовником.
	local function topiaryCone(x, z, seed)
		local r = Random.new(seed)
		local top, g = pot(x, z, 4.6)
		pebbles(x, g, z, 3.5, 6, seed)
		local base = top - 0.4
		for k = 0, 4 do
			local w = 5.0 - k * 0.92
			P("Cone", BALL, Vector3.new(w, 2.6, w), CFrame.new(x, base + 1.3 + k * 1.5, z), K.leaf, SP)
		end
		local yaw = r:NextNumber(0, PI * 2)
		for i = 0, 9 do
			local t = i / 9
			local a = yaw + t * PI * 2 * 1.75
			local rr = (5.0 - t * 4.0) / 2 * 0.9
			local bs = 2.0 - t * 1.05
			P("Ridge", BALL, Vector3.new(bs, bs * 0.72, bs),
				CFrame.new(x + math.cos(a) * rr, base + 0.9 + t * 6.9, z + math.sin(a) * rr), K.leafHi, SP)
		end
		P("Tip", BALL, Vector3.new(1.0, 1.0, 1.0), CFrame.new(x, base + 8.6, z), K.leafHi, SP)
	end

	-- Капля. Четыре эллипсоида стопкой, книзу шире, кверху острее; тёмные
	-- листья по коже нижнего — половина внутри, половина снаружи. По талии
	-- лента цвета огорода: сплюснутый эллипсоид чуть шире куста, наружу
	-- выходит только тонкая кромка. Спереди узел и две петли банта.
	local function topiaryDrop(x, z, seed)
		local r = Random.new(seed)
		local top, g = pot(x, z, 4.6)
		pebbles(x, g, z, 3.5, 6, seed)
		local base = top - 0.3
		local layers = {
			{ y = 2.4, w = 5.6, h = 4.6 },
			{ y = 4.9, w = 4.3, h = 4.0 },
			{ y = 6.9, w = 2.8, h = 3.2 },
			{ y = 8.4, w = 1.4, h = 2.4 },
		}
		for i, L in ipairs(layers) do
			P("Drop", BALL, Vector3.new(L.w, L.h, L.w), CFrame.new(x, base + L.y, z),
				(i % 2 == 1) and K.leaf or K.leafHi, SP)
		end
		for _ = 1, 6 do
			local a = r:NextNumber(0, PI * 2)
			local e = r:NextNumber(0.05, 0.75)
			local on = Vector3.new(x + math.cos(a) * math.cos(e) * 2.8, base + 2.4 + math.sin(e) * 2.3,
				z + math.sin(a) * math.cos(e) * 2.8)
			local out = Vector3.new(math.cos(a) * math.cos(e), math.sin(e) * 0.4 - 0.15, math.sin(a) * math.cos(e))
			P("Leaf", BALL, Vector3.new(1.3, 0.5, 2.1), CFrame.lookAt(on, on + out), K.leafLo, SP)
		end
		P("Ribbon", BALL, Vector3.new(6.1, 0.8, 6.1), CFrame.new(x, base + 2.4, z), A, SP)
		local fa = r:NextNumber(0, PI * 2)
		local knot = Vector3.new(x + math.cos(fa) * 3.0, base + 2.4, z + math.sin(fa) * 3.0)
		P("Knot", BALL, Vector3.new(0.9, 0.9, 0.9), CFrame.new(knot), A_lo, SP)
		local tangent = Vector3.new(-math.sin(fa), 0, math.cos(fa))
		for _, sd in ipairs({ -1, 1 }) do
			local from = knot + tangent * (sd * 1.0)
			P("Bow", BALL, Vector3.new(1.0, 1.5, 2.2),
				CFrame.lookAt(from, from + tangent * sd + Vector3.new(0, 0.45, 0)), A, SP)
		end
	end

	----------------------------------------------------------------
	-- Каменный фонарь
	----------------------------------------------------------------
	-- Плита, лапа, столб, полка, корпус, крыша в два яруса и шишечка — всё
	-- стопкой, каждый ярус лежит на предыдущем. Окошко — два неоновых бруска
	-- крестом сквозь корпус, видны с четырёх сторон. Это крошка неона,
	-- а не объём: корпус сам по себе каменный и не светится.
	local function lantern(x, z, seed)
		local g = ground(x, z)
		local y = g
		P("LanternBase", CYL, Vector3.new(0.7, 3.6, 3.6), upright(x, y + 0.35, z), K.stoneLo, SL)
		y += 0.7
		P("LanternFoot", BALL, Vector3.new(2.6, 1.4, 2.6), CFrame.new(x, y + 0.4, z), K.stone, SL)
		y += 0.9
		P("LanternPost", CYL, Vector3.new(3.4, 1.4, 1.4), upright(x, y + 1.7, z), K.stone, SL)
		y += 3.4
		P("LanternShelf", CYL, Vector3.new(0.5, 2.9, 2.9), upright(x, y + 0.25, z), K.stoneHi, SL)
		y += 0.5
		P("LanternHouse", CYL, Vector3.new(1.9, 2.3, 2.3), upright(x, y + 0.95, z), K.stoneLo, SL)
		P("Flame", BLOCK, Vector3.new(2.5, 0.8, 0.8), CFrame.new(x, y + 0.95, z), K.flame, NE)
		P("Flame", BLOCK, Vector3.new(0.8, 0.8, 2.5), CFrame.new(x, y + 0.95, z), K.flame, NE)
		y += 1.9
		P("LanternRoof", BALL, Vector3.new(3.6, 1.5, 3.6), CFrame.new(x, y + 0.5, z), K.stone, SL)
		P("LanternRoof", BALL, Vector3.new(2.2, 1.3, 2.2), CFrame.new(x, y + 1.15, z), K.stoneHi, SL)
		P("Finial", BALL, Vector3.new(0.8, 0.8, 0.8), CFrame.new(x, y + 1.95, z), K.stoneHi, SL)
		-- мох у подножия плиты
		ring(decor, Vector3.new(x, g + 0.2, z), 1.9, 4, 0.8, { K.moss, K.leafHi }, seed, SP, 0, 0.6)
	end

	----------------------------------------------------------------
	-- Мухоморы
	----------------------------------------------------------------
	-- Ножка, шляпка-эллипсоид и три крапинки по верху шляпки. Крапинка сидит
	-- чуть внутри поверхности и выступает на свой радиус — не отлетает.
	local function mushroom(x, z, h, cw, cap, seed)
		local g = ground(x, z)
		P("Stalk", CYL, Vector3.new(h + 0.3, cw * 0.36, cw * 0.36), upright(x, g + h / 2, z), K.stalk, SP)
		P("Cap", BALL, Vector3.new(cw, cw * 0.62, cw), CFrame.new(x, g + h, z), cap, SP)
		local r = Random.new(seed)
		for _ = 1, 3 do
			local a = r:NextNumber(0, PI * 2)
			local e = r:NextNumber(0.35, 1.1)
			local d = cw * r:NextNumber(0.16, 0.24)
			P("Spot", BALL, Vector3.new(d, d, d),
				CFrame.new(x + math.cos(a) * math.cos(e) * cw * 0.48, g + h + math.sin(e) * cw * 0.30,
					z + math.sin(a) * math.cos(e) * cw * 0.48), K.spot, SP)
		end
	end
	-- Семейка из трёх разного роста, тесно: шляпки чуть перекрываются.
	local function mushrooms(x, z, seed, cap)
		local r = Random.new(seed)
		for i = 1, 3 do
			local a = r:NextNumber(0, PI * 2)
			local d = r:NextNumber(0.8, 1.7)
			local h = r:NextNumber(1.3, 2.4)
			mushroom(x + math.cos(a) * d, z + math.sin(a) * d, h, h * 1.25, cap, seed + i)
		end
	end

	----------------------------------------------------------------
	-- Цветы и бабочки
	----------------------------------------------------------------
	-- Ромашка: стебель с наклоном (строго вертикальный lookAt вырождается),
	-- сердцевина и пять лепестков от неё наружу и чуть вверх. Возвращает
	-- точку над сердцевиной, куда садится бабочка.
	local function daisy(x, z, g, h, petal, centre, seed)
		local r = Random.new(seed)
		local lean = (r:NextInteger(0, 1) == 0 and -1 or 1) * r:NextNumber(0.12, 0.30)
		local topAt = Vector3.new(x + lean, g + h, z + lean * 0.6)
		limb(decor, Vector3.new(x, g - 0.2, z), topAt, 0.32, K.reed, SP)
		P("Heart", BALL, Vector3.new(0.9, 0.7, 0.9), CFrame.new(topAt), centre, SP)
		for k = 0, 4 do
			local a = k / 5 * PI * 2 + r:NextNumber(-0.15, 0.15)
			local out = Vector3.new(math.cos(a), 0.22, math.sin(a))
			P("Petal", BALL, Vector3.new(0.75, 0.22, 1.5),
				CFrame.lookAt(topAt + out * 0.8 - Vector3.new(0, 0.05, 0), topAt + out * 3), petal, SP)
		end
		return topAt + Vector3.new(0, 0.35, 0)
	end

	-- Бабочка СИДИТ: тело лежит на цветке, крылья подняты домиком. Крыло —
	-- плоский эллипс, повёрнутый вокруг оси тела на 62° и сдвинутый вдоль
	-- своей же оси, так что внутренняя кромка остаётся у тела.
	local function butterfly(at, yaw, wing)
		local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local body = at + Vector3.new(0, 0.25, 0)
		local frame = CFrame.lookAt(body, body + dir)
		P("Butterfly", BALL, Vector3.new(0.42, 0.42, 1.5), frame, K.body, SP)
		for _, sd in ipairs({ -1, 1 }) do
			P("Wing", BALL, Vector3.new(1.7, 0.16, 1.9),
				frame * CFrame.Angles(0, 0, rad(sd * 62)) * CFrame.new(sd * 0.85, 0, 0.05), wing, SP)
		end
	end

	-- Клумба: холмик земли с мшистой шапкой, две ромашки — одна цвета
	-- огорода, другая белая — и, если просят, бабочка на одной из них.
	local function clump(x, z, seed, withButterfly)
		local r = Random.new(seed)
		local g = ground(x, z)
		P("Mound", BALL, Vector3.new(4.6, 1.2, 4.0), CFrame.new(x, g + 0.1, z) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			K.soilHi, SP)
		P("Mound", BALL, Vector3.new(3.2, 1.0, 2.8), CFrame.new(x + 0.6, g + 0.3, z - 0.4), K.moss, SP)
		local tops = {}
		for i = 1, 2 do
			local a = r:NextNumber(0, PI * 2)
			local d = r:NextNumber(0.6, 1.4)
			tops[i] = daisy(x + math.cos(a) * d, z + math.sin(a) * d, g + 0.3, r:NextNumber(2.2, 3.2),
				(i == 1) and A or K.petalW, K.daisyC, seed + i * 3)
		end
		if withButterfly then
			butterfly(tops[r:NextInteger(1, 2)], r:NextNumber(0, PI * 2),
				(r:NextInteger(0, 1) == 0) and A or K.capOrg)
		end
	end

	----------------------------------------------------------------
	-- Пруд
	----------------------------------------------------------------
	-- Тёмное дно, стеклянный диск воды, дюжина валунов по ободу, три
	-- кувшинки на воде, на одной лотос цвета огорода, на другой лягушка,
	-- у обода камыш. Камыш стоит на дальней от огорода стороне — задником.
	local function pond(px, pz, awayAngle, seed)
		local r = Random.new(seed)
		local g = ground(px, pz)
		P("PondBed", CYL, Vector3.new(0.5, 9.2, 9.2), upright(px, g - 0.05, pz), K.waterLo, SP)
		local wy = g + 0.35
		local water = P("Water", CYL, Vector3.new(0.3, 8.6, 8.6), upright(px, wy, pz), K.water, GL)
		water.Transparency = 0.35
		water.Reflectance = 0.1
		ring(decor, Vector3.new(px, g + 0.35, pz), 3.9, 12, 1.4, { K.stone, K.stoneHi, K.pebB }, seed, SL, 0.15, 0.62)
		local pads = {}
		for i = 1, 3 do
			local a = awayAngle + PI + (i - 2) * 1.6 + r:NextNumber(-0.3, 0.3)
			local d = r:NextNumber(0.8, 2.4)
			pads[i] = Vector3.new(px + math.cos(a) * d, wy + 0.2, pz + math.sin(a) * d)
			P("LilyPad", BALL, Vector3.new(2.3, 0.22, 2.0), CFrame.new(pads[i]) * CFrame.Angles(0, r:NextNumber(0, 6), 0),
				(i == 2) and K.padHi or K.pad, SP)
		end
		local lotus = pads[1] + Vector3.new(0, 0.4, 0)
		P("Lotus", BALL, Vector3.new(0.9, 0.7, 0.9), CFrame.new(lotus), K.daisyC, SP)
		for k = 0, 5 do
			local a = k / 6 * PI * 2
			local out = Vector3.new(math.cos(a), 0.55, math.sin(a))
			P("Petal", BALL, Vector3.new(0.8, 0.25, 1.4), CFrame.lookAt(lotus + out * 0.65, lotus + out * 3), A, SP)
		end
		local frog = pads[2] + Vector3.new(0, 0.45, 0)
		P("Frog", BALL, Vector3.new(1.3, 0.8, 1.6), CFrame.new(frog), K.frog, SP)
		for _, sd in ipairs({ -1, 1 }) do
			P("Eye", BALL, Vector3.new(0.42, 0.42, 0.42), CFrame.new(frog + Vector3.new(sd * 0.36, 0.42, -0.5)), K.eye, SP)
			P("Pupil", BALL, Vector3.new(0.2, 0.2, 0.2), CFrame.new(frog + Vector3.new(sd * 0.36, 0.46, -0.66)), K.pupil, SP)
		end
		for i = 1, 3 do
			local a = awayAngle + (i - 2) * 0.45 + r:NextNumber(-0.1, 0.1)
			local bx, bz = px + math.cos(a) * 3.6, pz + math.sin(a) * 3.6
			local h = r:NextNumber(3.6, 5.2)
			-- камышина клонится наружу от пруда: трубке нужен ненулевой наклон
			local top = Vector3.new(bx, g + h, bz) + Vector3.new(math.cos(a), 0, math.sin(a)) * r:NextNumber(0.3, 0.8)
			tube(decor, { Vector3.new(bx, g - 0.2, bz), top }, 0.5, 0.36, K.reed, K.reed, SP)
			P("Cattail", BALL, Vector3.new(0.6, 1.6, 0.6), CFrame.new(top + Vector3.new(0, 0.3, 0)), K.cattail, SP)
		end
	end

	----------------------------------------------------------------
	-- Арка над калиткой
	----------------------------------------------------------------
	-- Две половины лозы: столб на 8 студов, потом четверть эллипса к замку
	-- на 16.5. Проём калитки 30 студов по Z остаётся свободным: ноги стоят
	-- на ±17.5, плоскость арки на 2.5 студа перед стеклом, дальше от
	-- велосипеда, чем семь студов. Лоза сужается от ноги к замку, растёт
	-- из холмика. Листья и розы смотрят наружу от дуги, ничего не свисает
	-- под неё. На одной из нижних роз сидит бабочка.
	local function rose(at, out)
		P("Rose", BALL, Vector3.new(1.6, 1.4, 1.6), CFrame.new(at), A_lo, SP)
		P("Rose", BALL, Vector3.new(1.15, 1.0, 1.15), CFrame.new(at + out * 0.35), A, SP)
		P("Rose", BALL, Vector3.new(0.6, 0.55, 0.6), CFrame.new(at + out * 0.7), A_hi, SP)
	end

	local function arch(seed)
		local r = Random.new(seed)
		local ax = gx + s * 2.5
		local halfW, postH, rise = 17.5, 8.0, 8.5
		local g = ground(ax, c.Z)
		local centre = Vector3.new(ax, g + postH, c.Z)
		local function onArc(sd, a)
			return Vector3.new(ax, g + postH + rise * math.sin(a), c.Z + sd * halfW * math.cos(a))
		end
		-- наружу от центра дуги в плоскости арки плюс наклон на аллею или во
		-- двор: так ни один lookAt не смотрит строго вверх, и листья не лежат
		-- все в одной плоскости
		local function outward(p)
			local d = Vector3.new(0, p.Y - centre.Y, p.Z - centre.Z)
			if d.Magnitude < 0.01 then d = Vector3.new(0, 1, 0) end
			local tilt = (r:NextInteger(0, 1) == 0) and 0.5 or -0.5
			return (d.Unit + Vector3.new(s * tilt, 0, 0)).Unit
		end
		local function leaf(p, tone)
			local out = outward(p)
			P("VineLeaf", BALL, Vector3.new(1.5, 0.45, 2.6), CFrame.lookAt(p + out * 0.9, p + out * 5), tone, SP)
		end
		local lowRoses = {}
		for _, sd in ipairs({ -1, 1 }) do
			local foot = Vector3.new(ax, g, c.Z + sd * halfW)
			P("Mound", BALL, Vector3.new(4.4, 1.3, 4.4), CFrame.new(foot + Vector3.new(0, 0.05, 0)), K.soilHi, SP)
			P("Mound", BALL, Vector3.new(3.0, 1.0, 3.0), CFrame.new(foot + Vector3.new(s * 0.4, 0.3, -sd * 0.3)), K.moss, SP)
			-- столб чуть уведён по X, чтобы первый сегмент не был строго вертикальным
			local pts = { foot - Vector3.new(0, 0.3, 0), Vector3.new(ax + s * 0.15, g + postH, c.Z + sd * halfW) }
			for k = 1, 6 do pts[#pts + 1] = onArc(sd, k / 6 * PI / 2) end
			tube(decor, pts, 2.2, 1.3, K.vine, K.vineHi, SP)
			-- листья: на середине столба, на его верхушке и на каждом стыке дуги;
			-- замок достаётся одной половине, иначе лист там двоится
			leaf(Vector3.new(ax, g + 4.0, c.Z + sd * halfW), K.leaf)
			for i = 2, (sd == 1) and 8 or 7 do leaf(pts[i], (i % 2 == 0) and K.leafHi or K.leaf) end
			-- розы: одна на столбе, три по дуге
			local pr = Vector3.new(ax, g + 5.6, c.Z + sd * halfW)
			local po = outward(pr)
			rose(pr + po * 0.9, po)
			for _, deg in ipairs({ 22, 46, 70 }) do
				local p = onArc(sd, rad(deg))
				local out = outward(p)
				rose(p + out * 0.9, out)
				if deg == 22 then lowRoses[#lowRoses + 1] = p + out * 0.9 end
			end
		end
		local seat = lowRoses[r:NextInteger(1, #lowRoses)]
		butterfly(seat + Vector3.new(0, 0.7, 0), r:NextNumber(0, PI * 2), (r:NextInteger(0, 1) == 0) and A_hi or K.petalW)
	end

	----------------------------------------------------------------
	-- Раскладка
	----------------------------------------------------------------
	local seed0 = idx * 7919 + 31
	local rng = Random.new(seed0)
	local n = 0
	local function nextSeed() n += 1; return seed0 + n * 17 end
	local caps = { K.capRed, K.capRed, K.capOrg, A }
	local function capColor() return caps[rng:NextInteger(1, #caps)] end

	-- Пруд в одном из дальних углов, клумбы с бабочками на другой стороне.
	local pondSign = (rng:NextInteger(0, 1) == 0) and -1 or 1
	local clumpSign = -pondSign

	-- Длинные стороны: шар на углах, конус с мухоморами, капля посередине,
	-- фонари между ними. Шаг 13 студов: −52 шар, −39 фонарь, −26 конус,
	-- −13 клумба, 0 капля, 13 клумба, 26 конус, 39 фонарь, 52 шар.
	for _, zs in ipairs({ -1, 1 }) do
		local zz = c.Z + zs * (D / 2 + OUT)
		local zl = c.Z + zs * (D / 2 + 5.5)
		topiaryBall(xg(52), zz, nextSeed())
		topiaryBall(xg(-52), zz, nextSeed())
		for _, k in ipairs({ 26, -26 }) do
			topiaryCone(xg(k), zz, nextSeed())
			-- семейка у ног конуса, наискось от горшка, чтобы не лечь на гальку
			local side = (rng:NextInteger(0, 1) == 0) and -1 or 1
			mushrooms(xg(k) + s * side * 4.2, zz + zs * 2.6, nextSeed(), capColor())
		end
		topiaryDrop(xg(0), zz, nextSeed())
		for _, k in ipairs({ 39, -39 }) do lantern(xg(k), zl, nextSeed()) end
		if zs == clumpSign then
			for _, k in ipairs({ 13, -13 }) do clump(xg(k), zz + zs * 0.5, nextSeed(), true) end
		end
	end

	-- Торец с калиткой: капля с мухоморами у каждого угла, фонарь по бокам
	-- проёма, арка над ним. Мухоморы — между каплей и углом, ближе к стеклу,
	-- чтобы не вылезать на аллею.
	local gxo = gx + s * 6.5
	for _, zs in ipairs({ -1, 1 }) do
		topiaryDrop(gxo, c.Z + zs * 38, nextSeed())
		mushrooms(gxo - s * 1.0, c.Z + zs * 43.5, nextSeed(), capColor())
		lantern(gx + s * 5.5, c.Z + zs * 27.5, nextSeed())
	end
	arch(nextSeed())

	-- Дальний угол: пруд; дальний торец: ещё одна клумба у другого угла.
	local px, pz = fx - s * 6.5, c.Z + pondSign * (D / 2 + 6.5)
	pond(px, pz, math.atan2(pz - (c.Z + pondSign * D / 2), px - fx), nextSeed())
	clump(fx - s * 5.5, c.Z - pondSign * 28, nextSeed(), true)

	local total = 0
	for _, d in ipairs(decor:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Rim" and d.Name ~= "Divider" then total += 1 end
	end
	return total
end
