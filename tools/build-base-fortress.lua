--!nocheck
-- КРЕПОСТЬ НА СТЕНАХ БАЗЫ: одежда на все четыре стены (Map.Walls, Z < 720)
-- и четыре квадратные угловые башни со шпилями. Владелец выбрал вариант B
-- с площадки Testbed.BASE_WALLS («крепость») и попросил «больше деталей,
-- поработать над шпилями, на каждом углу территории квадратную башню,
-- которая обозначает край — четыре башни».
--
-- ВТОРОЙ ПРОХОД — НЕСИММЕТРИЧНАЯ КРЕПОСТЬ (сентябрь 2026). Владелец:
-- «сделать не такой симметричной, чтобы была более интересной: в одном
-- месте что-то добавить, потом в другом». Первая версия была регулярной:
-- одинаковые пролёты, бартизаны с равным шагом, четыре одинаковые башни.
-- Теперь ВСЁ, что стоит на стенах, задано явно таблицей EVENTS — позиция
-- s вдоль каждой стены, — и разложено по ощущению, не по сетке: замок,
-- который достраивали веками. Стиль тот же: светлый камень, синие шпили,
-- золото, знамёна цвета контура огородов.
--
-- «События» (где что стоит — в EVENTS ниже, здесь замысел):
--   ЮГ (порог)   — НАДВРАТНАЯ БАШНЯ: две башенки разной высоты по бокам
--                  проёма (западная выше, восточная с открытым фонарём),
--                  арка из клиньев-вуссуаров над проёмом, галерея с зубцами,
--                  большой герб, ПОДНЯТАЯ порткулиса (решётка — декор,
--                  проход не перекрыт), фонари с настоящим светом;
--   ВОСТОК       — КРУГЛЫЙ ДОНЖОН с колокольней и синим луковичным куполом,
--                  выше всех башен; тройка малых бартизан у площади;
--                  обрушенный зубец с гнездом птицы и плющ у переднего угла;
--                  две хоругви разной длины;
--   ЗАПАД        — ЛЕСТНИЦА-МАРШ на парапет; за ней ШРАМ КЛАДКИ — обвал,
--                  заложенный тёмным мелким камнем, деревянные леса,
--                  стремянки, бочки и куча камня; дальше дозорный
--                  БАЛКОН-КОНСОЛЬ с навесом и лестницей; плющ;
--   СЕВЕР (зад)  — ЧАСОВНЯ-ЭРКЕР с витражом (неоновая мозаика) и звонницей
--                  на парапете; плющ у угловой башни; хоругвь;
--   бартизаны    — группами (1 · 2 · 1 · 1, 1 · 1 · 3, 2 · 1 · 1, 1 · 2),
--                  двух размеров: высокие на пилястре и малые висячие,
--                  на одних консолях;
--   башни        — все четыре разные: NW обычная, NE с двухъярусным шпилем
--                  (самая высокая из угловых), SE с плющом по граням,
--                  SW ниже шпилем, но с дозорной башенкой на углу парапета;
--   знамёна, щиты, факелы, бойницы — не на каждом пролёте, где положено.
--
-- Что было и осталось (всё в Map.Scenery.0_base, старое сносится целиком):
--   стены — талус у подножия, пять рядов светлого камня, карниз на консолях,
--     парапет и зубцы с двускатными шапками, бойницы в обойме, факелы,
--     знамёна с гербом, щиты, между пролётами бартизаны — башенки
--     с бойницей, синим шпилем, золотым навершием и вымпелом; у проёма —
--     квоины по кромке;
--   башни — квадрат 36×36 на каждом углу, сдвинут на пять студов внутрь
--     базы, тело до Y 70 (ТВЁРДОЕ — это стена), цоколь, кладка и квоины
--     на двух гранях, что смотрят внутрь, два пояса, бойницы, факелы,
--     знамя, дверь, машикули, парапет с зубцами, барабан и синий шпиль.
--   Тёмной подложки за кладкой больше нет (владелец: мерцает и лагает).
--
-- ТВЁРДОСТЬ. Ничто новое не твёрдое, кроме тела донжона: сервер
-- (Masonry.luau) при старте делает твёрдыми в 0_base детали по имени —
-- Block, Talus, Pier, PierCap, Quoin, Plinth, Door, Jamb, Arch. Поэтому
-- леса, стремянки, лестница-марш, балкон, порткулиса, арка и башенки
-- надвратной башни носят ДРУГИЕ имена: на стены игрок не залезает, и любой
-- выступ ниже 36 обязан быть проходимым — иначе это лестница за карту.
-- Ничего не выступает внутрь базы дальше 10 (тело донжона — 7, его знамя — 10).
--
-- МАСШТАБ. Всё ниже написано в ИСХОДНЫХ единицах (стена 45, база X ±300,
-- Z 45..716), а карта ужата ×0.8: в конце вся папка 0_base масштабируется
-- к началу координат на Map.Scale через временную модель-обёртку — ровно
-- так ужимали карту. Дальность ламп ScaleTo не трогает — ставится после.
--
-- Рама: у каждой стены свой отрезок `run` (origin, u вдоль стены, n внутрь
-- базы), деталь ставится `rcf(run, s, y, z)` — s вдоль стены, z от лица
-- внутрь. Направление u выбрано так, что u × Y = n — тогда
-- CFrame.fromMatrix(pos, u, Y, n) правая. Пирамида — четыре
-- CornerWedgePart по квадрантам с поворотами 0 / 90 / 180 / −90 (вершина
-- у CornerWedgePart в углу +X −Z; промерено лучами). WedgePart: высокая
-- грань на +Z, скат к −Z; Angles(0, π, 0) — высокая грань к стене, скат
-- наружу (талус, шапки); Angles(π, 0, 0) — плоскость сверху, высокая
-- грань к стене (консоль-кронштейн). Треугольник ЛИЦОМ к зрителю (остриё
-- решётки, хвост хоругви, стрельчатое окно) — два клина, у которых
-- плоскость треугольника положена в плоскость стены (`tri`): клин,
-- поставленный «как есть», к зрителю ребром и читается прямоугольником.
--
-- Запуск: одним файлом в src/shared/BaseFortressTool.luau, в консоли (Edit):
--   local c = game.ReplicatedStorage.Shared.BaseFortressTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
-- из песочницы MCP — loadstring(Source)() (строителю нужен только workspace).
-- После — файл удалить. Перестраивать после любой правки самих стен.
return function()
	local CHS = game:GetService("ChangeHistoryService")
	local Map = workspace.Map
	local Scenery = Map.Scenery
	local SCALE = Map:GetAttribute("Scale") or 1

	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local SP, NE, WP = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.WoodPlanks
	local SLATE, CONCRETE, METAL, FABRIC = Enum.Material.Slate, Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Fabric
	local BALL, CYL, ELL = { Shape = Enum.PartType.Ball }, { Shape = Enum.PartType.Cylinder }, { Mesh = true }
	local WEDGE, CORNER = { Wedge = true }, { Corner = true }

	local STONE = { rgb(178, 174, 166), rgb(164, 160, 152), rgb(190, 186, 178), rgb(152, 148, 140), rgb(172, 168, 160) }
	local PATCH = { rgb(112, 104, 96), rgb(98, 92, 86), rgb(124, 114, 104), rgb(88, 84, 80) }   -- шрам: заложено другим камнем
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
	local WOOD_LIGHT = rgb(132, 96, 58)
	local ROPE = rgb(176, 150, 100)
	local BRONZE = rgb(150, 110, 52)
	local LEAF, LEAF2, VINE = rgb(86, 150, 70), rgb(112, 176, 88), rgb(70, 96, 50)
	local BLOSSOM, BLOSSOM2 = rgb(255, 214, 224), rgb(255, 240, 150)
	local FLAME1, FLAME2 = rgb(255, 160, 40), rgb(255, 230, 120)
	local WARM = rgb(255, 214, 140)
	local DARK = rgb(22, 20, 24)
	local WHITE = rgb(255, 255, 255)
	local RUBBLE = rgb(140, 134, 126)
	local BIRD, BIRD2 = rgb(96, 108, 128), rgb(230, 230, 236)
	local Y = Vector3.yAxis

	local count, lights = 0, 0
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
	-- лампа: дальность в ИСХОДНЫХ единицах, после ScaleTo пересчитывается
	local function lamp(p, color, range, bright)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l:SetAttribute("Range0", range)
		l.Parent = p
		lights += 1
		return l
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
	-- рама грани по её нормали: u = Y × n, тогда u × Y = n и рама правая
	local function faceRun(pos, nrm, len)
		return makeRun(pos, Y:Cross(nrm), nrm, len)
	end
	-- рама на окружности (донжон): u — касательная, n — наружу от центра
	local function ringRun(cx, cz, r, a)
		local t = Vector3.new(math.sin(a), 0, -math.cos(a))
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		return makeRun(Vector3.new(cx, 0, cz) + out * r, t, out, 0)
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

	-- Треугольник лицом к зрителю: основание w на высоте y (центр s),
	-- остриё на y + L (up) или y − L (не up). Два клина, плоскость
	-- треугольника — плоскость стены (u, Y), толщина t по n.
	local TRI_DN_R = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(0, 1, 0))
	local TRI_DN_L = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0))
	local TRI_UP_L = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0, -1, 0))
	local TRI_UP_R = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, -1, 0))
	local function tri(m, name, run, s, y, z, w, L, t, up, color, mat)
		local h = w / 2
		if up then
			part(m, name, Vector3.new(t, h, L), rcf(run, s - h / 2, y + L / 2, z, TRI_UP_L), color, mat, WEDGE)
			part(m, name, Vector3.new(t, h, L), rcf(run, s + h / 2, y + L / 2, z, TRI_UP_R), color, mat, WEDGE)
		else
			part(m, name, Vector3.new(t, h, L), rcf(run, s + h / 2, y - L / 2, z, TRI_DN_R), color, mat, WEDGE)
			part(m, name, Vector3.new(t, h, L), rcf(run, s - h / 2, y - L / 2, z, TRI_DN_L), color, mat, WEDGE)
		end
	end

	-- Ряды блоков по лицу от s0 до s1. skips(row) → список {a, b}, где
	-- в этом ряду камня не класть (донжон, башенки, шрам).
	local function masonry(m, run, s0, s1, o, rng, skips, name, z0)
		for row = 0, o.rows - 1 do
			local y = o.row0 + row * o.step
			-- свободные промежутки ряда: [s0, s1] минус пропуски
			local free = { { s0, s1 } }
			for _, sk in ipairs(skips and skips(row) or {}) do
				local nxt = {}
				for _, f in ipairs(free) do
					if sk[2] <= f[1] or sk[1] >= f[2] then
						nxt[#nxt + 1] = f
					else
						if sk[1] > f[1] then nxt[#nxt + 1] = { f[1], sk[1] } end
						if sk[2] < f[2] then nxt[#nxt + 1] = { sk[2], f[2] } end
					end
				end
				free = nxt
			end
			for _, f in ipairs(free) do
				local s = f[1] + 0.6
				local first = (row % 2 == 1) and rng:NextNumber(o.len[1] * 0.35, o.len[1] * 0.7) or nil
				while s < f[2] - 3 do
					local len = first or rng:NextNumber(o.len[1], o.len[2])
					first = nil
					local e = math.min(s + len, f[2] - 0.6)
					if e - s >= 2.4 then
						part(m, name or "Block", Vector3.new(e - s, o.h, o.thick), rcf(run, (s + e) / 2, y, (z0 or 0) + o.thick / 2), o.tones[rng:NextInteger(1, #o.tones)], o.mat)
					end
					s = e + o.gap
				end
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
	local function banner(m, run, s, y, big, flat)
		local w, h = big and 10 or 8, big and 22 or 18
		local z = flat and 2.4 or 4.8      -- flat: полотнище у самой кладки
		part(m, "Rod", Vector3.new(0.7, 0.7, z + 0.6), rcf(run, s, y, (z + 0.6) / 2), IRON, METAL)
		part(m, "Knob", Vector3.new(1.3, 1.3, 1.3), rcf(run, s, y, z + 0.6), GOLD, SP, BALL)
		part(m, "Banner", Vector3.new(w, h, 0.4), rcf(run, s, y - h / 2 - 0.2, z), GLOW, FABRIC)
		part(m, "Emblem", Vector3.new(0.5, w * 0.6, w * 0.6), rcf(run, s, y - h * 0.36, z + 0.3, FACE), WHITE, SP, CYL)
		part(m, "Emblem", Vector3.new(0.5, w * 0.32, w * 0.32), rcf(run, s, y - h * 0.36, z + 0.5, FACE), GLOW_DEEP, SP, CYL)
		part(m, "Fringe", Vector3.new(w + 0.4, 1.0, 0.6), rcf(run, s, y - h - 0.4, z), GOLD, SP)
	end

	-- Хоругвь: длинное полотнище с парапета, хвост остриём, две золотые
	-- полосы, эмблема. Длины разные — «висят как повесили».
	local function hoard(m, run, s, len)
		local top = 48.6
		part(m, "Rod", Vector3.new(0.7, 0.7, 7.0), rcf(run, s, top + 0.6, 3.5), IRON, METAL)
		part(m, "Knob", Vector3.new(1.4, 1.4, 1.4), rcf(run, s, top + 0.6, 7.0), GOLD, SP, BALL)
		part(m, "Hoard", Vector3.new(4.4, len, 0.35), rcf(run, s, top - len / 2, 6.2), GLOW, FABRIC)
		tri(m, "HoardTail", run, s, top - len, 6.2, 4.4, 4.6, 0.35, false, GLOW, FABRIC)
		part(m, "Stripe", Vector3.new(4.6, 1.2, 0.45), rcf(run, s, top - len * 0.55, 6.2), GOLD, SP)
		part(m, "Stripe", Vector3.new(4.6, 1.2, 0.45), rcf(run, s, top - len * 0.75, 6.2), GOLD, SP)
		part(m, "Emblem", Vector3.new(0.5, 3.0, 3.0), rcf(run, s, top - 4.6, 6.5, FACE), WHITE, SP, CYL)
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

	-- Фонарь: клетка из четырёх прутьев, иначе сплошной короб прячет свет.
	-- lit — настоящая лампа: на всю крепость их четыре — два фонаря надвратной
	-- башни, витраж часовни и колокольня донжона; факелы — неон без ламп
	local function lantern(m, run, s, y, color, lit)
		part(m, "Bracket", Vector3.new(0.6, 0.6, 3.4), rcf(run, s, y, 1.7), IRON, METAL)
		for _, dx in ipairs({ -1, 1 }) do for _, dz in ipairs({ -1, 1 }) do
			part(m, "Bar", Vector3.new(0.35, 3.2, 0.35), rcf(run, s + dx * 1.1, y - 1.3, 3.4 + dz * 1.1), IRON, METAL)
		end end
		local g = part(m, "Glow", Vector3.new(1.7, 2.6, 1.7), rcf(run, s, y - 1.3, 3.4), color, NE)
		if lit then lamp(g, color, 34, 1.4) end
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
	local function corbel(m, run, s, y, w, h, d, color)
		part(m, "Corbel", Vector3.new(w, h, d), rcf(run, s, y, d / 2, CFrame.Angles(math.pi, 0, 0)), color or LEDGE, CONCRETE, WEDGE)
	end

	-- Бартизана двух размеров: высокая стоит на пилястре от земли и трёх
	-- ступенях консолей; малая — ВИСЯЧАЯ, только на ступенях, пилястры нет.
	local BART = {
		tall = { pier = true, w = 9.2, d = 8.2, body = 26, spire = 15, pole = 5, courses = { 38.5, 55 } },
		small = { pier = false, w = 8.0, d = 7.0, body = 18, spire = 11, pole = 4, courses = { 42 } },
	}
	local function bartizan(m, run, s, size)
		local b = BART[size or "tall"]
		if b.pier then
			part(m, "Pier", Vector3.new(6.6, 26, 3.4), rcf(run, s, 13, 1.7), QUOIN2, SLATE)
			part(m, "PierCap", Vector3.new(6.6, 2.4, 5.0), rcf(run, s, 27.2, 2.5, CFrame.Angles(math.pi, 0, 0)), QUOIN, SLATE, WEDGE)
		else
			corbel(m, run, s, 27.4, 5.2, 3.2, 4.0, QUOIN)
		end
		local sw = b.w / 9.2
		part(m, "Step", Vector3.new(7.2 * sw, 1.6, 4.4), rcf(run, s, 29.2, 1.2), LEDGE, CONCRETE)
		part(m, "Step", Vector3.new(8.6 * sw, 1.6, 5.8), rcf(run, s, 30.8, 1.9), LEDGE, CONCRETE)
		part(m, "Step", Vector3.new(10.0 * sw, 1.6, 7.2), rcf(run, s, 32.4, 2.6), LEDGE, CONCRETE)
		local zc = b.d / 2 - 2
		local top = 33.2 + b.body
		part(m, "Body", Vector3.new(b.w, b.body, b.d), rcf(run, s, 33.2 + b.body / 2, zc), TOWER, SLATE)
		for _, by in ipairs(b.courses) do
			part(m, "Course", Vector3.new(b.w + 0.4, 0.8, b.d + 0.4), rcf(run, s, by, zc), TOWER_DEEP, SLATE)
		end
		part(m, "Eave", Vector3.new(b.w + 2, 1.4, b.d + 2), rcf(run, s, top + 0.7, zc), LEDGE, CONCRETE)
		pyramid(m, run, s, top + 1.4, zc, b.w + 2, b.spire, ROOF, SP)
		part(m, "Finial", Vector3.new(1.8, 1.8, 1.8), rcf(run, s, top + 1.4 + b.spire + 0.2, zc), GOLD, SP, BALL)
		pennant(m, run, s, top + 1.4 + b.spire + 0.8, zc, b.pole)
		-- бойница бартизаны лежит на её теле, а не на стене: сдвиг по z
		local sy = 33.2 + b.body * 0.5
		part(m, "Surround", Vector3.new(3.2, math.min(7.6, b.body - 6), 0.8), rcf(run, s, sy, zc + b.d / 2 + 0.2), QUOIN, SLATE)
		part(m, "Slit", Vector3.new(1.1, math.min(5.0, b.body - 8), 0.5), rcf(run, s, sy, zc + b.d / 2 + 0.7), DARK, SP)
	end

	-- Плющ: три лозы из одного корня ломаными вверх, на каждом стыке пара
	-- листьев (плоские эллипсоиды в плоскости стены), кое-где цветок. Одна
	-- лоза читалась бобовым стеблем — плющ это МАССА листвы: три стебля
	-- рядом с перекрывающимися листьями. На стене всё крупнее: лист 3.6–4.4.
	local function ivy(m, run, s, rng, top, z)
		z = z or 2.9
		local function stem(a, b, w)
			local dx, dy = b[1] - a[1], b[2] - a[2]
			local len = math.sqrt(dx * dx + dy * dy)
			part(m, "Vine", Vector3.new(len + 0.4, w, w), rcf(run, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, z, CFrame.Angles(0, 0, math.atan2(dy, dx))), VINE, SP)
		end
		local function leaf(x, y, w, tone, dz)
			part(m, "Leaf", Vector3.new(w, w * 0.72, 0.7), rcf(run, x, y, z + (dz or 0.5), CFrame.Angles(0, 0, rng:NextNumber(-0.9, 0.9))), tone, SP, ELL)
		end
		local lanes = { { 0, 1.0, 0.9 }, { -3.2, 0.78, 0.7 }, { 3.0, 0.86, 0.7 } }   -- сдвиг корня, доля высоты, толщина
		for li, lane in ipairs(lanes) do
			local x0, y, x = s + lane[1], 1.5, s + lane[1]
			local pts = { { x, y } }
			while y < top * lane[2] do
				y += rng:NextNumber(3.4, 4.8)
				x = math.clamp(x + rng:NextNumber(-2.2, 2.2), x0 - 3.5, x0 + 3.5)
				pts[#pts + 1] = { x, y }
			end
			for i = 1, #pts - 1 do
				stem(pts[i], pts[i + 1], lane[3])
				local p = pts[i + 1]
				local side = ((i + li) % 2 == 0) and 1 or -1
				leaf(p[1] + side * 1.7, p[2] - 0.3, rng:NextNumber(3.6, 4.4), ((i + li) % 3 == 0) and LEAF2 or LEAF)
				leaf(p[1] - side * 1.4, p[2] + 0.7, rng:NextNumber(3.0, 3.8), ((i + li) % 3 == 1) and LEAF2 or LEAF, 0.35)
				if (i + li) % 3 == 0 then
					part(m, "Blossom", Vector3.new(1.8, 1.8, 1.8), rcf(run, p[1] + side * 2.4, p[2] + 1.2, z + 1.0), ((i + li) % 2 == 0) and BLOSSOM or BLOSSOM2, SP, BALL)
				end
			end
			-- макушка: веер из трёх листьев
			local t = pts[#pts]
			for k = -1, 1 do
				leaf(t[1] + k * 1.8, t[2] + 1.2 + math.abs(k) * -0.6, 3.4, LEAF2, 0.6)
			end
		end
		-- корневой куст у подножия
		part(m, "Bush", Vector3.new(7.0, 3.6, 3.6), rcf(run, s, 1.8, z + 0.6), LEAF, SP, ELL)
		part(m, "Bush", Vector3.new(4.2, 2.8, 3.0), rcf(run, s + 3.4, 1.4, z + 1.2), LEAF2, SP, ELL)
		part(m, "Bush", Vector3.new(4.0, 2.6, 3.0), rcf(run, s - 3.6, 1.3, z + 1.1), LEAF2, SP, ELL)
	end

	-- Стремянка: две тетивы и перекладины, прислонена от (y0, z0) к (y1, z1)
	local function ladder(m, run, s, y0, z0, y1, z1, w)
		w = w or 3.2
		local dy, dz = y1 - y0, z1 - z0
		local len = math.sqrt(dy * dy + dz * dz)
		local rot = CFrame.Angles(math.atan2(dz, dy), 0, 0)
		local yc, zc = (y0 + y1) / 2, (z0 + z1) / 2
		for _, dx in ipairs({ -1, 1 }) do
			part(m, "Rail", Vector3.new(0.6, len, 0.6), rcf(run, s + dx * w / 2, yc, zc, rot), WOOD, WP)
		end
		local n = math.floor(len / 2.6)
		for k = 1, n do
			local f = (k - 0.5) / n - 0.5
			part(m, "Rung", Vector3.new(w, 0.45, 0.6), rcf(run, s, yc + dy * f, zc + dz * f, rot), WOOD_LIGHT, WP)
		end
	end

	local function barrel(m, run, s, y, z, r)
		r = r or 1.9
		local h = r * 2.6
		part(m, "Barrel", Vector3.new(h, r * 2, r * 2), rcf(run, s, y + h / 2, z, CFrame.Angles(0, 0, math.pi / 2)), WOOD, WP, CYL)
		part(m, "Hoop", Vector3.new(0.5, r * 2 + 0.3, r * 2 + 0.3), rcf(run, s, y + h * 0.25, z, CFrame.Angles(0, 0, math.pi / 2)), IRON, METAL, CYL)
		part(m, "Hoop", Vector3.new(0.5, r * 2 + 0.3, r * 2 + 0.3), rcf(run, s, y + h * 0.75, z, CFrame.Angles(0, 0, math.pi / 2)), IRON, METAL, CYL)
	end

	----------------------------------------------------------------
	-- События на стенах
	----------------------------------------------------------------
	-- Шрам: обвал, заложенный тёмным мелким камнем с рваной кромкой,
	-- леса перед ним, стремянки, бочки, куча камня. Ряды светлого камня
	-- в этом месте пропускает masonry (см. scarRows).
	local function scarRows(ev, rng)
		local rows = {}
		for row = 0, ROWS.rows - 1 do
			rows[row] = { ev.s0 + rng:NextNumber(-5, 5), ev.s1 + rng:NextNumber(-5, 5) }
		end
		return rows
	end
	local function scar(m, run, ev, rows, rng)
		-- тёмная кромка обвала: узкая полоса по контуру, чтобы шов читался
		for row = 0, ROWS.rows - 1 do
			local a, b = rows[row][1], rows[row][2]
			local y = ROWS.row0 + row * ROWS.step
			part(m, "Scar", Vector3.new(b - a + 1.2, ROWS.step, 1.0), rcf(run, (a + b) / 2, y, 0.5), rgb(58, 54, 52), SLATE)
		end
		-- мелкий тёмный камень: шесть рядов пониже, короче, теснее
		local fine = { rows = 8, step = 5.5, row0 = 3.4, h = 5.0, len = { 5, 9 }, gap = 0.6, mat = SLATE, thick = 2.0, tones = PATCH }
		masonry(m, run, ev.s0 - 5, ev.s1 + 5, fine, rng, function(row)
			-- патч кладётся ТОЛЬКО внутри рваной кромки того ряда светлого
			-- камня, на который приходится этот ряд мелкого
			local y = fine.row0 + row * fine.step
			local big = math.clamp(math.floor((y - ROWS.row0 + ROWS.step / 2) / ROWS.step), 0, ROWS.rows - 1)
			local a, b = rows[big][1], rows[big][2]
			return { { -1e9, a }, { b, 1e9 } }
		end, "Block", 0.3)
		-- леса: стойки в два ряда, ригели, настил, раскосы
		local s0, s1 = ev.s0 + 2, ev.s1 - 2
		local platY = 27.0
		for _, s in ipairs({ s0, (s0 + s1) / 2, s1 }) do
			part(m, "Pole", Vector3.new(0.9, platY + 6, 0.9), rcf(run, s, (platY + 6) / 2, 4.2), WOOD_DARK, WP)
			part(m, "Pole", Vector3.new(0.9, platY + 6, 0.9), rcf(run, s, (platY + 6) / 2, 9.2), WOOD_DARK, WP)
			part(m, "Ledger", Vector3.new(0.7, 0.7, 6.4), rcf(run, s, platY - 0.6, 6.7), WOOD, WP)
			part(m, "Ledger", Vector3.new(0.7, 0.7, 6.4), rcf(run, s, 13, 6.7), WOOD, WP)
		end
		for _, z in ipairs({ 4.2, 9.2 }) do
			part(m, "Ledger", Vector3.new(s1 - s0 + 1.2, 0.7, 0.7), rcf(run, (s0 + s1) / 2, platY - 0.6, z), WOOD, WP)
			part(m, "Ledger", Vector3.new(s1 - s0 + 1.2, 0.7, 0.7), rcf(run, (s0 + s1) / 2, 13, z), WOOD, WP)
		end
		local n = math.floor((s1 - s0) / 3.4)
		for k = 0, n - 1 do
			local s = s0 + 1.7 + k * 3.4
			part(m, "Plank", Vector3.new(3.0, 0.5, 6.2), rcf(run, s, platY, 6.7), (k % 2 == 0) and WOOD_LIGHT or WOOD, WP)
		end
		-- раскосы в плоскости лесов (наружный ряд стоек)
		local half = (s1 - s0) / 2
		local diag = math.sqrt(half * half + (platY - 14) ^ 2)
		local ang = math.atan2(platY - 14, half)
		part(m, "Brace", Vector3.new(diag, 0.6, 0.6), rcf(run, s0 + half / 2, (platY + 13) / 2, 9.4, CFrame.Angles(0, 0, ang)), WOOD, WP)
		part(m, "Brace", Vector3.new(diag, 0.6, 0.6), rcf(run, s1 - half / 2, (platY + 13) / 2, 9.4, CFrame.Angles(0, 0, -ang)), WOOD, WP)
		-- стремянка с земли на настил и с настила к парапету
		ladder(m, run, s1 - 7, 0.5, 9.5, platY + 0.4, 9.2)
		ladder(m, run, s0 + 8, platY + 0.5, 7.6, 46.0, 2.4, 2.8)
		-- бочки и куча камня у подножия
		barrel(m, run, s1 + 6.0, 0, 6.0)
		barrel(m, run, s1 + 10.4, 0, 5.2, 1.7)
		barrel(m, run, s1 + 8.0, 4.9, 5.6, 1.7)
		for _ = 1, 7 do
			local sx, sz = rng:NextNumber(-4, 4), rng:NextNumber(3, 8)
			local sz2 = rng:NextNumber(2.2, 3.6)
			part(m, "Rubble", Vector3.new(sz2 * 1.3, sz2 * 0.8, sz2), rcf(run, s0 - 6 + sx, sz2 * 0.35, sz, CFrame.Angles(0, rng:NextNumber(0, 3), 0)), PATCH[rng:NextInteger(1, #PATCH)], SLATE)
		end
		-- канат с блоком на верхнем ригеле
		part(m, "Rope", Vector3.new(0.3, platY - 4, 0.3), rcf(run, (s0 + s1) / 2 + 4, (platY - 4) / 2 + 2, 9.6), ROPE, FABRIC)
		part(m, "Bucket", Vector3.new(2.2, 2.0, 2.2), rcf(run, (s0 + s1) / 2 + 4, 3.0, 8.8, CFrame.Angles(0, 0, math.pi / 2)), IRON, METAL, CYL)
	end

	-- Лестница-марш на парапет: ступени сплошной массой у стены, перила
	-- с балясинами, площадка наверху. Проходима: на стены не залезают.
	local function stair(m, run, ev)
		local s0, s1 = ev.s0, ev.s1
		local topY = 45.2
		local n = 24
		local tread = (s1 - s0) / n
		local rise = topY / n
		-- масса лестницы одним тоном (чередование тонов читалось вертикальными
		-- полосами), сверху на каждой ступени светлая накладка-проступь
		for k = 0, n - 1 do
			local h = rise * (k + 1)
			part(m, "Stair", Vector3.new(tread + 0.05, h, 5.6), rcf(run, s0 + tread * (k + 0.5), h / 2, 2.8), QUOIN2, SLATE)
			part(m, "Tread", Vector3.new(tread + 0.3, 0.5, 5.9), rcf(run, s0 + tread * (k + 0.5), h + 0.2, 2.95), CAPSTONE, SLATE)
		end
		-- перила: наклонный брус и балясины
		local len = math.sqrt((s1 - s0) ^ 2 + topY ^ 2)
		local ang = math.atan2(topY, s1 - s0)
		part(m, "Handrail", Vector3.new(len, 0.9, 0.9), rcf(run, (s0 + s1) / 2, topY / 2 + 4.2, 5.3, CFrame.Angles(0, 0, ang)), QUOIN, SLATE)
		for k = 1, 7 do
			local f = k / 8
			part(m, "Baluster", Vector3.new(0.8, 4.0, 0.8), rcf(run, s0 + (s1 - s0) * f, topY * f + 2.0, 5.3), QUOIN2, SLATE)
		end
		-- площадка и столб с фонарём наверху
		part(m, "Landing", Vector3.new(8, 1.2, 7.0), rcf(run, s1 + 4, topY + 0.6, 3.5), LEDGE, CONCRETE)
		part(m, "Newel", Vector3.new(1.4, 6.0, 1.4), rcf(run, s1 + 7.4, topY + 4.2, 6.4), QUOIN, SLATE)
		part(m, "Finial", Vector3.new(1.8, 1.8, 1.8), rcf(run, s1 + 7.4, topY + 7.8, 6.4), GOLD, SP, BALL)
	end

	-- Дозорный балкон-консоль: две консоли, настил, столбы, перила, навес
	-- одним скатом от стены, дверь в стене за ним, стремянка сбоку, фонарь.
	local function balcony(m, run, ev)
		local s = ev.s
		local deckY, W, D = 30.0, 18, 8.4
		for _, ds in ipairs({ -6.5, 0, 6.5 }) do
			part(m, "Bracket", Vector3.new(2.6, 6.0, D - 0.6), rcf(run, s + ds, deckY - 3.6, (D - 0.6) / 2, CFrame.Angles(math.pi, 0, 0)), WOOD_DARK, WP, WEDGE)
		end
		for k = 0, 5 do
			part(m, "Deck", Vector3.new(2.8, 0.9, D), rcf(run, s - 7.5 + k * 3, deckY, D / 2), (k % 2 == 0) and WOOD or WOOD_LIGHT, WP)
		end
		part(m, "Beam", Vector3.new(W + 0.4, 1.0, 1.0), rcf(run, s, deckY - 0.9, D - 0.5), WOOD_DARK, WP)
		-- столбы и перила
		local roofY = 41.5
		for _, ds in ipairs({ -W / 2 + 0.6, W / 2 - 0.6 }) do
			part(m, "Post", Vector3.new(1.0, roofY - deckY, 1.0), rcf(run, s + ds, (roofY + deckY) / 2, D - 0.6), WOOD_DARK, WP)
			part(m, "Rail", Vector3.new(0.6, 0.6, D - 1), rcf(run, s + ds, deckY + 3.6, (D - 1) / 2), WOOD, WP)
		end
		part(m, "Rail", Vector3.new(W, 0.6, 0.6), rcf(run, s, deckY + 3.6, D - 0.6), WOOD, WP)
		for k = 1, 6 do
			part(m, "Baluster", Vector3.new(0.5, 3.4, 0.5), rcf(run, s - W / 2 + k * W / 7, deckY + 2.0, D - 0.6), WOOD_LIGHT, WP)
		end
		-- навес одним скатом: у стены выше, к краю ниже; на карниз не заходит
		local slope = math.atan2(2.6, D + 1)
		part(m, "Canopy", Vector3.new(W + 2, 0.6, D + 1.4), rcf(run, s, roofY + 1.0, (D + 1) / 2, CFrame.Angles(slope, 0, 0)), ROOF, SP)
		part(m, "CanopyEdge", Vector3.new(W + 2.4, 0.9, 0.9), rcf(run, s, roofY - 0.4, D + 0.9), ROOF_EDGE, SP)
		-- дверь в стене за балконом
		part(m, "Doorway", Vector3.new(5.2, 9.0, 1.0), rcf(run, s, deckY + 5.0, 2.6), DARK, SP)
		part(m, "Shutter", Vector3.new(2.3, 8.6, 0.7), rcf(run, s - 2.7, deckY + 4.8, 3.2, CFrame.Angles(0, -0.5, 0)), WOOD, WP)
		part(m, "Shutter", Vector3.new(2.3, 8.6, 0.7), rcf(run, s + 2.7, deckY + 4.8, 3.2, CFrame.Angles(0, 0.5, 0)), WOOD, WP)
		-- стремянка сбоку с земли на настил и фонарь под навесом
		ladder(m, run, s + W / 2 + 2.4, 0.5, 9.0, deckY + 0.6, 6.4, 2.8)
		lantern(m, run, s + W / 2 - 3, roofY - 2.4, WARM, false)
		part(m, "Chain", Vector3.new(0.3, 2.0, 0.3), rcf(run, s + W / 2 - 3, roofY - 0.9, 3.4), IRON, METAL)
		-- бочка на настиле
		barrel(m, run, s - W / 2 + 2.6, deckY + 0.45, D - 2.6, 1.5)
	end

	-- Обрушенный зубец: пенёк, отвалившаяся шапка на парапете, гнездо
	-- с яйцами и птица; под ним на земле обломки. Рядом кладёт плющ dressWall.
	local function ruin(m, run, s)
		part(m, "Stump", Vector3.new(6.4, 2.6, 10.8), rcf(run, s, 51.7, -2.6), MERLON, SLATE)
		part(m, "Stump", Vector3.new(3.0, 2.2, 10.8), rcf(run, s - 1.7, 54.0, -2.6, CFrame.Angles(0, 0, 0.18)), MERLON, SLATE)
		part(m, "Fallen", Vector3.new(4.2, 1.8, 3.4), rcf(run, s + 6.2, 51.3, 1.6, CFrame.Angles(0.3, 0.6, 0.2)), CAPSTONE, SLATE)
		-- гнездо: кольцо веток
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			part(m, "Twig", Vector3.new(3.2, 0.5, 0.5), rcf(run, s + 1.4 + math.cos(a) * 2.4, 54.0, -2.4 + math.sin(a) * 2.2, CFrame.Angles(0, -a, 0.15)), WOOD_LIGHT, WP)
		end
		part(m, "Nest", Vector3.new(5.6, 1.6, 5.2), rcf(run, s + 1.4, 53.4, -2.4), WOOD, WP, ELL)
		for k = 0, 2 do
			part(m, "Egg", Vector3.new(1.2, 1.4, 1.2), rcf(run, s + 1.4 + (k - 1) * 1.0, 54.4, -2.4 + (k % 2) * 0.7), BIRD2, SP, ELL)
		end
		-- сколы на пеньке — рваная кромка
		part(m, "Stump", Vector3.new(1.8, 1.6, 2.2), rcf(run, s + 2.6, 53.6, 1.4, CFrame.Angles(0.3, 0.4, 0.2)), MERLON, SLATE)
		part(m, "Stump", Vector3.new(2.2, 1.2, 1.8), rcf(run, s - 2.4, 53.2, 1.8, CFrame.Angles(0.2, -0.5, 0.3)), MERLON, SLATE)
		-- птица на кромке гнезда, лицом в базу: тело, голова, клюв, хвост
		local bs, by, bz = s - 1.6, 55.4, 0.6
		part(m, "Bird", Vector3.new(2.6, 1.8, 1.6), rcf(run, bs, by, bz), BIRD, SP, ELL)
		part(m, "Bird", Vector3.new(1.3, 1.3, 1.3), rcf(run, bs + 1.3, by + 1.1, bz), BIRD, SP, BALL)
		part(m, "Beak", Vector3.new(0.9, 0.5, 0.5), rcf(run, bs + 2.2, by + 1.0, bz), GOLD, SP)
		part(m, "Tail", Vector3.new(1.4, 0.4, 1.0), rcf(run, bs - 1.7, by + 0.5, bz, CFrame.Angles(0, 0, 0.5)), BIRD, SP)
		-- обломки внизу у стены
		for k = 1, 4 do
			local w = 2.2 + k * 0.5
			part(m, "Rubble", Vector3.new(w * 1.3, w * 0.7, w), rcf(run, s + (k - 2.5) * 3.2, w * 0.3, 4.2 + (k % 2) * 2.4, CFrame.Angles(0, k * 0.9, 0)), RUBBLE, SLATE)
		end
	end

	-- Часовня-эркер на задней стене: три консоли, тело, пилястры,
	-- стрельчатое окно с витражом из неоновой мозаики и каменными
	-- средниками, двускатная крыша, а на парапете над ней — звонница:
	-- две стойки, перекладина, колокол, шпиль с навершием. Витраж
	-- светится по-настоящему — одна из четырёх ламп крепости.
	local function chapel(m, run, ev)
		local s = ev.s
		local W, D = 22, 9.0
		local y0, y1 = 12.0, 34.0
		for _, ds in ipairs({ -7.5, 0, 7.5 }) do
			part(m, "ChapelCorbel", Vector3.new(3.4, 6.0, D - 0.4), rcf(run, s + ds, y0 - 3.4, (D - 0.4) / 2, CFrame.Angles(math.pi, 0, 0)), LEDGE, CONCRETE, WEDGE)
		end
		part(m, "Chapel", Vector3.new(W, y1 - y0, D), rcf(run, s, (y0 + y1) / 2, D / 2), TOWER, SLATE)
		part(m, "Sill", Vector3.new(W + 1.6, 1.4, D + 0.8), rcf(run, s, y0 + 0.7, D / 2), LEDGE, CONCRETE)
		part(m, "Cornice", Vector3.new(W + 1.6, 1.2, D + 0.8), rcf(run, s, y1 - 0.6, D / 2), LEDGE, CONCRETE)
		for _, ds in ipairs({ -W / 2 + 1.2, W / 2 - 1.2 }) do
			part(m, "Pilaster", Vector3.new(2.4, y1 - y0, 0.9), rcf(run, s + ds, (y0 + y1) / 2, D + 0.45), QUOIN, SLATE)
			part(m, "Pilaster", Vector3.new(0.9, y1 - y0, D), rcf(run, s + ds * (W / 2 + 0.45) / (W / 2 - 1.2), (y0 + y1) / 2, D / 2), QUOIN, SLATE)
		end
		-- окно: тёмная ниша, рама, стрельчатый верх, витраж
		local wy0, wy1, ww = y0 + 3.4, y1 - 7.6, 10.0
		local wc = (wy0 + wy1) / 2
		part(m, "Reveal", Vector3.new(ww, wy1 - wy0, 0.6), rcf(run, s, wc, D + 0.2), DARK, SP)
		tri(m, "Reveal", run, s, wy1, D + 0.2, ww, 4.4, 0.6, true, DARK, SP)
		part(m, "Frame", Vector3.new(1.2, wy1 - wy0 + 0.6, 1.0), rcf(run, s - ww / 2 - 0.4, wc, D + 0.3), QUOIN, SLATE)
		part(m, "Frame", Vector3.new(1.2, wy1 - wy0 + 0.6, 1.0), rcf(run, s + ww / 2 + 0.4, wc, D + 0.3), QUOIN, SLATE)
		part(m, "Frame", Vector3.new(ww + 2.4, 1.2, 1.2), rcf(run, s, wy0 - 0.5, D + 0.3), QUOIN, SLATE)
		-- стрельчатый архивольт: две наклонные балки к острию
		local ah = 4.4 + 0.8
		local al = math.sqrt((ww / 2 + 0.8) ^ 2 + ah * ah)
		local aa = math.atan2(ah, ww / 2 + 0.8)
		part(m, "Frame", Vector3.new(al, 1.2, 1.0), rcf(run, s - (ww / 2 + 0.8) / 2, wy1 + ah / 2, D + 0.3, CFrame.Angles(0, 0, aa)), QUOIN, SLATE)
		part(m, "Frame", Vector3.new(al, 1.2, 1.0), rcf(run, s + (ww / 2 + 0.8) / 2, wy1 + ah / 2, D + 0.3, CFrame.Angles(0, 0, -aa)), QUOIN, SLATE)
		-- мозаика: 4 колонки × 6 рядов, цвета по кругу, острие — два стекла
		local GLASS = { rgb(60, 120, 230), rgb(230, 70, 70), rgb(255, 200, 70), rgb(70, 190, 110), rgb(170, 90, 220), rgb(80, 210, 230) }
		local cols, rows = 4, 6
		local tw, th = ww / cols, (wy1 - wy0) / rows
		local g = 0
		for r = 0, rows - 1 do
			for c = 0, cols - 1 do
				g += 1
				local glass = part(m, "Glass", Vector3.new(tw - 0.3, th - 0.3, 0.45), rcf(run, s - ww / 2 + tw * (c + 0.5), wy0 + th * (r + 0.5), D + 0.55), GLASS[(g + r) % #GLASS + 1], NE)
				if r == 2 and c == 1 then lamp(glass, WARM, 40, 1.2) end
			end
		end
		part(m, "Glass", Vector3.new(ww * 0.4, 2.4, 0.45), rcf(run, s, wy1 + 1.3, D + 0.55), GLASS[3], NE)
		part(m, "Glass", Vector3.new(0.5, 1.6, 1.6), rcf(run, s, wy1 + 3.0, D + 0.55, FACE), GLASS[1], NE, CYL)
		-- средники: два вертикальных, один горизонтальный
		for c = 1, cols - 1 do
			if c ~= 2 then
				part(m, "Mullion", Vector3.new(0.5, wy1 - wy0, 0.6), rcf(run, s - ww / 2 + tw * c, wc, D + 0.5), QUOIN2, SLATE)
			end
		end
		part(m, "Mullion", Vector3.new(0.7, wy1 - wy0 + 4, 0.7), rcf(run, s, wc + 2, D + 0.5), QUOIN2, SLATE)
		part(m, "Mullion", Vector3.new(ww, 0.5, 0.6), rcf(run, s, wy0 + th * 3, D + 0.5), QUOIN2, SLATE)
		-- крыша двускатная, конёк вдоль n (от стены наружу)
		local rh, rw = 6.0, W / 2 + 1.2
		part(m, "ChapelRoof", Vector3.new(D + 1.6, rh, rw), rcf(run, s - rw / 2, y1 + rh / 2, (D + 1.6) / 2 - 0.8, CFrame.Angles(0, math.pi / 2, 0)), ROOF, SP, WEDGE)
		part(m, "ChapelRoof", Vector3.new(D + 1.6, rh, rw), rcf(run, s + rw / 2, y1 + rh / 2, (D + 1.6) / 2 - 0.8, CFrame.Angles(0, -math.pi / 2, 0)), ROOF, SP, WEDGE)
		part(m, "Ridge", Vector3.new(1.0, 1.0, D + 1.6), rcf(run, s, y1 + rh, (D + 1.6) / 2 - 0.8), ROOF_EDGE, SP)
		-- звонница на парапете
		local by0 = 50.4
		for _, ds in ipairs({ -3.6, 3.6 }) do
			part(m, "Belfry", Vector3.new(2.0, 11, 2.0), rcf(run, s + ds, by0 + 5.5, 0), QUOIN, SLATE)
		end
		part(m, "Belfry", Vector3.new(9.6, 2.0, 2.6), rcf(run, s, by0 + 12, 0), QUOIN, SLATE)
		part(m, "Belfry", Vector3.new(10.4, 1.2, 3.2), rcf(run, s, by0 + 13.6, 0), LEDGE, CONCRETE)
		pyramid(m, run, s, by0 + 14.2, 0, 8.0, 7.0, ROOF, SP)
		part(m, "Finial", Vector3.new(1.8, 1.8, 1.8), rcf(run, s, by0 + 21.6, 0), GOLD, SP, BALL)
		part(m, "Yoke", Vector3.new(6.4, 0.9, 0.9), rcf(run, s, by0 + 10.4, 0), WOOD_DARK, WP)
		part(m, "Bell", Vector3.new(3.8, 4.4, 3.8), rcf(run, s, by0 + 7.6, 0), BRONZE, METAL, ELL)
		part(m, "BellRim", Vector3.new(1.0, 4.4, 4.4), rcf(run, s, by0 + 5.6, 0, CFrame.Angles(0, 0, math.pi / 2)), BRONZE, METAL, CYL)
		part(m, "Clapper", Vector3.new(1.0, 1.0, 1.0), rcf(run, s, by0 + 4.8, 0), IRON, METAL, BALL)
	end

	----------------------------------------------------------------
	-- Стена целиком по своему набору событий
	----------------------------------------------------------------
	local PITCH = 12.5
	local function dressWall(m, run, s0, s1, ev, rng)
		local len = s1 - s0
		local mid = (s0 + s1) / 2
		-- талус: откос у подножия, высокая грань к стене, скат наружу
		part(m, "Talus", Vector3.new(len, 3.8, 3.6), rcf(run, mid, 1.9, 1.8, CFrame.Angles(0, math.pi, 0)), TOWER_DEEP, SLATE, WEDGE)
		-- шрам считается до кладки: у неё пропуск по его рваной кромке
		local rows = ev.scar and scarRows(ev.scar, rng)
		local skipM = ev.skipMasonry or {}
		masonry(m, run, s0, s1, ROWS, rng, function(row)
			local list = {}
			for _, sk in ipairs(skipM) do list[#list + 1] = sk end
			if rows then list[#list + 1] = rows[row] end
			-- за телом часовни (ряды 1..3) камня не видно
			if ev.chapel and row >= 1 and row <= 3 then list[#list + 1] = { ev.chapel.s - 11, ev.chapel.s + 11 } end
			return list
		end)
		if rows then scar(m, run, ev.scar, rows, rng) end
		-- карниз на консолях, парапет
		part(m, "Ledge", Vector3.new(len, 1.8, 5.4), rcf(run, mid, 44.3, 2.7), LEDGE, CONCRETE)     -- 43.4..45.2
		part(m, "Parapet", Vector3.new(len, 5.2, 2.8), rcf(run, mid, 47.8, 1.4), MERLON, SLATE)   -- 45.2..50.4
		part(m, "ParapetLine", Vector3.new(len, 0.6, 3.0), rcf(run, mid, 45.5, 1.5), CAPSTONE, SLATE)
		-- бартизаны — где сказано
		local bart = {}
		for _, b in ipairs(ev.bartizans or {}) do
			bart[#bart + 1] = b[1]
			bartizan(m, run, b[1], b[2])
		end
		local function nearBart(s, r)
			for _, b in ipairs(bart) do if math.abs(b - s) < r then return true end end
			return false
		end
		local function inSkip(s, list)
			for _, sk in ipairs(list or {}) do if s > sk[1] and s < sk[2] then return true end end
			return false
		end
		-- зубцы и консоли под карнизом (консоли между зубцами)
		local s = s0 + PITCH / 2
		while s < s1 - 3 do
			if not nearBart(s, 8.4) and not inSkip(s, ev.skipTop) then
				if ev.ruin and math.abs(s - ev.ruin) < PITCH / 2 then
					ruin(m, run, s)
				else
					merlon(m, run, s, 50.4, 6.4, 6.0, 10.8, -2.6)
				end
			end
			local sc = s + PITCH / 2
			if sc < s1 - 2 and not nearBart(sc, 6.2) and not inSkip(sc, ev.skipTop) then
				corbel(m, run, sc, 42.0, 2.6, 2.8, 4.8)
			end
			s += PITCH
		end
		-- убранство по списку
		for _, x in ipairs(ev.slits or {}) do slit(m, run, x, 30.2, true) end
		for _, x in ipairs(ev.torches or {}) do torch(m, run, x, 19) end
		for _, x in ipairs(ev.banners or {}) do banner(m, run, x, 41.5) end
		for _, x in ipairs(ev.bigBanners or {}) do banner(m, run, x, 42.5, true) end
		for _, x in ipairs(ev.shields or {}) do shield(m, run, x, 36) end
		for _, h in ipairs(ev.hoards or {}) do hoard(m, run, h[1], h[2]) end
		for i, v in ipairs(ev.ivy or {}) do ivy(m, run, v[1], Random.new(7000 + i + #ev.ivy * 13 + math.floor(v[1])), v[2] or 40) end
		if ev.stair then stair(m, run, ev.stair) end
		if ev.balcony then balcony(m, run, ev.balcony) end
		if ev.chapel then chapel(m, run, ev.chapel) end
	end

	----------------------------------------------------------------
	-- Надвратная башня: две башенки разной высоты по кромкам проёма,
	-- арка из вуссуаров, галерея с зубцами и гербом, поднятая порткулиса.
	-- Всё в мировой раме передней стены: s = −X, n = −Z (в базу).
	----------------------------------------------------------------
	local GATE_HALF = 64.5     -- кромка проёма по косякам стены (±51.6 после ужатия)
	local TUR = 13             -- сторона башенки
	local TUR_Z = 3.5          -- насколько выступает в базу (кладка стены — 2.4)
	local function gatehouse(m, rng)
		local run = makeRun(Vector3.new(0, 0, 716), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), 0)
		local function turret(sc, topY, style)
			local zc = TUR_Z - TUR / 2
			part(m, "Turret", Vector3.new(TUR, topY + 3, TUR), rcf(run, sc, (topY - 3) / 2, zc), TOWER, SLATE)
			part(m, "Skirt", Vector3.new(TUR + 2.4, 4.2, TUR + 2.4), rcf(run, sc, 2.1, zc), TOWER_DEEP, SLATE)
			for _, by in ipairs({ 24, 44 }) do
				part(m, "Course", Vector3.new(TUR + 1.2, 1.2, TUR + 1.2), rcf(run, sc, by, zc), LEDGE, CONCRETE)
			end
			-- кладка на видимой грани (лицом в базу) и квоины по кромке у проёма
			local face = makeRun(run.origin + run.u * (sc - TUR / 2) + run.n * TUR_Z, run.u, run.n, TUR)
			masonry(m, face, 0, TUR, { rows = 5, step = 8.6, row0 = 4.4, h = 7.8, len = { 5, 9 }, gap = 0.9, mat = SLATE, thick = 1.6, tones = STONE }, rng)
			local gateSide = (sc > 0) and -1 or 1    -- у западной башенки проём по −s
			for k = 0, 8 do
				local big = (k % 2 == 0)
				local w, d = big and 3.8 or 3.0, big and 3.4 or 2.8
				part(m, "TurretQuoin", Vector3.new(w, 5.0, d), rcf(run, sc + gateSide * (TUR / 2 - w / 2), 2.6 + k * 5.5, TUR_Z + d / 2 - 0.2), big and QUOIN or QUOIN2, SLATE)
			end
			slit(m, face, TUR / 2, 30.2, false)
			lantern(m, face, TUR / 2 + gateSide * -3.8, 15, GLOW, true)
			-- машикули, парапет, зубцы по кругу башенки
			local R = TUR + 3.0
			local top = topY
			local centre = rcf(run, sc, 0, zc).Position
			for _, q in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local nrm = run.u * q[1] + run.n * q[2]
				local fr = faceRun(centre + nrm * (TUR / 2), nrm, TUR)
				for cs = -4.6, 4.6, 4.6 do corbel(m, fr, cs, top - 1.2, 2.4, 2.4, 2.4) end
			end
			part(m, "Ring", Vector3.new(R, 1.6, R), rcf(run, sc, top + 0.8, zc), LEDGE, CONCRETE)
			if style == "spire" then
				part(m, "Parapet", Vector3.new(R, 3.0, R), rcf(run, sc, top + 3.1, zc), MERLON, SLATE)
				for _, q in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
					local nrm = run.u * q[1] + run.n * q[2]
					local fr = faceRun(centre + nrm * (R / 2), nrm, R)
					for cs = -5.4, 5.4, 5.4 do merlon(m, fr, cs, top + 4.6, 3.4, 3.4, 3.4, -1.5) end
				end
				part(m, "Drum", Vector3.new(TUR - 2, 3.0, TUR - 2), rcf(run, sc, top + 6.1, zc), TOWER_DEEP, SLATE)
				pyramid(m, run, sc, top + 7.6, zc, TUR, 15, ROOF, SP)
				part(m, "Finial", Vector3.new(2.0, 2.0, 2.0), rcf(run, sc, top + 23.2, zc), GOLD, SP, BALL)
				pennant(m, run, sc, top + 24.0, zc, 7, sc < 0)
			else
				-- открытый фонарь: четыре стойки, шатёр пониже, колпак
				for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
					part(m, "Post", Vector3.new(1.6, 7.0, 1.6), rcf(run, sc + q[1] * (TUR / 2 - 1.4), top + 5.1, zc + q[2] * (TUR / 2 - 1.4)), QUOIN, SLATE)
				end
				part(m, "Rail", Vector3.new(TUR + 0.6, 1.4, TUR + 0.6), rcf(run, sc, top + 2.3, zc), MERLON, SLATE)
				part(m, "Cap", Vector3.new(TUR + 1.6, 1.4, TUR + 1.6), rcf(run, sc, top + 9.3, zc), LEDGE, CONCRETE)
				pyramid(m, run, sc, top + 10.0, zc, TUR + 1.6, 9, ROOF, SP)
				part(m, "Finial", Vector3.new(1.8, 1.8, 1.8), rcf(run, sc, top + 19.4, zc), GOLD, SP, BALL)
				-- в фонаре — жаровня: чаша и огонь, видно с аллеи ночью
				part(m, "Brazier", Vector3.new(3.6, 1.4, 3.6), rcf(run, sc, top + 3.5, zc, CFrame.Angles(0, 0, math.pi / 2)), IRON, METAL, CYL)
				part(m, "Flame", Vector3.new(3.0, 4.2, 3.0), rcf(run, sc, top + 6.0, zc), FLAME1, NE, ELL)
				part(m, "Flame", Vector3.new(1.6, 2.4, 1.6), rcf(run, sc, top + 7.6, zc), FLAME2, NE, ELL)
			end
		end
		local tc = GATE_HALF + TUR / 2
		turret(tc, 66, "spire")       -- западная (s = −X > 0 → X < 0): выше, со шпилем
		turret(-tc, 56, "lantern")    -- восточная: ниже, с открытым фонарём
		-- арка над проёмом: пологий сегмент из тринадцати вуссуаров
		local rise, half = 8, GATE_HALF
		local Rr = (half * half + rise * rise) / (2 * rise)
		local cy = 46 - Rr
		local amax = math.asin(half / Rr)
		local nV = 13
		local depth = 11.5
		local zc = TUR_Z - depth / 2
		for k = 0, nV - 1 do
			local a = -amax + (k + 0.5) / nV * 2 * amax
			local sx, sy = Rr * math.sin(a), cy + Rr * math.cos(a)
			part(m, "Voussoir", Vector3.new(2 * amax * (Rr + 3) / nV - 0.4, 6.4, depth), rcf(run, sx, sy, zc, CFrame.Angles(0, 0, -a)), (k % 2 == 0) and QUOIN or QUOIN2, SLATE)
		end
		part(m, "Keystone", Vector3.new(4.6, 8.0, depth + 1.0), rcf(run, 0, 46.4, zc), CAPSTONE, SLATE)
		-- тимпан и галерея над аркой
		part(m, "Spandrel", Vector3.new(2 * half + 1, 15, depth - 3), rcf(run, 0, 48.5, zc - 1.5), TOWER, SLATE)
		part(m, "Gallery", Vector3.new(2 * half + 2, 1.6, depth), rcf(run, 0, 56.8, zc), LEDGE, CONCRETE)
		part(m, "GalleryParapet", Vector3.new(2 * half + 2, 4.6, 2.6), rcf(run, 0, 59.9, TUR_Z - 1.3), MERLON, SLATE)
		part(m, "GalleryLine", Vector3.new(2 * half + 2, 0.6, 3.0), rcf(run, 0, 57.9, TUR_Z - 1.5), CAPSTONE, SLATE)
		local gs = -half + 8
		while gs < half - 4 do
			if math.abs(gs) > 9 then merlon(m, run, gs, 62.2, 5.6, 5.2, 8.0, TUR_Z - 4.0) end
			gs += 12.2
		end
		-- большой герб по центру: щит, золотая кайма, поле, серебряная
		-- перевязь и три золотых круга
		local gy = 50.5
		part(m, "Crest", Vector3.new(15.0, 17.0, 0.9), rcf(run, 0, gy, TUR_Z + 0.4), GOLD, SP)
		tri(m, "Crest", run, 0, gy - 8.5, TUR_Z + 0.4, 15.0, 5.0, 0.9, false, GOLD, SP)
		part(m, "CrestField", Vector3.new(13.0, 15.0, 0.9), rcf(run, 0, gy, TUR_Z + 0.9), GLOW, SP)
		tri(m, "CrestField", run, 0, gy - 7.5, TUR_Z + 0.9, 13.0, 4.2, 0.9, false, GLOW, SP)
		part(m, "Bend", Vector3.new(19.0, 2.6, 0.6), rcf(run, 0, gy, TUR_Z + 1.5, CFrame.Angles(0, 0, 0.72)), WHITE, SP)
		for _, q in ipairs({ { -4.2, 4.6 }, { 4.2, -4.6 }, { 0, -8.4 } }) do
			part(m, "Roundel", Vector3.new(0.6, 3.2, 3.2), rcf(run, q[1], gy + q[2] * 0.8, TUR_Z + 1.6, FACE), GOLD, SP, CYL)
		end
		-- флагшток с большим знаменем над гербом
		part(m, "Pole", Vector3.new(0.6, 14, 0.6), rcf(run, 0, 62.2 + 7, TUR_Z - 4), IRON, METAL)
		part(m, "Finial", Vector3.new(1.6, 1.6, 1.6), rcf(run, 0, 76.6, TUR_Z - 4), GOLD, SP, BALL)
		part(m, "Flag", Vector3.new(0.3, 5.0, 8.0), rcf(run, 4.2, 73.5, TUR_Z - 4, CFrame.Angles(0, -math.pi / 2, 0)), GLOW, FABRIC, WEDGE)
		-- ПОДНЯТАЯ порткулиса: решётка висит под аркой, низ на 27 — выше
		-- любой головы; всё проходимо, проём не сужен
		local pY0, pY1 = 27, 40
		local pz = TUR_Z - depth + 3.0
		local bs = -half + 5
		while bs <= half - 4.9 do
			part(m, "Grate", Vector3.new(0.9, pY1 - pY0, 0.9), rcf(run, bs, (pY0 + pY1) / 2, pz), IRON, METAL)
			tri(m, "GrateTip", run, bs, pY0, pz, 1.6, 2.6, 0.9, false, IRON, METAL)
			bs += 6.0
		end
		for _, gy2 in ipairs({ pY0 + 2.5, (pY0 + pY1) / 2, pY1 - 2 }) do
			part(m, "Grate", Vector3.new(2 * half - 6, 0.9, 0.9), rcf(run, 0, gy2, pz), IRON, METAL)
		end
	end

	----------------------------------------------------------------
	-- Донжон: круглая башня на восточной стене, выше угловых. Тело
	-- (ТВЁРДОЕ) — цилиндр, центр на 6 в стене: в базу выступает 7, и знамя
	-- на его лице укладывается в те же 10, что и всё на стенах.
	-- Юбка, два пояса, на грани к базе знамя, бойницы, факелы и дверь,
	-- кольцо машикулей на консолях, парапет-барабан с зубцами по кругу,
	-- колокольня на шести столбах с колоколом, луковичный купол, навершие
	-- и самый длинный вымпел.
	----------------------------------------------------------------
	local DON_R, DON_IN = 13, 6     -- тело выступает 7, знамя на нём — до 10
	local function donjon(root, cx, cz, inward, rng)
		local m = Instance.new("Model"); m.Name = "donjon"; m.Parent = root
		local tx, tz = cx - inward * DON_IN, cz
		local BODY = 76
		local VERT = CFrame.Angles(0, 0, math.pi / 2)
		part(m, "Body", Vector3.new(BODY + 3, DON_R * 2, DON_R * 2), CFrame.new(tx, (BODY - 3) / 2, tz) * VERT, TOWER, SLATE, { Shape = Enum.PartType.Cylinder, CanCollide = true, CastShadow = true })
		part(m, "Skirt", Vector3.new(4.2, DON_R * 2 + 3, DON_R * 2 + 3), CFrame.new(tx, 2.1, tz) * VERT, TOWER_DEEP, SLATE, CYL)
		for _, by in ipairs({ 33, 56 }) do
			part(m, "Band", Vector3.new(1.8, DON_R * 2 + 3, DON_R * 2 + 3), CFrame.new(tx, by, tz) * VERT, LEDGE, CONCRETE, CYL)
		end
		-- кладка по видимой дуге: короткие блоки по касательным
		local a0 = math.atan2(0, inward)    -- направление в базу
		for row = 0, 7 do
			local y = 4.4 + row * 8.6
			local off = (row % 2 == 0) and 0 or 0.5
			for k = -2, 2 do
				local a = a0 + (k + off) * 0.4
				if math.abs(k + off) < 2.3 then
					local fr = ringRun(tx, tz, DON_R, a)
					part(m, "Block", Vector3.new(4.8, 7.8, 2.0), rcf(fr, 0, y, 1.0), STONE[rng:NextInteger(1, #STONE)], SLATE)
				end
			end
		end
		-- убранство лица: знамя плоское, факелы по бокам дуги — всё, что
		-- на донжоне, укладывается в те же 10 от лица стены, что и на стенах
		local face = ringRun(tx, tz, DON_R, a0)
		banner(m, face, 0, 52, true, true)
		slit(m, ringRun(tx, tz, DON_R, a0 - 0.5), 0, 40, false)
		slit(m, ringRun(tx, tz, DON_R, a0 + 0.5), 0, 40, false)
		slit(m, ringRun(tx, tz, DON_R, a0 - 0.42), 0, 22, false)
		slit(m, ringRun(tx, tz, DON_R, a0 + 0.42), 0, 22, false)
		torch(m, ringRun(tx, tz, DON_R, a0 - 0.72), 0, 14)
		torch(m, ringRun(tx, tz, DON_R, a0 + 0.72), 0, 14)
		-- дверь у подножия с аркой и полосами
		part(m, "Jamb", Vector3.new(1.6, 11.0, 1.6), rcf(face, -3.6, 5.5, 1.0), QUOIN, SLATE)
		part(m, "Jamb", Vector3.new(1.6, 11.0, 1.6), rcf(face, 3.6, 5.5, 1.0), QUOIN, SLATE)
		part(m, "Door", Vector3.new(5.6, 8.0, 1.0), rcf(face, 0, 4.0, 0.9), WOOD, WP)
		part(m, "Arch", Vector3.new(1.0, 5.6, 5.6), rcf(face, 0, 8.0, 0.9, FACE), WOOD, WP, CYL)
		part(m, "Strap", Vector3.new(6.0, 0.6, 0.3), rcf(face, 0, 2.8, 1.5), IRON, METAL)
		part(m, "Strap", Vector3.new(6.0, 0.6, 0.3), rcf(face, 0, 5.8, 1.5), IRON, METAL)
		part(m, "Knocker", Vector3.new(0.9, 0.9, 0.9), rcf(face, 1.7, 4.4, 1.6), GOLD, SP, BALL)
		-- машикули, кольцо, парапет-барабан, зубцы по кругу
		local RING = DON_R + 3.6
		for k = 0, 13 do
			local a = k / 14 * math.pi * 2
			corbel(m, ringRun(tx, tz, DON_R, a), 0, BODY - 1.4, 2.6, 2.8, 3.4)
		end
		part(m, "Ring", Vector3.new(2.0, RING * 2, RING * 2), CFrame.new(tx, BODY + 1.0, tz) * VERT, LEDGE, CONCRETE, CYL)
		part(m, "Parapet", Vector3.new(5.0, RING * 2, RING * 2), CFrame.new(tx, BODY + 4.5, tz) * VERT, MERLON, SLATE, CYL)
		part(m, "ParapetLine", Vector3.new(0.6, RING * 2 + 0.4, RING * 2 + 0.4), CFrame.new(tx, BODY + 2.3, tz) * VERT, CAPSTONE, SLATE, CYL)
		local ptop = BODY + 7.0
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			merlon(m, ringRun(tx, tz, RING, a), 0, ptop, 3.8, 4.0, 3.2, -1.6)
		end
		-- колокольня: шесть столбов, архитрав-диск, барабан
		local BELF = ptop
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2 + 0.3
			local fr = ringRun(tx, tz, DON_R - 2.6, a)
			part(m, "Pillar", Vector3.new(2.2, 12, 2.2), rcf(fr, 0, BELF + 6, 0), QUOIN, SLATE)
		end
		part(m, "Architrave", Vector3.new(2.4, DON_R * 2 - 0.8, DON_R * 2 - 0.8), CFrame.new(tx, BELF + 13.2, tz) * VERT, LEDGE, CONCRETE, CYL)
		part(m, "Drum", Vector3.new(5.0, 20, 20), CFrame.new(tx, BELF + 16.9, tz) * VERT, TOWER_DEEP, SLATE, CYL)
		part(m, "DrumCap", Vector3.new(1.2, 22, 22), CFrame.new(tx, BELF + 19.6, tz) * VERT, LEDGE, CONCRETE, CYL)
		-- колокол под архитравом
		local by = BELF + 9
		part(m, "Yoke", Vector3.new(8.0, 1.0, 1.0), CFrame.new(tx, by + 2.8, tz), WOOD_DARK, WP)
		part(m, "Bell", Vector3.new(5.6, 6.4, 5.6), CFrame.new(tx, by, tz), BRONZE, METAL, ELL)
		part(m, "BellRim", Vector3.new(1.3, 6.6, 6.6), CFrame.new(tx, by - 2.9, tz) * VERT, BRONZE, METAL, CYL)
		part(m, "Clapper", Vector3.new(1.4, 1.4, 1.4), CFrame.new(tx, by - 4.0, tz), IRON, METAL, BALL)
		local glow = part(m, "BelfryGlow", Vector3.new(2.0, 2.0, 2.0), CFrame.new(tx, by + 4.6, tz), WARM, NE, BALL)
		lamp(glow, WARM, 46, 0.9)
		-- луковичный купол: полный эллипсоид из барабана, шея, шар, шест
		local onionC = BELF + 20.2 + 12.5
		part(m, "Onion", Vector3.new(24, 27, 24), CFrame.new(tx, onionC, tz), ROOF, SP, ELL)
		part(m, "OnionBand", Vector3.new(1.4, 24.6, 24.6), CFrame.new(tx, onionC - 1.0, tz) * VERT, ROOF_EDGE, SP, CYL)
		part(m, "Neck", Vector3.new(4.0, 4.6, 4.6), CFrame.new(tx, onionC + 13.5, tz) * VERT, GOLD, SP, CYL)
		part(m, "Finial", Vector3.new(3.4, 3.4, 3.4), CFrame.new(tx, onionC + 16.6, tz), GOLD, SP, BALL)
		local wr = makeRun(Vector3.new(tx, 0, tz), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), 0)
		pennant(m, wr, 0, onionC + 18.0, 0, 11)
		part(m, "Flag", Vector3.new(0.25, 3.4, 6.0), rcf(wr, 3.2, onionC + 18.0 + 6.2, 0, CFrame.Angles(0, -math.pi / 2, 0)), GLOW, FABRIC, WEDGE)
		return m
	end

	----------------------------------------------------------------
	-- Угловая башня; variant: spire = "single" | "double" | "low",
	-- turret — дозорная башенка на углу парапета, ivy — плющ по граням
	----------------------------------------------------------------
	local T = 36                 -- сторона
	local SHIFT = 5              -- сдвиг центра внутрь базы от угла стен
	local BODY_TOP = 70
	local function tower(root, name, cx, cz, ix, iz, rng, variant)
		variant = variant or {}
		local m = Instance.new("Model"); m.Name = name; m.Parent = root
		local tx, tz = cx + ix * SHIFT, cz + iz * SHIFT
		part(m, "Body", Vector3.new(T, BODY_TOP + 3, T), CFrame.new(tx, (BODY_TOP - 3) / 2, tz), TOWER, SLATE, { CanCollide = true, CastShadow = true })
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
					masonry(m, run, ma, mb, { rows = 8, step = 8.6, row0 = 4.4, h = 7.8, len = { 8, 14 }, gap = 1.0, mat = SLATE, thick = 2.4, tones = STONE }, rng)
					local sc = (a + b) / 2
					-- знамя по центру, бойницы и факелы по бокам
					if variant.ivy then
						-- плющ занимает правую половину грани вместо второй
						-- бойницы и факела; на грани с дверью знамени нет
						slit(m, run, sc - 5.4, 25, false)
						torch(m, run, sc - 5.8, 14)
						if f.nz ~= 0 then
							ivy(m, run, sc + 7.5, Random.new(6100 + math.floor(tx)), 46, 3.0)
						else
							banner(m, run, sc, 48)
							ivy(m, run, sc + 6.8, Random.new(6200 + math.floor(tz)), 40, 3.0)
						end
					else
						banner(m, run, sc, 48)
						slit(m, run, sc - 5.4, 25, false)
						slit(m, run, sc + 5.4, 25, false)
						torch(m, run, sc - 5.8, 14)
						torch(m, run, sc + 5.8, 14)
					end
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
		-- угол парапета, где стоит дозорная башенка (внутренний угол башни)
		local tcx, tcz = tx + ix * (R / 2 - 4.5), tz + iz * (R / 2 - 4.5)
		for _, run in ipairs(crown) do
			for k = 0, 4 do
				local s = R * (k + 0.5) / 5
				local p = run.origin + run.u * s
				if not (variant.turret and math.abs(p.X - tcx) < 6 and math.abs(p.Z - tcz) < 6) then
					merlon(m, run, s, ptop, 4.6, 4.6, pw + 0.6, -pw / 2)
				end
			end
		end
		if variant.turret then
			-- дозорная башенка на внутреннем углу парапета: тело, пояс,
			-- бойница, малый шатёр, вымпел
			local wr = makeRun(Vector3.new(tcx, 0, tcz), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), 0)
			part(m, "Watch", Vector3.new(9, 14, 9), CFrame.new(tcx, BODY_TOP + 2.0 + 7, tcz), TOWER, SLATE)
			part(m, "Course", Vector3.new(9.4, 0.8, 9.4), CFrame.new(tcx, BODY_TOP + 10, tcz), TOWER_DEEP, SLATE)
			part(m, "Eave", Vector3.new(11, 1.4, 11), CFrame.new(tcx, BODY_TOP + 16.7, tcz), LEDGE, CONCRETE)
			pyramid(m, wr, 0, BODY_TOP + 17.4, 0, 11, 12, ROOF, SP)
			part(m, "Finial", Vector3.new(1.8, 1.8, 1.8), CFrame.new(tcx, BODY_TOP + 29.6, tcz), GOLD, SP, BALL)
			pennant(m, wr, 0, BODY_TOP + 30.2, 0, 5)
			local wf = faceRun(Vector3.new(tcx + ix * 4.5, 0, tcz), Vector3.new(ix, 0, 0), 0)
			part(m, "Surround", Vector3.new(3.0, 6.0, 0.8), rcf(wf, 0, BODY_TOP + 9, 0.4), QUOIN, SLATE)
			part(m, "Slit", Vector3.new(1.0, 4.0, 0.5), rcf(wf, 0, BODY_TOP + 9, 0.9), DARK, SP)
		end
		-- барабан и шпиль
		local drumTop = BODY_TOP + 2.0 + 7.0
		part(m, "Drum", Vector3.new(T - 6, 7.0, T - 6), CFrame.new(tx, BODY_TOP + 2.0 + 3.5, tz), TOWER_DEEP, SLATE)
		part(m, "DrumCap", Vector3.new(T - 4, 1.2, T - 4), CFrame.new(tx, drumTop + 0.6, tz), LEDGE, CONCRETE)
		local worldRun = makeRun(Vector3.new(tx, 0, tz), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), 0)
		local SPIRE_H = (variant.spire == "low") and 26 or 34
		local base0 = drumTop + 1.2
		pyramid(m, worldRun, 0, base0, 0, T - 4, SPIRE_H, ROOF, SP)
		local apex = base0 + SPIRE_H
		local function hips(y0, half, top)
			for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
				local from = Vector3.new(tx + q[1] * half, y0, tz + q[2] * half)
				local to = Vector3.new(tx, top, tz)
				local mid = (from + to) / 2
				part(m, "Hip", Vector3.new(0.9, 0.9, (to - from).Magnitude + 0.6), CFrame.lookAt(mid, to), ROOF_EDGE, SP)
			end
		end
		if variant.spire == "double" then
			-- двухъярусный: нижний шатёр входит в квадратный фонарь с окнами,
			-- над ним второй шатёр поменьше — верхушка нижнего спрятана внутри
			local lanY = base0 + SPIRE_H * 0.6
			local lw = 14
			hips(base0, (T - 4) / 2, base0 + SPIRE_H * 0.6 + 0.4)
			part(m, "Lantern", Vector3.new(lw, 7, lw), CFrame.new(tx, lanY + 3.5, tz), TOWER, SLATE)
			part(m, "LanternCap", Vector3.new(lw + 1.6, 1.2, lw + 1.6), CFrame.new(tx, lanY + 7.6, tz), LEDGE, CONCRETE)
			part(m, "LanternBase", Vector3.new(lw + 1.2, 1.0, lw + 1.2), CFrame.new(tx, lanY + 0.5, tz), LEDGE, CONCRETE)
			for _, q in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				part(m, "Slit", Vector3.new(q[1] ~= 0 and 0.5 or 2.4, 4.0, q[2] ~= 0 and 0.5 or 2.4), CFrame.new(tx + q[1] * lw / 2, lanY + 3.5, tz + q[2] * lw / 2), DARK, SP)
			end
			local top2 = lanY + 8.2
			pyramid(m, worldRun, 0, top2, 0, lw + 1.6, 15, ROOF, SP)
			hips(top2, (lw + 1.6) / 2, top2 + 15)
			apex = top2 + 15
		else
			hips(base0, (T - 4) / 2, apex)
		end
		part(m, "Finial", Vector3.new(2.6, 2.6, 2.6), CFrame.new(tx, apex + 0.6, tz), GOLD, SP, BALL)
		pennant(m, worldRun, 0, apex + 1.2, 0, 8)
		if variant.hoard then
			-- длинная хоругвь с кольца машикулей на грань, что смотрит в базу по X
			local fr = faceRun(Vector3.new(tx + ix * R / 2, 0, tz + iz * 2.5), Vector3.new(ix, 0, 0), 0)
			part(m, "Rod", Vector3.new(0.7, 0.7, 6.0), rcf(fr, 0, BODY_TOP + 1.0, 3.0), IRON, METAL)
			part(m, "Knob", Vector3.new(1.4, 1.4, 1.4), rcf(fr, 0, BODY_TOP + 1.0, 6.0), GOLD, SP, BALL)
			part(m, "Hoard", Vector3.new(5.0, 30, 0.35), rcf(fr, 0, BODY_TOP - 15, 5.4), GLOW, FABRIC)
			tri(m, "HoardTail", fr, 0, BODY_TOP - 30, 5.4, 5.0, 5.0, 0.35, false, GLOW, FABRIC)
			part(m, "Stripe", Vector3.new(5.2, 1.3, 0.45), rcf(fr, 0, BODY_TOP - 18, 5.4), GOLD, SP)
			part(m, "Stripe", Vector3.new(5.2, 1.3, 0.45), rcf(fr, 0, BODY_TOP - 24, 5.4), GOLD, SP)
			part(m, "Emblem", Vector3.new(0.5, 3.4, 3.4), rcf(fr, 0, BODY_TOP - 6, 5.7, FACE), WHITE, SP, CYL)
		end
		return m
	end

	----------------------------------------------------------------
	-- ГДЕ ЧТО СТОИТ. s — вдоль стены в исходных единицах.
	--   west:  X −300, s от порога к задней стене: Z = 716 − s
	--   east:  X +300, s от задней стены к порогу: Z = 45 + s
	--   north: Z 45 (задняя), s от западной стены: X = s − 300
	--   south_e / south_w: порог, от углов к проёму (X = 300 − s / −61 − s)
	-- Огороды стоят на |X| 45..237, Z 47..162 / 220..336 / 393..509
	-- (в этих единицах), площадь Z 530..710, спавн (0, 67), доски у порога
	-- на |X| 69..116 — всё, что на земле, положено МИМО них.
	----------------------------------------------------------------
	local EVENTS = {
		west = {
			-- 1 · 2 · 1 · 1: высокая у площади, висячая пара, высокая, малая у зада
			bartizans = { { 92, "tall" }, { 150, "small" }, { 172, "small" }, { 452, "tall" }, { 604, "small" } },
			banners = { 118, 418 },
			bigBanners = { 572 },
			shields = { 132, 484, 508 },
			slits = { 66, 112, 196, 214, 424, 546, 590, 630 },
			torches = { 60, 128, 190, 306, 412, 482, 560, 636 },
			hoards = { { 204, 30 } },
			stair = { s0 = 226, s1 = 300 },      -- Z 490..416, марш вверх к шраму
			scar = { s0 = 318, s1 = 386 },       -- Z 398..330, между рядами огородов
			balcony = { s = 525 },               -- Z 191, между первым и вторым рядом
			ivy = { { 496, 40 } },
		},
		east = {
			-- 1 · 1 · донжон · 3: тройка малых у площади
			bartizans = { { 82, "small" }, { 206, "tall" }, { 468, "small" }, { 490, "small" }, { 512, "small" } },
			banners = { 116, 262, 560 },
			bigBanners = { 400 },
			shields = { 240, 278, 590 },
			slits = { 130, 182, 236, 284, 420, 446, 570, 636 },
			torches = { 50, 110, 170, 260, 300, 380, 440, 545, 630 },
			hoards = { { 150, 34 }, { 426, 22 } },
			donjon = 330,                        -- Z 375, между вторым и третьим рядом
			ruin = 601,                          -- Z 646, у переднего угла
			ivy = { { 616, 44 }, { 588, 30 } },
		},
		north = {
			-- 1 · 1 (пара) · 1 · часовня · 1
			bartizans = { { 105, "small" }, { 165, "small" }, { 240, "tall" }, { 470, "tall" } },
			banners = { 60, 212, 400, 556 },
			shields = { 132, 138, 520 },
			slits = { 82, 140, 270, 384, 432, 500, 540 },
			torches = { 54, 90, 190, 290, 372, 388, 424, 506, 562 },
			hoards = { { 300, 26 } },
			chapel = { s = 328 },                -- X +28, над аллеей, правее спавна
			ivy = { { 40, 42 } },
		},
		-- у порога доски лидеров и сундуки стоят у самой стены на |X| 67..117
		-- и 139..156: всё низкое на стене — мимо них
		south_e = {
			bartizans = { { 128, "tall" } },
			banners = { 70 },
			shields = { 160 },
			slits = { 56, 100, 146 },
			torches = { 44, 92, 138 },
			hoards = { { 176, 24 } },
		},
		south_w = {
			bartizans = { { 62, "small" }, { 150, "small" } },
			banners = { 110 },
			shields = { 190 },
			slits = { 40, 88, 132, 176 },
			torches = { 92, 128, 172 },
		},
	}

	----------------------------------------------------------------
	-- Сборка
	----------------------------------------------------------------
	CHS:SetWaypoint("base fortress before")
	local old = Scenery:FindFirstChild("0_base"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "0_base"; root.Parent = Scenery
	local walls = Instance.new("Model"); walls.Name = "base_fortress"; walls.Parent = root

	local TRIM = 22   -- башня накрывает стену на 23 от угла (T/2 + SHIFT)
	local GATE_S = 300 - GATE_HALF        -- кромка проёма в s южных отрезков
	local RUNS = {
		{ name = "west",    run = makeRun(Vector3.new(-300, 0, 716), Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), 671),  s0 = TRIM, s1 = 671 - TRIM },
		{ name = "east",    run = makeRun(Vector3.new(300, 0, 45),   Vector3.new(0, 0, 1),  Vector3.new(-1, 0, 0), 671), s0 = TRIM, s1 = 671 - TRIM },
		{ name = "north",   run = makeRun(Vector3.new(-300, 0, 45),  Vector3.new(1, 0, 0),  Vector3.new(0, 0, 1), 600),  s0 = TRIM, s1 = 600 - TRIM },
		{ name = "south_e", run = makeRun(Vector3.new(300, 0, 716),  Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), 239), s0 = TRIM, s1 = GATE_S },
		{ name = "south_w", run = makeRun(Vector3.new(-61, 0, 716),  Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), 239), s0 = GATE_HALF - 61, s1 = 239 - TRIM },
	}
	-- пропуски кладки и зубцов под донжон и башенки надвратной башни
	EVENTS.east.skipMasonry = { { EVENTS.east.donjon - 13, EVENTS.east.donjon + 13 } }
	EVENTS.north.skipTop = { { EVENTS.north.chapel.s - 8, EVENTS.north.chapel.s + 8 } }
	EVENTS.east.skipTop = { { EVENTS.east.donjon - 17.5, EVENTS.east.donjon + 17.5 } }
	EVENTS.south_e.skipMasonry = { { GATE_S - TUR, GATE_S + 1 } }
	EVENTS.south_e.skipTop = { { GATE_S - TUR - 1, GATE_S + 1 } }
	EVENTS.south_w.skipMasonry = { { GATE_HALF - 61 - 1, GATE_HALF - 61 + TUR } }
	EVENTS.south_w.skipTop = { { GATE_HALF - 61 - 1, GATE_HALF - 61 + TUR + 1 } }

	local report = {}
	for i, r in ipairs(RUNS) do
		local before = count
		local rng = Random.new(500 + i)
		dressWall(walls, r.run, r.s0, r.s1, EVENTS[r.name], rng)
		report[#report + 1] = ("%s %d"):format(r.name, count - before)
	end
	do
		local before = count
		gatehouse(walls, Random.new(777))
		report[#report + 1] = ("gatehouse %d"):format(count - before)
	end
	do
		local before = count
		donjon(root, 300, 45 + EVENTS.east.donjon, -1, Random.new(888))
		report[#report + 1] = ("donjon %d"):format(count - before)
	end
	local TOWERS = {
		{ "tower_NW", -300, 45, 1, 1, {} },
		{ "tower_NE", 300, 45, -1, 1, { spire = "double" } },
		{ "tower_SW", -300, 716, 1, -1, { spire = "low", turret = true } },
		{ "tower_SE", 300, 716, -1, -1, { ivy = true, hoard = true } },
	}
	for i, t in ipairs(TOWERS) do
		local before = count
		tower(root, t[1], t[2], t[3], t[4], t[5], Random.new(900 + i), t[6])
		report[#report + 1] = ("%s %d"):format(t[1], count - before)
	end

	-- ужатие к нулю на Map.Scale: обёртка-модель с пивотом в начале координат
	if SCALE ~= 1 then
		local wrap = Instance.new("Model"); wrap.Name = "FT_scale"; wrap.Parent = Scenery
		for _, c in ipairs(root:GetChildren()) do c.Parent = wrap end
		wrap.WorldPivot = CFrame.identity
		wrap:ScaleTo(SCALE)
		for _, c in ipairs(wrap:GetChildren()) do c.Parent = root end
		wrap:Destroy()
		for _, l in ipairs(root:GetDescendants()) do
			if l:IsA("PointLight") then l.Range = (l:GetAttribute("Range0") or l.Range) * SCALE end
		end
	end
	CHS:SetWaypoint("base fortress after")
	return ("деталей %d, ламп %d: %s"):format(count, lights, table.concat(report, ", "))
end
