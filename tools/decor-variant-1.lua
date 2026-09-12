--!nocheck
-- ДЕКОР СНАРУЖИ ОГОРОДА, ВАРИАНТ 1 — «Уютный сад».
--
-- Запускается из командной строки Studio в режиме Edit через loadstring:
--
--     local build = loadstring(src)()
--     local Common = require(game.ReplicatedStorage.Shared.Plants.Common)
--     local n = build(workspace.Map.Plots.Plot1, Common)   -- число деталей
--
-- Строит ТОЛЬКО наружное убранство и кладёт его в plot.Decor.Outside. Внутри
-- огорода не трогает ничего: ярусы, стойки, стекло, калитка, щит и кнопка
-- принадлежат build-plots.lua. Из Decor сносятся старые кусты, цветки, бочка
-- и обруч (Bush / Bloom / Barrel / Hoop) и прошлая папка Outside. Обод грядки
-- и перемычки (Rim / Divider) лежат в той же папке, но остаются: это часть
-- грядки, а не наружного декора.
--
-- ЗЕМЛЯ СНАРУЖИ НА Y=0, А ПОЛ ОГОРОДА НА Y=2. Огород стоит на плите в два
-- студа, и старые кусты, посаженные от FLOOR_TOP, висели над газоном на
-- студ с лишним. Поэтому высота КАЖДОЙ вещи берётся лучом вниз в её точке,
-- а не константой: всё стоит на том, что под ним, и слегка утоплено.
--
-- Язык тот же, что у растений: эллипсоиды и сужающиеся трубки, ни одного
-- ступенчатого куба. Неон — только два огонька в фонарях у калитки. Цвет
-- огорода (Accent) сидит на соцветиях кустов, цветах клумб, лейке, крыше
-- скворечника и навершиях фонарей: свой двор узнаётся и снаружи.
--
-- Что где, если стоять на аллее лицом к калитке (gx — торец с калиткой,
-- s — в какую сторону по X он смотрит):
--   • два фонаря на столбах по бокам проёма (c.Z ± 18), проём c.Z ± 15 пуст;
--   • по два куста с каждой стороны от фонарей и две маленькие клумбы
--     между фонарём и кустом, у самого стекла;
--   • четыре плоских камня-ступеньки воронкой от аллеи к порогу;
--   • слева от калитки бочка с водой и лейка, справа в углу скворечник;
--   • вдоль обеих длинных сторон пять кустов и четыре клумбы в промежутках.
-- Велосипед стоит на аллее в (gx + s*12, c.Z + 16): вокруг него семь студов
-- пусто, ничто из перечисленного туда не достаёт.
--
-- Бюджет: 634 детали на огород при Common.detail = 1 (замерено на Plot1),
-- из них неоновых ровно две — огоньки фонарей. Проверено живьём на копии
-- огорода в пустом углу места: всё стоит на земле, ничего не висит.

