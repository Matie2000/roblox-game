--!nonstrict
-- Shared building blocks for every biome's plant and seed models.
--
-- One language for everything, seeds included: overlapping ellipsoids and
-- tapered tubes, with cubes only where angularity is natural (a crystal's
-- facet, a basalt column). The seeds were pixel-forward for a while (a
-- stepped, blocky silhouette over a smooth core); that was dropped by
-- request — they read as a different game next to the smooth plants — and
-- the pixel helpers (`pixels`, `husk`, the cube-edged `canopy`) are gone
-- with them. All 126 models draw from the smooth toolkit below.
--
-- Each biome module fills a table of builder functions. A builder receives an
-- empty Model and fills it; nothing is parented or positioned here.

local Common = {}

Common.C = Color3.fromRGB
Common.BALL = Enum.PartType.Ball
Common.BLOCK = Enum.PartType.Block
Common.CYL = Enum.PartType.Cylinder

Common.GRASS  = Enum.Material.Grass
Common.WOOD   = Enum.Material.Wood
Common.FABRIC = Enum.Material.Fabric
Common.PEBBLE = Enum.Material.Pebble
Common.SLATE  = Enum.Material.Slate
Common.METAL  = Enum.Material.Metal
Common.GLASS  = Enum.Material.Glass
Common.NEON   = Enum.Material.Neon
Common.SAND   = Enum.Material.Sand

-- Плотность крон. Единица — витрина: столько долек и листьев задумано автором
-- модели. Меньше единицы — то, что растёт на грядке: силуэт тот же, деталей
-- вдвое меньше. Рычаг общий, потому что шесть игроков с полными огородами
-- дают под сотню растений, и в полной детализации это десятки тысяч деталей.
--
-- Ставится перед постройкой и возвращается назад: строители чистые, своего
-- состояния не держат, и забытый рычаг испортил бы следующую модель.
Common.detail = 1

local function dense(n: number, floor: number?): number
	if Common.detail >= 1 then return n end
	return math.max(floor or 2, math.floor(n * Common.detail + 0.5))
end

-- ЛЮБОЕ ЧИСЛО ПОВТОРОВ В УКРАШЕНИИ ПРОПУСКАЕТСЯ ЧЕРЕЗ ЭТО. Рычаг детализации
-- работает ровно настолько, насколько через него проходят счётчики: пока им
-- пользовались четыре функции из тридцати, `detail = 0.5` экономил три
-- процента вместо половины. Строитель, который добавляет двадцать лепестков
-- циклом, обязан взять `Common.many(20, 6)`, а не двадцать.
Common.many = dense

----------------------------------------------------------------
-- Цвет: один подъём на весь проект
----------------------------------------------------------------
-- Игра детская, и палитры, написанные «ботанически честно», на экране
-- выглядят пыльными: лист 70,142,66 рядом с ярко-зелёной травой карты
-- читается сухим. Поднимать шестьсот с лишним констант в восьми файлах
-- руками — это шестьсот шансов промахнуться и ни одного способа откатить.
--
-- Поэтому подъём живёт В ОДНОМ МЕСТЕ, в `Common.part`, через которое
-- проходит КАЖДАЯ деталь всех 126 моделей. Палитры в файлах биомов остаются
-- такими, как их задумал автор модели, — они документируют замысел, — а на
-- экран уходит поднятая версия. Выключается одним нулём.
--
-- ДВЕ РАЗНЫЕ КРИВЫЕ, И ЭТО НЕ ПРИДИРКА. Насыщенность идёт АСИМПТОТОЙ
-- к единице (`s + (1-s)*0.26`): умножение крушило её в чистый тон, и яблоко
-- 206,54,52 выходило 236,3,0 — плоским пятном без единой тени. Чем цвет
-- насыщеннее, тем меньше ему добавляют.
--
-- Яркость идёт ПРОПОРЦИОНАЛЬНО (`v * 1.16`): палитры написаны тройками
-- «основной, тень, блик», и тень обязана остаться темнее основного во
-- столько же раз. Прибавка к яркости вместо умножения подняла бы обсидиан
-- с 28,26,32 до серого — а он чёрный намеренно.
--
-- СЕРОЕ ОСТАЁТСЯ СЕРЫМ. Обсидиан, кварц и базальт написаны почти без
-- насыщенности намеренно; умножать её у них значит выкрасить камень
-- в случайный оттенок, который никто не выбирал.
Common.vivid = 1

