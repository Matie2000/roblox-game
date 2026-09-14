--!nocheck
-- КРЕПОСТЬ НА СТЕНАХ БАЗЫ: одежда на все четыре стены (Map.Walls, Z < 720)
-- и четыре квадратные угловые башни со шпилями. Владелец выбрал вариант B
-- с площадки Testbed.BASE_WALLS («крепость») и попросил «больше деталей,
-- поработать над шпилями, на каждом углу территории квадратную башню,
-- которая обозначает край — четыре башни».
--
-- Что кладётся (всё в Map.Scenery.0_base, старое сносится целиком):
--   стены — тёмная подложка до макушки (стена 45 плюс верхний брус до 49),
--     пять рядов светлого камня как в образце B, откос (талус) у подножия,
--     карниз на консолях, парапет и зубцы с двускатными шапками, бойницы
--     в каменной обойме, факелы, знамёна цвета контура огородов с гербом,
--     между пролётами — БАРТИЗАНЫ: башенки на пилястре и трёх ступенях
--     консолей, с бойницей, синим шпилем-пирамидой, золотым навершием
--     и вымпелом; у проёма коридора — кладка углов (квоины), фонари
--     и флагштоки на парапете;
--   башни — квадрат 36×36 на каждом углу, сдвинут на пять студов внутрь
--     базы (из-за стен выступает на 23 — при 32 и сдвиге 3 башня с земли
--     читалась пилястрой), тело до Y 70 (ТВЁРДОЕ — это стена), цоколь,
--     кладка и квоины на двух гранях, что смотрят внутрь, два пояса,
--     бойницы, факелы, знамя, дверь с железными полосами, машикули
--     на консолях, парапет с зубцами по всем четырём сторонам, барабан
--     и синий шпиль-пирамида высотой 34 с рёбрами, золотым шаром, шестом
--     и вымпелом — макушка на Y ~123.
--
-- Рама: у каждой стены свой отрезок `run` (origin, u вдоль стены, n внутрь
-- базы), деталь ставится `rcf(run, s, y, z)` — s вдоль стены, z от лица
-- внутрь. Направление u выбрано так, что u × Y = n — тогда
-- CFrame.fromMatrix(pos, u, Y, n) правая. Пирамида — четыре
-- CornerWedgePart по квадрантам с поворотами 0 / 90 / 180 / −90 (вершина
-- у CornerWedgePart в углу +X −Z; промерено лучами). WedgePart: высокая
-- грань на +Z, скат к −Z; Angles(0, π, 0) — высокая грань к стене, скат
-- наружу (талус, шапки); Angles(π, 0, 0) — плоскость сверху, высокая
-- грань к стене (консоль-кронштейн).
--
-- Запуск: одним файлом в src/shared/BaseFortressTool.luau, в консоли (Edit):
--   local c = game.ReplicatedStorage.Shared.BaseFortressTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
-- после — файл удалить. Перестраивать после любой правки самих стен.
return function()
	local CHS = game:GetService("ChangeHistoryService")
	local Map = workspace.Map
	local Scenery = Map.Scenery

	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local SP, NE, WP = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.WoodPlanks
	local SLATE, CONCRETE, METAL, FABRIC = Enum.Material.Slate, Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Fabric
	local BALL, CYL, ELL = { Shape = Enum.PartType.Ball }, { Shape = Enum.PartType.Cylinder }, { Mesh = true }
	local WEDGE, CORNER = { Wedge = true }, { Corner = true }

	local STONE = { rgb(178, 174, 166), rgb(164, 160, 152), rgb(190, 186, 178), rgb(152, 148, 140), rgb(172, 168, 160) }
	local BACK = rgb(70, 66, 64)
	local LEDGE = rgb(196, 192, 184)
	local MERLON = rgb(180, 176, 168)
	local CAPSTONE = rgb(206, 202, 194)
	local QUOIN = rgb(208, 204, 196)
	local QUOIN2 = rgb(186, 182, 174)
	local TOWER = rgb(170, 166, 158)
	local TOWER_DEEP = rgb(150, 146, 138)
	local ROOF = rgb(52, 92, 172)
	local ROOF_EDGE = rgb(84, 128, 208)
	local GOLD = rgb(255, 200, 70)
	local GLOW = rgb(96, 205, 255)        -- контур огородов
	local GLOW_DEEP = rgb(30, 120, 200)
	local IRON = rgb(50, 44, 42)
	local WOOD = rgb(96, 68, 42)
	local WOOD_DARK = rgb(70, 48, 30)
	local FLAME1, FLAME2 = rgb(255, 160, 40), rgb(255, 230, 120)
	local DARK = rgb(22, 20, 24)
	local WHITE = rgb(255, 255, 255)
	local Y = Vector3.yAxis

	local count = 0
	local function part(parent, name, size, cf, color, mat, props)
		local class = "Part"
		if props then
			if props.Wedge then class = "WedgePart" elseif props.Corner then class = "CornerWedgePart" end
		end
		local p = Instance.new(class)
		p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
		p.Material = mat or SP
		p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in pairs(props or {}) do
			if k == "Mesh" then
				local mesh = Instance.new("SpecialMesh"); mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = p
			elseif k ~= "Wedge" and k ~= "Corner" then
				p[k] = v
			end
		end
		p.Parent = parent
		count += 1
		return p
	end

	----------------------------------------------------------------
	-- Рама отрезка стены
	----------------------------------------------------------------
	local function makeRun(origin, u, n, len)
		return { origin = origin, u = u, n = n, len = len }
	end
	local function rcf(run, s, y, z, rot)
		local pos = run.origin + run.u * s + Y * y + run.n * z
		local cf = CFrame.fromMatrix(pos, run.u, Y, run.n)
		if rot then cf = cf * rot end
		return cf
	end

	-- Пирамида на квадрате side×side, низ на y, вершина на y + h;
	-- центр в (s, z) рамы. Четыре угловых клина по квадрантам.
	local function pyramid(m, run, s, y, z, side, h, color, mat)
		local a = side / 2
		local q = { { -a / 2, a / 2, 0 }, { a / 2, a / 2, math.pi / 2 }, { a / 2, -a / 2, math.pi }, { -a / 2, -a / 2, -math.pi / 2 } }
		for _, p in ipairs(q) do
			part(m, "Spire", Vector3.new(a, h, a), rcf(run, s + p[1], y + h / 2, z + p[2], CFrame.Angles(0, p[3], 0)), color, mat or SP, CORNER)
		end
	end

	-- Ряды блоков по лицу от s0 до s1
	local function masonry(m, run, s0, s1, o, rng)
		for row = 0, o.rows - 1 do
			local y = o.row0 + row * o.step
			local s = s0 + 0.6
			local first = (row % 2 == 1) and rng:NextNumber(o.len[1] * 0.35, o.len[1] * 0.7) or nil
			while s < s1 - 3 do
				local len = first or rng:NextNumber(o.len[1], o.len[2])
				first = nil
				local e = math.min(s + len, s1 - 0.6)
				if e - s >= 3 then
					part(m, "Block", Vector3.new(e - s, o.h, o.thick), rcf(run, (s + e) / 2, y, o.thick / 2), o.tones[rng:NextInteger(1, #o.tones)], o.mat)
				end
				s = e + o.gap
			end
		end
	end
	local ROWS = { rows = 5, step = 8.6, row0 = 4.4, h = 7.8, len = { 12, 20 }, gap = 1.0, mat = SLATE, thick = 2.4, tones = STONE }

	----------------------------------------------------------------
	-- Кирпичики
	----------------------------------------------------------------
	local function torch(m, run, s, y)
		part(m, "Ring", Vector3.new(1.5, 0.8, 1.7), rcf(run, s, y, 2.9), IRON, METAL)
		part(m, "Torch", Vector3.new(0.85, 5.6, 0.85), rcf(run, s, y + 1.6, 3.5, CFrame.Angles(math.rad(14), 0, 0)), WOOD, WP)
		part(m, "Flame", Vector3.new(2.4, 3.6, 2.4), rcf(run, s, y + 5.6, 4.3), FLAME1, NE, ELL)
		part(m, "Flame", Vector3.new(1.3, 2.0, 1.3), rcf(run, s, y + 7.0, 4.3), FLAME2, NE, ELL)
	end

	-- Диск лицом к зрителю: цилиндр осью по n
	local FACE = CFrame.Angles(0, math.pi / 2, 0)
	local function banner(m, run, s, y)
		part(m, "Rod", Vector3.new(0.7, 0.7, 5.4), rcf(run, s, y, 2.7), IRON, METAL)
		part(m, "Knob", Vector3.new(1.3, 1.3, 1.3), rcf(run, s, y, 5.4), GOLD, SP, BALL)
		part(m, "Banner", Vector3.new(8, 18, 0.4), rcf(run, s, y - 9.2, 4.8), GLOW, FABRIC)
		part(m, "Emblem", Vector3.new(0.5, 4.8, 4.8), rcf(run, s, y - 6.4, 5.1, FACE), WHITE, SP, CYL)
		part(m, "Emblem", Vector3.new(0.5, 2.6, 2.6), rcf(run, s, y - 6.4, 5.3, FACE), GLOW_DEEP, SP, CYL)
		part(m, "Fringe", Vector3.new(8.4, 1.0, 0.6), rcf(run, s, y - 18.4, 4.8), GOLD, SP)
	end

	-- Круглый щит на стене: тёмный обод, поле цвета контура, белая полоса, умбон
	local function shield(m, run, s, y)
		part(m, "Rim", Vector3.new(0.7, 5.2, 5.2), rcf(run, s, y, 2.75, FACE), IRON, METAL, CYL)
		part(m, "Field", Vector3.new(0.5, 4.4, 4.4), rcf(run, s, y, 3.15, FACE), GLOW, SP, CYL)
		part(m, "Stripe", Vector3.new(1.1, 4.2, 0.3), rcf(run, s, y, 3.45), WHITE, SP)
		part(m, "Umbo", Vector3.new(1.4, 1.4, 1.4), rcf(run, s, y, 3.5), GOLD, SP, BALL)
	end

	local function slit(m, run, s, y, big)
		local w, h = big and 3.6 or 3.2, big and 8.4 or 7.6
		part(m, "Surround", Vector3.new(w, h, 2.9), rcf(run, s, y, 1.45), QUOIN, SLATE)
		part(m, "Slit", Vector3.new(1.1, h - 2.6, 0.5), rcf(run, s, y, 3.1), DARK, SP)
	end

	-- Фонарь: клетка из четырёх прутьев, иначе сплошной короб прячет свет
	local function lantern(m, run, s, y, color)
		part(m, "Bracket", Vector3.new(0.6, 0.6, 3.4), rcf(run, s, y, 1.7), IRON, METAL)
		for _, dx in ipairs({ -1, 1 }) do for _, dz in ipairs({ -1, 1 }) do
			part(m, "Bar", Vector3.new(0.35, 3.2, 0.35), rcf(run, s + dx * 1.1, y - 1.3, 3.4 + dz * 1.1), IRON, METAL)
		end end
		part(m, "Glow", Vector3.new(1.7, 2.6, 1.7), rcf(run, s, y - 1.3, 3.4), color, NE)
		part(m, "Floor", Vector3.new(2.8, 0.4, 2.8), rcf(run, s, y - 3.0, 3.4), IRON, METAL)
		part(m, "Roof", Vector3.new(3.0, 0.5, 3.0), rcf(run, s, y + 0.5, 3.4), IRON, METAL)
	end

	-- Вымпел на шесте: золотой шар, шест, треугольный флаг (клин ребром)
	local function pennant(m, run, s, y, z, poleH, flip)
		part(m, "Pole", Vector3.new(0.4, poleH, 0.4), rcf(run, s, y + poleH / 2, z), IRON, METAL)
		part(m, "Finial", Vector3.new(1.2, 1.2, 1.2), rcf(run, s, y + poleH + 0.4, z), GOLD, SP, BALL)
		-- клин: треугольник в плоскости YZ, высокая грань на +Z; поворотом
		-- на −90° вокруг Y его +Z ложится на −X — высокая грань у шеста,
		-- остриё тянется вдоль стены по +u (flip — по −u)
		local dir = flip and -1 or 1
		part(m, "Flag", Vector3.new(0.25, 2.8, 4.6), rcf(run, s + dir * 2.4, y + poleH - 1.6, z, CFrame.Angles(0, -dir * math.pi / 2, 0)), GLOW, FABRIC, WEDGE)
	end

	-- Зубец с двускатной шапкой. depth — глубина тела (в стену и наружу),
	-- zc — центр по z.
	local function merlon(m, run, s, y0, w, h, depth, zc)
		part(m, "Merlon", Vector3.new(w, h, depth), rcf(run, s, y0 + h / 2, zc), MERLON, SLATE)
		local cw, cd, ch = w + 0.8, depth / 2 + 0.4, 1.8
		part(m, "Cap", Vector3.new(cw, ch, cd), rcf(run, s, y0 + h + ch / 2, zc + cd / 2, CFrame.Angles(0, math.pi, 0)), CAPSTONE, SLATE, WEDGE)
		part(m, "Cap", Vector3.new(cw, ch, cd), rcf(run, s, y0 + h + ch / 2, zc - cd / 2), CAPSTONE, SLATE, WEDGE)
	end

	-- Консоль-кронштейн под карнизом: плоскость сверху, высокая грань к стене
	local function corbel(m, run, s, y, w, h, d)
		part(m, "Corbel", Vector3.new(w, h, d), rcf(run, s, y, d / 2, CFrame.Angles(math.pi, 0, 0)), LEDGE, CONCRETE, WEDGE)
	end

	-- Бартизана: башенка на пилястре и ступенях консолей, со шпилем
	local function bartizan(m, run, s)
		part(m, "Pier", Vector3.new(6.6, 26, 3.4), rcf(run, s, 13, 1.7), QUOIN2, SLATE)
		part(m, "PierCap", Vector3.new(6.6, 2.4, 5.0), rcf(run, s, 27.2, 2.5, CFrame.Angles(math.pi, 0, 0)), QUOIN, SLATE, WEDGE)
		part(m, "Step", Vector3.new(7.2, 1.6, 4.4), rcf(run, s, 29.2, 1.2), LEDGE, CONCRETE)
		part(m, "Step", Vector3.new(8.6, 1.6, 5.8), rcf(run, s, 30.8, 1.9), LEDGE, CONCRETE)
		part(m, "Step", Vector3.new(10.0, 1.6, 7.2), rcf(run, s, 32.4, 2.6), LEDGE, CONCRETE)
		part(m, "Body", Vector3.new(9.2, 26, 8.2), rcf(run, s, 46.2, 2.1), TOWER, SLATE)     -- 33.2..59.2
		for _, by in ipairs({ 38.5, 55 }) do
			part(m, "Course", Vector3.new(9.6, 0.8, 8.6), rcf(run, s, by, 2.1), TOWER_DEEP, SLATE)
		end
		part(m, "Eave", Vector3.new(11.2, 1.4, 10.2), rcf(run, s, 59.9, 2.1), LEDGE, CONCRETE)  -- 59.2..60.6
		pyramid(m, run, s, 60.6, 2.1, 11.2, 15, ROOF, SP)
		part(m, "Finial", Vector3.new(1.8, 1.8, 1.8), rcf(run, s, 75.8, 2.1), GOLD, SP, BALL)
		pennant(m, run, s, 76.4, 2.1, 5)
	end
	-- бойница бартизаны лежит на её теле, а не на стене: сдвиг по z
	local function bartizanSlit(m, run, s)
		part(m, "Surround", Vector3.new(3.2, 7.6, 0.8), rcf(run, s, 47, 6.4), QUOIN, SLATE)
		part(m, "Slit", Vector3.new(1.1, 5.0, 0.5), rcf(run, s, 47, 6.9), DARK, SP)
	end

	----------------------------------------------------------------
	-- Стена целиком
	----------------------------------------------------------------
	local PITCH = 12.5
	local function dressWall(m, run, s0, s1, bays, rng, gateAt)
		local len = s1 - s0
		local mid = (s0 + s1) / 2
		-- подложка до макушки бруса (стена 45 + верхний брус до 49)
		part(m, "Backing", Vector3.new(len, 49.6, 0.6), rcf(run, mid, 24.8, 0.3), BACK, SLATE)
		-- талус: откос у подножия, высокая грань к стене, скат наружу
		part(m, "Talus", Vector3.new(len, 3.8, 3.6), rcf(run, mid, 1.9, 1.8, CFrame.Angles(0, math.pi, 0)), TOWER_DEEP, SLATE, WEDGE)
		masonry(m, run, s0, s1, ROWS, rng)
		-- карниз на консолях, парапет
		part(m, "Ledge", Vector3.new(len, 1.8, 5.4), rcf(run, mid, 44.3, 2.7), LEDGE, CONCRETE)     -- 43.4..45.2
		part(m, "Parapet", Vector3.new(len, 5.2, 2.8), rcf(run, mid, 47.8, 1.4), MERLON, SLATE)   -- 45.2..50.4
		part(m, "ParapetLine", Vector3.new(len, 0.6, 3.0), rcf(run, mid, 45.5, 1.5), CAPSTONE, SLATE)
		-- бартизаны по границам пролётов
		local bart = {}
		for k = 1, bays - 1 do
			local s = s0 + len * k / bays
			bart[#bart + 1] = s
			bartizan(m, run, s)
			bartizanSlit(m, run, s)
		end
		local function nearBart(s, r)
			for _, b in ipairs(bart) do if math.abs(b - s) < r then return true end end
			return false
		end
		-- зубцы и консоли под карнизом (консоли между зубцами)
		local s = s0 + PITCH / 2
		while s < s1 - 3 do
			if not nearBart(s, 8.4) then
				merlon(m, run, s, 50.4, 6.4, 6.0, 10.8, -2.6)
			end
			local sc = s + PITCH / 2
			if sc < s1 - 2 and not nearBart(sc, 6.2) then
				corbel(m, run, sc, 42.0, 2.6, 2.8, 4.8)
			end
			s += PITCH
		end
		-- в каждом пролёте: бойницы, факелы, знамя
		for k = 0, bays - 1 do
			local b0 = s0 + len * k / bays
			local bw = len / bays
			local function at(f) return b0 + bw * f end
			slit(m, run, at(0.16), 30.2, true)
			slit(m, run, at(0.84), 30.2, true)
			torch(m, run, at(0.30), 19)
			torch(m, run, at(0.70), 19)
			banner(m, run, at(0.5), 41.5)
			shield(m, run, at(0.40), 36)
			shield(m, run, at(0.60), 36)
		end
		-- у проёма коридора: квоины по кромке, фонарь и флагшток
		if gateAt then
			local edge = gateAt   -- s кромки проёма
			local dir = (edge > mid) and -1 or 1    -- внутрь отрезка
			for k = 0, 8 do
				local big = (k % 2 == 0)
				local w, d = big and 3.8 or 3.0, big and 3.6 or 3.0
				part(m, "Quoin", Vector3.new(w, 5.0, d), rcf(run, edge + dir * w / 2, 2.6 + k * 5.5, d / 2), big and QUOIN or QUOIN2, SLATE)
			end
			lantern(m, run, edge + dir * 6.5, 37, GLOW)
			pennant(m, run, edge + dir * 1.6, 50.4, -2.6, 9, dir < 0)
		end
	end

	----------------------------------------------------------------
	-- Угловая башня
	----------------------------------------------------------------
	local T = 36                 -- сторона
	local SHIFT = 5              -- сдвиг центра внутрь базы от угла стен
	local BODY_TOP = 70
	local function tower(root, name, cx, cz, ix, iz, rng)
		local m = Instance.new("Model"); m.Name = name; m.Parent = root
		local tx, tz = cx + ix * SHIFT, cz + iz * SHIFT
		local body = part(m, "Body", Vector3.new(T, BODY_TOP + 3, T), CFrame.new(tx, (BODY_TOP - 3) / 2, tz), TOWER, SLATE, { CanCollide = true, CastShadow = true })
		-- цоколь и пояс выступают дальше кладки (2.4), иначе прячутся за ней
		part(m, "Plinth", Vector3.new(T + 7, 4.2, T + 7), CFrame.new(tx, 2.1, tz), TOWER_DEEP, SLATE)
		part(m, "Band", Vector3.new(T + 6, 1.8, T + 6), CFrame.new(tx, 33, tz), LEDGE, CONCRETE)
		part(m, "Band", Vector3.new(T + 6, 1.8, T + 6), CFrame.new(tx, 54.4, tz), LEDGE, CONCRETE)
		-- четыре грани: рама каждой (u × Y = n)
		local h = T / 2
		local faces = {
			{ run = makeRun(Vector3.new(tx + h, 0, tz + h), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), T), nx = 1, nz = 0 },
			{ run = makeRun(Vector3.new(tx - h, 0, tz - h), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), T), nx = -1, nz = 0 },
			{ run = makeRun(Vector3.new(tx - h, 0, tz + h), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), T), nx = 0, nz = 1 },
			{ run = makeRun(Vector3.new(tx + h, 0, tz - h), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), T), nx = 0, nz = -1 },
		}
		-- видимый отрезок грани: точки внутри базы (за плоскостями обеих стен)
		local function visible(run)
			local a, b
			for s = 0, T, 0.5 do
				local p = run.origin + run.u * s
				if (p.X - cx) * ix > 0.01 and (p.Z - cz) * iz > 0.01 then
					a = a or s
					b = s
				end
			end
			return a, b
		end
		for _, f in ipairs(faces) do
			local inner = (f.nx == ix and f.nx ~= 0) or (f.nz == iz and f.nz ~= 0)
			local run = f.run
			if inner then
				local a, b = visible(run)
				if a then
					-- кладка с запасом за плоскость стены, детали — только на видимой полосе
					local ma, mb = math.max(0, a - 2), math.min(T, b + 0.5)
					-- подложка не выше кладки: восемь рядов до 68.5, кольцо на 70
					part(m, "Backing", Vector3.new(mb - ma, 69, 0.6), rcf(run, (ma + mb) / 2, 34.5, 0.3), BACK, SLATE)
					masonry(m, run, ma, mb, { rows = 8, step = 8.6, row0 = 4.4, h = 7.8, len = { 8, 14 }, gap = 1.0, mat = SLATE, thick = 2.4, tones = STONE }, rng)
					local sc = (a + b) / 2
					-- знамя по центру, бойницы и факелы по бокам
					banner(m, run, sc, 48)
					slit(m, run, sc - 5.4, 25, false)
					slit(m, run, sc + 5.4, 25, false)
					torch(m, run, sc - 5.8, 14)
					torch(m, run, sc + 5.8, 14)
					-- дверь на грани, что смотрит вдоль стены по Z
					if f.nz ~= 0 then
						part(m, "Jamb", Vector3.new(1.6, 12.4, 1.6), rcf(run, sc - 3.8, 6.2, 0.8), QUOIN, SLATE)
						part(m, "Jamb", Vector3.new(1.6, 12.4, 1.6), rcf(run, sc + 3.8, 6.2, 0.8), QUOIN, SLATE)
						part(m, "Door", Vector3.new(6.0, 8.6, 1.0), rcf(run, sc, 4.3, 0.5), WOOD, WP)
						part(m, "Arch", Vector3.new(1.0, 6.0, 6.0), rcf(run, sc, 8.6, 0.5, FACE), WOOD, WP, CYL)
						part(m, "Strap", Vector3.new(6.4, 0.6, 0.3), rcf(run, sc, 3.0, 1.1), IRON, METAL)
						part(m, "Strap", Vector3.new(6.4, 0.6, 0.3), rcf(run, sc, 6.2, 1.1), IRON, METAL)
						part(m, "Knocker", Vector3.new(0.9, 0.9, 0.9), rcf(run, sc + 1.8, 4.6, 1.2), GOLD, SP, BALL)
					end
				end
			end
			-- машикули: консоли под кольцом по всем четырём сторонам
			for s = 2.6, T - 2, 5.4 do
				corbel(m, run, s, BODY_TOP - 1.4, 2.6, 2.8, 3.0)
			end
		end
		-- квоины по ребру, что смотрит внутрь базы
		for k = 0, 11 do
			local big = (k % 2 == 0)
			local w = big and 4.6 or 3.8
			part(m, "Quoin", Vector3.new(w, 5.2, w), CFrame.new(tx + ix * h, 2.6 + k * 5.5, tz + iz * h), big and QUOIN or QUOIN2, SLATE)
		end
		-- кольцо машикулей, парапет, зубцы
		local R = T + 6.4   -- кольцо шире тела
		part(m, "Ring", Vector3.new(R, 2.0, R), CFrame.new(tx, BODY_TOP + 1.0, tz), LEDGE, CONCRETE)          -- 70..72
		local pw, ph = 3.0, 5.6
		local ptop = BODY_TOP + 2.0 + ph                                                                       -- 77.6
		part(m, "Parapet", Vector3.new(R, ph, pw), CFrame.new(tx, BODY_TOP + 2.0 + ph / 2, tz + R / 2 - pw / 2), MERLON, SLATE)
		part(m, "Parapet", Vector3.new(R, ph, pw), CFrame.new(tx, BODY_TOP + 2.0 + ph / 2, tz - R / 2 + pw / 2), MERLON, SLATE)
		part(m, "Parapet", Vector3.new(pw, ph, R - 2 * pw), CFrame.new(tx + R / 2 - pw / 2, BODY_TOP + 2.0 + ph / 2, tz), MERLON, SLATE)
		part(m, "Parapet", Vector3.new(pw, ph, R - 2 * pw), CFrame.new(tx - R / 2 + pw / 2, BODY_TOP + 2.0 + ph / 2, tz), MERLON, SLATE)
		-- зубцы по кольцу: у каждой грани своя рама, зубец сидит на парапете
		local crown = {
			makeRun(Vector3.new(tx + R / 2, 0, tz + R / 2), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), R),
			makeRun(Vector3.new(tx - R / 2, 0, tz - R / 2), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), R),
			makeRun(Vector3.new(tx - R / 2, 0, tz + R / 2), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), R),
			makeRun(Vector3.new(tx + R / 2, 0, tz - R / 2), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), R),
		}
		for _, run in ipairs(crown) do
			for k = 0, 4 do
				local s = R * (k + 0.5) / 5
				merlon(m, run, s, ptop, 4.6, 4.6, pw + 0.6, -pw / 2)
			end
		end
		-- барабан и шпиль
		local drumTop = BODY_TOP + 2.0 + 7.0
		part(m, "Drum", Vector3.new(T - 6, 7.0, T - 6), CFrame.new(tx, BODY_TOP + 2.0 + 3.5, tz), TOWER_DEEP, SLATE)
		part(m, "DrumCap", Vector3.new(T - 4, 1.2, T - 4), CFrame.new(tx, drumTop + 0.6, tz), LEDGE, CONCRETE)
		local worldRun = makeRun(Vector3.new(tx, 0, tz), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), 0)
		local SPIRE_H = 34
		pyramid(m, worldRun, 0, drumTop + 1.2, 0, T - 4, SPIRE_H, ROOF, SP)
		-- рёбра шпиля по четырём хребтам: тонкие бруски от угла к вершине
		local apex = drumTop + 1.2 + SPIRE_H
		local base = (T - 4) / 2
		for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
			local from = Vector3.new(tx + q[1] * base, drumTop + 1.2, tz + q[2] * base)
			local to = Vector3.new(tx, apex, tz)
			local mid = (from + to) / 2
			part(m, "Hip", Vector3.new(0.9, 0.9, (to - from).Magnitude + 0.6), CFrame.lookAt(mid, to), ROOF_EDGE, SP)
		end
		part(m, "Finial", Vector3.new(2.6, 2.6, 2.6), CFrame.new(tx, apex + 0.6, tz), GOLD, SP, BALL)
		pennant(m, worldRun, 0, apex + 1.2, 0, 8)
		return m
	end

	----------------------------------------------------------------
	-- Сборка
	----------------------------------------------------------------
	CHS:SetWaypoint("base fortress before")
	local old = Scenery:FindFirstChild("0_base"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "0_base"; root.Parent = Scenery
	local walls = Instance.new("Model"); walls.Name = "base_fortress"; walls.Parent = root

	local TRIM = 22   -- башня накрывает стену на 23 от угла (T/2 + SHIFT)
	local RUNS = {
		{ name = "west",    run = makeRun(Vector3.new(-300, 0, 716), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), 671),  s0 = TRIM, s1 = 671 - TRIM, bays = 6 },
		{ name = "east",    run = makeRun(Vector3.new(300, 0, 45),   Vector3.new(0, 0, 1),  Vector3.new(-1, 0, 0), 671), s0 = TRIM, s1 = 671 - TRIM, bays = 6 },
		{ name = "north",   run = makeRun(Vector3.new(-300, 0, 45),  Vector3.new(1, 0, 0),  Vector3.new(0, 0, 1), 600),  s0 = TRIM, s1 = 600 - TRIM, bays = 5 },
		{ name = "south_e", run = makeRun(Vector3.new(300, 0, 716),  Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), 239), s0 = TRIM, s1 = 239, bays = 2, gate = 239 },
		{ name = "south_w", run = makeRun(Vector3.new(-61, 0, 716),  Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), 239), s0 = 0, s1 = 239 - TRIM, bays = 2, gate = 0 },
	}
	local report = {}
	for i, r in ipairs(RUNS) do
		local before = count
		local rng = Random.new(500 + i)
		dressWall(walls, r.run, r.s0, r.s1, r.bays, rng, r.gate)
		report[#report + 1] = ("%s %d"):format(r.name, count - before)
	end
	local TOWERS = {
		{ "tower_NW", -300, 45, 1, 1 }, { "tower_NE", 300, 45, -1, 1 },
		{ "tower_SW", -300, 716, 1, -1 }, { "tower_SE", 300, 716, -1, -1 },
	}
	for i, t in ipairs(TOWERS) do
		local before = count
		tower(root, t[1], t[2], t[3], t[4], t[5], Random.new(900 + i))
		report[#report + 1] = ("%s %d"):format(t[1], count - before)
	end
	CHS:SetWaypoint("base fortress after")
	return ("деталей %d: %s"):format(count, table.concat(report, ", "))
end
