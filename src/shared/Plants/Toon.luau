--!nonstrict
-- TOON — кирпичики мультяшных растений и семечек (22 сентября 2026;
-- владелец: «добавь им мультяшности, как первому ряду, но детальней, чем
-- в первом — золотая середина между тем, что было, и мультяшным форматом»).
-- Язык карты (docs/cartoon-style.md): SmoothPlastic везде (неон — только
-- свечение), плоская яркая палитра, крупные простые массы — крона из 4–6
-- наложенных эллипсоидов в три тона И листья-пластины по её коже, ствол
-- одним цилиндром с кольцами коры и комом корней, плоды крупные и СНАРУЖИ
-- кроны, цветок одной рамой (нормаль +Y рамы) с тычинками, у подножия
-- камешки, травинки, жучки. Деталей 150–320 на растение (луг — 50–160,
-- он самый простой намеренно), 30–80 на семечко. Всё через Common.part
-- (подъём цвета, эллипсоид мешем) и Common.many (рычаг плотности).
local Common = require(script.Parent.Common)
local part, many = Common.part, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local V3 = Vector3.new
local rad = math.rad
local SP = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon

local T = {}
T.C, T.BALL, T.CYL, T.BLOCK, T.NEON, T.SP = C, BALL, CYL, BLOCK, NEON, SP
T.part, T.many, T.glow = part, many, Common.glow

-- палитра карты
T.GRASS, T.GRASS_D = C(104, 206, 78), C(90, 186, 68)
T.BARK, T.BARK_D = C(146, 98, 62), C(112, 74, 46)
T.LEAF, T.LEAF_D, T.LEAF_L = C(84, 196, 60), C(56, 160, 52), C(124, 226, 96)
T.ROCK, T.ROCK_D = C(150, 160, 196), C(128, 138, 178)
T.WHITE, T.CREAM, T.INK = C(250, 248, 244), C(246, 236, 210), C(34, 30, 36)

-- насыпь в SmoothPlastic; отдаёт отметку земли G (макушка купола минус PAD)
function T.mound(m, rx, tone, tone2)
	Common.mound(m, rx, tone, tone2 or tone, SP)
	return rx * (0.57 - Common.PAD)
end

-- цилиндр от a до b (Vector3), с запасом extra, чтобы концы тонули
function T.cyl(m, a, b, d, col, extra, mat)
	local mid = a:Lerp(b, 0.5)
	local len = (b - a).Magnitude + (extra or 0.6)
	return part(m, CYL, V3(len, d, d), CFrame.lookAt(mid, b) * CFrame.Angles(0, rad(90), 0), col, mat)
end

-- эллипсоид в точке
function T.ball(m, at, sx, sy, sz, col, rot, mat)
	local cf = CFrame.new(at)
	if rot then cf = cf * rot end
	return part(m, BALL, V3(sx, sy or sx, sz or sx), cf, col, mat)
end

-- ствол одним цилиндром: base — рама у земли (+Y вверх), H высота, d
-- диаметр; ком корней, наплывы, кольца коры (rings) и сучки; отдаёт макушку
function T.trunk(m, base, H, d, col, colD, rings)
	part(m, CYL, V3(H, d, d), base * CFrame.new(0, H / 2, 0) * CFrame.Angles(0, 0, rad(90)), col)
	part(m, BALL, V3(d * 1.5, d * 0.7, d * 1.5), base * CFrame.new(0, 0.8, 0), col)
	for i = 1, many(4, 3) do
		local a = i * 1.7 + 0.3
		part(m, BALL, V3(d * 0.9, d * 0.45, d * 0.55), base * CFrame.new(math.cos(a) * d * 0.7, 0.5, math.sin(a) * d * 0.7) * CFrame.Angles(0, -a, rad(-16)), colD or col)
	end
	for i = 1, many(rings or 0, 2) do
		local y = H * (0.15 + 0.7 * (i - 0.5) / (rings or 1))
		part(m, BALL, V3(d * 0.55, d * 0.2, d * 0.32), base * CFrame.Angles(0, i * 2.4, 0) * CFrame.new(0, y, -d * 0.5) * CFrame.Angles(0, 0, rad((i % 2 == 0) and 20 or -20)), colD or col)
	end
	return (base * CFrame.new(0, H, 0)).Position