local liftCache = {}
local function lift(c: Color3): Color3
	if Common.vivid <= 0 then return c end
	local key = math.floor(c.R * 255 + 0.5) * 65536
		+ math.floor(c.G * 255 + 0.5) * 256
		+ math.floor(c.B * 255 + 0.5)
	local hit = liftCache[key]
	if hit then return hit end
	local h, sat, val = c:ToHSV()
	-- Насыщенность поднимается ПЛАВНО ОТ ПОРОГА, а не рубильником. Кварц
	-- 176,176,182 имеет насыщенность 0.033: рубильник на 0.03 пропускал его
	-- и красил серый камень в сине-фиолетовый, которого никто не выбирал.
	-- Ниже 0.10 не трогаем вовсе, к 0.24 выходим на полную силу — так между
	-- двумя соседними почти-серыми деталями нет ступеньки.
	local k = math.clamp((sat - 0.10) / 0.14, 0, 1)
	-- Яркость поднимается ВСЕГДА, включая серое: у серого нет тона, портить
	-- нечего, а тёмный камень детской игре ни к чему.
	-- Верх яркости ПРИЖАТ к 0.94, а не к единице. Лепестки вишни 238,176,200
	-- при умножении на 1.16 упирались в чистый белый — и блум, который
	-- игнорирует всё тусклое, поджигал полкроны: пересвет читался мерцанием,
	-- а не яркостью. То, что и так белее 0.94, не трогаем.
	local v = val * (1 + 0.16 * Common.vivid)
	if val < 0.94 then v = math.min(0.94, v) else v = val end
	local out = Color3.fromHSV(h,
		sat + (1 - sat) * 0.26 * Common.vivid * k,
		v)
	liftCache[key] = out
	return out
end

-- Кеш держится на значении Common.vivid: сменил рычаг — сбрось таблицу,
-- иначе половина модели останется поднятой по-старому.
function Common.setVivid(v: number)
	Common.vivid = v
	liftCache = {}
end

-- A Part whose Shape is Ball ALWAYS renders a round sphere: the engine takes the
-- smallest axis and throws the other two away. Every flattened petal, leaf,
-- shell and canopy written as a ball therefore collapsed into a small bead.
-- An ellipsoid has to be a Block carrying a SpecialMesh of MeshType Sphere,
-- which does scale on all three axes. Uniform balls stay real balls, since
-- those are cheaper and need no mesh.
-- A true triangular wedge. Stacking blocks of falling height to fake a taper
-- builds a staircase; the engine has a real wedge, so use it. Measured with
-- rays (Sept 2026): the tall edge sits at +Z and the slope runs down towards
-- -Z, with the right angle in the (-Y, +Z) corner. The earlier comment here
-- said the opposite, and one kite builder trusted it.
function Common.wedge(m, size, cf, color, mat)
	local p = Instance.new("WedgePart")
	p.Size, p.CFrame, p.Color = size, cf, lift(color)
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.Parent = m
	return p
end

function Common.part(m, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	local ellipsoid = shape == Enum.PartType.Ball
		and (math.abs(size.X - size.Y) > 0.01 or math.abs(size.X - size.Z) > 0.01)
	p.Shape = ellipsoid and Enum.PartType.Block or shape
	p.Size, p.CFrame, p.Color = size, cf, lift(color)
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if ellipsoid then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = m
	return p
end

-- A tapered stack of cylinders. Segments overlap so no seam opens up.
function Common.trunk(m, x, z, height, r0, r1, lean, colA, colB, mat)
	local segs = 5
	for i = 0, segs - 1 do
		local t = i / segs
		local rr = r0 + (r1 - r0) * t
		Common.part(m, Common.CYL, Vector3.new(height / segs + 0.9, rr * 2, rr * 2),
			CFrame.new(x + lean * t * t * height * 0.3, height * (t + 0.5 / segs), z)
				* CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and colA or colB, mat or Common.WOOD)
	end
end

-- A cylinder running from a to b, extended slightly so both ends bury
-- themselves in whatever they connect.
function Common.limb(m, a, b, dia, color, mat)
	local mid = a:Lerp(b, 0.5)
	local len = (b - a).Magnitude + dia * 0.8
	Common.part(m, Common.CYL, Vector3.new(len, dia, dia),
		CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0), color, mat or Common.WOOD)
