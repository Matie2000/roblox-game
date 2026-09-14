--!nocheck
-- ВТОРОЙ ПРОХОД ПО ВЕЛОСИПЕДАМ (сентябрь 2026). Владелец: «попробовать
-- над великами ещё постараться: чуть длиннее, больше деталей». Длина —
-- `STRETCH` в `Bikes.luau` (1.18 → 1.32); детали — здесь, в самих
-- шаблонах `ServerStorage.BikeMeshes.bike0…bike5`, поверх того, что
-- досыпал `tools/vendor-bikes.lua` (кувагата, сасимоно, катана; хвост
-- и глаза скорпиона). Рама шаблона: нос по +Z, низ на y=0, седло
-- в `SeatOffset`, верх руля в `BarTop`; седок сидит лицом по +Z, его
-- правая рука в −X. Меши генератора — одна деталь, и луч видит только
-- их коробку, поэтому всё ставится по седлу, рулю и габариту, а не по
-- поверхности; проверять глазами (`workspace.BikePreview` на аллее).
--
-- Каждая новая деталь помечена атрибутом Decor2, и перед добавлением
-- старые Decor2 сносятся — запуск повторяем. Картинки в лавке берут те
-- же шаблоны (Bikes.start копирует папку в ReplicatedStorage), поэтому
-- после этого прохода Play надо перезапустить.
--
-- ЗАПУСК: вставить целиком в консоль Studio (Edit) и вызвать; либо
-- одним файлом в src/shared/BikeDecorTool.luau и
--   local c = game.ReplicatedStorage.Shared.BikeDecorTool:Clone(); c.Parent = workspace; print(require(c)()); c:Destroy()
-- после — файл удалить.
return function(only)
	local SS = game:GetService("ServerStorage")
	local folder = SS:FindFirstChild("BikeMeshes")
	if not folder then return "no ServerStorage.BikeMeshes" end
	local V3, C, rad = Vector3.new, Color3.fromRGB, math.rad
	local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
	local SP, METAL, NEON, GLASS, FABRIC = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Fabric
	local WOOD = Enum.Material.Wood

	local function part(parent, shape, size, cf, color, mat)
		local p = Instance.new("Part")
		local ellipsoid = shape == BALL and (math.abs(size.X - size.Y) > 0.01 or math.abs(size.X - size.Z) > 0.01)
		p.Shape = ellipsoid and BLOCK or shape
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = mat or SP
		p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if ellipsoid then
			local mesh = Instance.new("SpecialMesh"); mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = p
		end
		p:SetAttribute("Decor2", true)
		p.Parent = parent
		return p
	end
	local function limb(parent, a, b, dia, color, mat)
		local mid = a:Lerp(b, 0.5)
		return part(parent, CYL, V3((b - a).Magnitude + dia * 0.5, dia, dia),
			CFrame.lookAt(mid, b) * CFrame.Angles(0, rad(90), 0), color, mat)
	end
	local function tube(parent, pts, d0, d1, colA, colB, mat)
		local made = {}
		for i = 1, #pts - 1 do
			local t = (i - 1) / math.max(1, #pts - 2)
			local d = d0 + (d1 - d0) * t
			local col = (i % 2 == 0) and (colB or colA) or colA
			made[#made + 1] = limb(parent, pts[i], pts[i + 1], d, col, mat)
			made[#made + 1] = part(parent, BALL, V3(d, d, d), CFrame.new(pts[i + 1]), col, mat)
		end
		return made
	end
	-- сглаживание ломаной: между опорными точками вставляются середины
	-- по Катмуллу-Рому — щупальце из четырёх точек читалось коленчатой
	-- трубой, из восьми — щупальцем
	local function smooth(pts)
		local out = { pts[1] }
		for i = 1, #pts - 1 do
			local p0, p1, p2, p3 = pts[math.max(1, i - 1)], pts[i], pts[i + 1], pts[math.min(#pts, i + 2)]
			for _, t in ipairs({ 0.5, 1 }) do
				local t2, t3 = t * t, t * t * t
				out[#out + 1] = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
			end
		end
		return out
	end
	-- плоская пластина по направлению dir (лист, перо, панцирь)
	local function plate(parent, at, dir, len, wid, thick, color, mat, roll)
		local d = dir.Unit
		local cf = CFrame.lookAt(at + d * (len * 0.5), at + d * len)
		if roll then cf = cf * CFrame.Angles(0, 0, roll) end
		return part(parent, BALL, V3(wid, thick, len), cf, color, mat)
	end
	-- диск осью по dir
	local function disc(parent, at, dir, dia, thick, color, mat)
		return part(parent, CYL, V3(thick, dia, dia), CFrame.lookAt(at, at + dir) * CFrame.Angles(0, rad(90), 0), color, mat)
	end
	local function bubbles(parent, box, n, seed, colA)
		local r = Random.new(seed)
		for _ = 1, n do
			local s = r:NextNumber(0.22, 0.5)
			local b = part(parent, BALL, V3(s, s, s), CFrame.new(r:NextNumber(-box.X, box.X), r:NextNumber(1.5, box.Y), r:NextNumber(-box.Z, box.Z)), colA, GLASS)
			b.Transparency = 0.45
			b.Reflectance = 0.1
		end
	end

	local want = {}
	if only then for _, id in ipairs(only) do want[id] = true end else for id = 0, 5 do want[id] = true end end
	local out = {}

	local DECOR = {}

	-- 0. ЗАЛЬНЫЙ ТРЕНАЖЁР: коврик, бутылка в клетке, полотенце на руле,
	-- экран с зелёной строкой
	DECOR[0] = function(m, seat, bar, size)
		local RUBBER, YEL, BLUE, WHITE, INK = C(36, 36, 42), C(240, 200, 60), C(70, 140, 230), C(240, 240, 244), C(20, 22, 28)
		part(m, BLOCK, V3(size.X + 1.4, 0.12, size.Z + 1.6), CFrame.new(0, 0.06, 0), RUBBER, Enum.Material.Rubber)
		part(m, BLOCK, V3(size.X + 1.2, 0.13, 0.18), CFrame.new(0, 0.07, size.Z / 2 + 0.6), YEL, SP)
		part(m, BLOCK, V3(size.X + 1.2, 0.13, 0.18), CFrame.new(0, 0.07, -size.Z / 2 - 0.6), YEL, SP)
		-- бутылка в клетке на передней стойке
		local bx = V3(0.62, 2.35, 0.95)
		part(m, CYL, V3(1.1, 0.38, 0.38), CFrame.new(bx) * CFrame.Angles(0, 0, rad(90)), BLUE, SP)
		part(m, CYL, V3(0.22, 0.26, 0.26), CFrame.new(bx + V3(0, 0.66, 0)) * CFrame.Angles(0, 0, rad(90)), WHITE, SP)
		part(m, BALL, V3(0.14, 0.14, 0.14), CFrame.new(bx + V3(0, 0.82, 0)), WHITE, SP)
		for _, dy in ipairs({ -0.3, 0.2 }) do
			disc(m, bx + V3(0, dy, 0), V3(0, 1, 0), 0.5, 0.06, INK, METAL)
		end
		limb(m, bx + V3(-0.24, -0.3, 0), bx + V3(-0.24, 0.2, 0), 0.06, INK, METAL)
		-- полотенце через руль
		local tw = V3(-0.9, bar.Y + 0.1, bar.Z)
		part(m, BLOCK, V3(0.9, 0.16, 0.6), CFrame.new(tw), WHITE, FABRIC)
		part(m, BLOCK, V3(0.9, 0.9, 0.14), CFrame.new(tw + V3(0, -0.5, -0.24)), WHITE, FABRIC)
		part(m, BLOCK, V3(0.9, 0.7, 0.14), CFrame.new(tw + V3(0, -0.4, 0.24)), WHITE, FABRIC)
		part(m, BLOCK, V3(0.92, 0.12, 0.14), CFrame.new(tw + V3(0, -0.7, -0.24)), BLUE, FABRIC)
		-- экран
		local sc = CFrame.new(0, bar.Y + 0.55, bar.Z + 0.35) * CFrame.Angles(rad(-28), 0, 0)
		part(m, BLOCK, V3(1.0, 0.7, 0.12), sc, INK, SP)
		part(m, BLOCK, V3(0.8, 0.5, 0.02), sc * CFrame.new(0, 0, -0.07), C(40, 60, 50), SP)
		part(m, BLOCK, V3(0.62, 0.1, 0.02), sc * CFrame.new(0, 0.1, -0.08), C(120, 250, 140), NEON)
		part(m, BLOCK, V3(0.4, 0.08, 0.02), sc * CFrame.new(-0.1, -0.08, -0.08), C(120, 250, 140), NEON)
		for k = 0, 2 do
			part(m, BALL, V3(0.1, 0.1, 0.02), sc * CFrame.new(-0.25 + k * 0.25, -0.2, -0.08), YEL, SP)
		end
		-- держатель телефона на руле и серые накладки пульса на рогах
		part(m, BLOCK, V3(0.7, 1.2, 0.08), CFrame.new(0.8, bar.Y + 0.9, bar.Z + 0.2) * CFrame.Angles(rad(-20), 0, 0), INK, SP)
		part(m, BLOCK, V3(0.56, 1.0, 0.03), CFrame.new(0.8, bar.Y + 0.92, bar.Z + 0.26) * CFrame.Angles(rad(-20), 0, 0), C(80, 160, 230), NEON)
		for sx = -1, 1, 2 do
			part(m, CYL, V3(1.4, 0.36, 0.36), CFrame.new(sx * 1.35, bar.Y - 0.05, bar.Z), C(120, 124, 132), Enum.Material.Rubber)
		end
	end

	-- 1. САМУРАЙ: содэ по бокам маховика, сикоро за рулевой колонкой,
	-- фонарь-тётин на левом роге, гунбай у седла, моны на стойке седла
	DECOR[1] = function(m, seat, bar, size)
		local RED, RED_D, GOLD, INK, CREAM = C(190, 30, 34), C(120, 18, 22), C(232, 190, 70), C(28, 26, 30), C(245, 236, 210)
		for sx = -1, 1, 2 do
			for k = 0, 2 do
				local y, z = 1.35 + k * 0.42, 1.55 - k * 0.12
				local cf = CFrame.new(sx * 1.55, y, z) * CFrame.Angles(0, 0, rad(-sx * 12))
				part(m, BALL, V3(0.24, 0.62, 1.7), cf, (k == 1) and RED_D or RED, SP)
				part(m, BALL, V3(0.28, 0.16, 1.78), cf * CFrame.new(0, 0.26, 0), GOLD, METAL)
				for j = -1, 1 do
					part(m, BALL, V3(0.3, 0.14, 0.14), cf * CFrame.new(0, -0.1, j * 0.5), INK, FABRIC)
				end
			end
		end
		for k = 0, 2 do
			local cf = CFrame.new(0, bar.Y - 2.1 - k * 0.36, bar.Z - 0.55 - k * 0.14) * CFrame.Angles(rad(28), 0, 0)
			part(m, BALL, V3(1.5 + k * 0.2, 0.32, 0.7), cf, (k % 2 == 0) and RED or RED_D, SP)
			part(m, BALL, V3(1.56 + k * 0.2, 0.1, 0.72), cf * CFrame.new(0, 0.17, 0), GOLD, METAL)
		end
		local lp = V3(size.X * 0.42, bar.Y - 0.4, bar.Z + 0.1)
		limb(m, lp, lp + V3(0, -0.6, 0), 0.06, INK, METAL)
		local lc = lp + V3(0, -1.15, 0)
		part(m, CYL, V3(1.0, 0.62, 0.62), CFrame.new(lc) * CFrame.Angles(0, 0, rad(90)), RED, FABRIC)
		part(m, BALL, V3(0.4, 0.6, 0.4), CFrame.new(lc), C(255, 220, 150), NEON)
		for _, dy in ipairs({ -0.5, 0.5 }) do
			disc(m, lc + V3(0, dy, 0), V3(0, 1, 0), 0.66, 0.08, INK, SP)
		end
		for _, dy in ipairs({ -0.25, 0, 0.25 }) do
			disc(m, lc + V3(0, dy, 0), V3(0, 1, 0), 0.64, 0.03, INK, SP)
		end
		part(m, BALL, V3(0.16, 0.5, 0.16), CFrame.new(lc + V3(0, -0.72, 0)), GOLD, FABRIC)
		-- гунбай (боевой веер) у стойки седла, справа от седока (−X)
		local gb = V3(-1.05, seat.Y - 1.3, seat.Z + 0.2)
		limb(m, gb + V3(0, -0.9, 0), gb, 0.1, INK, WOOD)
		part(m, BALL, V3(0.08, 1.0, 0.9), CFrame.new(gb + V3(0, 0.45, 0)), RED, FABRIC)
		part(m, BALL, V3(0.1, 1.08, 0.98), CFrame.new(gb + V3(0, 0.45, 0)), GOLD, METAL).Transparency = 0.0
		part(m, BALL, V3(0.12, 0.34, 0.34), CFrame.new(gb + V3(0, 0.45, 0)), GOLD, METAL)
		-- моны на стойке седла
		for k = 0, 1 do
			disc(m, V3(0, seat.Y - 1.9 - k * 0.55, seat.Z + 0.32), V3(0, 0, 1), 0.36, 0.06, GOLD, METAL)
			disc(m, V3(0, seat.Y - 1.9 - k * 0.55, seat.Z + 0.35), V3(0, 0, 1), 0.16, 0.04, RED, SP)
		end
		-- кисточки-бахрома под седлом
		for k = -1, 1 do
			limb(m, V3(k * 0.35, seat.Y - 0.45, seat.Z - 0.8), V3(k * 0.35, seat.Y - 1.1, seat.Z - 0.9), 0.08, CREAM, FABRIC)
		end
		-- золотые заклёпки по стойке седла и по рулевой колонке
		for k = 0, 3 do
			part(m, BALL, V3(0.2, 0.2, 0.14), CFrame.new(0.32, seat.Y - 1.0 - k * 0.5, seat.Z + 0.1), GOLD, METAL)
			part(m, BALL, V3(0.2, 0.2, 0.14), CFrame.new(-0.32, bar.Y - 1.4 - k * 0.5, bar.Z + 0.05), GOLD, METAL)
		end
	end

	-- 2. МЕДУЗА: юбка-бахрома под куполом, светящийся обод, четыре ротовые
	-- лопасти по рулевой колонке, шесть щупалец из-под седла до земли,
	-- точки свечения по раме, пузыри
	DECOR[2] = function(m, seat, bar, size)
		local PINK, PINK_L, LILAC, CYAN = C(232, 140, 200), C(255, 200, 236), C(190, 150, 240), C(150, 240, 255)
		local cap = V3(0, bar.Y - 0.35, bar.Z)
		disc(m, cap + V3(0, -0.55, 0), V3(0, 1, 0), 1.7, 0.08, PINK_L, NEON).Transparency = 0.2
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			local p = cap + V3(math.cos(a) * 0.82, -0.75, math.sin(a) * 0.82)
			local f = part(m, BALL, V3(0.3, 0.7, 0.3), CFrame.new(p), (k % 2 == 0) and PINK or LILAC, SP)
			f.Transparency = 0.15
		end
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.4
			local x0, z0 = math.cos(a) * 0.35, math.sin(a) * 0.35
			local pts = {}
			for j = 0, 5 do
				local t = j / 5
				pts[j + 1] = cap + V3(x0 * (1 + t * 1.6) + math.sin(t * 6 + k) * 0.18, -0.6 - t * 3.0, z0 * (1 + t * 1.3) + math.cos(t * 5 + k) * 0.18)
			end
			for _, p in ipairs(tube(m, smooth(pts), 0.3, 0.12, PINK_L, PINK, SP)) do p.Transparency = 0.2 end
		end
		local r = Random.new(202)
		for k = 0, 7 do
			local a = (k / 8) * math.pi + math.pi * 0.98 + 0.05   -- назад, веером
			local x0, z0 = math.cos(a) * 0.9, seat.Z - 0.2 + math.sin(a) * 0.5
			local pts = { V3(x0 * 0.5, seat.Y - 0.5, seat.Z - 0.3) }
			for j = 1, 6 do
				local t = j / 6
				pts[j + 1] = V3(x0 * (0.6 + t * 2.4) + math.sin(t * 5 + k) * 0.25, math.max(0.12, (seat.Y - 0.6) * (1 - t) ^ 1.3), z0 - t * (2.2 + r:NextNumber(0, 1.2)))
			end
			for _, p in ipairs(tube(m, smooth(pts), 0.24, 0.08, LILAC, PINK, SP)) do p.Transparency = 0.15 end
		end
		for k = 0, 9 do
			local t = k / 9
			local p = V3(0, 3.1 + t * 1.5, -1.9 + t * 2.9) + V3((k % 2 == 0) and 0.22 or -0.22, 0.12, 0)
			part(m, BALL, V3(0.2, 0.2, 0.2), CFrame.new(p), (k % 2 == 0) and CYAN or PINK_L, NEON)
		end
		bubbles(m, V3(2.2, 6.5, 3.0), 9, 203, C(220, 245, 255))
	end

	-- 5. СКОРПИОН (самый редкий; владелец поменял его местами с осьминогом,
	-- шаблон bike5): три пары члеников-ног, клешни у руля, спинные щитки
	-- по верхней трубе, дополнительные глаза, светящееся жало; третий
	-- проход — шипы на суставах, зубцы клешней, панцирные кольца на стойках,
	-- алое ядро маховика
	DECOR[5] = function(m, seat, bar, size)
		local INK, RED, RED_D = C(34, 30, 36), C(214, 44, 52), C(130, 22, 30)
		for sx = -1, 1, 2 do
			for k = 0, 2 do
				local z = 1.2 - k * 1.25
				local hip = V3(sx * 1.15, 2.1, z)
				local knee = hip + V3(sx * 1.25, 0.9, 0.15 - k * 0.1)
				local shin = knee + V3(sx * 0.9, -1.4, 0.1)
				local foot = shin + V3(sx * 0.45, -1.3, 0.05)
				foot = V3(foot.X, 0.16, foot.Z)
				tube(m, { hip, knee, shin, foot }, 0.34, 0.16, INK, RED_D, SP)
				part(m, BALL, V3(0.42, 0.42, 0.42), CFrame.new(knee), RED, SP)
				part(m, BALL, V3(0.3, 0.3, 0.3), CFrame.new(shin), RED, SP)
				limb(m, foot, foot + V3(sx * 0.3, 0, 0.25), 0.12, RED_D, SP)
			end
			-- клешня: плечо вперёд, неподвижный и подвижный пальцы
			local sh = V3(sx * 0.95, 2.7, 2.2)
			local el = sh + V3(sx * 1.1, 0.2, 1.2)
			tube(m, { sh, el }, 0.4, 0.34, INK, INK, SP)
			part(m, BALL, V3(0.5, 0.5, 0.5), CFrame.new(el), RED, SP)
			local hand = el + V3(sx * 0.2, 0, 0.5)
			part(m, BALL, V3(0.6, 0.5, 0.9), CFrame.new(hand), RED_D, SP)
			plate(m, hand + V3(sx * 0.15, 0.05, 0.2), V3(-sx * 0.15, 0.05, 1), 1.3, 0.34, 0.3, RED, SP)
			plate(m, hand + V3(-sx * 0.15, -0.05, 0.2), V3(sx * 0.35, -0.1, 1), 1.2, 0.3, 0.26, RED, SP)
			part(m, BALL, V3(0.14, 0.14, 0.4), CFrame.new(hand + V3(0, 0.05, 1.45)), INK, SP)
			-- ещё глаза
			for k = 0, 1 do
				part(m, BALL, V3(0.2, 0.2, 0.2), CFrame.new(sx * (0.85 + k * 0.3), bar.Y - 1.25 - k * 0.15, bar.Z + 0.25), RED, NEON)
			end
		end
		for k = 0, 4 do
			local t = k / 4
			local p = V3(0, 4.1 + t * 0.4, -1.4 + t * 2.6)
			part(m, BALL, V3(1.3, 0.34, 1.0), CFrame.new(p) * CFrame.Angles(rad(-8), 0, 0), RED_D, SP)
			part(m, BALL, V3(1.1, 0.36, 0.8), CFrame.new(p + V3(0, 0.06, 0)) * CFrame.Angles(rad(-8), 0, 0), INK, SP)
		end
		-- шипы на суставах ног и зубцы на клешнях
		for sx = -1, 1, 2 do
			for k = 0, 2 do
				local z = 1.2 - k * 1.25
				local knee = V3(sx * 2.4, 3.0, z + 0.15 - k * 0.1)
				part(m, BALL, V3(0.22, 0.7, 0.22), CFrame.new(knee + V3(sx * 0.1, 0.5, 0)) * CFrame.Angles(0, 0, rad(-sx * 20)), RED_D, SP)
			end
			local hand = V3(sx * 0.95, 2.7, 2.2) + V3(sx * 1.1, 0.2, 1.2) + V3(sx * 0.2, 0, 0.5)
			for k = 0, 3 do
				part(m, BALL, V3(0.14, 0.3, 0.14), CFrame.new(hand + V3(sx * 0.05, -0.05, 0.45 + k * 0.28)), INK, SP)
			end
		end
		-- панцирные кольца на стойке седла и рулевой колонке
		for k = 0, 2 do
			part(m, CYL, V3(0.3, 0.9 + k * 0.1, 0.9 + k * 0.1), CFrame.new(0, seat.Y - 1.2 - k * 0.55, seat.Z + 0.05) * CFrame.Angles(0, 0, rad(90)), RED_D, SP)
			part(m, CYL, V3(0.3, 0.9 + k * 0.1, 0.9 + k * 0.1), CFrame.new(0, bar.Y - 1.6 - k * 0.55, bar.Z + 0.05) * CFrame.Angles(0, 0, rad(90)), RED_D, SP)
		end
		-- алое ядро маховика: неоновый диск в колесе, читается с обеих сторон
		part(m, CYL, V3(0.9, 1.6, 1.6), CFrame.new(0, 1.9, 1.5), C(255, 60, 40), NEON)
		-- жало светится: кончик хвоста (см. vendor-bikes: root (0,1.6,zr) + (0,6.5,2.0), жало ниже)
		local zr = -size.Z / 2 + 0.3
		local tip = V3(0, 1.6 + 6.5, zr + 2.0) + V3(0, -0.5, 0.9) + V3(0, -0.95, 0.55)
		part(m, BALL, V3(0.4, 0.4, 0.4), CFrame.new(tip), C(255, 80, 60), NEON)
	end

	-- 4. ВАЛЬКИРИЯ: два крыла с перьями за седлом, копьё вдоль рамы, круглый
	-- щит на маховике, рогатый шлем на рулевой колонке, золотые обручи
	DECOR[4] = function(m, seat, bar, size)
		local SILVER, GOLD, WHITE, WOOD_D, RED, SKY = C(210, 214, 222), C(236, 196, 80), C(248, 246, 240), C(92, 66, 44), C(196, 40, 48), C(160, 220, 255)
		for sx = -1, 1, 2 do
			local root = V3(sx * 0.45, seat.Y - 0.9, seat.Z - 0.7)
			local bone = { root, root + V3(sx * 1.3, 1.6, -1.0), root + V3(sx * 2.6, 2.4, -2.2), root + V3(sx * 3.6, 2.5, -3.4) }
			tube(m, bone, 0.26, 0.12, GOLD, GOLD, METAL)
			-- перья внахлёст: двенадцать на крыло, широкие, веером — длина
			-- растёт к концу крыла, направление уходит от «вниз-назад»
			-- у корня к «назад» у конца; семь узких перьев с зазорами
			-- читались граблями, не крылом
			for k = 0, 11 do
				local t = k / 11
				local seg = math.min(3, math.floor(t * 3) + 1)
				local u = t * 3 - (seg - 1)
				local at = bone[seg]:Lerp(bone[seg + 1], u)
				local len = 1.5 + t * 1.9
				local dir = V3(sx * (0.2 + t * 0.35), -0.75 + t * 0.35, -0.65 - t * 0.35)
				plate(m, at, dir, len, 0.72, 0.09, (k % 2 == 0) and WHITE or C(236, 232, 226), SP, rad(sx * 35))
				local d = dir.Unit
				part(m, BALL, V3(0.6, 0.08, 0.7), CFrame.lookAt(at + d * (len - 0.25), at + d * (len + 1)) * CFrame.Angles(0, 0, rad(sx * 35)), GOLD, METAL)
			end
			-- кроющие перья вдоль кости, короткие, поверх
			for k = 0, 5 do
				local t = k / 5
				local seg = math.min(3, math.floor(t * 3) + 1)
				local u = t * 3 - (seg - 1)
				local at = bone[seg]:Lerp(bone[seg + 1], u) + V3(0, 0.05, 0)
				plate(m, at, V3(sx * 0.25, -0.5, -0.7), 0.9, 0.5, 0.08, GOLD, METAL, rad(sx * 35))
			end
		end
		local s0 = V3(-1.7, 2.1, -2.7)
		local s1 = V3(-1.7, 3.3, 4.0)
		limb(m, s0, s1, 0.16, WOOD_D, WOOD)
		local dirS = (s1 - s0).Unit
		disc(m, s1, dirS, 0.32, 0.12, GOLD, METAL)
		plate(m, s1, dirS, 1.3, 0.34, 0.06, SILVER, METAL)
		part(m, BALL, V3(0.12, 0.6, 0.12), CFrame.new(s1 - dirS * 0.3 + V3(0, -0.4, 0)), RED, FABRIC)
		disc(m, s0, dirS, 0.22, 0.2, GOLD, METAL)
		-- щит справа от седока (+X — левая рука... седок лицом по +Z, левая рука в +X)
		local sc = V3(1.75, 1.95, 1.3)
		disc(m, sc, V3(1, 0, 0), 2.1, 0.12, SILVER, METAL)
		disc(m, sc + V3(0.02, 0, 0), V3(1, 0, 0), 2.2, 0.08, GOLD, METAL)
		disc(m, sc + V3(0.07, 0, 0), V3(1, 0, 0), 1.6, 0.06, C(60, 90, 150), SP)
		part(m, BALL, V3(0.4, 0.55, 0.55), CFrame.new(sc + V3(0.16, 0, 0)), GOLD, METAL)
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.4
			part(m, BALL, V3(0.12, 0.16, 0.16), CFrame.new(sc + V3(0.14, math.cos(a) * 0.86, math.sin(a) * 0.86)), GOLD, METAL)
		end
		-- шлем на рулевой колонке
		local hc = V3(0, bar.Y - 1.0, bar.Z + 0.35)
		part(m, BALL, V3(1.1, 0.95, 1.1), CFrame.new(hc), SILVER, METAL)
		part(m, BALL, V3(1.14, 0.2, 1.14), CFrame.new(hc + V3(0, -0.28, 0)), GOLD, METAL)
		part(m, BLOCK, V3(0.14, 0.5, 0.1), CFrame.new(hc + V3(0, -0.45, 0.5)), GOLD, METAL)
		for sx = -1, 1, 2 do
			local h0 = hc + V3(sx * 0.45, 0.25, 0)
			tube(m, { h0, h0 + V3(sx * 0.5, 0.45, -0.05), h0 + V3(sx * 0.7, 1.05, -0.15) }, 0.24, 0.08, WHITE, WHITE, SP)
		end
		part(m, BALL, V3(0.24, 0.8, 0.24), CFrame.new(hc + V3(0, 0.75, -0.15)), RED, FABRIC)
		for k = 0, 2 do
			disc(m, V3(0, seat.Y - 1.5 - k * 0.5, seat.Z + 0.05), V3(0, 1, 0), 0.6, 0.12, GOLD, METAL)
		end
		for k = 0, 3 do
			local a = k * 1.4
			part(m, BLOCK, V3(0.04, 0.42, 0.22), CFrame.new(-0.62, 1.9 + math.sin(a) * 0.75, 1.3 + math.cos(a) * 0.75), SKY, NEON)
		end
		-- плащ со стойки седла назад, три полотнища, и меч на правом боку
		for k = 0, 2 do
			local cp = CFrame.new(0, seat.Y - 1.3 - k * 0.9, seat.Z - 0.9 - k * 0.55) * CFrame.Angles(rad(-28 - k * 8), 0, 0)
			part(m, BLOCK, V3(1.6 + k * 0.3, 1.1, 0.08), cp, (k % 2 == 0) and RED or C(160, 30, 40), FABRIC)
		end
		local sw0 = V3(1.55, 2.6, -2.2)
		local sw1 = V3(1.55, 3.0, 1.2)
		limb(m, sw0, sw1, 0.22, C(80, 60, 44), WOOD)
		plate(m, sw1, (sw1 - sw0).Unit, 1.6, 0.36, 0.06, SILVER, METAL)
		disc(m, sw1, (sw1 - sw0).Unit, 0.7, 0.1, GOLD, METAL)
		part(m, BALL, V3(0.24, 0.24, 0.24), CFrame.new(sw0), GOLD, METAL)
	end

	-- 3. ОСЬМИНОГ (шаблон bike3 после перестановки): мантия за седлом,
	-- два щупальца по раме к рулю, два к земле, присоски, чернильная
	-- лужа, пузыри; лицо переработано (владелец: «переработал бы лицо»):
	-- большие глаза с двойным бликом, брови, улыбка-клюв, румянец
	DECOR[3] = function(m, seat, bar, size)
		local PURPLE, PURPLE_D, PINK, WHITE, INK = C(150, 80, 210), C(110, 50, 170), C(240, 170, 220), C(250, 250, 255), C(40, 20, 60)
		local mc = V3(0, seat.Y + 0.35, seat.Z - 2.1)
		part(m, BALL, V3(2.5, 2.2, 2.3), CFrame.new(mc), PURPLE, SP)
		part(m, BALL, V3(2.2, 1.4, 1.6), CFrame.new(mc + V3(0, 0.9, -0.5)), PURPLE_D, SP)
		for k = 0, 4 do
			local a = k * 1.25 + 0.3
			part(m, BALL, V3(0.42, 0.3, 0.42), CFrame.new(mc + V3(math.cos(a) * 1.05, 0.5 + math.sin(a * 2) * 0.4, math.sin(a) * 0.95)), PURPLE_D, SP)
		end
		for sx = -1, 1, 2 do
			local e = mc + V3(sx * 0.78, 0.2, 0.95)
			part(m, BALL, V3(0.95, 0.95, 0.95), CFrame.new(e), WHITE, SP)
			part(m, BALL, V3(0.52, 0.52, 0.5), CFrame.new(e + V3(sx * 0.04, 0.0, 0.3)), INK, SP)
			part(m, BALL, V3(0.18, 0.18, 0.12), CFrame.new(e + V3(sx * 0.16, 0.18, 0.5)), WHITE, SP)
			part(m, BALL, V3(0.09, 0.09, 0.08), CFrame.new(e + V3(-sx * 0.08, -0.1, 0.52)), WHITE, SP)
			-- веко и бровь: чуть насупленный, а не пустой взгляд
			part(m, BALL, V3(1.0, 0.3, 0.7), CFrame.new(e + V3(0, 0.44, 0.1)) * CFrame.Angles(rad(-25), 0, rad(-sx * 12)), PURPLE, SP)
			part(m, BALL, V3(0.7, 0.18, 0.28), CFrame.new(e + V3(0, 0.66, 0.35)) * CFrame.Angles(0, 0, rad(sx * 18)), PURPLE_D, SP)
			-- румянец
			part(m, BALL, V3(0.36, 0.22, 0.14), CFrame.new(e + V3(sx * 0.42, -0.42, 0.42)), PINK, SP)
		end
		-- улыбка-клюв: две дужки уголками вверх
		for sx = -1, 1, 2 do
			part(m, BLOCK, V3(0.5, 0.1, 0.12), CFrame.new(mc + V3(sx * 0.3, -0.42, 1.05)) * CFrame.Angles(0, 0, rad(sx * 25)), INK, SP)
		end
		part(m, BALL, V3(0.22, 0.16, 0.12), CFrame.new(mc + V3(0, -0.36, 1.1)), INK, SP)
		local function suckers(pts, n, seed)
			local r = Random.new(seed)
			for k = 1, n do
				local t = r:NextNumber(0.1, 0.95)
				local seg = math.min(#pts - 1, math.floor(t * (#pts - 1)) + 1)
				local u = t * (#pts - 1) - (seg - 1)
				local at = pts[seg]:Lerp(pts[seg + 1], u)
				disc(m, at + V3(0, -0.2, 0), V3(0, 1, 0), 0.26, 0.05, PINK, SP)
			end
		end
		for sx = -1, 1, 2 do
			local pts = {
				mc + V3(sx * 0.9, -0.5, 0.8),
				V3(sx * 1.35, seat.Y - 0.9, seat.Z + 0.6),
				V3(sx * 1.1, seat.Y - 1.0, seat.Z + 2.2),
				V3(sx * 0.55, bar.Y - 1.6, bar.Z - 0.4),
				V3(-sx * 0.35, bar.Y - 0.9, bar.Z + 0.35),
				V3(sx * 0.45, bar.Y - 0.2, bar.Z + 0.55),
				V3(sx * 0.9, bar.Y + 0.35, bar.Z + 0.2),
			}
			pts = smooth(pts)
			tube(m, pts, 0.55, 0.16, PURPLE, PURPLE_D, SP)
			suckers(pts, 7, 500 + sx)
			local down = {
				mc + V3(sx * 1.0, -0.6, -0.4),
				V3(sx * 2.2, 3.0, seat.Z - 2.6),
				V3(sx * 2.9, 1.2, seat.Z - 2.0),
				V3(sx * 3.2, 0.2, seat.Z - 0.6),
				V3(sx * 2.8, 0.15, seat.Z + 0.8),
			}
			down = smooth(down)
			tube(m, down, 0.5, 0.14, PURPLE, PURPLE_D, SP)
			suckers(down, 5, 520 + sx)
		end
		local pool = part(m, BALL, V3(4.2, 0.08, 4.6), CFrame.new(0, 0.05, -0.6), INK, SP)
		pool.Transparency = 0.15
		bubbles(m, V3(2.6, 6.8, 3.6), 8, 505, C(225, 240, 255))
	end

	for id = 0, 5 do
		if want[id] then
			local m = folder:FindFirstChild("bike" .. id)
			if m then
				local removed = 0
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") and d:GetAttribute("Decor2") then d:Destroy(); removed += 1 end
				end
				local _, size = m:GetBoundingBox()
				local seat = m:GetAttribute("SeatOffset") or V3(0, 5, -2)
				local bar = m:GetAttribute("BarTop") or V3(0, 6, 2)
				-- шаблон лежит в хранилище, его пивот в нуле — координаты
				-- ниже уже в его осях
				local ok, err = pcall(DECOR[id], m, seat, bar, size)
				local n = 0
				for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
				out[#out + 1] = ("bike%d: %s, removed %d, now %d parts"):format(id, ok and "ok" or ("FAILED " .. tostring(err)), removed, n)
			end
		end
	end
	return table.concat(out, "\n")
end
