--!nonstrict
-- КОСМОС · слот 6 · A · Solar Flare Vine · Rare
-- Замысел (docs/sky-cosmos.md): лоза по обелиску, цветы — солнечные вспышки.
--
-- Растение — ОБЕЛИСК из обсидиана на двухступенчатом плинте: три
-- сужающихся яруса шафта (швы спрятаны под неоновыми поясами),
-- пирамидион из четырёх CornerWedgePart по квадрантам (правило
-- из крепости базы), на гранях — СОЗВЕЗДИЯ: неоновые точки, соединённые
-- линиями, как на стенах локации. По обелиску спиралью взбирается ЛОЗА
-- (два витка с половиной, тёмно-бирюзовая, с сердцевидными листьями
-- наружу и завитками усиков), вторая тонкая прядь вьётся встречно.
-- Цветы — СОЛНЕЧНЫЕ ВСПЫШКИ, каждая одной рамой нормалью наружу от
-- обелиска: белое неоновое ядро в горячей короне (два прозрачных ореола,
-- розовый и золотой), венчик из восьми золотых лепестков чашей,
-- ПРОТУБЕРАНЦЫ — восемь трубок-петель, выходящих из ядра, взмывающих
-- над лепестками и возвращающихся в ядро (как настоящие петли на солнце),
-- лучи-иглы веером и искры вокруг. Самая крупная вспышка — наверху
-- лозы на грани к зрителю (+Z: стенд и камера миниатюр смотрят со
-- стороны бо́льшего Z; первая сборка ставила её на −Z по ошибке дока —
-- фаза лозы и созвездия развёрнуты на π вокруг обелиска); два бутона
-- ещё сложены. Над вершиной
-- обелиска парит СОЛНЕЧНЫЙ ШАР с лучами — к нему лоза и тянется, от него
-- она и зажигает вспышки (ничто не висит без источника: шар стоит на
-- столбе света с острия пирамидиона). Ламп нет — Rare; свечение
-- материалом: ядра, петли, лепестки, созвездия, пояса, шар.
--
-- Семечко — СОЛНЕЧНОЕ ЯЙЦО: железная скорлупа в пыли, расколотая по
-- золотым светящимся швам, в расселине виден бело-золотой огонь, из
-- макушки уже вырываются три первых протуберанца, вокруг скорлупы
-- обвился первый усик лозы с парой листочков, над трещиной искры.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, mound, ring, speck, rib, vein, many, kernel, seam, freckle =
	Common.part, Common.tube, Common.mound, Common.ring, Common.speck, Common.rib, Common.vein, Common.many, Common.kernel, Common.seam, Common.freckle
local C = Common.C
local BALL, BLOCK = Common.BALL, Common.BLOCK
local NEON, SLATE = Common.NEON, Common.SLATE
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local rad = math.rad
local domeY = Kit.domeY

local M = {}

local OB, OB_L, OB_D = C(34, 32, 46), C(56, 52, 70), C(22, 20, 30)
local VINE, VINE_L = C(26, 72, 92), C(44, 108, 128)
local LEAF, LEAF_L = C(46, 60, 130), C(74, 92, 176)
local SOL_CORE, SOL_GOLD, SOL_HOT, SOL_ORANGE = C(255, 250, 225), C(255, 214, 110), C(255, 110, 150), C(255, 150, 70)
local SHELL, SHELL_D, SHELL_L = C(70, 66, 82), C(42, 40, 54), C(110, 104, 128)

-- ПИРАМИДА из четырёх CornerWedgePart по квадрантам: вершина у детали
-- в углу +X −Z, квадрант (−x, +z) без поворота, дальше по часовой
-- +90°, 180°, −90° (промерено на башнях крепости). `base` — центр
-- основания, B — сторона, H — высота. Цвет поднимается через
-- Common.part так же, как у всех деталей: пробная деталь отдаёт
-- поднятый тон и тут же сносится.
local function pyramid(m, base, B, H, color, mat)
	local probe = part(m, BLOCK, V3(0.1, 0.1, 0.1), CFrame.new(base), color, mat)
	local lifted = probe.Color
	probe:Destroy()
	for k = 0, 3 do
		local w = Instance.new("CornerWedgePart")
		w.Size = V3(B / 2, H, B / 2)
		w.CFrame = CFrame.new(base + V3(0, H / 2, 0)) * CFrame.Angles(0, rad(90 * k), 0) * CFrame.new(-B / 4, 0, B / 4)
		w.Color = lifted
		w.Material = mat or SP
		w.Anchored, w.CanCollide, w.CastShadow = true, false, false
		w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		w.Parent = m
	end