end

-- Drops a model onto a pad by its bounding box. PivotTo would move the
-- PrimaryPart instead of the centre and leave the model hanging in the air.
-- Grow a finished model by k about the world origin WITHOUT touching its
-- scale factor. `Model:ScaleTo` is absolute — it measures from the model as
-- built — so a builder that calls it leaves GetScale() at 1.3, and every
-- caller that later says ScaleTo(0.37) gets 0.37 of the ORIGINAL, not of
-- what it just measured: the opal lotus floated two studs above the soil
-- because of exactly this. Scaling the parts themselves keeps the model
-- honest for the garden, the hands and the thumbnail alike.
function Common.enlarge(m, k)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Size = d.Size * k
			d.CFrame = CFrame.new(d.Position * k) * d.CFrame.Rotation
		elseif d:IsA("PointLight") then
			d.Range = d.Range * k
		end
	end
end

function Common.seat(model, pad)
	local cf, size = model:GetBoundingBox()
	-- Насыпь тонет в постаменте: отметка земли модели (Sink, см. mound)
	-- ложится вровень с верхом постамента, а не низ коробки.
	local sink = (model:GetAttribute("Sink") or 0) * model:GetScale()
	local target = Vector3.new(pad.Position.X, pad.Position.Y + pad.Size.X / 2 + size.Y / 2 - sink, pad.Position.Z)
	local delta = target - cf.Position
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Position = p.Position + delta
		end
	end
	return size
end

-- Emissive light. Kept behind one call so the per-biome budget stays easy to
-- see: only the rarest slot of a biome should ever call this.
function Common.glow(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range or 20, brightness or 1.5, false
	l.Parent = p
	return l
end

-- A ring of petals around a face CFrame. Petals overlap at the throat so the
-- flower never shows a hole in its middle.
function Common.petals(m, face, n, len, wid, thick, colA, colB, mat)
	n = dense(n, 4)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		Common.part(m, Common.BALL, Vector3.new(wid, thick, len),
			face * CFrame.new(math.cos(a) * len * 0.44, 0, math.sin(a) * len * 0.44)
				* CFrame.Angles(0, -a, math.rad(-14)),
			(k % 2 == 0) and colA or colB, mat or Common.FABRIC)
	end
end

-- Segmented stem from a to b. Segments overlap, so no seam opens up however
-- sharply the stem bends.
function Common.stem(m, from, to, dia, colA, colB, mat, segs)
	segs = segs or 4
	for i = 0, segs - 1 do
		local a = from:Lerp(to, i / segs)
		local b = from:Lerp(to, (i + 1) / segs)
		Common.limb(m, a, b, dia, (i % 2 == 0) and colA or colB, mat or Common.GRASS)
	end
end

-- A drooping frond: segments bend further down as they go out, leaflets
-- fanning off both sides. Used by palms, ferns and anything feathery.
function Common.frond(m, origin, yaw, len, droop, spine, leafA, leafB)
	local segs = 4
	local pos = origin
	local dir = Vector3.new(math.cos(yaw), 0.34, math.sin(yaw)).Unit
	for i = 1, segs do
		local nxt = pos + dir * (len / segs)
		Common.limb(m, pos, nxt, 1.9 - i * 0.22, spine, Common.GRASS)
		local blade = 5.6 - i * 0.85
		for _, side in ipairs({ -1, 1 }) do
			local mid = pos:Lerp(nxt, 0.55)
			local across = Vector3.new(-math.sin(yaw), 0, math.cos(yaw)) * side
			Common.part(m, Common.BALL, Vector3.new(blade * 1.5, 1.0, blade),
				CFrame.new(mid + across * blade * 0.5) * CFrame.Angles(0, -yaw, math.rad(side * -18)),
				(i % 2 == 0) and leafA or leafB, Common.GRASS)
		end
		pos = nxt
		dir = (dir - Vector3.new(0, droop, 0)).Unit
	end
	return pos
end

----------------------------------------------------------------
-- Smooth toolkit. Proven on the tropics row and adopted for every plant on
-- the map: no stepped cubes, no voxel accents, every form an ellipsoid or a
-- tapered tube following a curve. Seeds keep the pixel language; plants do not.
----------------------------------------------------------------

-- A tapered tube through a list of points, with a ball at every joint so the
-- segments read as one continuous stroke instead of a chain of pipes.
function Common.tube(m, pts, d0, d1, colA, colB, mat)
	local n = #pts
	for i = 1, n - 1 do
		local t = (i - 1) / math.max(1, n - 2)
		local d = d0 + (d1 - d0) * t
		local a, b = pts[i], pts[i + 1]
		local mid = a:Lerp(b, 0.5)
		Common.part(m, Common.CYL, Vector3.new((b - a).Magnitude + d * 0.15, d, d),
			CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0),
			(i % 2 == 0) and colB or colA, mat)
		Common.part(m, Common.BALL, Vector3.new(d, d, d), CFrame.new(b), (i % 2 == 0) and colB or colA, mat)
	end