return function(plot, Common)
	local part, tube, foliage, ring, wedge =
		Common.part, Common.tube, Common.foliage, Common.ring, Common.wedge
	local C = Common.C
	local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
	local SP = Enum.Material.SmoothPlastic
	local GRASS, WOOD, PEBBLE, SLATE, GLASS, NEON =
		Common.GRASS, Common.WOOD, Common.PEBBLE, Common.SLATE, Common.GLASS, Common.NEON
	local GROUND, PLANKS = Enum.Material.Ground, Enum.Material.WoodPlanks

	-- Палитра. Подъём цвета делает Common.part сам, здесь — как задумано.
	local LEAF     = C( 74, 150,  56)
	local LEAF_L   = C(104, 184,  74)
	local LEAF_D   = C( 52, 118,  46)
	local LEAF_Y   = C(132, 192,  62)
	local LEAF_B   = C( 64, 156,  96)
	local GREENS   = { LEAF, LEAF_L, LEAF_D, LEAF_Y, LEAF_B }
	local STEM     = C( 88, 156,  60)
	local SOIL_D   = C( 70,  44,  30)
	local WOOD_C   = C(128,  88,  54)
	local WOOD_D   = C( 86,  58,  38)
	local BAND     = C( 66,  44,  30)
	local STONE    = C(168, 164, 156)
	local STONE_W  = C(192, 186, 174)
	local STONE_D  = C(132, 128, 122)
	local STEP     = C(138, 134, 126)
	local STEP_D   = C(116, 112, 106)
	local PINK     = C(240, 110, 160)
	local YELLOW   = C(250, 210,  70)
	local WHITE    = C(246, 240, 226)
	local LILAC    = C(190, 140, 230)
	local CENTER   = C(250, 196,  56)
	local CENTER_D = C(196,  96,  40)
	local BERRY    = C(214,  40,  52)
	local BERRY_D  = C(150,  26,  40)
	local FRAME    = C( 58,  46,  40)
	local HOLE     = C( 40,  30,  26)
	local LAMP     = C(255, 232, 176)
	local FLAME    = C(255, 150,  40)
	local WATER    = C( 90, 170, 220)
	local CREAM    = C(242, 232, 206)
	local BIRD     = C(236, 120,  80)
	local BIRD_L   = C(250, 200, 150)
	local BEAK     = C(250, 190,  60)

	------------------------------------------------------------
	-- Огород
	------------------------------------------------------------
	local c = plot:GetAttribute("Center")
	local W = plot:GetAttribute("Width") or 150
	local D = plot:GetAttribute("Depth") or 90
	local s = plot:GetAttribute("Side") or 1
	local A = plot:GetAttribute("Accent") or C(250, 214, 92)
	local idx = plot:GetAttribute("Index") or 0
	local z0, z1 = c.Z - D / 2, c.Z + D / 2
	local gx = c.X + s * W / 2            -- торец с калиткой смотрит в аллею
	local A_L = A:Lerp(Color3.new(1, 1, 1), 0.45)   -- блик на соцветии

	-- Свой генератор на огород: шесть дворов разные, но каждый — всегда один
	-- и тот же, сколько ни пересобирай.
	local rng = Random.new(idx * 7919 + math.floor(math.abs(c.X)) * 31 + math.floor(math.abs(c.Z)) * 17 + 1)
	local function pick(list) return list[rng:NextInteger(1, #list)] end
	local function shuffled(list)
		local out = table.clone(list)
		for i = #out, 2, -1 do
			local j = rng:NextInteger(1, i)
			out[i], out[j] = out[j], out[i]
		end
		return out
	end
	local function seed() return rng:NextInteger(1, 999999) end

	-- Папка. Из Decor уходит только наружное: обод и перемычки грядки остаются.
	local decor = plot:FindFirstChild("Decor")
	if not decor then
		decor = Instance.new("Folder"); decor.Name = "Decor"; decor.Parent = plot
	end
	for _, ch in ipairs(decor:GetChildren()) do
		local n = ch.Name
		if n == "Outside" or n == "Bush" or n == "Bloom" or n == "Barrel" or n == "Hoop" then ch:Destroy() end
	end
	local m = Instance.new("Folder"); m.Name = "Outside"; m.Parent = decor

	-- Земля под точкой — лучом вниз. Сам огород и велосипеды из луча исключены,
	-- декорации без коллизии (камни тропы) тоже: нужен газон, а не что попало.
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local excl = { plot }
	local map = workspace:FindFirstChild("Map")
	if map and map:FindFirstChild("Bikes") then table.insert(excl, map.Bikes) end
	rp.FilterDescendantsInstances = excl
	rp.RespectCanCollide = true
	local function ground(x, z)
		local hit = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), rp)
		return hit and hit.Position.Y or 0
	end

	------------------------------------------------------------
	-- Кирпичики
	------------------------------------------------------------

	-- Пучок травы у подножия: три листа-эллипсоида от земли вверх и наружу.
	local function tufts(x, z, g, r, n)
		for _ = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local base = Vector3.new(x + math.cos(a) * r, g + 0.1, z + math.sin(a) * r)
			local up, out = rng:NextNumber(1.3, 2.0), rng:NextNumber(0.5, 1.0)
			local tip = base + Vector3.new(math.cos(a) * out, up, math.sin(a) * out)
			part(m, BALL, Vector3.new(0.55, 0.3, (tip - base).Magnitude + 0.3),
				CFrame.lookAt(base:Lerp(tip, 0.5), tip), pick({ LEAF_L, LEAF_Y, LEAF }), GRASS)
		end
	end

	-- Соцветия цвета огорода по верхней половине кроны: шарик и блик на нём.
	local function blossoms(at, rx, ry, n)
		for _ = 1, n do
			local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.1, 1.15)
			local ce = math.cos(e)
			local p = at + Vector3.new(math.cos(a) * ce * rx * 0.98, math.sin(e) * ry * 0.98, math.sin(a) * ce * rx * 0.98)
			local d = rng:NextNumber(1.0, 1.35)
			part(m, BALL, Vector3.new(d, d, d), CFrame.new(p), A, SP)
			part(m, BALL, Vector3.new(d * 0.45, d * 0.45, d * 0.45),
				CFrame.new(p + Vector3.new(math.cos(a) * ce * d * 0.3, d * 0.32, math.sin(a) * ce * d * 0.3)), A_L, SP)
		end
	end

	-- Ягоды: мелкие тёмно-красные шарики прямо на поверхности листвы.
	local function berries(at, rx, ry, n)
		for i = 1, n do
			local a, e = rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.1, 1.0)
			local ce = math.cos(e)
			local p = at + Vector3.new(math.cos(a) * ce * rx, math.sin(e) * ry, math.sin(a) * ce * rx)
			local d = rng:NextNumber(0.5, 0.7)
			part(m, BALL, Vector3.new(d, d, d), CFrame.new(p), (i % 2 == 0) and BERRY or BERRY_D, SP)
		end
	end

	-- Куст. kind: "round" — приплюснутый шар, "drop" — капля: ОДНО яйцо
	-- в полтора раза выше ширины и маленький нос на макушке. Первая версия
	-- капли была стопкой из трёх сужающихся шаров и читалась снеговиком:
	-- ярусы видны по отдельности с любой стороны. Форма обязана быть одной
	-- массой, а остриё — мелочью на ней.
	-- extra: "bloom" — соцветия цвета огорода, "berry" — ягоды.
	-- rmax ограничивает радиус там, где рядом стоит что-то ещё.
	local function bush(x, z, kind, extra, rmax)
		local g = ground(x, z)
		local rx = rng:NextNumber(2.6, rmax or 3.4)
		local ry = (kind == "drop") and rx * rng:NextNumber(1.3, 1.45) or rx * rng:NextNumber(0.82, 0.98)
		local tones = shuffled(GREENS)
		tones = { tones[1], tones[2], tones[3] }
		local at = Vector3.new(x, g + ry * 0.82, z)     -- низ кроны чуть в земле
		-- Подложка: пятно тёмной земли, куст не стоит на голом газоне.
		part(m, BALL, Vector3.new(rx * 2.4, 0.7, rx * 2.2),
			CFrame.new(x, g + 0.1, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), SOIL_D, GROUND)
		foliage(m, at, rx, ry, tones, 4, 6, 2.6, 1.5, seed(), GRASS)
		if kind == "drop" then
			part(m, BALL, Vector3.new(rx * 0.6, ry * 0.5, rx * 0.6), CFrame.new(x, g + ry * 1.62, z), tones[1], GRASS)
		end
		if extra == "bloom" then blossoms(at, rx, ry, 4)
		elseif extra == "berry" then berries(at, rx, ry, 5) end
		tufts(x, z, g, rx * 1.05, 3)
	end

	-- Один цветок клумбы: стебель, приплюснутая головка, серединка.
	local function flower(x, z, g, col)
		local h = rng:NextNumber(1.2, 2.0)
		part(m, CYL, Vector3.new(h, 0.26, 0.26),
			CFrame.new(x, g + 0.3 + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), STEM, GRASS)
		local d = rng:NextNumber(0.95, 1.3)
		local top = Vector3.new(x, g + 0.3 + h + d * 0.25, z)
		part(m, BALL, Vector3.new(d, d * 0.72, d), CFrame.new(top), col, SP)
		part(m, BALL, Vector3.new(d * 0.38, d * 0.32, d * 0.38), CFrame.new(top + Vector3.new(0, d * 0.3, 0)),
			(col == YELLOW) and CENTER_D or CENTER, SP)
	end

	-- Клумба: лента тёмной земли вдоль стекла и два ряда цветков вразбежку,
	-- в четыре цвета, один из них — цвет огорода. dir — вдоль ленты,
	-- nrm — от огорода наружу, n — цветков в первом ряду (во втором на один
	-- меньше, и он сам ложится в промежутки).
	local function bed(cx, cz, len, dir, nrm, n)
		local g = ground(cx, cz)
		local at = Vector3.new(cx, g + 0.12, cz)
		part(m, BALL, Vector3.new(3.0, 0.7, len), CFrame.lookAt(at, at + dir), SOIL_D, GROUND)
		local cols = shuffled({ WHITE, PINK, YELLOW, LILAC })
		cols = { A, cols[1], cols[2], cols[3] }
		for _, row in ipairs({ { -0.65, n }, { 0.65, n - 1 } }) do
			local off, cnt = row[1], row[2]
			for i = 1, cnt do
				local t = (i - 0.5) / cnt - 0.5
				local p = Vector3.new(cx, 0, cz) + dir * (t * (len - 2.2)) + nrm * off
					+ dir * rng:NextNumber(-0.3, 0.3) + nrm * rng:NextNumber(-0.2, 0.2)
				flower(p.X, p.Z, g, pick(cols))
			end
		end
	end

	-- Фонарь на столбе: каменное основание с галькой, деревянный столб,
	-- стеклянный короб с крошечным неоновым огоньком, ступенчатая крышка
	-- и навершие цвета огорода. Столб в семь студов — чуть выше головы.
	local function lantern(x, z)
		local g = ground(x, z)
		part(m, CYL, Vector3.new(0.6, 2.6, 2.6),
			CFrame.new(x, g + 0.3, z) * CFrame.Angles(0, 0, math.rad(90)), STONE, SLATE)
		ring(m, Vector3.new(x, g + 0.2, z), 1.8, 5, 0.6, { STONE_W, STONE, STONE_D }, seed(), PEBBLE, 0.05, 0.7)
		local H = 7.2
		part(m, BLOCK, Vector3.new(1.1, H, 1.1), CFrame.new(x, g + 0.5 + H / 2, z), WOOD_D, WOOD)
		local y = g + 0.5 + H
		part(m, BLOCK, Vector3.new(2.3, 0.3, 2.3), CFrame.new(x, y + 0.15, z), FRAME, SP)
		local box = part(m, BLOCK, Vector3.new(1.8, 2.0, 1.8), CFrame.new(x, y + 1.3, z), LAMP, GLASS)
		box.Transparency = 0.45
		part(m, BALL, Vector3.new(0.7, 0.95, 0.7), CFrame.new(x, y + 1.1, z), FLAME, NEON)
		part(m, BLOCK, Vector3.new(2.5, 0.35, 2.5), CFrame.new(x, y + 2.47, z), FRAME, SP)
		part(m, BLOCK, Vector3.new(1.7, 0.3, 1.7), CFrame.new(x, y + 2.8, z), FRAME, SP)
		part(m, BALL, Vector3.new(0.7, 0.7, 0.7), CFrame.new(x, y + 3.25, z), A, SP)
	end

	-- Камень-ступенька: плоский эллипсоид, наполовину в земле. Тона темнее
	-- гальки: светлый камень под подъёмом яркости и солнцем горел белым
	-- диском на газоне.
	local function stone(x, z)
		local g = ground(x, z)
		local k = rng:NextNumber(0.85, 1.05)
		part(m, BALL, Vector3.new(3.0 * k, 0.55, 2.4 * k),
			CFrame.new(x, g + 0.12, z) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0),
			pick({ STEP, STEP_D, STONE_D }), SLATE)
	end

	-- Бочка с водой: цилиндр стоймя (ось цилиндра — локальная X, поворот
	-- на 90° по Z ставит её вертикально), два обруча, зеркало воды чуть
	-- ниже края и галька у подножия.
	local function barrel(x, z)
		local g = ground(x, z)
		local cf = CFrame.new(x, g + 2.1, z) * CFrame.Angles(0, 0, math.rad(90))
		part(m, CYL, Vector3.new(4.2, 3.6, 3.6), cf, WOOD_C, PLANKS)
		for _, dy in ipairs({ -1.3, 1.25 }) do
			part(m, CYL, Vector3.new(0.5, 3.85, 3.85), cf * CFrame.new(dy, 0, 0), BAND, SP)
		end
		local w = part(m, CYL, Vector3.new(0.16, 3.2, 3.2), cf * CFrame.new(1.98, 0, 0), WATER, SP)
		w.Transparency = 0.2
		ring(m, Vector3.new(x, g + 0.2, z), 2.4, 6, 0.6, { STONE_W, STONE, STONE_D }, seed(), PEBBLE, 0.05, 0.7)
	end

	-- Лейка цвета огорода: корпус с кремовой полосой, носик трубкой вверх
	-- и наружу с ситечком на конце, дужка ручки через верх. dir — куда
	-- смотрит носик.
	local function can(x, z, dir)
		local g = ground(x, z)
		local cf = CFrame.new(x, g + 0.95, z) * CFrame.Angles(0, 0, math.rad(90))
		part(m, CYL, Vector3.new(1.9, 2.0, 2.0), cf, A, SP)
		part(m, CYL, Vector3.new(0.34, 2.1, 2.1), cf * CFrame.new(-0.35, 0, 0), CREAM, SP)
		local base = Vector3.new(x, g + 0.9, z) + dir * 0.85
		local tip = base + dir * 1.7 + Vector3.new(0, 1.35, 0)
		tube(m, { base, base + dir * 0.9 + Vector3.new(0, 0.8, 0), tip }, 0.55, 0.4, A, A, SP)
		part(m, CYL, Vector3.new(0.25, 0.85, 0.85),
			CFrame.lookAt(tip, tip + dir + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, math.rad(90), 0), CREAM, SP)
		local top = g + 1.9
		tube(m, {
			Vector3.new(x, top - 0.1, z) - dir * 0.8,
			Vector3.new(x, top + 0.95, z) - dir * 0.45,
			Vector3.new(x, top + 0.95, z) + dir * 0.45,
			Vector3.new(x, top - 0.1, z) + dir * 0.8,
		}, 0.3, 0.3, FRAME, FRAME, SP)
	end

	-- Скворечник на столбе, летком к аллее, с птичкой на коньке.
	-- Крыша — два клина коньком вдоль Z: у клина высокая грань на −Z, поворот
	-- на ±90° по Y кладёт её на конёк, а скат уходит к карнизу. Крыша цвета
	-- огорода.
	local function birdhouse(x, z)
		local g = ground(x, z)
		local H = 6.5
		part(m, CYL, Vector3.new(H, 0.8, 0.8), CFrame.new(x, g + H / 2, z) * CFrame.Angles(0, 0, math.rad(90)), WOOD_D, WOOD)
		local by = g + H + 1.05                      -- центр домика, низ надет на столб
		part(m, BLOCK, Vector3.new(2.2, 2.5, 2.4), CFrame.new(x, by, z), CREAM, SP)
		local top = by + 1.25
		for _, d in ipairs({ 1, -1 }) do
			wedge(m, Vector3.new(2.9, 1.1, 1.5),
				CFrame.new(x + s * d * 0.75, top + 0.55, z) * CFrame.Angles(0, math.rad(s * d * 90), 0), A, SP)
		end
		part(m, CYL, Vector3.new(0.2, 1.0, 1.0), CFrame.new(x + s * 1.2, by + 0.3, z), HOLE, SP)
		part(m, CYL, Vector3.new(1.0, 0.22, 0.22), CFrame.new(x + s * 1.5, by - 0.55, z), WOOD_D, WOOD)
		-- птичка сидит на коньке и смотрит в сторону калитки (−Z)
		local ry = top + 1.1
		part(m, BALL, Vector3.new(0.62, 0.66, 0.98), CFrame.new(x, ry + 0.36, z + 0.1), BIRD, SP)
		part(m, BALL, Vector3.new(0.5, 0.5, 0.5), CFrame.new(x, ry + 0.74, z - 0.42), BIRD_L, SP)
		part(m, BALL, Vector3.new(0.16, 0.14, 0.42), CFrame.new(x, ry + 0.7, z - 0.78), BEAK, SP)
	end

	------------------------------------------------------------
	-- Раскладка
	------------------------------------------------------------
	local X = Vector3.new(1, 0, 0)
	local Z = Vector3.new(0, 0, 1)

	-- Торец с калиткой. Проём c.Z ± 15 свободен, фонари сразу за ним.
	lantern(gx + s * 3.5, c.Z - 18)
	lantern(gx + s * 3.5, c.Z + 18)
	bed(gx + s * 2.6, c.Z - 21.5, 5, Z, X * s, 3)
	bed(gx + s * 2.6, c.Z + 21.5, 5, Z, X * s, 3)
	bush(gx + s * 6, c.Z - 27, "drop", "bloom")
	bush(gx + s * 6, c.Z + 27, "drop", "berry")
	-- Угловые кусты ниже: над ними в углу висит скворечник.
	bush(gx + s * 6, c.Z - 37, "round", "bloom", 3.0)
	bush(gx + s * 6, c.Z + 37, "round", nil, 3.0)
	-- Ступеньки воронкой: от аллеи к порогу калитки.
	for _, st in ipairs({ { 10.8, -3.6 }, { 9.3, -1.3 }, { 9.3, 1.5 }, { 10.8, 3.8 } }) do
		stone(gx + s * st[1], c.Z + st[2])
	end
	barrel(gx + s * 9, c.Z - 22)
	can(gx + s * 10.5, c.Z - 18.5, Z)          -- носик к калитке, мимо бочки
	birdhouse(gx + s * 9.5, c.Z + 43.5)

	-- Длинные стороны: пять кустов и четыре клумбы в промежутках между ними.
	-- Форма чередуется, у двух кустов соцветия, у одного ягоды — где именно,
	-- решает генератор огорода.
	for _, side in ipairs({ -1, 1 }) do
		local zb = (side < 0) and (z0 - 5.5) or (z1 + 5.5)
		local zf = (side < 0) and (z0 - 2.4) or (z1 + 2.4)
		local extras = shuffled({ "bloom", "bloom", "berry", "none", "none" })
		local flip = rng:NextInteger(0, 1)
		for i, dx in ipairs({ -52, -26, 0, 26, 52 }) do
			bush(c.X + dx, zb, ((i + flip) % 2 == 0) and "drop" or "round", extras[i])
		end
		for _, dx in ipairs({ -39, -13, 13, 39 }) do
			bed(c.X + dx, zf, 15, X, Z * side, 4)
		end
	end

	local n = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then n += 1 end
	end
	return n
end