end

-- СОЗВЕЗДИЕ на грани: точки-звёзды в раме cf (плоскость XY, +Z — наружу
-- от грани), соединённые линиями подряд. `pts` — список {x, y}.
local function constellation(m, cf, pts, s, color)
	local prev
	for i, p in ipairs(pts) do
		local at = (cf * CFrame.new(p[1] * s, p[2] * s, 0.06)).Position
		local d = (i == 1 or i == #pts) and 0.34 or 0.24
		part(m, BALL, V3(d, d, d), CFrame.new(at), color, NEON)
		if prev then
			local v = vein(m, prev, at, 0.08, color, NEON)
			if v then
				v.Transparency = 0.35
			end
		end
		prev = at
	end
end

-- СЕРДЦЕВИДНЫЙ ЛИСТ лозы: две лопасти и остриё, наружу вдоль dir
-- из точки at; золотая жилка по середине.
local function heartLeaf(m, at, dir, len, colA, colB)
	local mid = at + dir * (len * 0.45)
	local cf = CFrame.lookAt(mid, mid + dir)
	local side = cf.RightVector
	for s = -1, 1, 2 do
		part(m, BALL, V3(len * 0.5, 0.26, len * 0.66), cf * CFrame.new(s * len * 0.2, 0, -len * 0.06) * CFrame.Angles(0, 0, rad(s * 14)),
			(s > 0) and colA or colB, SP)
	end
	part(m, BALL, V3(len * 0.42, 0.24, len * 0.6), cf * CFrame.new(0, 0.04, len * 0.24), colA, SP)
	local v = rib(m, at + dir * 0.2, at + dir * (len * 0.8) + side * 0, 0.1, SOL_GOLD, NEON)
	if v then
		v.Transparency = 0.3
	end
end

-- УСИК: спираль из точки at, закручивается в плоскости, наклонённой
-- к dir, сужается к кончику.
local function tendril(m, at, dir, r, seed)
	local rng = Random.new(seed)
	local up = V3(0, 1, 0)
	local side = dir:Cross(up).Unit
	local pts = {}
	local n = many(6, 4)
	for i = 0, n do
		local t = i / n
		local a = t * math.pi * 2.2
		local rr = r * (1 - t * 0.55)
		pts[i + 1] = at + dir * (r * 0.6 + t * r * 1.2) + side * (math.cos(a) * rr - rr * 0.3) + up * (math.sin(a) * rr + rng:NextNumber(-0.05, 0.05))
	end
	tube(m, pts, 0.3, 0.1, VINE_L, VINE, SP)
end

-- СОЛНЕЧНАЯ ВСПЫШКА в раме face (+Y — нормаль наружу), масштаб s.
local function flare(m, face, s, full, seed)
	local rng = Random.new(seed)
	-- ядро и корона
	part(m, BALL, V3(1.1 * s, 1.1 * s, 1.1 * s), face * CFrame.new(0, 0.5 * s, 0), SOL_CORE, NEON)
	local cor = part(m, BALL, V3(2.6 * s, 2.2 * s, 2.6 * s), face * CFrame.new(0, 0.6 * s, 0), SOL_HOT, SP)
	cor.Transparency = 0.7
	local halo = part(m, BALL, V3(4.2 * s, 3.0 * s, 4.2 * s), face * CFrame.new(0, 0.7 * s, 0), SOL_GOLD, SP)
	halo.Transparency = 0.86
	-- венчик: восемь золотых лепестков чашей к нормали
	local np = many(8, 5)
	local L = 2.4 * s
	for k = 0, np - 1 do
		local a = (k / np) * math.pi * 2 + rng:NextNumber(-0.06, 0.06)
		local cf = face * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-34), 0, 0) * CFrame.new(0, 0, L * 0.5)
		part(m, BALL, V3(1.0 * s, 0.3 * s, L), cf, (k % 2 == 0) and SOL_GOLD or SOL_ORANGE, NEON)
		part(m, BALL, V3(0.6 * s, 0.34 * s, L * 0.6), cf * CFrame.new(0, 0.02 * s, -L * 0.1), SOL_CORE, NEON)
	end
	-- протуберанцы: петли из ядра над лепестками и обратно в ядро
	local nl = many(full and 8 or 6, 4)
	for k = 0, nl - 1 do
		local a = (k / nl) * math.pi * 2 + 0.2
		local da = 0.3
		local R, H = 2.8 * s * rng:NextNumber(0.85, 1.15), 1.6 * s * rng:NextNumber(0.8, 1.2)
		local r0 = 0.5 * s
		local pts = {
			(face * CFrame.new(math.cos(a - da) * r0, 0.4 * s, math.sin(a - da) * r0)).Position,
			(face * CFrame.new(math.cos(a - da * 0.6) * R * 0.7, H * 0.85, math.sin(a - da * 0.6) * R * 0.7)).Position,
			(face * CFrame.new(math.cos(a) * R, H, math.sin(a) * R)).Position,
			(face * CFrame.new(math.cos(a + da * 0.6) * R * 0.7, H * 0.85, math.sin(a + da * 0.6) * R * 0.7)).Position,
			(face * CFrame.new(math.cos(a + da) * r0, 0.4 * s, math.sin(a + da) * r0)).Position,
		}
		local before = #m:GetChildren()
		tube(m, pts, 0.36 * s, 0.28 * s, (k % 2 == 0) and SOL_HOT or SOL_ORANGE, SOL_HOT, NEON)
		local kids = m:GetChildren()
		for i = before + 1, #kids do
			kids[i].Transparency = 0.12
		end
	end
	-- лучи-иглы веером в плоскости лица
	local nr = many(full and 14 or 10, 6)
	for k = 0, nr - 1 do
		local a = (k / nr) * math.pi * 2 + 0.15
		local len = (1.8 + (k % 2) * 1.0) * s
		local cf = face * CFrame.new(0, 0.3 * s, 0) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.new(0, 0, 1.5 * s + len * 0.5)
		local ray = part(m, BALL, V3(0.2 * s, 0.14 * s, len), cf, (k % 3 == 0) and SOL_CORE or SOL_GOLD, NEON)
		ray.Transparency = 0.3
	end
	-- искры
	speck(m, (face * CFrame.new(0, 2.0 * s, 0)).Position, 3.2 * s, 1.6 * s, many(7, 3), 0.28 * s, { SOL_CORE, SOL_GOLD, SOL_HOT }, seed, NEON)