end

-- сук от точки к точке с шаром на конце
function T.limb(m, a, b, d, col)
	T.cyl(m, a, b, d, col, d * 0.8)
	part(m, BALL, V3(d * 1.15, d * 1.15, d * 1.15), CFrame.new(b), col)
end

-- крона: список { dx, dy, dz, sx, sy, sz, col } вокруг центра c, плюс
-- листья-пластины по коже (leaves — сколько, размер len; чередуют цвета
-- colA/colB); отдаёт skin(dir) — расстояние от c до самой дальней
-- поверхности масс по лучу dir (плоды и цветы — на skin(dir) − 0.5)
function T.crown(m, c, list, leaves, len, colA, colB, seed)
	for _, e in ipairs(list) do
		part(m, BALL, V3(e[4], e[5], e[6]), CFrame.new(c + V3(e[1], e[2], e[3])) * CFrame.Angles(0, e[1] * 0.1, rad(e[3] * 0.4)), e[7])
	end
	local function skin(dir)
		local best = 0
		for _, e in ipairs(list) do
			local ck = V3(e[1], e[2], e[3])
			local r = V3(e[4], e[5], e[6]) / 2
			local d, o = dir / r, -ck / r
			local A, B, Cc = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
			local disc = B * B - 4 * A * Cc
			if disc > 0 then
				best = math.max(best, (-B + math.sqrt(disc)) / (2 * A))
			end
		end
		return best
	end
	if leaves and leaves > 0 then
		local r = Random.new(seed or 7)
		for i = 1, many(leaves, math.floor(leaves * 0.4)) do
			local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.35, 1.25)
			local dir = T.dir(a, e)
			local p = c + dir * (skin(dir) - len * 0.06)
			local f = CFrame.lookAt(p, p + dir) * CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, r:NextNumber(0, math.pi), 0)
			part(m, BALL, V3(len * 0.55, 0.5 + len * 0.1, len), f, (i % 2 == 0) and colA or (colB or colA))
		end
	end
	return skin
end

-- направление по азимуту a и высоте e
function T.dir(a, e)
	return V3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
end

-- рама головки цветка «лицом к dir» — нормаль +Y рамы: yaw — азимут
-- наклона, pitch — насколько наклонить (rad); зритель стенда и камера
-- миниатюры стоят на +Z, поэтому центральный цветок — yaw = rad(90)
function T.face(top, yaw, pitch)
	return CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(pitch, 0, 0)
end

-- рама с нормалью вдоль dir (для цветка на коже кроны)
function T.faceAlong(at, dir)
	return CFrame.lookAt(at, at + dir) * CFrame.Angles(rad(-90), 0, 0)
end

-- цветок одной рамой: n лепестков (плоские эллипсоиды в локальной XZ),
-- rows рядов, сердцевина-полусфера с точками-тычинками; sag — прогиб
function T.flower(m, face, n, len, wid, petalA, petalB, coreD, coreCol, sag, rows, stamens)
	rows = rows or 1
	for row = 0, rows - 1 do
		local np = many(n, math.max(4, n - 3))
		for p = 1, np do
			local pa = (p / np) * math.pi * 2 + row * (math.pi / np)
			part(m, BALL, V3(wid * (1 - row * 0.15), 0.6, len * (1 - row * 0.2)),
				face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, -0.3 * row, -(coreD * 0.32 + len * 0.42)) * CFrame.Angles(rad(-(sag or 8) - row * 6), 0, 0),
				(p % 2 == 0) and petalA or (petalB or petalA))
			-- прожилка лепестка (мелкому цветку на кроне — нет: не читается,
			-- а полсотни цветов по коже удваивали счёт)
			if row == 0 and len >= 3.2 then
				part(m, BALL, V3(wid * 0.14, 0.5, len * 0.7), face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0.25, -(coreD * 0.32 + len * 0.42)) * CFrame.Angles(rad(-(sag or 8)), 0, 0), (p % 2 == 0) and (petalB or petalA) or petalA)
			end
		end
	end
	if coreD and coreD > 0 then
		part(m, BALL, V3(coreD, coreD * 0.55, coreD), face * CFrame.new(0, 0.2, 0), coreCol or C(255, 208, 60))
		local ns = (len >= 3.2) and many(stamens or 6, 4) or 0
		for k = 1, ns do
			local a = k / ns * math.pi * 2
			part(m, BALL, V3(coreD * 0.16, coreD * 0.12, coreD * 0.16), face * CFrame.new(math.cos(a) * coreD * 0.3, coreD * 0.3, math.sin(a) * coreD * 0.3), C(255, 240, 160))
		end
	end
