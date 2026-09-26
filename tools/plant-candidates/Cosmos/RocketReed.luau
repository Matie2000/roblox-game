--!nonstrict
-- КОСМОС · слот 4 · B · Rocket Reed · Uncommon
-- Замысел (docs/sky-cosmos.md): тростник-ракеты, с огоньками из сопел.
--
-- Куртина тростника на выжженном пятачке: десять стеблей разной высоты
-- с коленцами и влагалищами листьев, у каждого на макушке вместо
-- метёлки — РАКЕТА носом вверх: веретено корпуса, цветной конус с бусиной
-- на острие, пояс, иллюминатор с болтами лицом к зрителю (+Z: стенд
-- смотрят со стороны большего Z), три
-- стреловидных плавника (WedgePart, высокая грань к корпусу), заклёпки,
-- под ней сопло-колокол, и из сопла ВНИЗ — плазменное пламя тремя
-- вложенными языками (фиолет → бирюза → белое ядро) с искрами: огонь
-- лижет собственный стебель. Ракеты не могут взлететь, потому что
-- вросли, — кроме ОДНОЙ: она уже висит выше всех с длинным следом
-- пламени, а внизу остался обгорелый пенёк с дымком (след и есть её
-- источник). Листья — длинные ленты тростника, дугой от комля и от
-- коленец, с неоновой кромкой. Дымные кольца плывут над куртиной,
-- выдохнутые соплами. Ламп нет — Uncommon.
--
-- Семечко — РАКЕТА-ЛУКОВИЦА: пузатый корпус носом вверх сидит в пыли
-- на трёх плавниках-чешуях, по борту трещина со светом и иллюминатор,
-- из хвостового люка на макушке лезет росток с двумя листочками.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, tube, mound, ring, speck, vein, many, wedge =
	Common.part, Common.tube, Common.mound, Common.ring, Common.speck, Common.vein, Common.many, Common.wedge
local C = Common.C
local BALL, CYL = Common.BALL, Common.CYL
local NEON, SLATE = Common.NEON, Common.SLATE
local SP = Enum.Material.SmoothPlastic
local METAL = Enum.Material.Metal
local V3 = Vector3.new
local rad = math.rad
local domeY = Kit.domeY

local M = {}

local HULL, HULL_D = Kit.STAR_W, C(196, 200, 222)
local REED, REED_L, REED_D = C(44, 74, 118), C(66, 106, 160), C(30, 50, 86)
local LEAF, LEAF_L = C(38, 62, 112), C(58, 92, 150)
local SOOT, SMOKE = C(30, 28, 36), C(120, 118, 140)
local ACCENTS = { Kit.MAGENTA, Kit.CYAN, Kit.VIOLET_L }

