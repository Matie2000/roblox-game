--!nonstrict
-- Убранство велосипедов кодом, поверх меша шаблона — в мировых осях уже
-- растянутого корпуса. Появилось для скорпиона (владелец, 15 сентября 2026:
-- «на скорпионе детали стыкуются хуже всех, а это самый дорогой велосипед —
-- ему больше всего внимания»): декор в шаблоне (tools/decorate-bikes.lua)
-- клался в осях шаблона и после растяжки ×1.45 расходился по звеньям,
-- а здесь всё считается от растянутого корпуса и седла, и щели неоткуда
-- взяться. Велосипеды без своего строителя остаются с декором шаблона.
--
-- Вызов: BikeDecor.apply(spec, model, base, seatOff, bodyBox, part)
--   spec     — запись Shops.bikes (id, color)
--   model    — модель велосипеда (детали уже растянуты и заякорены)
--   base     — CFrame велосипеда: нос по +Z, низ на y=0
--   seatOff  — седло в осях base (Z уже растянут)
--   bodyBox  — { center: Vector3?, size: Vector3?, zMin, zMax } корпуса в осях base
--   part     — Bikes.part(parent, size, cf, color, material, shape)
local BikeDecor = {}

local BUILD = {}

function BikeDecor.apply(spec, model: Model, base: CFrame, seatOff: Vector3, bodyBox, part)
	local build = BUILD[spec.id]
	if not build then return end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("Decor2") then d:Destroy() end
	end
	local ok, err = pcall(build, model, base, seatOff, bodyBox, part, spec)
	if not ok then warn("[BikeDecor] " .. tostring(spec.id) .. ": " .. tostring(err)) end
end

-- ---------------------------------------------------------------------
-- СКОРПИОН (bike5). Самый дорогой велосипед, и ему больше всего деталей.
-- Всё считается в осях `base` от растянутого корпуса: хвост из семи
-- сегментов дугой над седоком, три пары ног с земли, две клешни от рулевой
-- колонки, панцирь по верхней трубе, голова с глазами под рулём.
--
-- Что добыто на замере корпуса (вершины меша через EditableMesh):
-- - корпус в шаблоне повёрнут на −14.4° вокруг Y (все пять генераторных),
--   то есть в игре стоял криво под прямым седоком; здесь он выравнивается
--   по `base` — иначе задняя стойка уезжает на +0.9 по X, а руль на −0.8,
--   и декор, посчитанный по средней линии, стыкуется мимо;
-- - видимое седло на y 3.6–4.0 (z −3.4…−1.6), а SeatOffset 6.15 стоит на
--   НЕВИДИМОЙ геометрии меша (y 5.75–6.5) — седок сидит выше седла; хвост
--   считает просвет от `seatOff`, как велит контракт, поэтому проходит над
--   головой при любом седле;
-- - маховик: центр (0, 1.95, 1.9), r 1.65, грани на |x| 0.35; рулевая
--   колонка z 1.65–2.47, y 3.5–4.3, |x| 0.48; руль y 4.3–4.9, z 1.6–3.3;
--   заднее колесо центр (0, 1.8, −3.6), опоры-башмаки |x| 1.8 на y < 1.
-- ---------------------------------------------------------------------
local INK = Color3.fromRGB(34, 30, 36)
local CHITIN = Color3.fromRGB(110, 20, 28)
local RED = Color3.fromRGB(214, 44, 52)
local NEON = Color3.fromRGB(255, 60, 40)
local BONE = Color3.fromRGB(230, 220, 200)
local PLASTIC, GLOW = Enum.Material.SmoothPlastic, Enum.Material.Neon
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local XAXIS = Vector3.xAxis