end

-- БУТОН вспышки: ядро в сложенных лепестках-чешуях, из щелей свет.
local function flareBud(m, face, s)
	part(m, BALL, V3(1.2 * s, 1.6 * s, 1.2 * s), face * CFrame.new(0, 0.7 * s, 0), SOL_GOLD, NEON)
	local n = many(6, 4)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2
		part(m, BALL, V3(0.9 * s, 0.34 * s, 2.0 * s), face * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles(rad(-70), 0, 0) * CFrame.new(0, 0, 0.9 * s), (k % 2 == 0) and VINE or VINE_L, SP)
	end
end

function M.plant(m)
	local RX = 10
	local GROUND = RX * (0.57 - Common.PAD)
	local function groundAt(rr)
		return math.max(domeY(RX, rr), GROUND)
	end
	local rng = Random.new(5501)

	----------------------------------------------------------------
	-- Земля: пыль, кратеры, камешки, рунные камни у плинта
	----------------------------------------------------------------
	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	ring(m, V3(0, GROUND, 0), 7.8, 14, 1.3, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 5502, SLATE, 0.4, 0.6)
	Kit.crater(m, V3(-6.2, GROUND, 2.2), 1.3, Kit.DUST_L, Kit.INK, 5503)
	Kit.crater(m, V3(5.4, GROUND, -4.2), 1.0, Kit.DUST_L, Kit.INK, 5504)
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.8
		local at = V3(math.cos(a) * 5.6, groundAt(5.6) + 0.6, math.sin(a) * 5.6)
		local cf = CFrame.new(at) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), -a, rng:NextNumber(-0.25, 0.25))
		part(m, BLOCK, V3(0.9, 1.7, 0.5), cf, OB_L, SLATE)
		local g = part(m, BLOCK, V3(0.16, 0.9, 0.12), cf * CFrame.new(0.1, 0.2, -0.24), Kit.CYAN, NEON)
		g.Transparency = 0.2
	end

	----------------------------------------------------------------
	-- Обелиск: плинт, три яруса, пояса, пирамидион
	----------------------------------------------------------------
	part(m, BLOCK, V3(7.2, 1.0, 7.2), CFrame.new(0, GROUND + 0.4, 0), OB_L, SLATE)
	part(m, BLOCK, V3(5.4, 0.9, 5.4), CFrame.new(0, GROUND + 1.3, 0), OB, SLATE)
	local Y0 = GROUND + 1.7
	local tiers = { { 3.0, 5.4 }, { 2.7, 5.2 }, { 2.4, 5.0 } }
	local y = Y0
	local function halfWidthAt(yy)
		local t = math.clamp((yy - Y0) / 15.6, 0, 1)
		return 1.5 - 0.3 * t
	end
	for i, tr in ipairs(tiers) do
		part(m, BLOCK, V3(tr[1], tr[2], tr[1]), CFrame.new(0, y + tr[2] / 2, 0), (i % 2 == 0) and OB_L or OB, SLATE)
		y += tr[2]
		if i < #tiers then
			local band = part(m, BLOCK, V3(tr[1] + 0.12, 0.3, tr[1] + 0.12), CFrame.new(0, y, 0), Kit.CYAN, NEON)
			band.Transparency = 0.25
		end
	end
	local APEX_BASE = V3(0, y, 0)
	pyramid(m, APEX_BASE, 2.4, 2.6, OB_D, SLATE)
	local APEX = APEX_BASE + V3(0, 2.6, 0)
	-- созвездия на трёх гранях: к зрителю (+Z — рама без поворота,
	-- её +Z и есть наружу), −X, +X; на грядочной плотности остаются
	-- первые две, и первая обязана быть лицевой
	local faces = {
		{ CFrame.new(0, Y0 + 2.7, 1.5), { { -0.6, -1.6 }, { -0.2, -0.6 }, { 0.5, 0.2 }, { 0.2, 1.4 }, { -0.5, 1.9 } } },
		{ CFrame.new(-1.35, Y0 + 8.0, 0) * CFrame.Angles(0, -math.pi / 2, 0), { { -0.5, -1.8 }, { 0.4, -0.9 }, { -0.3, 0.3 }, { 0.5, 1.2 } } },
		{ CFrame.new(1.35, Y0 + 12.2, 0) * CFrame.Angles(0, math.pi / 2, 0), { { 0.4, -1.6 }, { -0.4, -0.7 }, { 0.3, 0.4 }, { -0.2, 1.5 }, { 0.5, 1.9 } } },
		{ CFrame.new(0, Y0 + 13.4, 1.2), { { -0.4, -1.2 }, { 0.3, -0.3 }, { -0.2, 0.9 } } },
	}
	for i = 1, many(#faces, 2) do
		constellation(m, faces[i][1], faces[i][2], 1.0, (i % 2 == 0) and Kit.MAGENTA or Kit.CYAN)
	end

	----------------------------------------------------------------
	-- Солнечный шар над вершиной на столбе света с острия
	----------------------------------------------------------------
	local SUN = APEX + V3(0, 4.6, 0)
	local pillar = part(m, BALL, V3(0.7, 5.2, 0.7), CFrame.new(APEX + V3(0, 2.2, 0)), SOL_CORE, NEON)
	pillar.Transparency = 0.45
	part(m, BALL, V3(2.4, 2.4, 2.4), CFrame.new(SUN), SOL_CORE, NEON)
	local sunHalo = part(m, BALL, V3(4.4, 4.4, 4.4), CFrame.new(SUN), SOL_GOLD, SP)
	sunHalo.Transparency = 0.7
	local nsr = many(10, 6)
	for k = 0, nsr - 1 do
		local a = (k / nsr) * math.pi * 2
		local len = 2.0 + (k % 2) * 1.0
		local cf = CFrame.new(SUN) * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.9 + len * 0.5, 0)
		local ray = part(m, BALL, V3(0.24, len, 0.24), cf, (k % 2 == 0) and SOL_GOLD or SOL_HOT, NEON)
		ray.Transparency = 0.25
	end
	-- два протуберанца на самом шаре — петли в его плоскости
	for k = 0, many(2, 1) - 1 do
		local a = k * math.pi + 0.6
		local pts = {}
		for i = 0, 5 do
			local t = i / 5
			local ang = a - 0.5 + t * 1.0
			local rr = 1.2 + math.sin(t * math.pi) * 1.6
			pts[i + 1] = SUN + V3(math.cos(ang) * rr, math.sin(ang) * rr, 0.3 * (k * 2 - 1))
		end
		local before = #m:GetChildren()
		tube(m, pts, 0.34, 0.26, SOL_HOT, SOL_ORANGE, NEON)
		local kids = m:GetChildren()
		for i = before + 1, #kids do
			kids[i].Transparency = 0.15
		end
	end

	----------------------------------------------------------------
	-- Лоза: спираль вокруг шафта, листья наружу, усики, вспышки
	----------------------------------------------------------------
	local TURNS = 2.4
	-- фаза выбрана так, чтобы на t = 0.92 лоза стояла на грани к зрителю (+Z)
	local TH0 = math.pi / 2 - TURNS * 2 * math.pi * 0.92
	local yLo, yHi = GROUND + 0.4, Y0 + 15.6 + 0.8
	local function vineAt(t)
		local yy = yLo + (yHi - yLo) * t
		local a = TH0 + t * TURNS * 2 * math.pi
		local r = halfWidthAt(yy) + 0.62
		return V3(math.cos(a) * r, yy, math.sin(a) * r), V3(math.cos(a), 0, math.sin(a))
	end
	local nv = many(40, 16)
	local vpts = {}
	for i = 0, nv do
		local p = vineAt(i / nv)
		vpts[i + 1] = p
	end
	tube(m, vpts, 0.95, 0.45, VINE, VINE_L, SP)
	-- корень лозы уходит в пыль у плинта
	tube(m, { vpts[1], vpts[1] + V3(-0.6, -0.5, -0.4), vpts[1] + V3(-1.6, -0.8, -1.2) }, 0.95, 0.5, VINE, VINE_L, SP)
	-- вторая тонкая прядь встречно
	local nv2 = many(30, 12)
	local v2 = {}
	for i = 0, nv2 do
		local t = 0.05 + (i / nv2) * 0.85
		local yy = yLo + (yHi - yLo) * t
		local a = TH0 + 1.4 - t * TURNS * 0.75 * 2 * math.pi
		local r = halfWidthAt(yy) + 0.4
		v2[i + 1] = V3(math.cos(a) * r, yy, math.sin(a) * r)
	end
	tube(m, v2, 0.42, 0.22, VINE_L, VINE, SP)
	-- листья наружу по главной лозе
	local nleaf = many(30, 10)
	for k = 1, nleaf do
		local t = (k - 0.5) / nleaf
		local p, out = vineAt(t)
		local yaw = rng:NextNumber(-0.6, 0.6)
		local dir = (out * math.cos(yaw) + V3(-out.Z, 0, out.X) * math.sin(yaw) + V3(0, rng:NextNumber(-0.35, 0.25), 0)).Unit
		heartLeaf(m, p + out * 0.3, dir, 2.2 + rng:NextNumber(-0.4, 0.5), (k % 2 == 0) and LEAF or LEAF_L, LEAF_L)
	end
	-- листочки на тонкой пряди
	for k = 1, many(10, 4) do
		local i = math.floor((k - 0.5) / 10 * nv2) + 1
		local p = v2[math.clamp(i, 1, #v2)]
		local out = V3(p.X, 0, p.Z).Unit
		heartLeaf(m, p, (out + V3(0, -0.2, 0)).Unit, 1.4, LEAF_L, LEAF)
	end
	-- усики
	for k = 1, many(5, 3) do
		local t = 0.12 + (k - 1) * 0.19
		local p, out = vineAt(t)
		tendril(m, p + out * 0.4, (out + V3(0, 0.3, 0)).Unit, 1.0 + (k % 2) * 0.3, 5520 + k)
	end
	-- вспышки: нормаль наружу и вверх на 18°, верхняя — самая крупная
	local flares = { { 0.2, 0.6 }, { 0.4, 0.72 }, { 0.58, 0.8 }, { 0.76, 0.76 }, { 0.92, 1.0 } }
	for k = 1, many(#flares, 3) do
		local t, s = flares[k][1], flares[k][2]
		local p, out = vineAt(t)
		local n = (out + V3(0, 0.32, 0)).Unit
		local at = p + out * 0.5
		local face = CFrame.lookAt(at, at + n) * CFrame.Angles(rad(-90), 0, 0)
		tube(m, { p, at }, 0.5 * s, 0.4 * s, VINE_L, VINE, SP)
		flare(m, face, s, true, 5530 + k)
	end
	-- бутоны
	for k = 1, many(2, 1) do
		local t = 0.33 + (k - 1) * 0.36
		local p, out = vineAt(t)
		local n = (out + V3(0, 0.5, 0)).Unit
		local at = p + out * 0.4
		tube(m, { p, at + n * 0.6 }, 0.4, 0.3, VINE_L, VINE, SP)
		flareBud(m, CFrame.lookAt(at + n * 0.6, at + n * 2) * CFrame.Angles(rad(-90), 0, 0), 0.7)
	end

	----------------------------------------------------------------
	-- Звёзды и пыль
	----------------------------------------------------------------
	for i = 1, many(3, 2) do
		local a = i * 2.1 + 0.4
		Kit.star(m, V3(math.cos(a) * 8.5, GROUND + 6 + i * 4.5, math.sin(a) * 8.5), 0.28, (i % 2 == 0) and Kit.CYAN or Kit.STAR, 3)
	end
	speck(m, V3(0, GROUND + 12, 0), 9, 9, many(26, 8), 0.3, { Kit.STAR, SOL_GOLD, Kit.CYAN }, 5540, NEON)
	speck(m, V3(0, GROUND + 0.9, 0), 8.0, 0.8, many(8, 3), 0.5, { Kit.DUST_L, Kit.IRON }, 5541, SLATE)
end

function M.seed(m)
	local rng = Random.new(5601)
	-- пыль
	part(m, BALL, V3(10.5, 1.0, 9.5), CFrame.new(0, 0.3, 0), Kit.DUST, SLATE)
	part(m, BALL, V3(5.4, 0.8, 4.6), CFrame.new(2.6, 0.4, 1.4), Kit.INK_L, SLATE)
	ring(m, V3(0, 0.5, 0), 5.0, 7, 1.2, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 5602, SLATE, 0.3, 0.55)
	Kit.crater(m, V3(-4.0, 0.5, -2.4), 0.9, Kit.DUST_L, Kit.INK, 5603)

	-- скорлупа: железное яйцо наискось, швы золотом, вмятины
	local RX, RY, RZ = 3.6, 4.2, 3.4
	local cf = CFrame.new(0.2, 4.4, 0) * CFrame.Angles(rad(-12), 0.5, rad(18))
	kernel(m, cf, RX, RY, RZ, SHELL, SHELL_D, SHELL_L, SLATE)
	freckle(m, cf, RX, RY, RZ, 7, 0.5, { SHELL_L, Kit.IRON }, 5604, SLATE, { -0.7, 0.6 })
	for k = 0, 2 do
		seam(m, cf, RX * 1.03, RY * 1.03, RZ * 1.03, k * 2.094 + 0.5, -0.8, 0.95, 5, 0.34, (k == 1) and SOL_CORE or SOL_GOLD, NEON)
	end
	-- расселина к зрителю (+Z) с огнём внутри
	do
		local n = cf:VectorToWorldSpace(V3(0, 0.3, 1).Unit)
		local pos = cf.Position + n * RZ * 0.9
		part(m, BALL, V3(1.0, 2.8, 1.0), CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, 0, rad(-14)), Kit.INK, SP)
		local fire = part(m, BALL, V3(0.7, 2.4, 1.2), CFrame.lookAt(pos + n * 0.2, pos + n) * CFrame.Angles(0, 0, rad(-14)), SOL_GOLD, NEON)
		fire.Transparency = 0.1
	end
	-- макушка расколота: чёрная щель, белое ядро, три протуберанца
	local top = cf * CFrame.new(0, RY * 0.9, 0)
	part(m, BALL, V3(2.6, 0.9, 2.0), top * CFrame.Angles(0, 0.3, 0), Kit.INK, SP)
	part(m, BALL, V3(1.4, 1.4, 1.4), top * CFrame.new(0, 0.3, 0), SOL_CORE, NEON)
	local glow = part(m, BALL, V3(2.6, 2.0, 2.6), top * CFrame.new(0, 0.5, 0), SOL_HOT, SP)
	glow.Transparency = 0.7
	local face = top * CFrame.new(0, 0.3, 0)
	for k = 0, many(3, 2) - 1 do
		local a = k * 2.094 + 0.4
		local R, H = 2.4 + k * 0.4, 3.0 + k * 0.8
		local pts = {
			(face * CFrame.new(math.cos(a - 0.35) * 0.4, 0.2, math.sin(a - 0.35) * 0.4)).Position,
			(face * CFrame.new(math.cos(a - 0.2) * R * 0.7, H * 0.85, math.sin(a - 0.2) * R * 0.7)).Position,
			(face * CFrame.new(math.cos(a) * R, H, math.sin(a) * R)).Position,
			(face * CFrame.new(math.cos(a + 0.2) * R * 0.7, H * 0.85, math.sin(a + 0.2) * R * 0.7)).Position,
			(face * CFrame.new(math.cos(a + 0.35) * 0.4, 0.2, math.sin(a + 0.35) * 0.4)).Position,
		}
		local before = #m:GetChildren()
		tube(m, pts, 0.4, 0.3, SOL_HOT, SOL_ORANGE, NEON)
		local kids = m:GetChildren()
		for i = before + 1, #kids do
			kids[i].Transparency = 0.12
		end
	end
	-- усик лозы обвивает скорлупу, два листочка
	local pts = {}
	local n = many(9, 6)
	for i = 0, n do
		local t = i / n
		local a = 0.8 + t * math.pi * 1.5
		local rr = RX * 1.05 + 0.3
		pts[i + 1] = cf.Position + V3(math.cos(a) * rr, -RY * 0.6 + t * RY * 1.1, math.sin(a) * rr)
	end
	tube(m, pts, 0.5, 0.26, VINE, VINE_L, SP)
	tube(m, { pts[1], pts[1] + V3(-0.6, -1.4, 0.6), V3(pts[1].X - 1.6, 0.6, pts[1].Z + 1.4) }, 0.5, 0.36, VINE, VINE_L, SP)
	heartLeaf(m, pts[math.floor(n * 0.5) + 1], V3(pts[math.floor(n * 0.5) + 1].X, 0, pts[math.floor(n * 0.5) + 1].Z).Unit, 1.8, LEAF, LEAF_L)
	heartLeaf(m, pts[n + 1], (V3(pts[n + 1].X, 0.4, pts[n + 1].Z)).Unit, 1.6, LEAF_L, LEAF)
	speck(m, top.Position + V3(0, 2.5, 0), 3.5, 2.5, many(7, 3), 0.28, { SOL_CORE, SOL_GOLD, SOL_HOT }, 5605 + rng:NextInteger(0, 2), NEON)
end

return M