-- РАКЕТА в раме R (начало — низ корпуса, +Y — нос, +Z — к зрителю),
-- масштаб s, цвет отделки acc, сила пламени `flame` (1 — у вросших,
-- больше — у улетевшей).
local function rocket(m, R, s, acc, flame, seed)
	local rng = Random.new(seed)
	part(m, BALL, V3(2.2 * s, 5.0 * s, 2.2 * s), R * CFrame.new(0, 2.5 * s, 0), HULL, SP)
	part(m, BALL, V3(1.9 * s, 3.2 * s, 1.9 * s), R * CFrame.new(0, 1.7 * s, 0), HULL_D, SP)
	part(m, BALL, V3(1.5 * s, 2.7 * s, 1.5 * s), R * CFrame.new(0, 4.95 * s, 0), acc, SP)
	part(m, BALL, V3(0.42 * s, 0.42 * s, 0.42 * s), R * CFrame.new(0, 6.25 * s, 0), Kit.STAR, NEON)
	-- пояса: цветной у носа, тёмный у кормы
	part(m, CYL, V3(0.26 * s, 2.28 * s, 2.28 * s), R * CFrame.new(0, 3.6 * s, 0) * CFrame.Angles(0, 0, rad(90)), acc, SP)
	part(m, CYL, V3(0.22 * s, 2.24 * s, 2.24 * s), R * CFrame.new(0, 1.1 * s, 0) * CFrame.Angles(0, 0, rad(90)), Kit.IRON, METAL)
	-- иллюминатор лицом к зрителю: обод, стекло, три болта
	local port = R * CFrame.new(0, 2.7 * s, 1.1 * s) * CFrame.Angles(0, rad(90), 0)
	part(m, CYL, V3(0.3 * s, 1.0 * s, 1.0 * s), port, Kit.IRON, METAL)
	local glass = part(m, CYL, V3(0.36 * s, 0.7 * s, 0.7 * s), port, Kit.CYAN, NEON)
	glass.Transparency = 0.25
	for i = 1, many(3, 2) do
		local a = (i / 3) * math.pi * 2 + 0.5
		part(m, BALL, V3(0.16 * s, 0.16 * s, 0.16 * s), R * CFrame.new(math.cos(a) * 0.56 * s, 2.7 * s + math.sin(a) * 0.56 * s, 1.2 * s), Kit.DUST_L, METAL)
	end
	-- заклёпки по корме
	local nr = many(8, 4)
	for i = 1, nr do
		local a = (i / nr) * math.pi * 2
		part(m, BALL, V3(0.14 * s, 0.14 * s, 0.14 * s), R * CFrame.new(math.cos(a) * 1.0 * s, 0.6 * s, math.sin(a) * 1.0 * s), Kit.IRON, METAL)
	end
	-- плавники: клин высокой гранью к корпусу, скат наружу-вниз; один
	-- назад (−Z), два по бокам — с лица видны оба, как на значке ракеты
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + rad(270) + rng:NextNumber(-0.05, 0.05)
		local fcf = R * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.new(0, 0.85 * s, 1.55 * s)
		wedge(m, V3(0.18 * s, 1.9 * s, 1.5 * s), fcf, acc, SP)
		local v = vein(m, (fcf * CFrame.new(0, -0.6 * s, -0.7 * s)).Position, (fcf * CFrame.new(0, -0.6 * s, 0.6 * s)).Position, 0.1 * s, Kit.STAR_W, SP)
		if v then
			v.Transparency = 0.2
		end
	end
	-- сопло: горловина и колокол
	part(m, CYL, V3(0.7 * s, 1.2 * s, 1.2 * s), R * CFrame.new(0, -0.15 * s, 0) * CFrame.Angles(0, 0, rad(90)), Kit.IRON, METAL)
	part(m, CYL, V3(0.55 * s, 1.7 * s, 1.7 * s), R * CFrame.new(0, -0.65 * s, 0) * CFrame.Angles(0, 0, rad(90)), SOOT, METAL)
	-- пламя вниз: три вложенных языка и искры
	local f = flame or 1
	local outer = part(m, BALL, V3(1.6 * s, 3.6 * s * f, 1.6 * s), R * CFrame.new(0, -0.9 * s - 1.5 * s * f, 0), Kit.VIOLET, NEON)
	outer.Transparency = 0.45
	local mid = part(m, BALL, V3(1.05 * s, 2.8 * s * f, 1.05 * s), R * CFrame.new(0, -0.9 * s - 1.15 * s * f, 0), Kit.CYAN, NEON)
	mid.Transparency = 0.22
	part(m, BALL, V3(0.55 * s, 1.8 * s * f, 0.55 * s), R * CFrame.new(0, -0.9 * s - 0.75 * s * f, 0), Kit.STAR_W, NEON)
	local ns = many(4, 2)
	for i = 1, ns do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0.5, 1.3) * s
		local sz = rng:NextNumber(0.14, 0.26) * s
		part(m, BALL, V3(sz, sz, sz), R * CFrame.new(math.cos(a) * d, -1.2 * s - rng:NextNumber(0.5, 3.4) * s * f, math.sin(a) * d), (i % 2 == 0) and Kit.CYAN or Kit.STAR, NEON)
	end
end

-- ЛИСТ-ЛЕНТА тростника: цепочка плоских долек по дуге от точки base
-- в сторону yaw, поднимается и провисает; неоновая кромка по каждой
-- дольке. Ширина сужается к кончику.
local function ribbon(m, base, yaw, len, rise, wid, k)
	-- три длинных дольки внахлёст, широкие и почти плашмя: четыре узких
	-- на ребре читались паучьими лапками
	-- дуга без провисания: лист тянется вверх-наружу и лишь клонит
	-- кончик (с провисанием в ту же высоту читалось коленом лапки)
	local pts = Common.arc(base, yaw, len, rise, rise * 0.45, 3, (k % 2 == 0) and 0.5 or -0.5)
	for i = 1, 3 do
		local a, b = pts[i], pts[i + 1]
		local midp = a:Lerp(b, 0.5)
		local w = wid * (1.1 - i * 0.26)
		local cf = CFrame.lookAt(midp, b) * CFrame.Angles(0, 0, rad((k % 2 == 0) and 10 or -10))
		part(m, BALL, V3(w, 0.24, (b - a).Magnitude * 1.4), cf, (i % 2 == 0) and LEAF or LEAF_L, SP)
		if i <= many(3, 2) then
			local v = vein(m, (cf * CFrame.new(w * 0.4, 0.08, -(b - a).Magnitude * 0.55)).Position, (cf * CFrame.new(w * 0.3, 0.08, (b - a).Magnitude * 0.55)).Position, 0.12, Kit.CYAN, NEON)
			if v then
				v.Transparency = 0.3
			end
		end
	end