end

-- плоский лист: рама lf (−Z — вдоль листа), длина, ширина, прожилка
function T.leaf(m, lf, len, wid, col, colL)
	part(m, BALL, V3(wid, 0.7, len), lf * CFrame.new(0, 0, -len * 0.5), col)
	if colL then
		part(m, BALL, V3(wid * 0.14, 0.5, len * 0.8), lf * CFrame.new(0, 0.32, -len * 0.5), colL)
	end
end

-- розетка листьев у земли вокруг точки at
function T.rosette(m, at, n, len, wid, col, colL, pitch, seed, vein)
	local nn = many(n, math.max(3, math.floor(n * 0.6)))
	for i = 1, nn do
		local a = i / nn * math.pi * 2 + (seed or 0)
		local lf = CFrame.new(at) * CFrame.Angles(0, -a + rad(90), 0) * CFrame.Angles(pitch or rad(-24), 0, 0)
		T.leaf(m, lf, len * (0.85 + (i % 3) * 0.1), wid, (i % 2 == 0) and col or (colL or col), vein and ((i % 2 == 0) and colL or col) or nil)
	end
end

-- плод на коже кроны с бликом и черешком
function T.fruitOnSkin(m, crownC, skin, dir, d, col, colHi, stemCol)
	local at = crownC + dir * (skin(dir) - d * 0.15)
	part(m, BALL, V3(d, d, d), CFrame.new(at), col)
	if colHi then
		part(m, BALL, V3(d * 0.4, d * 0.26, d * 0.4), CFrame.new(at + V3(-d * 0.2, d * 0.34, -d * 0.2)), colHi)
	end
	if stemCol then
		part(m, CYL, V3(d * 0.4, d * 0.1, d * 0.1), CFrame.new(at + V3(0, d * 0.55, 0)) * CFrame.Angles(0, 0, rad(80)), stemCol)
	end
	return at
end

-- висячий плод из-под кроны: черешок вниз от кожи, плод на конце
function T.hangFruit(m, crownC, skin, dir, drop, d, col, colHi, stemCol)
	local root = crownC + dir * (skin(dir) - 0.6)
	local at = root + V3(dir.X * 0.8, -drop, dir.Z * 0.8)
	T.cyl(m, root, at, d * 0.14, stemCol or T.BARK_D, 0.4)
	part(m, BALL, V3(d, d, d), CFrame.new(at), col)
	if colHi then
		part(m, BALL, V3(d * 0.4, d * 0.26, d * 0.4), CFrame.new(at + V3(-d * 0.2, d * 0.3, -d * 0.2)), colHi)
	end
	return at
end

-- кольцо мелочи у подножия по G
function T.scatter(_m, G, n, r0, r1, fn, seed)
	local nn = many(n, math.max(2, math.floor(n * 0.6)))
	for i = 1, nn do
		local a = i / nn * math.pi * 2 + (seed or 0.4)
		local r = r0 + ((i * 7) % 3) / 2 * (r1 - r0)
		fn(V3(math.cos(a) * r, G, math.sin(a) * r), a, i)
	end
end