end

-- The spine of a leaf or frond: rises off the base, arches over, droops at
-- the tip. Returns the point list so leaflets and laminae can hang off it.
function Common.arc(base, yaw, len, rise, droop, n, bend)
	local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local pts = {}
	for i = 0, n do
		local t = i / n
		pts[i + 1] = base + dir * (t * len)
			+ Vector3.new(0, rise * math.sin(t * 1.65) - droop * t * t * t, 0)
			+ side * ((bend or 0) * t * t * len * 0.2)
	end
	return pts, dir, side
end

-- A broad blade: two rows of laminae folded up along the spine, which is what
-- gives a banana or papaya leaf its channelled cross section.
function Common.blade(m, pts, wid, fold, colA, colB, colBack, mat)
	local n = #pts
	local step = (pts[2] - pts[1]).Magnitude * 2.2
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local w = wid * math.sin(t * math.pi * 0.94) ^ 0.55
		local ahead = pts[math.min(i + 1, n)]
		local at = pts[i]
		local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CFrame.new(at)
		for s = -1, 1, 2 do
			Common.part(m, Common.BALL, Vector3.new(w, 1.1, step),
				cf * CFrame.new(s * w * 0.27, 0, 0) * CFrame.Angles(0, 0, math.rad(s * fold)),
				(i % 2 == 0) and colA or colB, mat)
			if colBack then
				Common.part(m, Common.BALL, Vector3.new(w * 0.78, 0.7, step * 0.85),
					cf * CFrame.new(s * w * 0.27, -0.75, 0) * CFrame.Angles(0, 0, math.rad(s * fold)),
					colBack, mat)
			end
		end
	end
end

-- Palm leaflets: two ranks sweeping back off the spine and hanging down.
function Common.leaflets(m, pts, yaw, leafLen, colA, colB, mat)
	local n = #pts
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local ll = leafLen * math.sin(t * math.pi * 0.96) + 2.5
		local at = pts[i]
		for s = -1, 1, 2 do
			local sweep = yaw + s * 1.06
			local d = Vector3.new(math.cos(sweep), -0.40 - t * 0.34, math.sin(sweep)).Unit
			local mid = at + d * (ll * 0.5)
			Common.part(m, Common.BALL, Vector3.new(3.6, 1.1, ll), CFrame.lookAt(mid, at + d * ll),
				(i % 2 == 0) and colA or colB, mat)
		end
	end
end

-- Fruit with a lit shoulder and a stalk, so it reads as round rather than flat.
function Common.fruit(m, at, rx, ry, rz, body, shade, sheen, stalk, stalkTo, mat)
	Common.part(m, Common.BALL, Vector3.new(rx * 2, ry * 2, rz * 2), CFrame.new(at), body, mat)
	Common.part(m, Common.BALL, Vector3.new(rx * 1.5, ry * 1.4, rz * 1.5), CFrame.new(at + Vector3.new(0, -ry * 0.35, 0)), shade, mat)
	if sheen then
		Common.part(m, Common.BALL, Vector3.new(rx * 0.9, ry * 0.7, rz * 0.9),
			CFrame.new(at + Vector3.new(rx * 0.3, ry * 0.5, rz * 0.25)), sheen, mat)
	end
	if stalk and stalkTo then
		Common.tube(m, { at + Vector3.new(0, ry * 0.7, 0), stalkTo }, 1.5, 1.1, stalk, stalk, Common.GRASS)
	end
end

