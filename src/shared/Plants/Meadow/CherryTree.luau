--!nonstrict
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, limb = Common.part, Common.limb
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local rib = Common.rib
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local PEBBLE, SLATE, METAL = Common.PEBBLE, Common.SLATE, Common.METAL
local GLASS, NEON, SAND = Common.GLASS, Common.NEON, Common.SAND
local domeY, leafy, blossom, berryCone = Kit.domeY, Kit.leafy, Kit.blossom, Kit.berryCone

-- CherryTree — растение луга. Строит в модель m; см. Kit и Common.
--
-- Вишня узнаётся по трём вещам: гладкий серо-бурый ствол с ПОЯСАМИ
-- чечевичек (светлые горизонтальные штрихи, `rib`), крона шире, чем выше,
-- и черешни ПАРАМИ на вилке черешка. Всё это снаружи кроны: плод и цветок
-- внутри розовой массы съедаются ею так же, как яблоко в листве.
return function(m)
	-- серо-бурый, насыщенность ниже порога подъёма цвета: ствол вишни
	-- ГЛАДКИЙ и серый, коричневый читался яблоней
	local BARK, BARK_D, BARK_L = C(128, 112, 108), C(88, 74, 72), C(156, 138, 132)
	local LENT = C(184, 156, 122) -- чечевички: тёплый светлый штрих на сером
	local PINK, PINK_L = C(240, 180, 204), C(250, 216, 230)
	local PINK_D, PINK_X = C(222, 128, 168), C(198, 92, 142) -- цветки темнее кроны
	local LEAF, LEAF_D, LEAF_L = C(88, 148, 78), C(58, 110, 58), C(126, 184, 96)
	local CH, CH_D, CH_L = C(200, 36, 58), C(146, 18, 40), C(240, 110, 116)
	local CH2 = C(214, 52, 62)
	local STALK, STALK_D = C(96, 118, 60), C(76, 96, 50)
	local POLLEN, MOSS = C(250, 226, 120), C(96, 158, 70)
	local RX = 10
	mound(m, RX, C(104, 152, 74), C(84, 130, 62), GRASS)

	-- корневые лапы: ствол растёт из земли, а не стоит на ней
	local base = Vector3.new(0, 1.5, 0)
	local flares = many(6, 4)
	for k = 0, flares - 1 do
		local a = (k / flares) * math.pi * 2 + 0.25
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		tube(m, { base + Vector3.new(0, 1.2, 0), base + out * 3.6 + Vector3.new(0, -0.2, 0),
			base + out * 6.4 + Vector3.new(0, -1.2, 0) }, 3.6, 1.4, BARK_D, BARK, WOOD)
	end

	-- ствол наклонён: вишня редко стоит столбом. Спина — семь точек по кривой,
	-- по той же кривой считаются и чечевички, чтобы сидеть на коре
	local D0, D1 = 8.6, 5.6
	local N = 6
	local function spineAt(t)
		return Vector3.new(t * t * 6.0 + math.sin(t * 2.4) * 1.2, 2 + t * 23, -t * 1.6 + math.sin(t * 3.1) * 0.8)
	end
	local spine = {}
	for i = 0, N do
		spine[i + 1] = spineAt(i / N)
	end
	tube(m, spine, D0, D1, BARK, BARK_D, WOOD)
	-- точка на коре: высота t, азимут a. 0.5 диаметра плюс чуть — штрих
	-- лежит на поверхности, а не тонет в ней
	local function bark(t, a, lift)
		local d = (D0 + (D1 - D0) * t) * 0.5 + (lift or 0.12)
		return spineAt(t) + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
	end

	-- пояса чечевичек: горизонтальные дуги из круглых рёбер, длина и высота
	-- гуляют — ровные кольца на одном шаге читались бы резьбой на трубе
	local br = Random.new(1301)
	local bands = many(13, 6)
	for k = 1, bands do
		local t = (k - 0.5) / bands + br:NextNumber(-0.03, 0.03)
		local a0 = br:NextNumber(0, math.pi * 2)
		local segs = many(br:NextInteger(3, 7), 2)
		local step = 0.32
		for s = 0, segs - 1 do
			rib(m, bark(t, a0 + s * step), bark(t, a0 + (s + 1) * step), 0.95, LENT, FABRIC)
		end
		-- второй, короткий штрих на другом боку той же высоты
		if br:NextNumber() > 0.4 then
			local a1 = a0 + math.pi + br:NextNumber(-0.6, 0.6)
			local t1 = t + br:NextNumber(-0.02, 0.02)
			rib(m, bark(t1, a1), bark(t1, a1 + 0.5), 0.9, LENT, FABRIC)
		end
	end
	-- два сучка-рубца и наплыв: гладкому стволу нужна одна неровность,
	-- иначе он читается трубой
	part(m, BALL, Vector3.new(3.2, 2.6, 2.0), CFrame.new(bark(0.36, 2.4, -0.2)) * CFrame.Angles(0, -2.4, 0), BARK_D, WOOD)
	part(m, BALL, Vector3.new(1.4, 1.1, 1.0), CFrame.new(bark(0.36, 2.4, 0.5)) * CFrame.Angles(0, -2.4, 0), BARK_L, WOOD)
	part(m, BALL, Vector3.new(4.6, 3.6, 3.0), CFrame.new(bark(0.62, 4.9, -0.6)) * CFrame.Angles(0, -4.9, 0), BARK, WOOD)
	part(m, BALL, Vector3.new(2.2, 1.6, 1.4), CFrame.new(bark(0.63, 4.9, 0.6)) * CFrame.Angles(0, -4.9, 0), BARK_D, WOOD)

	-- развилка на три сука; каждый ветвится ещё надвое к кромке кроны
	local fork = spine[N + 1]
	local CC = Vector3.new(2.5, 41, -1.0) -- центр кроны
	local lobes = { { c = CC, rx = 19.5, ry = 10.5 } }
	local twigEnds = {}
	for k = 0, 2 do
		local a = (k / 3) * math.pi * 2 + 0.9
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = fork + out * 6.5 + Vector3.new(0, 7, 0)
		local tip = mid + out * 6.0 + Vector3.new(0, 6, 0)
		tube(m, { fork - Vector3.new(0, 1.5, 0), fork + out * 1.5 + Vector3.new(0, 3, 0), mid, tip }, 5.2, 2.6, BARK_D, BARK, WOOD)
		-- узел развилки залечен наплывом, чтобы три трубы не торчали из шара
		part(m, BALL, Vector3.new(4.4, 3.6, 4.4), CFrame.new(mid), BARK, WOOD)
		-- доли ниже и дальше центра: крона бугристая и шире, чем выше,
		-- а не один шар
		lobes[#lobes + 1] = { c = tip + Vector3.new(0, -0.5, 0) + out * 4.0, rx = 11.5, ry = 7.5 }
		local subs = many(2, 2)
		for j = 1, subs do
			local ja = a + (j - 1.5) * 0.95
			local jo = Vector3.new(math.cos(ja), 0, math.sin(ja))
			local e = tip + jo * 7.5 + Vector3.new(0, 3.5 + (j % 2) * 1.5, 0)
			tube(m, { tip, tip + jo * 3.5 + Vector3.new(0, 2.2, 0), e }, 2.4, 1.2, BARK, BARK_L, WOOD)
			twigEnds[#twigEnds + 1] = e
		end
	end

	-- крона: одна большая масса и три доли на концах суков, две розовых,
	-- шире, чем выше
	foliage(m, CC, 19.5, 10.5, { PINK, PINK_L, PINK }, 7, 30, 6.4, 5.2, 1310, FABRIC)
	for i = 2, #lobes do
		local l = lobes[i]
		foliage(m, l.c, l.rx, l.ry, { PINK_L, PINK, PINK_L }, 4, 16, 5.6, 4.6, 1310 + i, FABRIC)
	end

	-- точка на поверхности кроны и наружная нормаль там. Берётся с одной
	-- из долей; точка, утонувшая в соседней, отбрасывается — цветок
	-- внутри массы стоит деталей и не виден
	local cr = Random.new(1320)
	local function inside(p, skip)
		for i, l in ipairs(lobes) do
			if i ~= skip then
				local d = p - l.c
				if (d.X / l.rx) ^ 2 + (d.Y / l.ry) ^ 2 + (d.Z / l.rx) ^ 2 < 0.92 then return true end
			end
		end
		return false
	end
	local function surface(eLo, eHi)
		for _ = 1, 6 do
			local i = cr:NextInteger(1, #lobes + 1)
			if i > #lobes then i = 1 end -- большая доля вдвое чаще
			local l = lobes[i]
			local a, e = cr:NextNumber(0, math.pi * 2), cr:NextNumber(eLo, eHi)
			local ce = math.cos(e)
			local nrm = Vector3.new(math.cos(a) * ce / l.rx, math.sin(e) / l.ry, math.sin(a) * ce / l.rx).Unit
			local p = l.c + Vector3.new(math.cos(a) * ce * l.rx, math.sin(e) * l.ry, math.sin(a) * ce * l.rx)
			if not inside(p, i) then return p, nrm, a end
		end
		return nil
	end

	-- цветок в ОДНОЙ раме: локальный +Y — нормаль кроны, лепестки в XZ.
	-- Пять лепестков, жёлтая серединка, тычинки; головка чуть приподнята
	-- над поверхностью, чтобы лепестки не тонули в дольках
	local function flower(at, nrm, s)
		local face = CFrame.lookAt(at + nrm * 0.6, at + nrm * 2) * CFrame.Angles(math.rad(-90), 0, 0)
		local n = many(5, 5)
		for p = 1, n do
			local pa = (p / n) * math.pi * 2 + 0.3
			part(m, BALL, Vector3.new(3.0 * s, 0.7, 3.4 * s),
				face * CFrame.Angles(0, -pa, 0) * CFrame.new(0, 0, -1.9 * s) * CFrame.Angles(math.rad(-16), 0, 0),
				(p % 2 == 0) and PINK_D or PINK_X, FABRIC)
		end
		part(m, BALL, Vector3.new(1.7 * s, 0.9 * s, 1.7 * s), face * CFrame.new(0, 0.25 * s, 0), POLLEN, FABRIC)
		local st = many(4, 2)
		for p = 1, st do
			local pa = p * 1.75
			part(m, BALL, Vector3.new(0.55 * s, 0.55 * s, 0.55 * s),
				face * CFrame.new(math.cos(pa) * 1.1 * s, 1.0 * s, math.sin(pa) * 1.1 * s), POLLEN, FABRIC)
		end
	end
	for _ = 1, many(26, 9) do
		local p, nrm = surface(-0.3, 1.2)
		if p then flower(p, nrm, cr:NextNumber(0.85, 1.1)) end
	end
	-- бутоны: тёмно-розовые капли по коже, дёшево и разбивает ровный цвет
	for _ = 1, many(30, 8) do
		local p, nrm = surface(-0.4, 1.2)
		if p then
			local s = cr:NextNumber(1.2, 1.8)
			part(m, BALL, Vector3.new(s, s * 1.3, s), CFrame.lookAt(p + nrm * 0.4, p + nrm * 2) * CFrame.Angles(math.rad(-90), 0, 0), PINK_X, FABRIC)
		end
	end

	-- зелёные листья, проглядывающие между цветками: черешок наружу и вниз
	for _ = 1, many(22, 7) do
		local p, nrm = surface(-0.5, 1.0)
		if p then
			-- лист лежит ПО коже кроны, а не торчит из неё: направление —
			-- касательная вниз с малой долей нормали; торчащий стручком
			-- читался зелёным шипом
			local down = (Vector3.new(0, -1, 0) - nrm * nrm.Y).Unit
			local dir = (down + nrm * 0.35 + Vector3.new(cr:NextNumber(-0.3, 0.3), 0, cr:NextNumber(-0.3, 0.3))).Unit
			local on = p + nrm * 0.5 + dir * 1.6
			leafy(m, CFrame.lookAt(on, on + dir * 5), 5.4, 3.8,
				(cr:NextNumber() > 0.5) and LEAF or LEAF_L, LEAF_D, LEAF_D, 2)
		end
	end

	-- черешни ПАРАМИ: черешок с кромки кроны вниз к вилке, от вилки два
	-- черешка к двум ягодам. Всё ниже нижней доли — снаружи массы
	local function cherry(at, dark)
		-- 3.4 в модели — на грядке в 19 студов чуть больше студа: черешня,
		-- а не помидор (первый проход в 4.4 читался томатами)
		part(m, BALL, Vector3.new(3.4, 3.4, 3.4), CFrame.new(at), dark and CH or CH2, FABRIC)
		part(m, BALL, Vector3.new(2.5, 2.2, 2.5), CFrame.new(at + Vector3.new(0, -0.7, 0)), CH_D, FABRIC)
		part(m, BALL, Vector3.new(1.3, 0.9, 1.15), CFrame.new(at + Vector3.new(-0.8, 0.95, -0.85)), CH_L, FABRIC)
		-- ямка черешка на макушке
		part(m, BALL, Vector3.new(0.9, 0.4, 0.9), CFrame.new(at + Vector3.new(0, 1.6, 0)), CH_D, FABRIC)
	end
	local pairs_ = many(13, 6)
	for k = 0, pairs_ - 1 do
		local a = (k / pairs_) * math.pi * 2 + 0.35 + cr:NextNumber(-0.12, 0.12)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = Vector3.new(-out.Z, 0, out.X)
		-- высота и вынос гуляют: пары на одной высоте читались ожерельем
		local e = cr:NextNumber(-0.62, -0.18)
		local ce = math.cos(e)
		local anchor = CC + out * (ce * 18.2 + cr:NextNumber(-1.2, 0.6)) + Vector3.new(0, math.sin(e) * 11, 0)
		local hang = 3.2 + cr:NextNumber(0, 3.0)
		local node = anchor + out * (1.6 + hang * 0.35) + Vector3.new(0, -hang, 0)
		tube(m, { anchor, anchor:Lerp(node, 0.5) + out * 0.4, node }, 0.8, 0.65, STALK_D, STALK, GRASS)
		for s = -1, 1, 2 do
			local drop = 2.6 + (s + 1) * 0.45 + cr:NextNumber(0, 0.6)
			local at = node + side * s * 1.9 + out * 0.5 + Vector3.new(0, -drop, 0)
			tube(m, { node, at + Vector3.new(0, 1.7, 0) }, 0.65, 0.55, STALK, STALK_D, GRASS)
			cherry(at, s < 0)
		end
	end
	-- два листика у вилок на концах веточек — черешня растёт из пазухи
	for i, e in ipairs(twigEnds) do
		if i % 2 == 1 then
			local dir = (e - CC).Unit
			local d = Vector3.new(dir.X, -0.5, dir.Z).Unit
			local on = e + d * 3.2
			leafy(m, CFrame.lookAt(on, on + d * 5), 7.0, 3.2, LEAF, LEAF_D, LEAF_D, 2)
		end
	end

	-- ковёр опавших лепестков на насыпи, каждый по высоте купола
	for _ = 1, many(40, 12) do
		local a, rad = cr:NextNumber(0, math.pi * 2), 3.2 + 6.6 * math.sqrt(cr:NextNumber())
		local s = cr:NextNumber(1.3, 2.0)
		part(m, BALL, Vector3.new(s, 0.5, s * 1.25),
			CFrame.new(math.cos(a) * rad, domeY(RX, rad) + 0.12, math.sin(a) * rad) * CFrame.Angles(0, cr:NextNumber(0, math.pi), 0),
			(cr:NextNumber() > 0.35) and PINK_L or PINK, FABRIC)
	end
	ring(m, Vector3.new(0, domeY(RX, 4.6) - 0.6, 0), 4.6, 9, 2.0, { MOSS, LEAF_D }, 1330, GRASS, 0.6, 0.5)
	-- лепестки в воздухе вокруг кроны
	speck(m, CC, 24, 15, 18, 1.0, { PINK_L, PINK, PINK_D }, 1340)
end