-- камешки у подножия
function T.pebbles(m, G, n, r0, r1, tones, seed)
	T.scatter(m, G, n, r0, r1, function(at, a, i)
		local d = 1.6 + (i % 3) * 0.6
		part(m, BALL, V3(d, d * 0.6, d * 0.85), CFrame.new(at + V3(0, d * 0.2, 0)) * CFrame.Angles(0, a, 0), tones[(i % #tones) + 1])
	end, seed)
end

-- пучки травинок у подножия
function T.tufts(m, G, n, r0, r1, col, colL, seed)
	T.scatter(m, G, n, r0, r1, function(at, a, i)
		for k = 1, 3 do
			local la = a + k * 2.1
			part(m, BALL, V3(0.9, 3.2 + (k % 2), 0.6), CFrame.new(at + V3(math.cos(la) * 0.5, 1.5, math.sin(la) * 0.5)) * CFrame.Angles(0, -la, rad(14 + k * 6)), (k % 2 == 0) and col or colL)
		end
		part(m, BALL, V3(2.2, 1.0, 2.0), CFrame.new(at + V3(0, 0.3, 0)), col)
		if i % 2 == 0 then
			part(m, BALL, V3(1.2, 0.8, 1.2), CFrame.new(at + V3(0.6, 2.6, 0.3)), C(255, 220, 90))
		end
	end, seed)
end

-- бабочка: тело и два крыла-пластины
function T.butterfly(m, at, yaw, col, colD)
	local f = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, V3(0.6, 0.6, 2.2), f, T.INK)
	for s = -1, 1, 2 do
		part(m, BALL, V3(2.6, 0.4, 2.0), f * CFrame.new(s * 1.3, 0.3, -0.3) * CFrame.Angles(0, 0, s * rad(28)), col)
		part(m, BALL, V3(1.6, 0.4, 1.4), f * CFrame.new(s * 1.0, 0.25, 1.0) * CFrame.Angles(0, 0, s * rad(28)), colD or col)
		part(m, BALL, V3(0.7, 0.5, 0.7), f * CFrame.new(s * 1.4, 0.55, -0.4) * CFrame.Angles(0, 0, s * rad(28)), T.WHITE)
	end
end

-- пчела
function T.bee(m, at, yaw)
	local f = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, V3(1.4, 1.2, 2.2), f, C(255, 200, 40))
	part(m, BALL, V3(1.5, 1.3, 0.5), f * CFrame.new(0, 0, 0.3), T.INK)
	part(m, BALL, V3(1.5, 1.3, 0.5), f * CFrame.new(0, 0, -0.5), T.INK)
	part(m, BALL, V3(1.0, 1.0, 1.0), f * CFrame.new(0, 0.1, -1.3), T.INK)
	for s = -1, 1, 2 do
		local w = part(m, BALL, V3(1.4, 0.3, 1.0), f * CFrame.new(s * 0.9, 0.8, 0), C(220, 240, 255))
		w.Transparency = 0.3
	end
end

-- божья коровка на раме f (нормаль +Y)
function T.ladybug(m, f, s)
	s = s or 1
	part(m, BALL, V3(1.6 * s, 0.9 * s, 1.9 * s), f, C(240, 50, 50))
	part(m, BALL, V3(0.9 * s, 0.7 * s, 0.8 * s), f * CFrame.new(0, 0.1, 1.1 * s), T.INK)
	for _, d in ipairs({ { -0.4, -0.2 }, { 0.45, -0.4 }, { 0.1, 0.35 } }) do
		part(m, BALL, V3(0.4 * s, 0.3 * s, 0.4 * s), f * CFrame.new(d[1] * s, 0.45 * s, d[2] * s), T.INK)
	end
end

-- пятачок под семечком
function T.seedPad(m, col, col2, d)
	d = d or 11
	part(m, BALL, V3(d, 1.6, d * 0.9), CFrame.new(0, 0.5, 0), col)
	part(m, BALL, V3(d * 0.55, 1.2, d * 0.5), CFrame.new(d * 0.18, 0.9, -d * 0.12), col2 or col)
	part(m, BALL, V3(d * 0.4, 1.0, d * 0.36), CFrame.new(-d * 0.24, 0.8, d * 0.18), col2 or col)
end

-- ЗЕРНО: эллипсоид в раме cf с бликом на плече и тенью снизу
function T.kernel(m, cf, sx, sy, sz, col, colHi, colD)
	part(m, BALL, V3(sx, sy, sz), cf, col)
	if colD then
		part(m, BALL, V3(sx * 0.86, sy * 0.5, sz * 0.86), cf * CFrame.new(0, -sy * 0.28, 0), colD)
	end
	if colHi then
		part(m, BALL, V3(sx * 0.3, sy * 0.36, sz * 0.22), cf * CFrame.new(-sx * 0.28, sy * 0.24, -sz * 0.34), colHi)
	end
end

-- крап по коже эллипсоида (точки по нормали)
function T.speckle(m, cf, sx, sy, sz, n, d, cols, seed, band)
	local r = Random.new(seed or 3)
	for i = 1, many(n, math.floor(n * 0.5)) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(band and band[1] or -0.9, band and band[2] or 0.9)
		local el = math.asin(e)
		local dir = V3(math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el))
		local at = cf * CFrame.new(dir.X * sx * 0.5, dir.Y * sy * 0.5, dir.Z * sz * 0.5)
		part(m, BALL, V3(d, d * 0.55, d), CFrame.lookAt(at.Position, (cf * CFrame.new(dir.X * sx, dir.Y * sy, dir.Z * sz)).Position) * CFrame.Angles(rad(-90), 0, 0), cols[(i % #cols) + 1])
	end
end

-- обруч из шаров по кольцу в раме cf (плоскость XZ рамы)
function T.hoop(m, cf, r, n, d, col, ry)
	local nn = many(n, 8)
	for i = 1, nn do
		local a = i / nn * math.pi * 2
		part(m, BALL, V3(d, d * (ry or 1), d), cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r), col)
	end
end

-- ломаная-верёвка из цилиндров по точкам с шарами в стыках
function T.rope(m, pts, d0, d1, colA, colB, mat)
	for i = 1, #pts - 1 do
		local t = (i - 1) / math.max(1, #pts - 2)
		local d = d0 + (d1 - d0) * t
		T.cyl(m, pts[i], pts[i + 1], d, (i % 2 == 0) and colB or colA, d * 0.6, mat)
		if i < #pts - 1 then
			part(m, BALL, V3(d * 1.1, d * 1.1, d * 1.1), CFrame.new(pts[i + 1]), colA, mat)
		end
	end
end

-- ПОДУШКА МХА: ком с буграми и ростками
function T.moss(m, at, w, colA, colB, seed)
	local r = Random.new(seed or 2)
	part(m, BALL, V3(w, w * 0.45, w * 0.9), CFrame.new(at + V3(0, w * 0.16, 0)), colA)
	for i = 1, many(6, 3) do
		local a = r:NextNumber(0, math.pi * 2)
		local rr = r:NextNumber(0, w * 0.34)
		local d = w * r:NextNumber(0.22, 0.38)
		part(m, BALL, V3(d, d * 0.7, d), CFrame.new(at + V3(math.cos(a) * rr, w * 0.3 + d * 0.15, math.sin(a) * rr * 0.9)), (i % 2 == 0) and colB or colA)
	end
	for _ = 1, many(4, 2) do
		local a = r:NextNumber(0, math.pi * 2)
		local rr = r:NextNumber(0, w * 0.3)
		part(m, BALL, V3(0.35, w * 0.32, 0.35), CFrame.new(at + V3(math.cos(a) * rr, w * 0.5, math.sin(a) * rr)) * CFrame.Angles(0, 0, rad(r:NextNumber(-20, 20))), colB)
		part(m, BALL, V3(0.7, 0.5, 0.7), CFrame.new(at + V3(math.cos(a) * rr, w * 0.66, math.sin(a) * rr)), colA)
	end
end

-- СВЕТЛЯКИ / МОТЫЛЬКИ СВЕТА: неоновые точки в объёме вокруг c
function T.motes(m, c, n, r, col, seed, size, alpha)
	local rng = Random.new(seed or 5)
	for _ = 1, many(n, math.floor(n * 0.5)) do
		local d = (size or 0.7) * (0.7 + rng:NextNumber(0, 0.6))
		local p = part(m, BALL, V3(d, d, d), CFrame.new(c + V3(rng:NextNumber(-r, r), rng:NextNumber(-r * 0.6, r), rng:NextNumber(-r, r))), col, NEON)
		p.Transparency = alpha or 0.2
	end
end

-- УЛИТКА: раковина спиралью из трёх колец, тело, рожки с глазами
function T.snail(m, f, s, shell, shellD, body)
	s = s or 1
	shell, shellD, body = shell or C(230, 190, 120), shellD or C(200, 150, 90), body or C(214, 206, 160)
	part(m, BALL, V3(3.6 * s, 1.4 * s, 1.8 * s), f * CFrame.new(-0.4 * s, 0.6 * s, 0), body)
	part(m, BALL, V3(3.0 * s, 2.8 * s, 2.4 * s), f * CFrame.new(-1.2 * s, 1.9 * s, 0), shell)
	part(m, BALL, V3(2.0 * s, 1.9 * s, 2.5 * s), f * CFrame.new(-1.0 * s, 2.0 * s, 0), shellD)
	part(m, BALL, V3(1.1 * s, 1.0 * s, 2.6 * s), f * CFrame.new(-0.8 * s, 2.1 * s, 0), shell)
	part(m, BALL, V3(0.5 * s, 0.5 * s, 2.7 * s), f * CFrame.new(-0.6 * s, 2.15 * s, 0), shellD)
	for k = -1, 1, 2 do
		part(m, BALL, V3(0.3 * s, 1.6 * s, 0.3 * s), f * CFrame.new(1.2 * s, 1.5 * s, k * 0.5 * s) * CFrame.Angles(0, 0, rad(-20)), body)
		part(m, BALL, V3(0.55 * s, 0.55 * s, 0.55 * s), f * CFrame.new(1.5 * s, 2.3 * s, k * 0.5 * s), T.INK)
	end
end

-- ОПАВШИЕ ЛИСТЬЯ / ЛЕПЕСТКИ по земле
function T.litter(m, G, n, r0, r1, cols, seed, len)
	T.scatter(m, G, n, r0, r1, function(at, a, i)
		local l = (len or 2.4) * (0.8 + (i % 3) * 0.15)
		part(m, BALL, V3(l * 0.6, 0.35, l), CFrame.new(at + V3(0, 0.25, 0)) * CFrame.Angles(0, a * 1.7 + i, rad((i % 2) * 6)), cols[(i % #cols) + 1])
	end, seed)
end

-- ЖУК: тело, надкрылья с точкой блика, голова, усы
function T.beetle(m, f, s, col, colD)
	s = s or 1
	part(m, BALL, V3(1.6 * s, 0.9 * s, 2.2 * s), f, col)
	part(m, BALL, V3(0.25 * s, 0.6 * s, 2.0 * s), f * CFrame.new(0, 0.3 * s, 0), colD or T.INK)
	part(m, BALL, V3(0.9 * s, 0.7 * s, 0.9 * s), f * CFrame.new(0, 0.1 * s, 1.3 * s), colD or T.INK)
	for k = -1, 1, 2 do
		part(m, BALL, V3(0.2 * s, 0.2 * s, 1.4 * s), f * CFrame.new(k * 0.35 * s, 0.4 * s, 2.2 * s) * CFrame.Angles(0, k * rad(20), 0), colD or T.INK)
		part(m, BALL, V3(0.5 * s, 0.3 * s, 0.5 * s), f * CFrame.new(k * 0.5 * s, 0.55 * s, -0.3 * s), T.WHITE)
	end
end

-- КАПЛЯ РОСЫ на раме f (нормаль +Y)
function T.dew(m, f, d)
	local w = part(m, BALL, V3(d, d * 0.7, d), f * CFrame.new(0, d * 0.3, 0), C(200, 236, 255))
	w.Transparency = 0.25
	part(m, BALL, V3(d * 0.3, d * 0.2, d * 0.3), f * CFrame.new(-d * 0.2, d * 0.55, -d * 0.2), T.WHITE)
end

-- ЗАВИТОК-УСИК: спираль из шариков
function T.curl(m, cf, r, turns, d, col, n)
	local nn = many(n or 12, 6)
	local last
	for i = 0, nn do
		local t = i / nn
		local a = t * math.pi * 2 * turns
		local rr = r * (1 - t * 0.55)
		local p = cf * CFrame.new(math.cos(a) * rr, t * r * 0.8, math.sin(a) * rr)
		if last then
			T.cyl(m, last.Position, p.Position, d * (1 - t * 0.5), col, 0.2)
		end
		last = p
	end
	part(m, BALL, V3(d, d, d), last, col)
end

return T