-- Smooth ground so nothing sprouts out of thin air.
--
-- НАСЫПЬ ПОЧТИ ЦЕЛИКОМ УХОДИТ ПОД ЗЕМЛЮ (владелец, сентябрь 2026: «каждому
-- растению уменьшить платформу; у грибов она не особо хорошая»). Модели
-- не трогаются: тело каждого растения посажено на купол, и ужать купол
-- значило бы пересаживать все шестьдесят три. Вместо этого насыпь пишет
-- на модель GroundY — высоту, которая в саду и на стенде ляжет вровень
-- с землёй: макушка купола (0.57 rx) минус тонкая видимая шайба
-- (Common.PAD · rx). Всё, что ниже, — сам купол, кольца камней и мусора
-- по его склону, — тонет в грядке; видна плоская шайба в четверть
-- прежней высоты и в три четверти ширины. Сажают по этой отметке
-- `Plants.build` (атрибут Sink), `Common.seat`, `Garden.settle`
-- и призрак посадки; в руках и в миниатюре модель по-прежнему целиком.
--
-- ШАЙБА ЕЩЁ ТОНЬШЕ (сентябрь 2026; владелец: «у растений очень большая
-- платформа снизу, непонятно, где центр — везде сделать как можно
-- меньше»). Купол — эллипсоид 2rx × 0.7rx с центром на 0.22rx, и
-- плоскость земли режет его на высоте (0.57 − PAD)·rx: видимая ширина
-- шайбы = 2rx·√(1 − ((0.35 − PAD)/0.35)²). При 0.14 это 1.6 rx — четыре
-- пятых купола, у раффлезии (rx 12) девятнадцать студов в модели; при
-- 0.05 — 1.0 rx, ровно половина, и высотой в полстуда. Всё, что сидело
-- на склоне купола между этими двумя срезами, уходит в грядку — это
-- кольца мусора и камней, тела растений стоят на макушке.
Common.PAD = 0.05
function Common.mound(m, rx, tone, tone2, mat)
	mat = mat or Common.SAND
	Common.part(m, Common.BALL, Vector3.new(rx * 2, rx * 0.7, rx * 1.85), CFrame.new(0, rx * 0.22, 0), tone, mat)
	Common.part(m, Common.BALL, Vector3.new(rx * 1.45, rx * 0.5, rx * 1.3),
		CFrame.new(rx * 0.2, rx * 0.3, -rx * 0.15), tone2 or tone, mat)
	Common.part(m, Common.BALL, Vector3.new(rx * 1.1, rx * 0.4, rx * 1.0),
		CFrame.new(-rx * 0.3, rx * 0.26, rx * 0.22), tone, mat)
	if m:IsA("Model") then
		m:SetAttribute("GroundY", rx * 0.57 - rx * Common.PAD)
	end
end

