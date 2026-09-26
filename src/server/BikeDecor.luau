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
-- У кого декор шаблона (Decor2) остаётся: тренажёру строитель ДОБАВЛЯЕТ
-- седло к коврику, бутылке и полотенцу из шаблона, а не заменяет их.
local KEEP_TEMPLATE_DECOR = { [0] = true }

function BikeDecor.apply(spec, model: Model, base: CFrame, seatOff: Vector3, bodyBox, part)
	local build = BUILD[spec.id]
	if not build then return end
	if not KEEP_TEMPLATE_DECOR[spec.id] then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d:GetAttribute("Decor2") then d:Destroy() end
		end
	end
	local ok, err = pcall(build, model, base, seatOff, bodyBox, part, spec)
	if not ok then warn("[BikeDecor] " .. tostring(spec.id) .. ": " .. tostring(err)) end
end

-- ---------------------------------------------------------------------
-- СКОРПИОН (id 8, меш bike5; с 20 сентября 2026 — последний, за 4T:
-- владелец «скорпиона поставь самым дорогим»). Ему больше всего деталей.
-- Всё считается в осях `base` от растянутого корпуса: хвост из семи
-- сегментов дугой над седоком, три пары ног с земли, две клешни от рулевой
-- колонки, панцирь по верхней трубе, голова с глазами под рулём.
--
-- Что добыто на замере корпуса (вершины меша через EditableMesh):
-- - корпус в шаблоне повёрнут на −14.4° вокруг Y (все пять генераторных),
--   то есть в игре стоял криво под прямым седоком; здесь он выравнивается
--   по `base` — иначе задняя стойка уезжает на +0.9 по X, а руль на −0.8,
--   и декор, посчитанный по средней линии, стыкуется мимо;
-- - видимое седло на y 4.0–4.1 (шаблон z −2.4…−1.1, растянуто −3.5…−1.6),
--   а прежний SeatOffset 6.15 стоял на ПАРЯЩЕМ обрывке меша (y 5.75–6.5,
--   z −1.7…−0.5, 0.66 в ширину — не рисуется) — седок сидел в двух студах
--   над панцирем; с 18 сентября 2026 SeatOffset (0, 3.85, −1.75) — на
--   плато минус 0.2, как у остальных; хвост считает просвет от `seatOff`,
--   как велит контракт, поэтому проходит над головой при любом седле;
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

BUILD[8] = function(model: Model, base: CFrame, seatOff: Vector3, _bodyBox, part, _spec)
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
	--    С 18 сентября 2026 это делает `Bikes.fromTemplate` для всех шести
	--    шаблонов (BODY_YAW); здесь оставлено страховкой — уже no-op.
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

-- ---------------------------------------------------------------------
-- ТРЕНАЖЁР (bike0). Эллиптический тренажёр из Store — седла у него нет,
-- на нём стоят. Седок же обязан СИДЕТЬ (Seat), и прежде он сидел прямо
-- на балке (SeatOffset y 1.5) с педалями на уровне таза (PedalOffset
-- +1.0): колени у груди, руки у пола — «первый велик поломан» (владелец,
-- 18 сентября 2026). Теперь седло на стойке, как у спин-байка: седок
-- на 3.4, каретка с педалями на 1.4 перед площадками (генерный
-- PedalOffset −2.0 / +0.8), кисти на неподвижных рукоятях тренажёра
-- (x ±0.74, y 3.5–4.8, z 1.3 — Bikes ставит GripL/GripR на (±0.7, 4.4, 1.35),
-- то есть на них).
-- Стойка и седло строятся здесь, потому что в модели их нет; коврик,
-- бутылка и полотенце шаблона остаются — KEEP_TEMPLATE_DECOR.
-- Координаты в осях base: тренажёр не растягивается (STRETCH 1.0).
-- ---------------------------------------------------------------------
BUILD[0] = function(model: Model, base: CFrame, seatOff: Vector3, _bodyBox, part, _spec)
	local GREY = Color3.fromRGB(163, 162, 165)   -- рама тренажёра
	local DARK = Color3.fromRGB(99, 95, 98)      -- тёмные накладки балки
	local ACCENT = Color3.fromRGB(255, 0, 0)     -- красный бок маховика
	local count = 0
	local function mk(size: Vector3, cf: CFrame, color: Color3, shape)
		local p = part(model, size, base * cf, color, PLASTIC, shape)
		p:SetAttribute("Decor2", true)
		count += 1
		return p
	end
	local function ell(size: Vector3, cf: CFrame, color: Color3)
		local p = mk(size, cf, color)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
		return p
	end
	local x, y, z = seatOff.X, seatOff.Y, seatOff.Z
	-- стойка от балки (верх 1.22, накладки до 2.4 прячут низ) до седла;
	-- цилиндр лежит вдоль X — стоймя через поворот вокруг Z
	local bottom = 1.2
	local postTop = y - 0.22
	mk(Vector3.new(postTop - bottom, 0.34, 0.34), CFrame.new(x, (postTop + bottom) / 2, z) * CFrame.Angles(0, 0, math.pi / 2), GREY, CYL)
	mk(Vector3.new(0.26, 0.5, 0.5), CFrame.new(x, y - 0.34, z) * CFrame.Angles(0, 0, math.pi / 2), DARK, CYL)      -- хомут
	mk(Vector3.new(1.0, 0.16, 1.5), CFrame.new(x, y - 0.18, z - 0.1), DARK)                                          -- основание
	-- седло: широкая подушка сзади, узкий нос вперёд, красная полоса поверху
	ell(Vector3.new(1.5, 0.5, 2.1), CFrame.new(x, y + 0.02, z - 0.15), DARK)
	ell(Vector3.new(0.75, 0.4, 1.4), CFrame.new(x, y - 0.02, z + 0.75), DARK)
	ell(Vector3.new(1.1, 0.14, 1.5), CFrame.new(x, y + 0.2, z - 0.15), ACCENT)
	return count
end