end

-- ДЫМНОЕ КОЛЬЦО: трубка по окружности в раме cf, полупрозрачный дым.
local function smokeRing(m, cf, r, w)
	local pts = {}
	local n = many(12, 8)
	for i = 0, n do
		local a = (i / n) * math.pi * 2
		pts[i + 1] = (cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)).Position
	end
	local before = #m:GetChildren()
	tube(m, pts, w, w, SMOKE, Kit.DUST_L, SP)
	local kids = m:GetChildren()
	for i = before + 1, #kids do
		kids[i].Transparency = 0.55
	end
end

function M.plant(m)
	local RX = 10
	local GROUND = RX * (0.57 - Common.PAD)
	local function groundAt(rr)
		return math.max(domeY(RX, rr), GROUND)
	end
	local rng = Random.new(3701)

	mound(m, RX, Kit.DUST, Kit.INK_L, SLATE)
	-- выжженный пятачок под куртиной и кольцо пыли
	part(m, BALL, V3(9.6, 0.36, 9.0), CFrame.new(0, GROUND + 0.04, 0), SOOT, SLATE)
	part(m, BALL, V3(6.4, 0.3, 6.0), CFrame.new(0.4, GROUND + 0.12, -0.3), Kit.OBSIDIAN, SLATE)
	ring(m, V3(0, GROUND, 0), 7.8, 14, 1.4, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 3702, SLATE, 0.4, 0.6)
	Kit.crater(m, V3(6.0, GROUND, 2.6), 1.3, Kit.DUST_L, Kit.INK, 3703)
	Kit.crater(m, V3(-5.8, GROUND, -3.4), 1.0, Kit.DUST_L, Kit.INK, 3704)
	-- отстрелянные кольца сопел и болты в пыли
	for i = 1, many(4, 2) do
		local a = i * 1.7 + 0.2
		local rr = 6.0 + (i % 2) * 1.2
		local at = V3(math.cos(a) * rr, groundAt(rr) + 0.25, math.sin(a) * rr)
		part(m, CYL, V3(0.5, 1.5, 1.5), CFrame.new(at) * CFrame.Angles(0, a, rad(90 + (i % 2) * 70)), (i % 2 == 0) and Kit.IRON or SOOT, METAL)
	end

	----------------------------------------------------------------
	-- Стебли с ракетами: десять по рыхлому кольцу, разной высоты
	----------------------------------------------------------------
	local reeds = {
		{ a = 4.71, r = 1.2, h = 15.6, s = 1.0 }, { a = 0.4, r = 2.6, h = 12.4, s = 0.86 },
		{ a = 1.5, r = 2.2, h = 14.2, s = 0.92 }, { a = 2.5, r = 2.9, h = 10.8, s = 0.8 },
		{ a = 3.5, r = 2.4, h = 13.4, s = 0.9 }, { a = 5.6, r = 2.8, h = 11.6, s = 0.82 },
		{ a = 0.95, r = 3.9, h = 9.2, s = 0.72 }, { a = 3.0, r = 4.2, h = 8.6, s = 0.7 },
		{ a = 4.1, r = 3.8, h = 9.8, s = 0.74 }, { a = 5.2, r = 4.3, h = 8.0, s = 0.68 },
	}
	local nreed = many(#reeds, 5)
	local leafAnchors = {}
	for i = 1, nreed do
		local rd = reeds[i]
		local foot = V3(math.cos(rd.a) * rd.r, GROUND - 0.6, math.sin(rd.a) * rd.r)
		local lean = V3(math.cos(rd.a), 0, math.sin(rd.a)) * (0.16 * rd.h)
		local wob = V3(-math.sin(rd.a), 0, math.cos(rd.a)) * rng:NextNumber(-0.9, 0.9)
		local top = foot + lean + V3(0, rd.h, 0)
		local pts = {
			foot,
			foot + lean * 0.2 + V3(0, rd.h * 0.33, 0) + wob * 0.5,
			foot + lean * 0.55 + V3(0, rd.h * 0.66, 0) + wob,
			top,
		}
		tube(m, pts, 0.95 * rd.s + 0.2, 0.55 * rd.s + 0.1, REED, REED_L, SP)
		-- коленца-муфты и влагалище листа на среднем
		for j = 2, 3 do
			local p = pts[j]
			part(m, CYL, V3(0.5, 1.15 * rd.s + 0.25, 1.15 * rd.s + 0.25), CFrame.new(p) * CFrame.Angles(0, 0, rad(90)), REED_D, SP)
		end
		part(m, BALL, V3(1.4 * rd.s, 2.6 * rd.s, 1.4 * rd.s), CFrame.new(pts[3] + V3(0, 0.9, 0)), LEAF, SP)
		leafAnchors[#leafAnchors + 1] = { pts[2], rd.a }
		-- ракета: рама на макушке стебля, чуть с наклоном по стеблю,
		-- начало на 0.9 выше макушки, чтобы сопло село на стебель
		local R = CFrame.new(top + V3(0, 0.9 * rd.s, 0)) * CFrame.Angles(rad(rng:NextNumber(-4, 4)), 0, rad(-lean.X * 0.9))
		rocket(m, R, rd.s, ACCENTS[(i % 3) + 1], 1.0, 3710 + i)
	end

	----------------------------------------------------------------
	-- Листья-ленты: от комля наружу и от коленец
	----------------------------------------------------------------
	local nl = many(14, 6)
	for k = 1, nl do
		local a = (k / nl) * math.pi * 2 + 0.25
		local rr = 1.6 + (k % 3) * 0.8
		local base = V3(math.cos(a) * rr, GROUND + 0.2, math.sin(a) * rr)
		ribbon(m, base, a + rng:NextNumber(-0.3, 0.3), 6.0 + (k % 2) * 1.6, 5.2 + (k % 3) * 0.8, 2.4, k)
	end
	for k = 1, many(#leafAnchors, 3) do
		local an = leafAnchors[k]
		ribbon(m, an[1], an[2] + ((k % 2 == 0) and 0.7 or -0.7), 4.6, 3.4, 1.8, k + 1)
	end

	----------------------------------------------------------------
	-- Улетевшая: пенёк с обгорелой макушкой и дымком, над ним след
	-- пламени цепочкой тающих языков и сама ракета высоко и вкось
	----------------------------------------------------------------
	local stumpFoot = V3(-2.9, GROUND - 0.6, 3.6)
	local stumpTop = stumpFoot + V3(0.4, 4.2, -0.3)
	tube(m, { stumpFoot, stumpTop }, 1.1, 0.8, REED, REED_L, SP)
	part(m, BALL, V3(1.4, 0.8, 1.4), CFrame.new(stumpTop + V3(0, 0.2, 0)), SOOT, SLATE)
	for j = 1, many(3, 2) do
		local p = part(m, BALL, V3(1.0 + j * 0.4, 0.9 + j * 0.3, 1.0 + j * 0.4), CFrame.new(stumpTop + V3(0.3 * j, 1.0 + j * 1.1, -0.2 * j)), SMOKE, SP)
		p.Transparency = 0.5 + j * 0.12
	end
	local flyTop = V3(-6.4, 24.5, 1.4)
	local nt = many(7, 4)
	for j = 1, nt do
		local t = j / (nt + 1)
		local at = stumpTop:Lerp(flyTop - V3(0, 2.4, 0), t)
		local sz = 0.5 + t * 0.9
		local p = part(m, BALL, V3(sz, sz * 1.6, sz), CFrame.new(at) * CFrame.Angles(0, 0, rad(12)), (j % 2 == 0) and Kit.CYAN or Kit.VIOLET_L, NEON)
		p.Transparency = 0.6 - t * 0.35
	end
	local Rfly = CFrame.new(flyTop) * CFrame.Angles(rad(-6), 0, rad(-16))
	rocket(m, Rfly, 0.9, Kit.MAGENTA, 1.8, 3740)

	----------------------------------------------------------------
	-- Дымные кольца над куртиной, выдохнутые соплами
	----------------------------------------------------------------
	local rings = { { V3(3.2, 9.5, -3.4), 1.3 }, { V3(-3.8, 12.0, -2.0), 1.7 }, { V3(1.8, 15.5, 3.0), 2.1 }, { V3(-1.0, 18.6, -3.8), 2.5 } }
	for i = 1, many(#rings, 2) do
		local at, r = rings[i][1], rings[i][2]
		smokeRing(m, CFrame.new(at) * CFrame.Angles(rad(8 + i * 6), i * 0.8, rad(-6)), r, 0.42 + i * 0.06)
	end

	speck(m, V3(0, 14, 0), 9, 7, many(16, 6), 0.32, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 3750, NEON)
	speck(m, V3(0, GROUND + 0.9, 0), 8.4, 0.7, many(6, 3), 0.5, { Kit.DUST_L, Kit.IRON }, 3751, SLATE)
end

function M.seed(m)
	local rng = Random.new(3801)
	part(m, BALL, V3(12, 1.4, 11), CFrame.new(0, 0.4, 0), Kit.DUST, SLATE)
	ring(m, V3(0, 0.6, 0), 5.6, 8, 1.3, { Kit.DUST_L, Kit.IRON, Kit.INK_L }, 3802, SLATE, 0.3, 0.55)
	Kit.crater(m, V3(4.8, 0.55, -2.4), 1.0, Kit.DUST_L, Kit.INK, 3803)
	part(m, BALL, V3(6.4, 0.3, 6.0), CFrame.new(0, 0.9, 0), SOOT, SLATE)

	-- корпус-луковица носом вверх, чуть вкось
	local R = CFrame.new(0, 1.2, 0) * CFrame.Angles(rad(-6), 0.3, rad(9))
	part(m, BALL, V3(6.2, 8.4, 6.2), R * CFrame.new(0, 4.4, 0), HULL, SP)
	part(m, BALL, V3(5.2, 5.2, 5.2), R * CFrame.new(0, 2.8, 0), HULL_D, SP)
	part(m, BALL, V3(4.0, 4.4, 4.0), R * CFrame.new(0, 8.6, 0), Kit.MAGENTA, SP)
	part(m, BALL, V3(0.7, 0.7, 0.7), R * CFrame.new(0, 10.7, 0), Kit.STAR, NEON)
	part(m, CYL, V3(0.4, 6.0, 6.0), R * CFrame.new(0, 6.5, 0) * CFrame.Angles(0, 0, rad(90)), Kit.CYAN, SP)
	part(m, CYL, V3(0.4, 5.6, 5.6), R * CFrame.new(0, 1.8, 0) * CFrame.Angles(0, 0, rad(90)), Kit.IRON, METAL)
	-- иллюминатор к зрителю, заклёпки
	local port = R * CFrame.new(0, 4.6, 3.05) * CFrame.Angles(0, rad(90), 0)
	part(m, CYL, V3(0.5, 2.2, 2.2), port, Kit.IRON, METAL)
	local glass = part(m, CYL, V3(0.7, 1.5, 1.5), port, Kit.CYAN, NEON)
	glass.Transparency = 0.25
	local nr = many(8, 4)
	for i = 1, nr do
		local a = (i / nr) * math.pi * 2
		part(m, BALL, V3(0.34, 0.34, 0.34), R * CFrame.new(math.cos(a) * 2.9, 2.4, math.sin(a) * 2.9), Kit.IRON, METAL)
	end
	-- трещина по борту со светом: три коленца
	local prev = R * CFrame.new(-2.0, 6.0, 2.2)
	for j = 1, 3 do
		local nxt = R * CFrame.new(-2.0 - j * 0.35 * ((j % 2 == 0) and -1 or 1), 6.0 - j * 1.1, 2.2 + j * 0.15)
		local v = vein(m, prev.Position, nxt.Position, 0.36 - j * 0.05, Kit.CYAN, NEON)
		if v then
			v.Transparency = 0.1
		end
		prev = nxt
	end
	-- плавники-чешуи у подножия, вросшие в пыль
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + rad(270)
		local fcf = R * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.new(0, 1.3, 3.0)
		wedge(m, V3(0.42, 3.0, 2.6), fcf, (k % 2 == 0) and Kit.MAGENTA or Kit.VIOLET_L, SP)
	end
	-- люк на макушке (за конусом сбоку) и росток из него
	local hatch = R * CFrame.new(-1.5, 7.6, 1.7)
	part(m, CYL, V3(0.4, 1.6, 1.6), hatch * CFrame.Angles(rad(30), 0, rad(90)), Kit.IRON, METAL)
	local top = hatch.Position
	local sp = { top, top + V3(-0.6, 1.6, 1.0), top + V3(-0.9, 3.6, 1.8), top + V3(-0.8, 5.2, 2.3) }
	tube(m, sp, 0.6, 0.34, REED, REED_L, SP)
	for k = 1, 2 do
		local a = (k == 1) and -1.0 or 2.2
		ribbon(m, sp[3], a, 3.4, 1.6, 1.5, k)
	end
	part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(sp[4]), Kit.CYAN, NEON)
	speck(m, R.Position + V3(0, 6, 0), 5.0, 4.0, many(6, 3), 0.3, { Kit.STAR, Kit.CYAN, Kit.MAGENTA }, 3810 + rng:NextInteger(0, 2), NEON)
end

return M