-- Катмулл-Ром по списку точек, `n` образцов на пролёт; концы достраиваются
-- экстраполяцией, чтобы кривая шла от первой точки до последней.
local function catmull(pts: { Vector3 }, n: number): { Vector3 }
	local P = { pts[1] * 2 - pts[2] }
	for _, p in ipairs(pts) do P[#P + 1] = p end
	P[#P + 1] = pts[#pts] * 2 - pts[#pts - 1]
	local out = {}
	for i = 2, #P - 2 do
		local p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
		for k = 0, n - 1 do
			local t = k / n
			local t2, t3 = t * t, t * t * t
			out[#out + 1] = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
		end
	end
	out[#out + 1] = P[#P - 1]
	return out
end

-- Ломаная с длиной дуги: `at(s)` отдаёт точку и касательную на расстоянии s.
local function polyline(samples: { Vector3 })
	local cum = { 0 }
	for i = 2, #samples do cum[i] = cum[i - 1] + (samples[i] - samples[i - 1]).Magnitude end
	local total = cum[#cum]
	local function at(s: number): (Vector3, Vector3)
		s = math.clamp(s, 0, total)
		local i = 1
		while i < #cum - 1 and cum[i + 1] < s do i += 1 end
		local a, b = samples[i], samples[i + 1]
		local span = cum[i + 1] - cum[i]
		local f = span > 1e-6 and (s - cum[i]) / span or 0
		return a:Lerp(b, f), (b - a).Unit
	end
	return at, total
end

BUILD[5] = function(model: Model, base: CFrame, seatOff: Vector3, _bodyBox, part, _spec)
	-- 1. Снести всё, что не меш: старый хвост, глаза, ноги и клешни шаблона
	--    (часть без Decor2 — apply снял только помеченное).
	local body: MeshPart? = nil
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("MeshPart") then
			body = body or d
		elseif d:IsA("BasePart") then
			d:Destroy()
		end
	end
	assert(body, "scorpion: no MeshPart body")

	-- 2. Выровнять корпус по base (см. шапку): позиция та же, поворот — base.
	do
		local rel = base:ToObjectSpace(body.CFrame)
		body.CFrame = base * CFrame.new(rel.Position)
	end

	------------------------------------------------------------------
	-- кирпичики
	------------------------------------------------------------------
	local count = 0
	local function mk(size: Vector3, cf: CFrame, color: Color3, mat, shape)
		local p = part(model, size, base * cf, color, mat or PLASTIC, shape)
		p:SetAttribute("Decor2", true)
		count += 1
		return p
	end
	-- эллипсоид: Block + SpecialMesh Sphere (Ball с неравными сторонами — шар)
	local function ell(size: Vector3, cf: CFrame, color: Color3, mat)
		local p = mk(size, cf, color, mat)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	local function ball(d: number, pos: Vector3, color: Color3, mat)
		return mk(Vector3.new(d, d, d), CFrame.new(pos), color, mat, BALL)
	end
	-- цилиндр от a до b (цилиндр лежит вдоль локальной X)
	local function rod(a: Vector3, b: Vector3, d: number, color: Color3, mat)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, math.pi / 2, 0)
		return mk(Vector3.new(len, d, d), cf, color, mat, CYL)
	end
	-- шип: вытянутый эллипсоид от точки `at` вдоль `dir`, основанием в точке
	local function thorn(at: Vector3, dir: Vector3, d: number, len: number, color: Color3)
		local cf = CFrame.lookAt(at, at + dir) * CFrame.new(0, 0, -len * 0.42)
		return ell(Vector3.new(d, d, len), cf, color)
	end
	-- конечность: цепочка цилиндров по точкам с шарами в суставах;
	-- диаметр звена — dias[i], шар в стыке чуть толще звеньев.
	local function limb(pts: { Vector3 }, dias: { number }, color: Color3, joint: Color3)
		for i = 1, #pts - 1 do
			rod(pts[i], pts[i + 1], dias[i], color)
			if i < #pts - 1 then ball(math.max(dias[i], dias[i + 1]) * 1.3, pts[i + 1], joint) end
		end
	end
	-- кольцо из n коротких цилиндров: центр c, ось `axis`, радиус r
	local function ring(c: Vector3, axis: Vector3, r: number, n: number, d: number, color: Color3, mat)
		local cf = CFrame.lookAt(c, c + axis)
		local step = 2 * math.pi / n
		local chord = 2 * r * math.sin(step / 2) * 1.12
		for i = 0, n - 1 do
			local a = i * step
			-- точка на окружности в плоскости XY кадра, касательная — вдоль угла
			local at = cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0)
			local tangent = cf:VectorToWorldSpace(Vector3.new(-math.sin(a), math.cos(a), 0))
			local segCF = CFrame.lookAt(at.Position, at.Position + tangent) * CFrame.Angles(0, math.pi / 2, 0)
			mk(Vector3.new(chord, d, d), segCF, color, mat, CYL)
		end
	end
	local function frameAt(pos: Vector3, t: Vector3, n: Vector3): CFrame
		return CFrame.fromMatrix(pos, t:Cross(n), n, -t)
	end

	------------------------------------------------------------------
	-- 3. ХВОСТ: семь сегментов дугой над седоком, тельсон с жалом впереди
	------------------------------------------------------------------
	local root = Vector3.new(0, 3.6, -4.1)             -- за седлом, над задним колесом
	local top = math.max(seatOff.Y + 8.5, root.Y + 6)   -- макушка дуги над головой седока
	local function ty(f: number): number return root.Y + (top - root.Y) * f end
	local spine = {
		root,
		Vector3.new(0, ty(0.10), -5.0),
		Vector3.new(0, ty(0.35), -5.7),
		Vector3.new(0, ty(0.65), -5.3),
		Vector3.new(0, ty(0.885), -3.7),
		Vector3.new(0, ty(1.00), -1.6),
		Vector3.new(0, ty(0.97), -0.6),
		Vector3.new(0, ty(0.93), 0.2),
	}
	local at, total = polyline(catmull(spine, 16))
	local SEGS, OVER = 7, 0.30
	local Ls = total / (SEGS - (SEGS - 1) * OVER)
	local function dia(s: number): number return 1.45 + (0.72 - 1.45) * (s / total) end
	-- внешняя нормаль дуги: кривая лежит в плоскости x=0, снаружи — от центра завитка
	local function normal(t: Vector3): Vector3 return t:Cross(XAXIS).Unit end
	-- корневой бугор — ножка хвоста, к которой сходятся спинные пластины
	ball(1.55, root + Vector3.new(0, 0.15, 0.1), INK)
	for i = 0, SEGS - 1 do
		local s = Ls / 2 + i * Ls * (1 - OVER)
		local pos, t = at(s)
		local n = normal(t)
		local d = dia(s)
		local f = frameAt(pos, t, n)
		ell(Vector3.new(d, d * 1.08, Ls), f, INK)                                                  -- капсула
		ell(Vector3.new(d * 0.52, d * 0.3, Ls * 0.78), f * CFrame.new(0, d * 0.5, 0), RED)         -- спинной гребень
		for _, side in ipairs({ -1, 1 }) do                                                        -- боковые пластины
			ell(Vector3.new(d * 0.3, d * 0.72, Ls * 0.72), f * CFrame.new(side * d * 0.47, d * 0.04, 0), CHITIN)
		end
		if i >= 2 and i <= 5 then                                                                  -- шип на сегментах 3–6
			ell(Vector3.new(0.17, 0.95, 0.17), f * CFrame.new(0, d * 0.5, 0) * CFrame.Angles(math.rad(30), 0, 0) * CFrame.new(0, 0.34, 0), INK)
		end
	end
	-- швы: неоновое кольцо в каждом стыке (капсулы там тоньше — кольцо выглядывает)
	for i = 0, SEGS - 1 do
		local s = i == 0 and Ls * 0.12 or (Ls * 0.85 + (i - 1) * Ls * (1 - OVER))
		local pos, t = at(s)
		local D = dia(s) * (i == 0 and 0.95 or 0.84)
		mk(Vector3.new(0.14, D, D), frameAt(pos, t, normal(t)) * CFrame.Angles(0, math.pi / 2, 0), NEON, GLOW, CYL)
	end
	-- тельсон: луковица и загнутое вперёд-вниз жало
	local tPos, tT = at(total)
	local telson = tPos + tT * 0.35
	ell(Vector3.new(0.95, 0.95, 1.35), frameAt(telson, tT, normal(tT)), CHITIN)
	mk(Vector3.new(0.14, 0.72, 0.72), frameAt(tPos - tT * 0.25, tT, normal(tT)) * CFrame.Angles(0, math.pi / 2, 0), NEON, GLOW, CYL)
	-- жало заканчивается над головой седока и чуть впереди неё, не над
	-- рулём: макушка головы ≈ seat.Y + 5.5, кончик держится выше на студ
	local stingPts = catmull({
		telson + tT * 0.5,
		telson + Vector3.new(0, -0.1, 0.6),
		telson + Vector3.new(0, -0.45, 0.95),
		telson + Vector3.new(0, -0.85, 1.1),
		telson + Vector3.new(0, -1.15, 1.1),
	}, 3)
	local sAt, sTotal = polyline(stingPts)
	local STING = 4
	local prev = sAt(0)
	for i = 1, STING do
		local p = sAt(sTotal * i / STING)
		local d = 0.42 + (0.14 - 0.42) * ((i - 0.5) / STING)
		local neon = i == STING
		rod(prev, p, d, neon and NEON or INK, neon and GLOW or PLASTIC)
		if i < STING then ball(d * 1.15, p, i == STING - 1 and NEON or CHITIN, i == STING - 1 and GLOW or PLASTIC) end
		prev = p
	end
	local tip = sAt(sTotal)
	ball(0.2, tip, NEON, GLOW)
	-- Аттачменты для эффектов. Position в осях корпуса: WorldPosition до
	-- парентинга — это просто Position, и точка уезжала вдвое дальше.
	local function attach(name: string, pt: Vector3)
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = body.CFrame:PointToObjectSpace((base * CFrame.new(pt)).Position)
		a.Parent = body
	end
	attach("StingerTip", tip)

	------------------------------------------------------------------
	-- 4. НОГИ: три пары от бортов рамы, коготь на земле, шип на колене
	------------------------------------------------------------------
	local LEGS = {
		{ hip = Vector3.new(0.50, 2.30, 0.70), c1 = Vector3.new(1.30, 3.05, 1.10), knee = Vector3.new(2.35, 4.30, 1.70), ankle = Vector3.new(3.20, 2.00, 2.40), foot = Vector3.new(3.60, 0.10, 2.90) },
		{ hip = Vector3.new(0.60, 2.20, -1.30), c1 = Vector3.new(1.35, 3.00, -1.40), knee = Vector3.new(2.50, 4.35, -1.50), ankle = Vector3.new(3.40, 2.00, -1.60), foot = Vector3.new(3.85, 0.10, -1.70) },
		{ hip = Vector3.new(0.55, 2.30, -2.90), c1 = Vector3.new(1.30, 3.00, -3.30), knee = Vector3.new(2.35, 4.20, -3.90), ankle = Vector3.new(3.20, 1.90, -4.50), foot = Vector3.new(3.55, 0.10, -5.00) },
	}
	for _, L in ipairs(LEGS) do
		for _, side in ipairs({ -1, 1 }) do
			local m = Vector3.new(side, 1, 1)
			local hip, c1, knee, ankle, foot = L.hip * m, L.c1 * m, L.knee * m, L.ankle * m, L.foot * m
			ball(0.72, hip, CHITIN)                                                        -- тазобедренный, в борту рамы
			limb({ hip, c1, knee, ankle, foot }, { 0.50, 0.44, 0.36, 0.28 }, INK, CHITIN)
			-- пластина по бедру и шип на колене
			local fm = (c1 + knee) / 2
			local fdir = (knee - c1).Unit
			local out = Vector3.new(side, 0.35, 0).Unit
			ell(Vector3.new(0.24, 0.36, (knee - c1).Magnitude * 0.78), CFrame.lookAt(fm + out * 0.2, fm + out * 0.2 + fdir), CHITIN)
			thorn(knee, Vector3.new(side * 0.5, 1, (knee.Z - ankle.Z) * 0.2).Unit, 0.18, 0.75, INK)
			-- коготь: продолжение лапки в землю
			local tdir = (foot - ankle).Unit
			ell(Vector3.new(0.3, 0.3, 0.6), CFrame.lookAt(foot - tdir * 0.05, foot + tdir), INK)
		end
	end

	------------------------------------------------------------------
	-- 5. КЛЕШНИ: от рулевой колонки вперёд и наружу, коготь раскрыт вперёд
	------------------------------------------------------------------
	for _, side in ipairs({ -1, 1 }) do
		local m = Vector3.new(side, 1, 1)
		local shoulder = Vector3.new(0.95, 3.00, 1.95) * m
		local elbow = Vector3.new(2.00, 2.75, 3.30) * m
		local wrist = Vector3.new(2.20, 2.80, 4.40) * m
		ell(Vector3.new(0.32, 1.05, 0.95), CFrame.new(Vector3.new(0.70, 3.00, 1.85) * m), CHITIN)          -- плечевая пластина на борту колонки
		ball(0.80, shoulder, CHITIN)
		rod(shoulder, elbow, 0.50, INK)
		local hm, hdir = (shoulder + elbow) / 2, (elbow - shoulder).Unit
		ell(Vector3.new(0.62, 0.3, (elbow - shoulder).Magnitude * 0.8), CFrame.lookAt(hm + Vector3.new(0, 0.2, 0), hm + Vector3.new(0, 0.2, 0) + hdir), CHITIN)
		ball(0.62, elbow, CHITIN)
		rod(elbow, wrist, 0.50, INK)
		local fm, fdir = (elbow + wrist) / 2, (wrist - elbow).Unit
		ell(Vector3.new(0.9, 0.8, 1.25), CFrame.lookAt(fm, fm + fdir), CHITIN)                            -- вздутие предплечья
		ball(0.56, wrist, CHITIN)
		-- ладонь клешни
		local palm = Vector3.new(2.25, 2.85, 5.05) * m
		ell(Vector3.new(1.2, 0.85, 1.6), CFrame.new(palm), INK)
		ell(Vector3.new(0.95, 0.32, 1.25), CFrame.new(palm + Vector3.new(0, 0.32, 0)), CHITIN)
		-- неоновый шов по верху: от запястья по ладони и по неподвижному пальцу
		rod(Vector3.new(2.22, 3.30, 4.45) * m, Vector3.new(2.35, 3.27, 5.75) * m, 0.08, NEON, GLOW)
		rod(Vector3.new(2.52, 3.13, 5.70) * m, Vector3.new(2.55, 2.99, 6.45) * m, 0.07, NEON, GLOW)
		-- неподвижный палец (наружный) и подвижный (внутренний), раскрыты вперёд
		local fixed = { Vector3.new(2.55, 2.90, 5.60) * m, Vector3.new(2.63, 2.90, 6.15) * m, Vector3.new(2.50, 2.85, 6.70) * m }
		local mov = { Vector3.new(1.95, 2.95, 5.60) * m, Vector3.new(1.78, 3.00, 6.10) * m, Vector3.new(1.55, 3.00, 6.55) * m }
		limb(fixed, { 0.42, 0.30 }, INK, CHITIN)
		ball(0.22, fixed[3], INK)
		limb(mov, { 0.38, 0.26 }, INK, CHITIN)
		ball(0.2, mov[3], INK)
		-- зубы по внутренним кромкам, костяные
		local function teeth(pts, r, dirX)
			for k = 1, 4 do
				local f = 0.12 + (k - 1) * 0.24
				local seg = f < 0.5 and 1 or 2
				local ff = seg == 1 and f * 2 or (f - 0.5) * 2
				local p = pts[seg]:Lerp(pts[seg + 1], ff)
				local dir = Vector3.new(dirX, -0.12, 0.05).Unit
				ell(Vector3.new(0.13, 0.13, 0.34), CFrame.lookAt(p + dir * (r * 0.5 + 0.06), p + dir * 2), BONE)
			end
		end
		teeth(fixed, 0.36, -side)
		teeth(mov, 0.32, side)
	end

	------------------------------------------------------------------
	-- 6. ПАНЦИРЬ: пластины по верхней трубе, стопка спинных над корнем
	--    хвоста, рёбра и неоновые кольца на маховике, воротники
	------------------------------------------------------------------
	-- верх трубы по z (снято с вершин): плоские пластины внахлёст
	local tube = { { -1.35, 2.42 }, { -0.85, 2.48 }, { -0.35, 2.56 }, { 0.10, 2.72 }, { 0.55, 3.30 }, { 1.00, 3.32 }, { 1.35, 3.12 } }
	for i, e in ipairs(tube) do
		local z, y = e[1], e[2]
		local nxt = tube[math.min(i + 1, #tube)]
		local prv = tube[math.max(i - 1, 1)]
		local dir = Vector3.new(0, nxt[2] - prv[2], nxt[1] - prv[1]).Unit
		local c = Vector3.new(0, y + 0.08, z)
		ell(Vector3.new(1.05, 0.22, 0.8), CFrame.lookAt(c, c + dir), INK)
		if i % 2 == 0 then
			ell(Vector3.new(0.72, 0.1, 0.5), CFrame.lookAt(c + Vector3.new(0, 0.1, 0), c + Vector3.new(0, 0.1, 0) + dir), RED)
		end
	end
	for i = 1, #tube - 1 do
		local a, b = tube[i], tube[i + 1]
		rod(Vector3.new(0, a[2] + 0.2, a[1]), Vector3.new(0, b[2] + 0.2, b[1]), 0.07, NEON, GLOW)
	end
	-- стопка спинных пластин: от кромки седла назад на ножку хвоста
	local stack = { { -3.35, 4.20, 5 }, { -3.75, 4.35, 22 }, { -4.15, 4.62, 40 }, { -4.55, 5.05, 56 }, { -4.9, 5.6, 68 } }
	for i, e in ipairs(stack) do
		local c = Vector3.new(0, e[2], e[1])
		local cf = CFrame.new(c) * CFrame.Angles(math.rad(e[3]), 0, 0)
		ell(Vector3.new(1.5 - i * 0.08, 0.22, 0.95), cf, i % 2 == 0 and CHITIN or INK)
	end
	-- маховик: рёбра вокруг втулки, колпак втулки и неоновое кольцо с двух сторон
	local hub = Vector3.new(0, 1.95, 1.9)
	for _, side in ipairs({ -1, 1 }) do
		ball(0.5, hub + Vector3.new(side * 0.5, 0, 0), CHITIN)
		for k = 0, 5 do
			local a = k * math.pi / 3 + math.pi / 6
			local dir = Vector3.new(0, math.sin(a), math.cos(a))
			local c = hub + dir * 0.82 + Vector3.new(side * 0.47, 0, 0)
			ell(Vector3.new(0.12, 0.3, 0.55), CFrame.lookAt(c, c + dir), INK)
		end
		ring(hub + Vector3.new(side * 0.42, 0, 0), XAXIS, 1.18, 16, 0.11, NEON, GLOW)
	end
	-- воротники: подседельный штырь и рулевая колонка
	mk(Vector3.new(0.3, 0.72, 0.72), CFrame.new(0, 3.05, -2.13) * CFrame.Angles(0, 0, math.pi / 2), INK, PLASTIC, CYL)
	mk(Vector3.new(0.1, 0.64, 0.64), CFrame.new(0, 3.27, -2.13) * CFrame.Angles(0, 0, math.pi / 2), RED, PLASTIC, CYL)
	mk(Vector3.new(0.3, 1.2, 1.2), CFrame.new(0, 3.48, 2.06) * CFrame.Angles(0, 0, math.pi / 2), INK, PLASTIC, CYL)

	------------------------------------------------------------------
	-- 7. ГОЛОВА: маска на лице колонки под рулём, глаза, рот, хелицеры
	------------------------------------------------------------------
	ell(Vector3.new(1.25, 0.8, 0.6), CFrame.new(0, 3.92, 2.55), INK)
	for _, side in ipairs({ -1, 1 }) do
		local eye = Vector3.new(side * 0.38, 4.02, 2.78)
		ball(0.45, eye, NEON, GLOW)
		attach(side < 0 and "EyeL" or "EyeR", eye)
		ball(0.2, Vector3.new(side * 0.16, 3.70, 2.83), NEON, GLOW)
		ball(0.18, Vector3.new(side * 0.53, 3.78, 2.67), NEON, GLOW)
		-- хелицеры: два звена вперёд-вниз к кромке маховика
		limb({ Vector3.new(side * 0.32, 3.50, 2.70), Vector3.new(side * 0.42, 3.25, 3.15), Vector3.new(side * 0.30, 3.06, 3.50) }, { 0.2, 0.15 }, INK, CHITIN)
		ball(0.14, Vector3.new(side * 0.30, 3.06, 3.50), BONE)
	end
	rod(Vector3.new(-0.24, 3.55, 2.77), Vector3.new(0.24, 3.55, 2.77), 0.07, NEON, GLOW)
	return count
end

BikeDecor.BUILD = BUILD
return BikeDecor