-- ---------------------------------------------------------------------
-- ОБЩИЙ НАБОР для велосипедов ИЗ ДЕТАЛЕЙ (Phoenix, Comet, Seraph —
-- id 6–8; шасси — `Bikes.fromParts`, ориентиры его труб приходят
-- в `bodyBox.low`). Всё в осях base, детали помечены Decor2, как
-- у скорпиона; заякорены и проходимы через тот же `part`.
-- Правила формы из проекта: перо — пластина ОДНИМ эллипсоидом, стержень
-- поверх, кончик своим тоном, бородки по кромке на десятую за край
-- (иначе папоротник, а семь узких с зазорами — грабли: перья кладутся
-- внахлёст); обруч — цепочка коротких цилиндров по кольцу, не сплющенный
-- шар; кристалл — шестигранная призма из трёх повёрнутых блоков
-- (единственная угловатость, разрешённая кристаллу); звезда — два
-- скрещённых тонких блока. Ничто не висит без источника: хвосты и нимб
-- сидят на стойках от задней втулки, головы — на рулевой колонке.
-- ---------------------------------------------------------------------
local function kit(model: Model, base: CFrame, part)
	local K = { count = 0 }
	function K.mk(size: Vector3, cf: CFrame, color: Color3, mat, shape)
		local p = part(model, size, base * cf, color, mat or PLASTIC, shape)
		p:SetAttribute("Decor2", true)
		K.count += 1
		return p
	end
	function K.ell(size: Vector3, cf: CFrame, color: Color3, mat)
		local p = K.mk(size, cf, color, mat)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
		return p
	end
	function K.ball(d: number, pos: Vector3, color: Color3, mat)
		return K.mk(Vector3.new(d, d, d), CFrame.new(pos), color, mat, BALL)
	end
	function K.rod(a: Vector3, b: Vector3, d: number, color: Color3, mat)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2) * CFrame.Angles(0, math.pi / 2, 0)
		return K.mk(Vector3.new(len, d, d), cf, color, mat, CYL)
	end
	-- шип: вытянутый эллипсоид от `at` вдоль `dir`, основанием в точке
	function K.thorn(at: Vector3, dir: Vector3, d: number, len: number, color: Color3, mat)
		local cf = CFrame.lookAt(at, at + dir) * CFrame.new(0, 0, -len * 0.42)
		return K.ell(Vector3.new(d, d, len), cf, color, mat)
	end
	-- рама «вдоль dir с лицом normal»: X поперёк, Y — нормаль, −Z — вдоль.
	-- Нормаль ортогонализуется к dir, поэтому можно давать приблизительную.
	function K.frameOf(pos: Vector3, dir: Vector3, normal: Vector3): CFrame
		dir = dir.Unit
		local n = (normal - dir * normal:Dot(dir)).Unit
		return CFrame.fromMatrix(pos, dir:Cross(n), n, -dir)
	end
	-- Обруч: центр c, ось axis, радиус r, n сегментов толщиной d. Рама
	-- каждого сегмента — своя (fromMatrix по касательной и радиусу):
	-- lookAt по вертикальной оси вырождается, а нимб лежит горизонтально.
	function K.hoop(c: Vector3, axis: Vector3, r: number, n: number, d: number, color: Color3, mat)
		axis = axis.Unit
		local u = math.abs(axis.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
		local e1 = (u - axis * u:Dot(axis)).Unit
		local e2 = axis:Cross(e1)
		local step = 2 * math.pi / n
		local chord = 2 * r * math.sin(step / 2) * 1.12
		for i = 0, n - 1 do
			local a = i * step
			local radial = e1 * math.cos(a) + e2 * math.sin(a)
			local tangent = -e1 * math.sin(a) + e2 * math.cos(a)
			K.mk(Vector3.new(chord, d, d), CFrame.fromMatrix(c + radial * r, tangent, radial, tangent:Cross(radial)), color, mat, CYL)
		end
	end
	-- Перо от `root` вдоль `dir`, лицом `normal`. col = { plate, tip, shaft?,
	-- band? }: полоса — второй тон посередине (градиент феникса), кончик —
	-- эллипсоид на последней трети толще пластины, чтобы выглядывал.
	-- o.barbs — пар бородок (0–2), o.thick — толщина пластины, o.tipMat.
	function K.feather(root: Vector3, dir: Vector3, normal: Vector3, len: number, w: number, col, o)
		o = o or {}
		local f = K.frameOf(root, dir, normal)
		local th = o.thick or 0.12
		K.ell(Vector3.new(w, th, len), f * CFrame.new(0, 0, -len * 0.5), col.plate, o.mat)
		if col.band then
			K.ell(Vector3.new(w * 0.86, th * 1.3, len * 0.5), f * CFrame.new(0, 0, -len * 0.56), col.band, o.mat)
		end
		K.ell(Vector3.new(w * 0.5, th * 1.6, len * 0.32), f * CFrame.new(0, 0, -len * 0.86), col.tip, o.tipMat)
		K.mk(Vector3.new(len * 0.9, 0.09, 0.09), f * CFrame.new(0, th * 0.5 + 0.02, -len * 0.45) * CFrame.Angles(0, math.pi / 2, 0), col.shaft or col.tip, o.shaftMat or Enum.Material.Metal, CYL)
		local barbs = o.barbs or 0
		for k = 1, barbs do
			local t = barbs == 1 and 0.48 or 0.3 + 0.35 * (k - 1) / (barbs - 1)
			local half = w * 0.5 * math.sqrt(math.max(0, 1 - ((t - 0.5) * 2) ^ 2))
			for _, s in ipairs({ -1, 1 }) do
				K.ell(Vector3.new(w * 0.22, th, len * 0.16), f * CFrame.new(s * half * 1.1, 0, -len * t) * CFrame.Angles(0, s * math.rad(-18), 0), col.plate, o.mat)
			end
		end
	end
	-- Крыло: веер перьев из одной точки. u — направление первого (переднего)
	-- пера, b — куда веер закрывается (назад), lens — длины по порядку;
	-- нормаль = u × b (лицо крыла), перья стопкой по нормали, чтобы не
	-- мерцали. coverts — сколько коротких кроющих поверх основания.
	function K.wing(root: Vector3, u: Vector3, b: Vector3, lens: { number }, w: number, col, o)
		o = o or {}
		u = u.Unit
		b = (b - u * b:Dot(u)).Unit
		local n = u:Cross(b).Unit
		local n0, n1 = math.rad(o.from or -8), math.rad(o.to or 84)
		local N = #lens
		for i, len in ipairs(lens) do
			local a = n0 + (n1 - n0) * (i - 1) / (N - 1)
			local dir = u * math.cos(a) + b * math.sin(a)
			K.feather(root + n * ((i - (N + 1) / 2) * 0.05), dir, n, len, w, col, o)
		end
		local cov = o.coverts or 0
		for i = 1, cov do
			local a = n0 + (n1 - n0) * (i - 0.5) / cov
			local dir = u * math.cos(a) + b * math.sin(a)
			local len = (lens[math.clamp(math.round((i - 0.5) / cov * N), 1, N)]) * 0.42
			K.feather(root + n * (0.12 + (i % 2) * 0.05), dir, n, len, w * 0.72, o.covCol or col, { barbs = 0, thick = (o.thick or 0.12) })
		end
		return n
	end
	-- Кристалл — рецепт биома кристаллов (Plants/Crystal.luau, shard):
	-- ствол из трёх блоков на 0/60/120° вокруг оси, макушка — два
	-- сужающихся слоя тех же троек (эллипсоид на конце с земли читался
	-- капсулой-таблеткой — правило проекта), неоновая жила внутри.
	-- at — основание, dir — ось, r — радиус шестигранника; каждый второй
	-- блок чуть светлее, чтобы читались грани.
	function K.prism(at: Vector3, dir: Vector3, len: number, r: number, color: Color3, tr: number, core: Color3)
		-- +Y вдоль dir: у lookAt −Z смотрит на цель, −90° вокруг X кладёт на неё +Y
		local f = CFrame.lookAt(at, at + dir) * CFrame.Angles(math.rad(-90), 0, 0)
		local lite = color:Lerp(Color3.new(1, 1, 1), 0.25)
		local barrel = len * 0.7
		for k = 0, 2 do
			local p = K.mk(Vector3.new(r * 2, barrel, r * 1.16), f * CFrame.new(0, barrel * 0.5, 0) * CFrame.Angles(0, k * math.pi / 3, 0), k == 1 and lite or color)
			p.Transparency = tr
		end
		local tipH = len * 0.3
		for i = 0, 1 do
			local rr = r * (1 - i * 0.55)
			for k = 0, 2 do
				local p = K.mk(Vector3.new(rr * 2, tipH * 0.55, rr * 1.16), f * CFrame.new(0, barrel + tipH * (0.25 + i * 0.5), 0) * CFrame.Angles(0, k * math.pi / 3, 0), i == 0 and color or lite)
				p.Transparency = tr
			end
		end
		local c = K.mk(Vector3.new(r * 0.6, len * 0.85, r * 0.6), f * CFrame.new(0, len * 0.44, 0), core, GLOW)
		c.Transparency = 0.1
	end
	-- Звезда: два скрещённых тонких блока лицом по normal.
	function K.star(pos: Vector3, s: number, color: Color3, normal: Vector3, mat)
		local dir = math.abs(normal.Y) > 0.9 and Vector3.zAxis or Vector3.yAxis
		local f = K.frameOf(pos, dir, normal)
		K.mk(Vector3.new(s, 0.06, s * 0.24), f, color, mat or GLOW)
		K.mk(Vector3.new(s * 0.24, 0.06, s), f, color, mat or GLOW)
	end
	-- Крапины вдоль отрезка a→b: n штук, чуть над поверхностью трубы
	-- радиуса r, по кругу вокруг неё (детерминированно по номеру).
	function K.specks(a: Vector3, b: Vector3, n: number, r: number, d: number, color: Color3, mat)
		local dir = (b - a).Unit
		local side = math.abs(dir.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
		local e1 = (side - dir * side:Dot(dir)).Unit
		local e2 = dir:Cross(e1)
		for i = 1, n do
			local t = (i - 0.5) / n
			local ang = i * 2.399   -- золотой угол: точки не выстраиваются в ряд
			local off = (e1 * math.cos(ang) + e2 * math.sin(ang)) * (r + d * 0.3)
			K.ball(d * (0.8 + 0.4 * ((i * 7) % 3) / 2), a:Lerp(b, t) + off, color, mat)
		end
	end
	-- Аттачмент под эффекты (FX.AURAS ищет по имени): на детали `on`,
	-- Position в её осях — WorldPosition до парентинга не работает.
	function K.attach(on: BasePart, name: string, pt: Vector3)
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = on.CFrame:PointToObjectSpace((base * CFrame.new(pt)).Position)
		a.Parent = on
		return a
	end
	return K
end

-- Деталь шасси по имени (Tube, Fender, Joint, Saddle…): у них нет Decor2.
local function chassis(model: Model, name: string): { BasePart }
	local out = {}
	for _, d in ipairs(model:GetChildren()) do
		if d:IsA("BasePart") and d.Name == name and not d:GetAttribute("Decor2") then out[#out + 1] = d end
	end
	return out
end

-- ---------------------------------------------------------------------
-- ФЕНИКС (id 5). Огненная птица на шасси: голова с клювом и гребнем
-- из перьев-язычков на рулевой колонке (фигура на носу, как у драккара),
-- два крыла веером по бокам седла — перья оранжевые с золотой полосой
-- и неоновым красным кончиком, внахлёст, — хвост из пяти плюмажей со
-- стойки за задним колесом, кольцо огня по обеим сторонам переднего
-- колеса (оно тут за маховик), угли-бусины по трубам, язычки пламени
-- на крыльях. Лампа — в ауре (FX), пока сидят: тридцать ламп на игру.
-- ---------------------------------------------------------------------
BUILD[5] = function(model: Model, base: CFrame, _seatOff: Vector3, bodyBox, part, spec)
	local K = kit(model, base, part)
	local L = bodyBox.low
	local ORANGE = spec.color
	local GOLD = Color3.fromRGB(255, 205, 70)
	local CRIMSON = Color3.fromRGB(225, 40, 30)
	local REDN = Color3.fromRGB(235, 55, 30)      -- неон: вблизи выбеливается в оранжево-красный
	local YELN = Color3.fromRGB(255, 225, 110)
	local EMBER = Color3.fromRGB(255, 100, 25)
	local DARK = Color3.fromRGB(110, 36, 18)
	local PLUME = { plate = ORANGE, band = GOLD, tip = REDN, shaft = GOLD }
	local COVERT = { plate = CRIMSON, tip = GOLD, shaft = GOLD }

	-- ГОЛОВА на колонке: шея от макушки колонки вперёд-вверх, воротник
	-- перьев у основания шеи, череп, щёки, клюв из двух половин, глаза
	-- с зрачком, брови, гребень веером вверх-назад, два пучка по бокам.
	local neckA = L.headTop + Vector3.new(0, 0.1, 0.05)
	local N = Vector3.new(0, 5.55, 2.45)
	local H = Vector3.new(0, 6.1, 2.6)
	K.rod(neckA, N + Vector3.new(0, 0.2, 0.05), 0.55, ORANGE)
	K.ball(0.62, N, ORANGE)
	for i = 0, 5 do
		local a = i * math.pi / 3 + 0.3
		local out = Vector3.new(math.cos(a), -0.55, math.sin(a) * 0.6).Unit
		K.feather(neckA + Vector3.new(0, 0.25, 0), out, Vector3.new(0, 1, 0), 0.9, 0.42, COVERT, { barbs = 0, thick = 0.1 })
	end
	K.hoop(N + Vector3.new(0, -0.32, -0.02), Vector3.new(0, 1, 0.25), 0.42, 10, 0.12, EMBER, GLOW)
	K.ell(Vector3.new(1.15, 1.2, 1.55), CFrame.new(H), ORANGE)
	K.ell(Vector3.new(0.62, 0.52, 0.55), CFrame.new(N + Vector3.new(0, 0.12, 0.35)), GOLD)             -- горло
	for _, s in ipairs({ -1, 1 }) do
		K.ell(Vector3.new(0.5, 0.5, 0.7), CFrame.new(H + Vector3.new(s * 0.5, -0.15, 0.3)), GOLD)      -- щёки
		local eye = H + Vector3.new(s * 0.46, 0.2, 0.48)
		K.ball(0.34, eye, YELN, GLOW)
		K.ball(0.16, H + Vector3.new(s * 0.53, 0.22, 0.6), INK)
		K.ell(Vector3.new(0.5, 0.12, 0.3), CFrame.new(H + Vector3.new(s * 0.42, 0.45, 0.5)) * CFrame.Angles(0, 0, s * math.rad(-22)), CRIMSON) -- бровь
		K.attach(model.PrimaryPart, s < 0 and "EyeL" or "EyeR", eye)
	end
	-- клюв: верхняя половина шире и длиннее, нижняя короче и опущена, кончик тёмный
	local B0 = H + Vector3.new(0, -0.05, 0.68)
	K.ell(Vector3.new(0.62, 0.5, 1.3), K.frameOf(B0, Vector3.new(0, -0.18, 1), Vector3.new(0, 1, 0)) * CFrame.new(0, 0, -0.55), GOLD)
	K.ell(Vector3.new(0.5, 0.3, 0.95), K.frameOf(B0 + Vector3.new(0, -0.22, 0), Vector3.new(0, -0.36, 1), Vector3.new(0, 1, 0)) * CFrame.new(0, 0, -0.4), GOLD)
	K.ell(Vector3.new(0.3, 0.26, 0.4), CFrame.new(B0 + Vector3.new(0, -0.3, 1.15)), DARK)
	K.attach(model.PrimaryPart, "Beak", B0 + Vector3.new(0, -0.32, 1.3))
	-- гребень: семь язычков веером, от вперёд-вверх к назад, красный и оранжевый через один
	local C0 = H + Vector3.new(0, 0.45, -0.15)
	for i = 0, 6 do
		local a = math.rad(20 + 120 * i / 6)
		local dir = Vector3.new(0, math.sin(a), math.cos(a))
		local len = 1.3 + 1.0 * i / 6
		local col = i % 2 == 0 and { plate = CRIMSON, tip = YELN, shaft = GOLD } or { plate = ORANGE, tip = YELN, shaft = GOLD }
		K.feather(C0 + Vector3.new((i % 2 == 0 and 0.06 or -0.06), 0, 0), dir, Vector3.new(1, 0, 0), len, 0.45 + 0.03 * i, col, { barbs = 0, thick = 0.1, tipMat = GLOW })
	end
	K.attach(model.PrimaryPart, "CrestTip", C0 + Vector3.new(0, 1.1, -0.5))
	for _, s in ipairs({ -1, 1 }) do
		for j = 0, 1 do
			local dir = Vector3.new(s * 0.8, 0.45 + 0.35 * j, -0.7 + 0.3 * j).Unit
			K.feather(H + Vector3.new(s * 0.45, 0.15, -0.4), dir, Vector3.new(0, 1, s * 0.3), 1.2 - 0.2 * j, 0.4, COVERT, { barbs = 0, thick = 0.1, tipMat = GLOW })
		end
	end

	-- КРЫЛЬЯ веером от боков седла: наружу, вверх и чуть назад; перья
	-- внахлёст, кроющие поверх основания. Ядро крыла — точка для эффектов.
	local lens = { 4.0, 4.7, 5.2, 5.3, 5.1, 4.7, 4.2, 3.7, 3.2 }
	for _, s in ipairs({ -1, 1 }) do
		-- корень ниже и дальше бедра седока (бедро на x 0.05…1.05, y от 4.1)
		local root = Vector3.new(s * 1.0, 3.6, -1.4)
		K.ball(0.62, root, DARK)
		-- крыло круче, чем у птицы в полёте: плоское читалось ребром
		-- с носа и с аллеи, поднятое на ~50° видно отовсюду
		local u = Vector3.new(s * 0.9, 1.0, -0.15)
		local n = K.wing(root, u, Vector3.new(s * -0.2, 0.45, -1), lens, 1.05, PLUME, { barbs = 1, coverts = 5, covCol = COVERT })
		local core = K.ball(0.5, root + Vector3.new(s * 0.35, 0.3, -0.1), DARK)
		core.Name = s < 0 and "WingCoreL" or "WingCoreR"
		-- ядро крыла для ауры: середина среднего пера
		K.attach(model.PrimaryPart, s < 0 and "WingL" or "WingR", root + u.Unit * 2.4 + n * 0.3)
	end

	-- ХВОСТ: стойка от задней втулки назад-вверх, гузка, пять плюмажей веером назад
	local T0 = Vector3.new(0, 3.3, -5.0)
	K.rod(L.rear + Vector3.new(0, 0.3, -0.2), T0, 0.4, DARK)
	K.ball(0.7, T0, DARK)
	K.ell(Vector3.new(0.95, 0.75, 1.3), CFrame.new(T0 + Vector3.new(0, 0.2, -0.3)), ORANGE)
	for j = -2, 2 do
		local phi = math.rad(j * 15)
		local dir = Vector3.new(math.sin(phi) * 0.85, 0.8 + 0.06 * math.abs(j), -math.cos(phi)).Unit   -- вверх на ~40°: плоский веер торчал шестом назад
		local len = 4.8 - 0.55 * math.abs(j)
		K.feather(T0 + Vector3.new(0, 0.25 + 0.04 * j, -0.5), dir, Vector3.new(0, 1, 0.4), len, 1.0, PLUME, { barbs = 1 })
	end
	for j = -1, 1 do
		local dir = Vector3.new(j * 0.35, 0.55, -1).Unit
		K.feather(T0 + Vector3.new(0, 0.45, -0.4), dir, Vector3.new(0, 1, 0.4), 1.9, 0.7, COVERT, { barbs = 0 })
	end

	-- КОЛЬЦО ОГНЯ по обеим сторонам переднего колеса: обруч неона внутри
	-- обода и язычки наружу через один жёлтые
	for _, s in ipairs({ -1, 1 }) do
		local c = L.front + Vector3.new(s * 0.56, 0, 0)
		K.hoop(c, Vector3.xAxis, 1.12, 16, 0.2, EMBER, GLOW)
		for i = 0, 7 do
			local a = i * math.pi / 4 + (s > 0 and 0 or math.pi / 8)
			local radial = Vector3.new(0, math.sin(a), math.cos(a))
			K.thorn(c + radial * 1.18, (radial + Vector3.new(s * 0.25, 0, 0)).Unit, 0.32, 0.75, i % 2 == 0 and ORANGE or YELN, i % 2 == 0 and PLASTIC or GLOW)
		end
	end

	-- УГЛИ-БУСИНЫ по трубам и языки пламени на заднем крыле
	K.specks(L.cluster, L.headTop, 5, 0.22, 0.22, EMBER, GLOW)
	K.specks(L.bb, L.headBot, 5, 0.25, 0.22, EMBER, GLOW)
	for _, s in ipairs({ -1, 1 }) do
		K.specks(L.cluster + Vector3.new(s * 0.36, 0, 0), L.rear + Vector3.new(s * 0.42, 0, 0), 2, 0.14, 0.2, EMBER, GLOW)
	end
	for i = 0, 3 do
		local a = math.rad(50 - i * 22)
		local at = L.rear + Vector3.new(0, 0, 0) + Vector3.new(0, math.cos(a), -math.sin(a)) * (L.R + 0.5)
		K.thorn(at, Vector3.new(0, 0.7, -0.6).Unit, 0.28, 0.7 + 0.1 * i, i % 2 == 0 and YELN or EMBER, GLOW)
	end
	return K.count
end

-- ---------------------------------------------------------------------
-- КОМЕТА (id 6). Ледяная комета: каменное ядро в кристаллах на рулевой
-- колонке (самая большая призма смотрит вперёд-вверх), хвост из восьми
-- полупрозрачных пластин бирюзы и белого веером назад от стойки за
-- задним колесом с неоновыми прожилками, обледенелая рама — белые
-- крапины по трубам, сосульки с верхней трубы и руля, ледяные накладки, —
-- кольца-орбиты вокруг обоих колёс (по два, крест-накрест) с бусинами-
-- звёздами, звёзды-крапины у хвоста и ядра, россыпь кристаллов на стойке
-- и рогах руля. Стекла нет намеренно: во вьюпорте лавки Glass — молоко,
-- в мире ловит небо; лёд — SmoothPlastic с прозрачностью и неоновой жилой.
-- ---------------------------------------------------------------------
BUILD[6] = function(model: Model, base: CFrame, seatOff: Vector3, bodyBox, part, spec)
	local K = kit(model, base, part)
	local L = bodyBox.low
	local ICE = spec.color
	local WHITE = Color3.fromRGB(240, 250, 255)
	local TEAL = Color3.fromRGB(90, 225, 235)
	local GLOWW = Color3.fromRGB(200, 245, 255)
	local DEEP = Color3.fromRGB(40, 90, 160)
	local STONE = Color3.fromRGB(140, 165, 190)
	local STONE2 = Color3.fromRGB(105, 125, 150)

	-- ЯДРО на колонке: два камня с кратерами и восемь призм из них
	local Cc = Vector3.new(0, 5.35, 2.4)
	K.rod(L.headTop, Cc + Vector3.new(0, -0.3, 0), 0.5, DEEP)
	K.ell(Vector3.new(1.5, 1.35, 1.7), CFrame.new(Cc), STONE)
	K.ell(Vector3.new(1.0, 0.9, 1.1), CFrame.new(Cc + Vector3.new(0.38, -0.3, 0.32)), STONE2)
	for i, c in ipairs({ Vector3.new(0.45, 0.35, 0.55), Vector3.new(-0.55, 0.1, 0.5), Vector3.new(-0.2, -0.45, 0.6) }) do
		-- кратер: плоский диск по касательной, тонкая ось — по нормали камня
		local nrm = c.Unit
		K.ell(Vector3.new(0.4 - 0.05 * i, 0.12, 0.4 - 0.05 * i), K.frameOf(Cc + c * 0.98, nrm:Cross(Vector3.yAxis), nrm), STONE2)
	end
	local PR = {
		{ Vector3.new(0, 0.2, 0.5), Vector3.new(0, 0.55, 1), 2.8, 0.34, TEAL },
		{ Vector3.new(0.5, 0.45, 0.2), Vector3.new(0.8, 0.7, 0.3), 1.9, 0.25, ICE },
		{ Vector3.new(-0.5, 0.45, 0.1), Vector3.new(-0.8, 0.75, 0.2), 1.8, 0.24, TEAL },
		{ Vector3.new(0, 0.6, -0.2), Vector3.new(0, 1, -0.35), 2.1, 0.28, ICE },
		{ Vector3.new(0.4, -0.1, 0.7), Vector3.new(0.6, -0.1, 1), 1.4, 0.2, ICE },
		{ Vector3.new(-0.45, 0, 0.65), Vector3.new(-0.6, 0.05, 1), 1.3, 0.2, TEAL },
		{ Vector3.new(0.3, 0.5, -0.5), Vector3.new(0.5, 0.8, -0.7), 1.5, 0.22, TEAL },
		{ Vector3.new(-0.3, 0.55, -0.45), Vector3.new(-0.5, 0.8, -0.7), 1.5, 0.22, ICE },
	}
	for _, p in ipairs(PR) do K.prism(Cc + p[1], p[2], p[3], p[4], p[5], 0.28, GLOWW) end
	K.attach(model.PrimaryPart, "CometCore", Cc + Vector3.new(0, 0.35, 0.35))

	-- ХВОСТ: стойка, камешек, восемь пластин веером назад-вверх (белые
	-- и бирюзовые через одну, крайние ниже и короче), неоновая прожилка
	-- по каждой, три тонких стрелы между ними, кристаллы на камешке
	local T0 = Vector3.new(0, 3.7, -4.9)
	K.rod(L.rear + Vector3.new(0, 0.3, -0.3), T0, 0.36, DEEP)
	K.ball(0.9, T0, STONE)
	for j = 0, 7 do
		local phi = math.rad(-42 + 12 * j)
		local el = 0.2 + 0.45 * math.cos(phi)
		local dir = Vector3.new(math.sin(phi), el, -math.cos(phi)).Unit
		local len = 3.6 + 1.4 * math.cos(phi)
		local w = 1.2 + 0.6 * math.cos(phi)
		local f = K.frameOf(T0 + Vector3.new(0, 0.15 + 0.05 * (j % 2), -0.2), dir, Vector3.new(0, 1, 0.5))
		local plate = K.ell(Vector3.new(w, 0.1, len), f * CFrame.new(0, 0.06 * (j % 2), -len * 0.5), j % 2 == 0 and WHITE or TEAL)
		plate.Transparency = j % 2 == 0 and 0.42 or 0.5
		K.mk(Vector3.new(len * 0.85, 0.08, 0.08), f * CFrame.new(0, 0.08, -len * 0.48) * CFrame.Angles(0, math.pi / 2, 0), GLOWW, GLOW, CYL)
	end
	for j = -1, 1 do
		local dir = Vector3.new(j * 0.28, 0.5, -1).Unit
		K.rod(T0 + Vector3.new(0, 0.3, -0.3), T0 + Vector3.new(0, 0.3, -0.3) + dir * 5.4, 0.1, WHITE, GLOW)
	end
	for i, p in ipairs({ { Vector3.new(0, 0.9, 0.2), 1.4 }, { Vector3.new(0.7, 0.6, -0.2), 1.1 }, { Vector3.new(-0.7, 0.5, 0), 1.0 }, { Vector3.new(0.2, 0.6, 0.8), 0.9 } }) do
		K.prism(T0 + p[1] * 0.4, p[1], p[2], 0.17, i % 2 == 0 and ICE or TEAL, 0.28, GLOWW)
	end
	K.attach(model.PrimaryPart, "CometTail", T0 + Vector3.new(0, 0.3, -0.3))

	-- ОРБИТЫ вокруг колёс: два обруча крест-накрест на каждом, ось
	-- колеса наклонена на ±25°, три бусины-звезды на каждом обруче
	for _, hub in ipairs({ L.rear, L.front }) do
		for _, t in ipairs({ 1, -1 }) do
			local axis = Vector3.new(math.cos(math.rad(25)), t * math.sin(math.rad(25)), 0)
			K.hoop(hub, axis, L.R + 0.55, 18, 0.11, GLOWW, GLOW)
			local e1 = Vector3.new(0, 0, 1)
			local e2 = axis:Cross(e1)
			for k = 0, 2 do
				local a = k * 2.094 + (t > 0 and 0.4 or 1.5)
				K.ball(0.26, hub + (e1 * math.cos(a) + e2 * math.sin(a)) * (L.R + 0.55), WHITE, GLOW)
			end
		end
	end

	-- ИНЕЙ: крапины по трубам, вилке, рулю и крыльям; сосульки вниз;
	-- ледяные накладки на трубах; снег на седле
	K.specks(L.cluster, L.headTop, 7, 0.22, 0.18, WHITE)
	K.specks(L.bb, L.headBot, 7, 0.25, 0.18, WHITE)
	K.specks(L.bb, L.cluster, 3, 0.24, 0.16, WHITE)
	for _, s in ipairs({ -1, 1 }) do
		K.specks(L.cluster + Vector3.new(s * 0.36, 0, 0), L.rear + Vector3.new(s * 0.42, 0, 0), 3, 0.13, 0.16, WHITE)
		K.specks(L.headBot + Vector3.new(s * 0.45, 0, 0), L.front + Vector3.new(s * 0.45, 0, 0), 3, 0.15, 0.16, WHITE)
		K.specks(Vector3.new(s * 0.8, L.bar.Y, L.bar.Z), L.grip * Vector3.new(s, 1, 1), 3, 0.15, 0.16, WHITE)
	end
	for i = 0, 3 do
		local at = L.cluster:Lerp(L.headTop, 0.2 + 0.2 * i) + Vector3.new(0, -0.2, 0)
		local ic = K.thorn(at, Vector3.new(0, -1, 0.05), 0.2, 0.55 + 0.15 * (i % 2), WHITE)
		ic.Transparency = 0.3
	end
	for _, s in ipairs({ -1, 1 }) do
		local ic = K.thorn(Vector3.new(s * 0.8, L.bar.Y - 0.15, L.bar.Z - 0.4), Vector3.new(0, -1, 0), 0.18, 0.6, WHITE)
		ic.Transparency = 0.3
	end
	for i, e in ipairs({ { L.rear, -20 }, { L.rear, 20 }, { L.front, -15 }, { L.front, 25 } }) do
		-- сосульки с кромки крыла, по очереди с двух сторон
		local a = math.rad(e[2])
		local at = e[1] + Vector3.new(0, math.cos(a), math.sin(a)) * (L.R + 0.4)
		local ic = K.thorn(at + Vector3.new((i % 2 == 0 and 0.6 or -0.6), 0, 0), Vector3.new(0, -1, 0), 0.16, 0.5, WHITE)
		ic.Transparency = 0.3
	end
	for i, e in ipairs({ { L.cluster, L.headTop, 0.3 }, { L.cluster, L.headTop, 0.7 }, { L.bb, L.headBot, 0.35 }, { L.bb, L.headBot, 0.7 }, { L.headBot, L.headTop, 0.5 }, { L.bb, L.cluster, 0.5 } }) do
		local a, b = e[1], e[2]
		local at = a:Lerp(b, e[3]) + Vector3.new(0, 0.12, 0)
		local pl = K.ell(Vector3.new(0.7, 0.18, 1.1 + 0.1 * (i % 3)), K.frameOf(at, b - a, Vector3.new(0, 1, 0)), ICE)
		pl.Transparency = 0.35
	end
	local snow = K.ell(Vector3.new(1.4, 0.16, 1.7), CFrame.new(seatOff + Vector3.new(0, 0.24, -0.15)), WHITE)
	snow.Transparency = 0.1

	-- ЗВЁЗДЫ-КРАПИНЫ у хвоста и ядра
	for i, p in ipairs({ Vector3.new(1.4, 5.2, -6.2), Vector3.new(-1.6, 4.9, -6.8), Vector3.new(0.6, 6.1, -7.4), Vector3.new(-0.5, 5.6, -8.0),
		Vector3.new(1.1, 6.6, 3.1), Vector3.new(-1.2, 6.3, 2.6), Vector3.new(0.3, 7.2, 2.0), Vector3.new(2.1, 4.3, -5.0) }) do
		K.star(p, 0.5 + 0.08 * (i % 3), GLOWW, Vector3.new((i % 2) * 0.6 + 0.2, 0.3, 1))
	end
	-- кристаллы на концах руля
	for _, s in ipairs({ -1, 1 }) do
		K.prism(L.grip * Vector3.new(s, 1, 1) + Vector3.new(0, 0.1, -0.1), Vector3.new(s * 0.3, 0.5, -1), 1.0, 0.15, TEAL, 0.28, GLOWW)
	end
	return K.count
end

-- ---------------------------------------------------------------------
-- СЕРАФИМ (id 7). Финал лестницы, самый богатый из трёх: рама белая
-- с золотыми хомутами на узлах (шасси перекрашивается здесь), шесть
-- золотых крыльев — три пары: малые у рогов руля, большие у седла,
-- средние на стойке хвоста, — перья белые с золотым кончиком и стержнем,
-- внахлёст, кроющие поверх; НИМБ над головой седока — обруч неона
-- на золотом шесте, поднимающемся от задней втулки за спину седока
-- (нимб парит только у настоящих серафимов, у нашего есть источник),
-- внутри второй белый обруч и четыре звёздочки; свет — восемь
-- полупрозрачных белых пластин-лучей вниз-наружу от нимба и четыре
-- тонких неоновых луча вверх; золотое солнце на колонке.
-- ---------------------------------------------------------------------
BUILD[7] = function(model: Model, base: CFrame, seatOff: Vector3, bodyBox, part, _spec)
	local K = kit(model, base, part)
	local L = bodyBox.low
	local WHITE = Color3.fromRGB(250, 250, 252)
	local GOLD = Color3.fromRGB(255, 200, 80)
	local GOLDN = Color3.fromRGB(255, 210, 100)
	local WHITEN = Color3.fromRGB(255, 252, 235)
	local FEATHER = { plate = WHITE, tip = GOLD, shaft = GOLD }
	local COVERT = { plate = Color3.fromRGB(255, 240, 200), tip = GOLD, shaft = GOLD }

	-- рама белая, узлы и крылья золотые, седло белое
	for _, name in ipairs({ "Tube", "Fender", "Stem" }) do
		for _, p in ipairs(chassis(model, name)) do p.Color = WHITE; p.Material = PLASTIC end
	end
	for _, p in ipairs(chassis(model, "Joint")) do p.Color = GOLD; p.Material = Enum.Material.Metal end
	for _, p in ipairs(chassis(model, "Saddle")) do p.Color = WHITE end
	for _, p in ipairs(chassis(model, "Reflector")) do p.Color = GOLDN end
	-- золотые хомуты на трубах
	for _, e in ipairs({ { L.bb, L.headBot, 0.22 }, { L.bb, L.headBot, 0.78 }, { L.cluster, L.headTop, 0.25 }, { L.cluster, L.headTop, 0.75 }, { L.bb, L.cluster, 0.5 }, { L.headBot, L.headTop, 0.5 } }) do
		local a, b = e[1], e[2]
		local t = (b - a).Unit
		local p = a:Lerp(b, e[3])
		K.rod(p - t * 0.16, p + t * 0.16, 0.7, GOLD, Enum.Material.Metal)
	end
	for _, s in ipairs({ -1, 1 }) do
		local a, b = L.bb + Vector3.new(s * 0.42, 0, 0), L.rear + Vector3.new(s * 0.42, 0, 0)
		local p = a:Lerp(b, 0.5)
		K.rod(p - (b - a).Unit * 0.14, p + (b - a).Unit * 0.14, 0.44, GOLD, Enum.Material.Metal)
	end

	-- ТРИ ПАРЫ КРЫЛЬЕВ
	local seat = model.PrimaryPart
	for _, s in ipairs({ -1, 1 }) do
		-- малые у рогов руля: вперёд-наружу-вверх
		local r1 = Vector3.new(s * 0.95, L.bar.Y + 0.1, L.bar.Z - 0.05)
		K.ball(0.4, r1, GOLD, Enum.Material.Metal)
		K.wing(r1, Vector3.new(s * 0.9, 1.0, 0.2), Vector3.new(s * -0.15, 0.4, -1), { 1.6, 2.0, 2.25, 2.05, 1.7 }, 0.5, FEATHER, { barbs = 0, thick = 0.1, from = -5, to = 78 })
		-- большие у седла
		local r2 = Vector3.new(s * 1.0, 3.65, -1.35)   -- ниже и дальше бедра седока
		K.ball(0.6, r2, GOLD, Enum.Material.Metal)
		local n = K.wing(r2, Vector3.new(s * 0.9, 1.0, -0.15), Vector3.new(s * -0.25, 0.45, -1), { 3.6, 4.4, 5.0, 5.3, 5.2, 4.8, 4.3, 3.8, 3.3 }, 1.0, FEATHER, { barbs = 1, coverts = 5, covCol = COVERT })
		K.attach(seat, s < 0 and "WingL" or "WingR", r2 + Vector3.new(s * 0.9, 1.0, -0.15).Unit * 2.5 + n * 0.3)
		-- средние на стойке хвоста
		local r3 = Vector3.new(s * 0.55, 3.25, -4.5)
		K.rod(L.rear + Vector3.new(s * 0.42, 0.2, -0.2), r3, 0.3, GOLD, Enum.Material.Metal)
		K.ball(0.5, r3, GOLD, Enum.Material.Metal)
		K.wing(r3, Vector3.new(s * 0.7, 0.95, -0.45), Vector3.new(s * -0.2, 0.5, -1), { 2.4, 2.9, 3.4, 3.6, 3.3, 2.9, 2.5 }, 0.8, FEATHER, { barbs = 1, coverts = 3, covCol = COVERT, from = -5, to = 80 })
	end

	-- НИМБ на шесте: шест от задней втулки вверх за спину, три колена
	-- с шарами, бусины по нему; обруч неона над головой седока (макушка
	-- ≈ seat + 4.1, нимб на seat + 5.4), белый обруч внутри, звёздочки
	local mast = { Vector3.new(0, 3.3, -4.55), Vector3.new(0, 6.4, -4.4), Vector3.new(0, 8.6, -3.2), Vector3.new(0, seatOff.Y + 5.35, -2.55) }
	K.rod(L.rear + Vector3.new(0, 0.3, -0.3), mast[1], 0.3, GOLD, Enum.Material.Metal)
	for i = 1, #mast - 1 do
		K.rod(mast[i], mast[i + 1], 0.22, GOLD, Enum.Material.Metal)
		K.ball(0.34, mast[i], GOLD, Enum.Material.Metal)
	end
	K.specks(mast[1], mast[2], 3, 0.11, 0.16, GOLDN, GLOW)
	K.specks(mast[2], mast[3], 3, 0.11, 0.16, GOLDN, GLOW)
	local Hc = Vector3.new(0, seatOff.Y + 5.4, seatOff.Z)
	local axis = Vector3.new(0, 1, 0.18).Unit
	K.hoop(Hc, axis, 1.35, 24, 0.2, GOLDN, GLOW)
	K.hoop(Hc + axis * 0.05, axis, 1.0, 16, 0.1, WHITEN, GLOW)
	for k = 0, 3 do
		local a = k * math.pi / 2 + math.pi / 4
		local e1 = Vector3.new(1, 0, 0)
		local e2 = axis:Cross(e1)
		K.star(Hc + (e1 * math.cos(a) + e2 * math.sin(a)) * 1.35 + axis * 0.16, 0.55, GOLD, axis, Enum.Material.Metal)
	end
	K.attach(seat, "HaloTop", Hc + axis * 0.1)
	-- СВЕТ: восемь пластин-лучей вниз-наружу от обруча, четыре тонких
	-- неоновых луча вверх-наружу
	for k = 0, 7 do
		local a = k * math.pi / 4 + math.pi / 8
		local e1 = Vector3.new(1, 0, 0)
		local e2 = axis:Cross(e1)
		local radial = e1 * math.cos(a) + e2 * math.sin(a)
		local dir = (radial * math.cos(math.rad(38)) - axis * math.sin(math.rad(38))).Unit
		local at = Hc + radial * 1.3
		local ray = K.ell(Vector3.new(0.55, 0.06, 3.2), K.frameOf(at, dir, radial:Cross(dir)) * CFrame.new(0, 0, -1.6), WHITE)
		ray.Transparency = 0.55
	end
	for k = 0, 3 do
		local a = k * math.pi / 2
		local e1 = Vector3.new(1, 0, 0)
		local e2 = axis:Cross(e1)
		local radial = e1 * math.cos(a) + e2 * math.sin(a)
		local dir = (radial * math.cos(math.rad(28)) + axis * math.sin(math.rad(28))).Unit
		K.rod(Hc + radial * 1.35, Hc + radial * 1.35 + dir * 2.6, 0.07, WHITEN, GLOW)
	end

	-- золотое солнце на колонке, бусины на подседельной, белая подушка
	local sun = L.headTop + Vector3.new(0, 0.05, 0.42)
	K.mk(Vector3.new(0.16, 1.0, 1.0), CFrame.new(sun) * CFrame.Angles(0, math.pi / 2, 0), GOLD, Enum.Material.Metal, CYL)
	K.mk(Vector3.new(0.1, 0.5, 0.5), CFrame.new(sun + Vector3.new(0, 0, 0.08)) * CFrame.Angles(0, math.pi / 2, 0), WHITEN, GLOW, CYL)
	K.star(sun + Vector3.new(0, 0, 0.12), 1.4, GOLD, Vector3.new(0, 0, 1), Enum.Material.Metal)
	K.specks(L.bb, L.cluster, 3, 0.26, 0.14, GOLDN, GLOW)
	local cushion = K.ell(Vector3.new(1.85, 0.2, 2.45), CFrame.new(seatOff + Vector3.new(0, 0.18, 0)), WHITE)
	cushion.Transparency = 0
	K.hoop(seatOff + Vector3.new(0, 0.1, -0.1), Vector3.yAxis, 0.92, 12, 0.08, GOLD, Enum.Material.Metal)
	return K.count
end

BikeDecor.BUILD = BUILD
return BikeDecor
