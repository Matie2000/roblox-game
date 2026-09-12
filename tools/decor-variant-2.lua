--!nocheck
-- ДЕКОР ОГОРОДА, ВАРИАНТ 2 — «ФЕРМА». Заменяет наружную декорацию, которую
-- строил tools/build-plots.lua (кусты и бочку в конце rebuild()): рыхлые
-- слоёные кусты, рулоны и тюки сена, тачка с землёй и ростком, ящики
-- у калитки, пугало в заднем углу, тыквы и кабачки под кустами, верёвочный
-- заборчик с гирляндой вдоль аллеи и столб с пустой табличкой.
--
-- КАК ЗАПУСКАТЬ. Из командной строки Studio в режиме Edit:
--
--   local Common = require(game.ReplicatedStorage.Shared.Plants.Common)
--   local build = loadstring(<текст этого файла>)()
--   for _, p in ipairs(workspace.Map.Plots:GetChildren()) do
--       if p:GetAttribute("Center") then print(p.Name, build(p, Common)) end
--   end
--
-- Файл отдаёт функцию `build(plot, Common) -> число деталей`. Строит только
-- в `plot.Decor`, внутрь огорода не лезет: Tiers, Frame, Glass, Gate, Shield
-- и Lock не трогаются. Всё заякорено, без коллизий, без теней, без ламп
-- и скриптов; неон — только на цветках размером с кулак.
--
-- ЧТО СНОСИТСЯ. В `Decor` у build-plots лежат и наружные кусты, и ОБОД
-- ГРЯДКИ с перемычками (Rim, Divider). Чистится всё, что стоит снаружи
-- контура; обод и перемычки внутри контура остаются — они часть грядки,
-- а не декора, и сносить их значило бы лезть внутрь огорода.
--
-- ЯЗЫК ФОРМ — тот же, что у растений: эллипсоиды и сужающиеся трубки,
-- ни одного ступенчатого куба. Прямые углы только там, где они естественны:
-- ящик, тюк сена, табличка, флажок. Цвета поднимает сам `Common.part`,
-- поэтому палитра ниже написана честно, а на экран уходит ярче.
--
-- КООРДИНАТЫ. Всё считается в осях огорода: `u` идёт вдоль X от центра
-- К КАЛИТКЕ (со знаком Side), `v` — вдоль Z. Калитка на u = +75, задняя
-- стена на u = −75, длинные стороны на v = ±45. Так один и тот же код
-- строит оба ряда огородов зеркально, без единого `if` по стороне.
--
-- ЧЕГО НЕЛЬЗЯ ЗАДЕВАТЬ. Проём калитки — v в ±15 — пуст. Велосипед стоит
-- на аллее в точке (u 87, v 16), вокруг него семь студов свободных: поэтому
-- на +v стороне калитки всё стоит от v = 26 и дальше, а заборчик с ящиками —
-- на −v стороне. Наружу от контура не дальше 12 студов: соседний огород
-- в 24, площадь лавок в 22.