-- A canopy: overlapping masses with individual leaves laid over the skin of
-- them. This is what replaces the cube accents the old pixel canopies used —
-- the silhouette stays soft but the surface reads as foliage, not as a blob.
function Common.foliage(m, at, rx, ry, tones, blobs, leaves, leafLen, leafWid, seed, mat)
	mat = mat or Common.GRASS
	local r = Random.new(seed)
	Common.part(m, Common.BALL, Vector3.new(rx * 2, ry * 2, rx * 2), CFrame.new(at), tones[1], mat)
	blobs, leaves = dense(blobs, 3), dense(leaves, 4)
	for i = 1, blobs do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.3, 0.9)
		local d = rx * r:NextNumber(0.35, 0.72)
		Common.part(m, Common.BALL,
			Vector3.new(rx * r:NextNumber(0.7, 1.05), ry * r:NextNumber(0.7, 1.05), rx * r:NextNumber(0.7, 1.05)),
			CFrame.new(at + Vector3.new(math.cos(a) * math.cos(e) * d, math.sin(e) * d * 0.7, math.sin(a) * math.cos(e) * d)),
			tones[(i % #tones) + 1], mat)
	end
	for i = 1, leaves do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.45, 1.0)
		local ce = math.cos(e)
		local on = at + Vector3.new(math.cos(a) * ce * rx * 1.02, math.sin(e) * ry * 1.02, math.sin(a) * ce * rx * 1.02)
		local out = Vector3.new(math.cos(a) * ce, math.sin(e) * 0.5 - 0.35, math.sin(a) * ce)
		local cf = CFrame.lookAt(on, on + out * 6)
		Common.part(m, Common.BALL, Vector3.new(leafWid, 1.1, leafLen), cf, tones[(i % #tones) + 1], mat)
		Common.part(m, Common.BALL, Vector3.new(leafWid * 0.72, 0.7, leafLen * 0.8),
			cf * CFrame.new(0, -0.8, 0), tones[#tones], mat)
	end
end

----------------------------------------------------------------
-- Мелочь второго порядка
----------------------------------------------------------------
-- Три кирпичика, ради которых модель перестаёт быть набором гладких пятен
-- и становится растением. Все три пропускают счётчик через `Common.many`,
-- то есть честно исчезают на облегчённой сборке грядки.

-- Тонкая выпуклая жилка от точки к точке: прожилка листа, борозда коры,
-- трещина в лаве, шов на створке. Без жилок крона читается кучей долек;
-- с ними — листвой. Самая дешёвая деталь в проекте: одна деталь на штрих.
function Common.vein(m, from, to, wid, color, mat)
	local d = to - from
	local len = d.Magnitude
	if len < 0.02 then return nil end
	return Common.part(m, Common.BLOCK, Vector3.new(wid, wid * 0.62, len),
		CFrame.lookAt(from + d * 0.5, to), color, mat or Common.GRASS)
end

-- Та же жилка, но круглая в сечении: гребень на плоде, ребро стручка,
-- борозда на тыкве. `vein` — это блок, и на гладком плоде он читается
-- кубиком, поставленным на кожуру; на листе, где он тонет в пластине,
-- этого не видно, на ягоде видно сразу.
function Common.rib(m, from, to, wid, color, mat)
	local d = to - from
	local len = d.Magnitude
	if len < 0.02 then return nil end
	return Common.part(m, Common.BALL, Vector3.new(wid, wid * 0.7, len + wid * 0.5),
		CFrame.lookAt(from + d * 0.5, to), color, mat or Common.FABRIC)
end

-- Кольцо мелочи вокруг точки: воротник чашелистиков под цветком, мох
-- у комля, галька по насыпи, пена по краю чаши.
--
-- Радиус, размер и угол ОБЯЗАНЫ гулять. Ровное кольцо одинаковых шариков
-- читается шестерёнкой, а не природой, — то же правило, по которому в этом
-- проекте уже переписаны концентрические круги на песке и кольца лозы.
function Common.ring(m, at, radius, n, size, colors, seed, mat, rise, squash)
	n = dense(n, 3)
	local r = Random.new(seed or 1)
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2 + r:NextNumber(-0.2, 0.2)
		local rad = radius * r:NextNumber(0.84, 1.16)
		local s = size * r:NextNumber(0.68, 1.32)
		Common.part(m, Common.BALL, Vector3.new(s, s * (squash or 0.8), s),
			CFrame.new(at.X + math.cos(a) * rad,
				at.Y + (rise or 0) * r:NextNumber(0, 1),
				at.Z + math.sin(a) * rad) * CFrame.Angles(0, a, 0),
			colors[r:NextInteger(1, #colors)], mat)
	end
end

-- Мошкара, пыльца, споры, искры, пузырьки — мелочь В ВОЗДУХЕ вокруг
-- растения. Для силуэта она не значит ничего, зато модель перестаёт быть
-- выставочным экспонатом и начинает выглядеть живой.
--
-- Материал по умолчанию обычный, а НЕ неон. Свечение в этом проекте —
-- лестница: им отличаются глубокие биомы от мелких, и рассыпать светящиеся
-- искры вокруг луговой ромашки значит стереть разницу, которую восемь
-- биомов и зарабатывают. Неон сюда передают осознанно и только там,
-- где биому положено светиться.
function Common.speck(m, at, rx, ry, n, size, colors, seed, mat)
	n = dense(n, 2)
	local r = Random.new(seed or 7)
	for _ = 1, n do
		local a = r:NextNumber(0, math.pi * 2)
		local d = rx * math.sqrt(r:NextNumber(0.12, 1))
		local sz = size * r:NextNumber(0.55, 1.45)
		Common.part(m, Common.BALL, Vector3.new(sz, sz, sz),
			CFrame.new(at.X + math.cos(a) * d, at.Y + r:NextNumber(-ry, ry), at.Z + math.sin(a) * d),
			colors[r:NextInteger(1, #colors)], mat)
	end
end

----------------------------------------------------------------
-- Семечки
----------------------------------------------------------------
-- Гладкое зерно: тело, тёмное подбрюшье и блик на плече по одной раме.
-- То же, что `fruit`, только рама задаётся целиком — семечко лежит боком,
-- стоит на носу или висит на черенке, и вертикаль у него своя.
function Common.kernel(m, cf, rx, ry, rz, body, shade, sheen, mat)
	Common.part(m, Common.BALL, Vector3.new(rx * 2, ry * 2, rz * 2), cf, body, mat)
	Common.part(m, Common.BALL, Vector3.new(rx * 1.6, ry * 1.45, rz * 1.6), cf * CFrame.new(0, -ry * 0.3, 0), shade, mat)
	if sheen then
		Common.part(m, Common.BALL, Vector3.new(rx * 0.95, ry * 0.55, rz * 0.8),
			cf * CFrame.new(rx * 0.3, ry * 0.52, rz * 0.28), sheen, mat)
	end
end

-- Шов по меридиану зерна: цепочка жилок, лежащих на поверхности эллипсоида
-- под азимутом `a`, от `e0` до `e1` по высоте (доли от −1 до 1). Ребро
-- косточки, крестец пшеничного зерна, бороздка боба — всё это одна функция.
function Common.seam(m, cf, rx, ry, rz, a, e0, e1, n, wid, color, mat)
	n = dense(n, 3)
	local prev
	for i = 0, n do
		local e = e0 + (e1 - e0) * i / n
		local el = math.asin(math.clamp(e, -0.98, 0.98))
		local ce = math.cos(el)
		local p = (cf * CFrame.new(math.cos(a) * ce * rx, math.sin(el) * ry, math.sin(a) * ce * rz)).Position
		if prev then
			Common.vein(m, prev, p, wid, color, mat)
		end
		prev = p
	end
end

-- Крап по коже зерна: плоские капли, каждая положена по нормали
-- к эллипсоиду, а не плашмя в мировых осях — иначе на боках они торчат
-- ребром. Тон и размер гуляют, чтобы не было сетки.
function Common.freckle(m, cf, rx, ry, rz, n, size, colors, seed, mat, band)
	n = dense(n, 3)
	local r = Random.new(seed or 3)
	local lo, hi = -0.85, 0.85
	if band then lo, hi = band[1], band[2] end
	for _ = 1, n do
		local a, b = r:NextNumber(0, math.pi * 2), r:NextNumber(lo, hi)
		local s = math.sqrt(1 - b * b)
		local d = size * r:NextNumber(0.65, 1.35)
		local lp = Vector3.new(math.cos(a) * s * rx, b * ry, math.sin(a) * s * rz)
		local nrm = Vector3.new(lp.X / (rx * rx), lp.Y / (ry * ry), lp.Z / (rz * rz)).Unit
		local at = cf:PointToWorldSpace(lp)
		local out = cf:VectorToWorldSpace(nrm)
		Common.part(m, Common.BALL, Vector3.new(d, d * 0.8, d * 0.5), CFrame.lookAt(at, at + out),
			colors[r:NextInteger(1, #colors)], mat)
	end
end

-- Пучок волосков или щетинок из точки: хохолок на пшеничном зерне, кисть
-- на семянке, ворс на кокосе. Каждый волосок — одна деталь, веером по конусу.
function Common.tuft(m, at, dir, n, len, wid, spread, colors, seed, mat)
	n = dense(n, 3)
	local r = Random.new(seed or 5)
	local up = dir.Unit
	local side = math.abs(up.Y) < 0.9 and up:Cross(Vector3.yAxis).Unit or up:Cross(Vector3.xAxis).Unit
	local fwd = up:Cross(side)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + r:NextNumber(-0.4, 0.4)
		local t = spread * r:NextNumber(0.4, 1)
		local d = (up * math.cos(t) + (side * math.cos(a) + fwd * math.sin(a)) * math.sin(t)).Unit
		local l = len * r:NextNumber(0.7, 1.2)
		Common.limb(m, at, at + d * l, wid, colors[r:NextInteger(1, #colors)], mat or Common.GRASS)
	end
end

return Common