return function(plot, Common)
	local part, tube, foliage, ring, wedge, limb, many =
		Common.part, Common.tube, Common.foliage, Common.ring, Common.wedge, Common.limb, Common.many
	local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
	local C = Color3.fromRGB

	-- материалы: M-префикс, чтобы не путались с цветами дерева
	local SP, NE, GR = Enum.Material.SmoothPlastic, Common.NEON, Enum.Material.Ground
	local MG, MW, MP, MF, MM = Common.GRASS, Common.WOOD, Enum.Material.WoodPlanks, Common.FABRIC, Common.METAL

	-- палитра: тройки «основной, тень, блик», как в файлах биомов
	local LEAF, LEAF_D, LEAF_L = C(72, 152, 60), C(50, 116, 46), C(110, 188, 82)
	local STRAW, STRAW_D, STRAW_L = C(226, 186, 92), C(180, 136, 58), C(242, 214, 134)
	local PLANK, PLANK_D, PLANK_L = C(152, 104, 62), C(102, 68, 42), C(190, 144, 92)
	local SOIL, SOIL_L = C(118, 78, 50), C(150, 108, 70)
	local PUMPKIN, PUMPKIN_D, PUMPKIN_L = C(236, 126, 34), C(190, 88, 22), C(250, 164, 70)
	local STEM, STEM_D = C(104, 140, 56), C(78, 108, 44)
	local GOURD_Y, GOURD_G = C(220, 198, 72), C(122, 160, 62)
	local ROPE, TWINE, WHITE = C(198, 172, 122), C(232, 222, 196), C(246, 242, 232)
	local SACK, INK = C(216, 182, 124), C(40, 36, 40)
	local CROW, BEAK = C(38, 38, 48), C(240, 186, 56)
	local IRON, RUBBER = C(96, 98, 106), C(64, 64, 70)

	local FLOOR_TOP = 2

	local c = plot:GetAttribute("Center")
	local W = plot:GetAttribute("Width") or 150
	local D = plot:GetAttribute("Depth") or 90
	local s = plot:GetAttribute("Side") or 1
	local A = plot:GetAttribute("Accent") or C(250, 214, 92)
	local idx = plot:GetAttribute("Index") or 0
	local hu, hv = W / 2, D / 2

	-- Зерно из атрибутов: каждый огород свой, но один и тот же при каждой
	-- пересборке. Джиттер положений и поворотов идёт из R, зёрна кирпичиков —
	-- сдвигами от seed, чтобы порядок вызовов ничего не менял.
	local seed = math.abs(idx * 7919 + math.floor(c.X) * 13 + math.floor(c.Z))
	local R = Random.new(seed)
	local function jit(a)
		return R:NextNumber(-a, a)
	end
	-- Пугало и пары «рулон / тюки» меняют сторону от огорода к огороду.
	local flip = (idx % 2 == 0) and 1 or -1

	---------------------------------------------------------------
	-- Папка и чистка
	---------------------------------------------------------------
	local decor = plot:FindFirstChild("Decor")
	if not decor then
		decor = Instance.new("Folder")
		decor.Name = "Decor"
		decor.Parent = plot
	end
	for _, ch in ipairs(decor:GetChildren()) do
		local keep = false
		if ch:IsA("BasePart") and (ch.Name == "Rim" or ch.Name == "Divider") then
			local dx, dz = math.abs(ch.Position.X - c.X), math.abs(ch.Position.Z - c.Z)
			keep = dx < hu - 1 and dz < hv - 1
		end
		if not keep then
			ch:Destroy()
		end
	end

	---------------------------------------------------------------
	-- Оси огорода и земля
	---------------------------------------------------------------
	local function P(u, v, y)
		return Vector3.new(c.X + s * u, y, c.Z + v)
	end

	-- Высота земли снаружи берётся ЛУЧОМ, а не константой: уровень правится
	-- руками, а декор обязан стоять на нём, а не висеть. Свой огород и
	-- велосипеды из луча исключены, иначе он упрётся в невидимый щит.
	local function groundY()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local list = { plot }
		local map = workspace:FindFirstChild("Map")
		local bikes = map and map:FindFirstChild("Bikes")
		if bikes then
			table.insert(list, bikes)
		end
		params.FilterDescendantsInstances = list
		local hit = workspace:Raycast(P(hu + 8, -30, 60), Vector3.new(0, -120, 0), params)
		if hit and math.abs(hit.Position.Y - FLOOR_TOP) < 3 then
			return hit.Position.Y
		end
		return FLOOR_TOP
	end
	local G = groundY()

	local function base(u, v, yaw)
		return CFrame.new(P(u, v, G)) * CFrame.Angles(0, yaw or 0, 0)
	end

	local built = {}
	local function group(name)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = decor
		table.insert(built, m)
		return m
	end

	-- Точка на ломаной при доле t: флажки садятся ровно на шнур, а не рядом.
	local function polyAt(pts, t)
		local n = #pts - 1
		local x = t * n
		local i = math.clamp(math.floor(x) + 1, 1, n)
		return pts[i]:Lerp(pts[i + 1], x - (i - 1))
	end

	---------------------------------------------------------------
	-- Куст: слоёный, а не шар
	---------------------------------------------------------------
	-- Три слоя: широкая тёмная юбка, утопленная в землю, крона `foliage`
	-- с листьями по коже и светлая шапка со сдвигом, чтобы силуэт не был
	-- шаром. Цветущим кустам достаются три крошечных неоновых бутона
	-- цвета огорода — единственный неон, кроме цветка в тачке.
	local function bush(u, v, k, sd, blooms)
		local m = group("Bush")
		local rx, ry = 3.4 * k, 2.7 * k
		local at = P(u + jit(0.5), v + jit(0.5), G + ry * 0.8)
		part(m, BALL, Vector3.new(rx * 2.7, ry * 1.1, rx * 2.7), CFrame.new(at.X, G + ry * 0.28, at.Z), LEAF_D, MG)
		foliage(m, at, rx, ry, { LEAF, LEAF_L, LEAF_D }, 4, 6, 3.2 * k, 2.1 * k, sd, MG)
		local dx, dz = math.cos(sd) * rx * 0.3, math.sin(sd) * rx * 0.3
		part(m, BALL, Vector3.new(rx * 1.7, ry * 1.4, rx * 1.7), CFrame.new(at.X + dx, G + ry * 1.5, at.Z + dz), LEAF_L, MG)
		if blooms then
			local rr = Random.new(sd + 5)
			for _ = 1, many(3, 2) do
				local a, e = rr:NextNumber(0, math.pi * 2), rr:NextNumber(0.2, 1.1)
				part(m, BALL, Vector3.new(0.9, 0.9, 0.9),
					CFrame.new(at.X + math.cos(a) * math.cos(e) * rx * 1.05,
						at.Y + math.sin(e) * ry * 1.05,
						at.Z + math.sin(a) * math.cos(e) * rx * 1.05), A, NE)
			end
		end
	end

	---------------------------------------------------------------
	-- Сено
	---------------------------------------------------------------
	-- Рулон лежит осью вдоль u: цилиндр и так лежит вдоль локальной X, поворот
	-- не нужен — только небольшой рыск, чтобы рулоны не стояли по линейке.
	-- Тёмные перевязи чуть шире тела, торцы с тёмной сердцевиной: по ней
	-- видно, что рулон скручен, а не выточен.
	local function roundBale(u, v, sd)
		local m = group("HayRoll")
		local rr = Random.new(sd)
		local len, dia = 5.6, 5.2
		local cf = CFrame.new(P(u, v, G + dia / 2)) * CFrame.Angles(0, rr:NextNumber(-0.25, 0.25), 0)
		part(m, CYL, Vector3.new(len, dia, dia), cf, STRAW, MG)
		for _, dx in ipairs({ -0.3, 0.3 }) do
			part(m, CYL, Vector3.new(0.7, dia + 0.16, dia + 0.16), cf * CFrame.new(dx * len, 0, 0), STRAW_D, MG)
		end
		for _, e in ipairs({ -1, 1 }) do
			part(m, CYL, Vector3.new(0.3, dia * 0.6, dia * 0.6), cf * CFrame.new(e * (len / 2 + 0.05), 0, 0), STRAW_D, MG)
			part(m, CYL, Vector3.new(0.4, dia * 0.24, dia * 0.24), cf * CFrame.new(e * (len / 2 + 0.1), 0, 0), STRAW_L, MG)
		end
		-- солома, осыпавшаяся у подножия
		local p = cf.Position
		ring(m, Vector3.new(p.X, G + 0.25, p.Z), 3.4, 6, 1.3, { STRAW, STRAW_L }, sd + 1, MG, 0.2, 0.4)
	end

	-- Тюк: брусок с двумя стяжками, стяжки на волос шире тела.
	local function squareBale(m, cf)
		local sx, sy, sz = 4.6, 2.6, 3.2
		part(m, BLOCK, Vector3.new(sx, sy, sz), cf * CFrame.new(0, sy / 2, 0), STRAW, MG)
		for _, dx in ipairs({ -1.3, 1.3 }) do
			part(m, BLOCK, Vector3.new(0.5, sy + 0.12, sz + 0.12), cf * CFrame.new(dx, sy / 2, 0), ROPE, MF)
		end
		return sy
	end
	local function baleStack(u, v)
		local m = group("HayStack")
		local h = squareBale(m, base(u, v, math.rad(jit(5))))
		squareBale(m, base(u + jit(0.4), v + jit(0.3), math.rad(11 + jit(5))) * CFrame.new(0, h, 0))
	end

	---------------------------------------------------------------
	-- Тыквы и кабачки под кустами
	---------------------------------------------------------------
	-- Тыква — тёмная сердцевина и шесть долек вокруг, длинной осью наружу.
	-- Дольки чуть ниже сердцевины, поэтому сверху и снизу проступают
	-- тёмные борозды. Черенок трубкой с уводом вбок: строго вертикальный
	-- lookAt в `tube` отдаёт NaN.
	local function pumpkin(u, v, r, sd)
		local m = group("Pumpkin")
		local rr = Random.new(sd)
		local yaw = rr:NextNumber(0, math.pi * 2)
		local at = P(u, v, G)
		local cy = G + r * 0.78
		part(m, BALL, Vector3.new(r * 1.9, r * 1.55, r * 1.9), CFrame.new(at.X, cy, at.Z), PUMPKIN_D, SP)
		local lobes = many(6, 4)
		for i = 1, lobes do
			local a = yaw + i / lobes * math.pi * 2
			part(m, BALL, Vector3.new(r * 1.25, r * 1.5, r * 1.0),
				CFrame.new(at.X + math.cos(a) * r * 0.58, cy, at.Z + math.sin(a) * r * 0.58) * CFrame.Angles(0, -a, 0),
				(i % 2 == 0) and PUMPKIN or PUMPKIN_L, SP)
		end
		local top = Vector3.new(at.X, cy + r * 0.72, at.Z)
		tube(m, { top, top + Vector3.new(r * 0.25, r * 0.55, r * 0.1) }, r * 0.45, r * 0.3, STEM, STEM_D, MG)
		-- один лист у черенка, плашмя на плече тыквы
		local la = yaw + 0.9
		local ld = Vector3.new(math.cos(la), -0.25, math.sin(la))
		part(m, BALL, Vector3.new(r * 0.8, 0.3, r * 1.4), CFrame.lookAt(top + ld * r * 0.7, top + ld * r * 1.6), LEAF, MG)
	end

	-- Бутылочный кабачок лежит на боку: жёлтое пузо, зелёная шейка и черенок.
	local function gourd(u, v, sd)
		local m = group("Gourd")
		local rr = Random.new(sd)
		local a = rr:NextNumber(0, math.pi * 2)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = P(u, v, G + 0.85)
		part(m, BALL, Vector3.new(1.8, 1.7, 1.8), CFrame.new(p), GOURD_Y, SP)
		local q = p + d * 1.25 + Vector3.new(0, -0.25, 0)
		part(m, BALL, Vector3.new(1.25, 1.2, 1.25), CFrame.new(q), GOURD_G, SP)
		tube(m, { q + d * 0.5, q + d * 1.1 + Vector3.new(0, 0.25, 0) }, 0.32, 0.22, STEM_D, STEM_D, MG)
	end

	---------------------------------------------------------------
	-- Тачка с землёй и ростком
	---------------------------------------------------------------
	-- Своя рамка: +Z — к ручкам, −Z — к колесу. Цилиндр лежит вдоль X, и это
	-- как раз ось колеса: ни шина, ни ступица, ни ось поворота не требуют.
	local function wheelbarrow(u, v)
		local m = group("Wheelbarrow")
		local wb = base(u, v, math.rad(jit(22)))
		local function L(x, y, z)
			return wb * CFrame.new(x, y, z)
		end
		-- колесо спереди: шина, деревянный обод, ось и вилка к кузову
		part(m, CYL, Vector3.new(0.9, 2.6, 2.6), L(0, 1.3, -2.9), RUBBER, SP)
		part(m, CYL, Vector3.new(1.0, 1.3, 1.3), L(0, 1.3, -2.9), PLANK_L, MW)
		part(m, CYL, Vector3.new(2.4, 0.34, 0.34), L(0, 1.3, -2.9), IRON, MM)
		for _, sx in ipairs({ -1, 1 }) do
			limb(m, L(sx * 0.95, 2.2, -1.1).Position, L(sx * 1.1, 1.3, -2.9).Position, 0.4, IRON, MM)
		end
		-- кузов: дно и четыре стенки с развалом наружу
		part(m, BLOCK, Vector3.new(3.4, 0.45, 4.4), L(0, 2.35, 0), PLANK, MP)
		for _, sx in ipairs({ -1, 1 }) do
			part(m, BLOCK, Vector3.new(0.35, 1.9, 4.4), L(sx * 1.78, 3.25, 0) * CFrame.Angles(0, 0, -sx * math.rad(14)), PLANK, MP)
		end
		part(m, BLOCK, Vector3.new(3.9, 1.7, 0.35), L(0, 3.15, -2.2) * CFrame.Angles(math.rad(-16), 0, 0), PLANK_D, MP)
		part(m, BLOCK, Vector3.new(3.9, 1.4, 0.35), L(0, 3.0, 2.2) * CFrame.Angles(math.rad(16), 0, 0), PLANK_D, MP)
		-- ножки сзади и перекладина между ними
		for _, sx in ipairs({ -1, 1 }) do
			part(m, CYL, Vector3.new(2.3, 0.4, 0.4), L(sx * 1.3, 1.1, 1.6) * CFrame.Angles(0, 0, math.rad(90)), PLANK_D, MW)
		end
		part(m, CYL, Vector3.new(2.9, 0.3, 0.3), L(0, 0.9, 1.6), PLANK_D, MW)
		-- ручки с шариками-хватами
		for _, sx in ipairs({ -1, 1 }) do
			limb(m, L(sx * 1.45, 2.4, 1.9).Position, L(sx * 1.7, 2.95, 5.2).Position, 0.42, PLANK, MW)
			part(m, BALL, Vector3.new(0.62, 0.62, 0.62), L(sx * 1.7, 2.95, 5.2), PLANK_D, MW)
		end
		-- земля горкой и росток в ней; цветок — цвета огорода, единственный
		-- неон на тачке
		part(m, BALL, Vector3.new(3.2, 1.4, 4.0), L(0, 3.05, 0), SOIL, GR)
		part(m, BALL, Vector3.new(2.2, 0.7, 2.8), L(-0.2, 3.45, -0.3), SOIL_L, GR)
		local p0, p1, p2 = L(0.1, 3.4, 0.1).Position, L(0.25, 4.6, 0.05).Position, L(0.55, 5.6, -0.1).Position
		tube(m, { p0, p1, p2 }, 0.42, 0.28, STEM_D, STEM, MG)
		for i = 1, 4 do
			local a = i * 1.6 + 0.4
			local on = (i <= 2) and p1 or p0:Lerp(p2, 0.78)
			local d = Vector3.new(math.cos(a), -0.3, math.sin(a))
			part(m, BALL, Vector3.new(1.15, 0.4, 2.3), CFrame.lookAt(on + d * 1.0, on + d * 2.4),
				(i % 2 == 0) and LEAF or LEAF_L, MG)
		end
		part(m, BALL, Vector3.new(1.25, 1.25, 1.25), CFrame.new(p2 + Vector3.new(0, 0.35, 0)), A, NE)
		part(m, BALL, Vector3.new(0.5, 0.5, 0.5), CFrame.new(p2 + Vector3.new(0, 0.95, 0)), STRAW_L, SP)
	end

	---------------------------------------------------------------
	-- Ящики у калитки
	---------------------------------------------------------------
	-- Ящик — светлое тело, четыре тёмных угловых рейки и обвязка по верху.
	-- Два внизу вплотную, третий сверху поперёк; из верхнего торчит солома.
	local function crate(m, cf, a)
		local function L(x, y, z)
			return cf * CFrame.new(x, y, z)
		end
		part(m, BLOCK, Vector3.new(a, a, a), L(0, a / 2, 0), PLANK_L, MP)
		local e = a / 2 - 0.22
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				part(m, BLOCK, Vector3.new(0.6, a + 0.1, 0.6), L(sx * e, a / 2 + 0.05, sz * e), PLANK_D, MW)
			end
			part(m, BLOCK, Vector3.new(a + 0.2, 0.55, 0.6), L(0, a - 0.4, sx * (a / 2 - 0.05)), PLANK_D, MW)
			part(m, BLOCK, Vector3.new(0.6, 0.55, a + 0.2), L(sx * (a / 2 - 0.05), a - 0.4, 0), PLANK_D, MW)
		end
	end
	local function crates(u, v)
		local m = group("Crates")
		local a = 4.2
		crate(m, base(u, v + 2.35, math.rad(jit(6))), a)
		crate(m, base(u, v - 2.35, math.rad(jit(6))), a)
		local top = base(u + jit(0.3), v, math.rad(14 + jit(6))) * CFrame.new(0, a, 0)
		crate(m, top, a)
		ring(m, (top * CFrame.new(0, a + 0.2, 0)).Position, 1.1, 6, 1.3, { STRAW, STRAW_L, STRAW_D }, seed + 60, MG, 0.3, 0.45)
	end

	---------------------------------------------------------------
	-- Пугало
	---------------------------------------------------------------
	-- Смотрит В ОГОРОД сквозь заднее стекло: сторож стоит лицом к грядке,
	-- и хозяин у кнопки обороны видит его в лицо. Рубаха и лента на шляпе —
	-- цвета огорода. Шест чуть кренится, ворона сидит на перекладине.
	local function scarecrow(u, v)
		local m = group("Scarecrow")
		local pos = P(u, v, G)
		local sc = CFrame.lookAt(pos, pos + Vector3.new(s, 0, 0)) * CFrame.Angles(0, 0, math.rad(4))
		local function L(x, y, z)
			return sc * CFrame.new(x, y, z)
		end
		-- шест и перекладина (перекладина лежит вдоль X рамки — вдоль v)
		part(m, CYL, Vector3.new(8.4, 0.7, 0.7), L(0, 4.0, 0) * CFrame.Angles(0, 0, math.rad(90)), PLANK_D, MW)
		part(m, CYL, Vector3.new(7.2, 0.55, 0.55), L(0, 6.3, 0), PLANK_D, MW)
		-- рубаха, заплатка, рукава со снопами соломы из манжет
		part(m, BALL, Vector3.new(3.2, 3.8, 2.2), L(0, 5.5, 0), A, MF)
		part(m, BLOCK, Vector3.new(0.9, 0.9, 0.16), L(0.55, 5.0, -1.1), WHITE, MF)
		for _, sx in ipairs({ -1, 1 }) do
			tube(m, { L(sx * 1.3, 6.3, 0).Position, L(sx * 3.5, 6.1, 0).Position }, 1.2, 0.95, A, A, MF)
			ring(m, L(sx * 3.7, 6.1, 0).Position, 0.3, 3, 0.7, { STRAW, STRAW_L }, seed + 31 + sx, MG, 0.2, 0.9)
		end
		-- солома из-под подола
		ring(m, L(0, 3.75, 0).Position, 1.0, 7, 0.8, { STRAW, STRAW_D }, seed + 33, MG, 0.3, 1.7)
		-- голова-мешок, глаза-пуговицы, стежок рта (лицо — на −Z рамки)
		part(m, BALL, Vector3.new(2.2, 2.2, 2.2), L(0, 8.6, 0), SACK, MF)
		for _, sx in ipairs({ -1, 1 }) do
			part(m, BALL, Vector3.new(0.34, 0.34, 0.34), L(sx * 0.42, 8.8, -1.0), INK, SP)
		end
		part(m, BLOCK, Vector3.new(0.9, 0.14, 0.2), L(0.1, 8.25, -1.05) * CFrame.Angles(0, 0, math.rad(-8)), INK, SP)
		-- соломенная шляпа набекрень: поля, тулья, лента цвета огорода
		local hat = L(0, 9.55, 0) * CFrame.Angles(math.rad(-7), 0, math.rad(6))
		local function H(dy)
			return hat * CFrame.new(0, dy, 0) * CFrame.Angles(0, 0, math.rad(90))
		end
		part(m, CYL, Vector3.new(0.3, 4.4, 4.4), H(0), STRAW, MG)
		part(m, CYL, Vector3.new(1.7, 2.5, 2.5), H(0.95), STRAW, MG)
		part(m, CYL, Vector3.new(0.5, 2.62, 2.62), H(0.45), A, MF)
		-- ворона на перекладине: туловище вдоль бруса, голова, клюв, хвост
		part(m, BALL, Vector3.new(1.5, 0.85, 0.9), L(2.5, 6.95, 0), CROW, SP)
		part(m, BALL, Vector3.new(0.68, 0.68, 0.68), L(3.15, 7.35, 0), CROW, SP)
		part(m, BALL, Vector3.new(0.55, 0.22, 0.22), L(3.55, 7.3, 0), BEAK, SP)
		part(m, BALL, Vector3.new(0.9, 0.2, 0.42), L(1.75, 7.0, 0), CROW, SP)
		-- трава у комля, чтобы шест рос из земли, а не был воткнут в плиту
		ring(m, Vector3.new(pos.X, G + 0.3, pos.Z), 1.1, 5, 0.9, { LEAF, LEAF_L }, seed + 34, MG, 0.2, 1.6)
	end

	---------------------------------------------------------------
	-- Заборчик с гирляндой вдоль аллеи
	---------------------------------------------------------------
	-- Треугольный флажок из двух зеркальных клиньев: верхняя кромка ровная
	-- и лежит на шнуре, острые концы сходятся в вершине внизу. Высокая грань
	-- WedgePart смотрит на +Z (правило из NOTES.md), поэтому одной половине
	-- достаётся поворот на 180° вокруг X (плоская грань наверх, высокая —
	-- к середине), другой — вокруг Z. Если движок окажется развёрнут наоборот,
	-- флажок выйдет ласточкиным хвостом — тоже флажок, просто другой.
	local function flag(m, at, dir, color)
		local fl, fh, ft = 1.3, 1.15, 0.12
		local b = CFrame.lookAt(at, at + dir)
		wedge(m, Vector3.new(ft, fh, fl / 2), b * CFrame.new(0, -fh / 2, fl / 4) * CFrame.Angles(math.pi, 0, 0), color, MF)
		wedge(m, Vector3.new(ft, fh, fl / 2), b * CFrame.new(0, -fh / 2, -fl / 4) * CFrame.Angles(0, 0, math.pi), color, MF)
	end

	-- Столбики с шариками-набалдашниками, между ними провисшая верёвка,
	-- над ней — шнур гирлянды, оба крепятся к столбам. Флажки садятся
	-- на ломаную шнура через polyAt, поэтому висят на нём, а не рядом.
	local function fence(u, v0, v1, spans)
		local m = group("Fence")
		local H = 3.6
		local tops = {}
		for i = 0, spans do
			local v = v0 + (v1 - v0) * i / spans
			local p = P(u + jit(0.25), v, G)
			part(m, CYL, Vector3.new(H + 0.6, 0.85, 0.85),
				CFrame.new(p.X, G + H / 2 - 0.3, p.Z) * CFrame.Angles(0, 0, math.rad(90)), PLANK_D, MW)
			part(m, BALL, Vector3.new(1.05, 1.05, 1.05), CFrame.new(p.X, G + H + 0.15, p.Z), PLANK, MW)
			tops[i + 1] = Vector3.new(p.X, G + H, p.Z)
			ring(m, Vector3.new(p.X, G + 0.3, p.Z), 0.9, 4, 0.8, { LEAF, LEAF_L }, seed + 40 + i, MG, 0.2, 1.5)
		end
		for i = 1, spans do
			local a, b = tops[i], tops[i + 1]
			-- верёвка на полтора студа ниже верхушек: кончики флажков до неё не достают
			local ra, rb = a - Vector3.new(0, 1.5, 0), b - Vector3.new(0, 1.5, 0)
			tube(m, { ra, ra:Lerp(rb, 0.5) - Vector3.new(0, 0.45, 0), rb }, 0.3, 0.3, ROPE, ROPE, MF)
			local sa, sb = a - Vector3.new(0, 0.1, 0), b - Vector3.new(0, 0.1, 0)
			local sag = 0.42
			local line = {}
			for k = 0, 3 do
				local t = k / 3
				line[k + 1] = sa:Lerp(sb, t) - Vector3.new(0, 4 * sag * t * (1 - t), 0)
			end
			tube(m, line, 0.16, 0.16, TWINE, TWINE, MF)
			local dir = (sb - sa).Unit
			for k = 1, 4 do
				flag(m, polyAt(line, k / 5), dir, (k % 2 == 0) and A or WHITE)
			end
		end
	end

	---------------------------------------------------------------
	-- Столб с табличкой
	---------------------------------------------------------------
	-- Табличка пустая и смотрит в аллею: надписей на карте нет, а имя
	-- владельца и так висит на перекладине калитки.
	local function signpost(u, v)
		local m = group("Signpost")
		local p = P(u, v, G)
		local b = CFrame.new(p) * CFrame.Angles(0, math.rad(jit(10)), 0)
		part(m, CYL, Vector3.new(5.6, 0.7, 0.7), b * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.rad(90)), PLANK_D, MW)
		part(m, BALL, Vector3.new(0.9, 0.9, 0.9), b * CFrame.new(0, 5.4, 0), PLANK_D, MW)
		local face = b * CFrame.new(s * 0.55, 4.5, 0)
		part(m, BLOCK, Vector3.new(0.35, 2.3, 4.2), face, PLANK_L, MP)
		part(m, BLOCK, Vector3.new(0.42, 0.28, 4.4), face * CFrame.new(0, 1.15, 0), PLANK_D, MW)
		part(m, BLOCK, Vector3.new(0.42, 0.28, 4.4), face * CFrame.new(0, -1.15, 0), PLANK_D, MW)
		ring(m, Vector3.new(p.X, G + 0.3, p.Z), 0.9, 4, 0.85, { LEAF, LEAF_L }, seed + 50, MG, 0.2, 1.5)
	end

	---------------------------------------------------------------
	-- Раскладка
	---------------------------------------------------------------
	local gu = hu -- торец с калиткой

	-- Торец с калиткой, сторона −v: фермерский дворик за верёвочкой —
	-- ящики у самого проёма (не ближе v = −18), цветущий куст, тыквы
	-- и кабачки под ним, заборчик с гирляндой по внешнему краю.
	crates(gu + 5, -22.6)
	bush(gu + 5.5, -36.5, 1.05, seed + 1, true)
	pumpkin(gu + 8.6, -30.6, 1.6, seed + 11)
	pumpkin(gu + 7.0, -32.0, 1.15, seed + 12)
	gourd(gu + 9.0, -40.5, seed + 13)
	gourd(gu + 8.2, -42.8, seed + 14)
	fence(gu + 11, -44, -17, 3)

	-- Торец с калиткой, сторона +v: за велосипедом (u 87, v 16, семь студов
	-- запаса) — тачка, куст, две тыквы и столб с табличкой у самого угла.
	wheelbarrow(gu + 6, 29.5)
	bush(gu + 6, 40.5, 1.0, seed + 2, true)
	pumpkin(gu + 9.6, 35.5, 1.5, seed + 15)
	pumpkin(gu + 10.4, 38.6, 1.1, seed + 16)
	signpost(gu + 10.5, 44.2)

	-- Длинные стороны: четыре куста на каждой, между ними сено. Рулон
	-- и тюки меняются сторонами от огорода к огороду через `flip`.
	for i, du in ipairs({ -54, -18, 18, 54 }) do
		bush(du, (hv + 5.8) * flip, 0.9, seed + 20 + i, i == 3)
		bush(du, -(hv + 5.8) * flip, 0.9, seed + 24 + i, i == 2)
	end
	roundBale(36, (hv + 6) * flip, seed + 3)
	roundBale(-36, -(hv + 6) * flip, seed + 4)
	baleStack(36, -(hv + 6) * flip)
	pumpkin(-36, (hv + 7.6) * flip, 1.4, seed + 17)
	gourd(-32.5, (hv + 9.2) * flip, seed + 18)

	-- Задний угол: пугало лицом в огород.
	scarecrow(-hu - 6, 34 * flip)

	local count = 0
	for _, m in ipairs(built) do
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				count += 1
			end
		end
	end
	return count
end
