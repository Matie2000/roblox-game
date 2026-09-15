--!nonstrict
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, limb = Common.part, Common.limb
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local C = Common.C
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC = Common.GRASS, Common.WOOD, Common.FABRIC
local PEBBLE, SLATE, METAL = Common.PEBBLE, Common.SLATE, Common.METAL
local GLASS, NEON, SAND = Common.GLASS, Common.NEON, Common.SAND
local domeY, leafy, blossom, berryCone = Kit.domeY, Kit.leafy, Kit.blossom, Kit.berryCone

-- LuckyClover — растение луга. Строит в модель m; см. Kit и Common.
--
-- Пересобран с нуля (сентябрь 2026; владелец: «очень сломан»). Прежний —
-- шесть плоских тарелок в шесть студов на длинных черешках и кольцо
-- гальки по насыпи — читался зелёной кашей. Теперь это ПОДУШКА: сорок
-- с лишним мелких тройчатых листьев на своих тонких черешках, ниже
-- у края и выше к середине, каждый лист повёрнут лицом наружу-и-вверх,
-- чтобы с земли видно было пластину, а не ребро. Сверху десяток
-- помпонов-соцветий на высоких стеблях и пара пчёл.
return function(m)
	local RX = 10
	local STEMC, STEM_D = C(96, 166, 70), C(70, 134, 54)
	local LEAF, LEAF_D, LEAF_L = C(98, 184, 72), C(72, 148, 56), C(132, 208, 94)
	local LUCKY, LUCKY_L = C(140, 230, 92), C(172, 242, 116)
	local CHEV, CHEV_L = C(206, 240, 168), C(228, 250, 196)
	local PET, PET_D, PINK, SPENT = C(250, 248, 244), C(226, 224, 214), C(240, 206, 222), C(198, 172, 124)
	local CORE, CALYX = C(240, 232, 226), C(150, 196, 108)
	local GOLD, GOLD_L = C(255, 214, 96), C(255, 238, 160)
	local BEE, BEE_D, WING = C(242, 198, 66), C(46, 38, 32), C(226, 238, 250)
	local TH = 0.8
	mound(m, RX, C(92, 148, 66), C(74, 124, 56), GRASS)
	local GROUND = RX * 0.57 - RX * Common.PAD

	-- Один листочек. Сердечко: две округлые доли, разведённые на 30° от оси,
	-- сходятся в горлышке у черешка, а выемка между ними смотрит ОТ черешка.
	-- Доли короче и толще прежних: тарелка в шесть студов при толщине 1.3
	-- читалась пластиной, доля в три при 0.8 — листом. `face` смотрит по
	-- своему −Z, туда и направлен листочек.
	local function leaflet(face, L, tone, chev)
		part(m, BALL, Vector3.new(L * 0.40, TH * 0.9, L * 0.46), face * CFrame.new(0, 0, -L * 0.18), tone, GRASS)
		for s = -1, 1, 2 do
			local lobe = face * CFrame.Angles(0, -s * math.rad(30), 0) * CFrame.new(0, 0, -L * 0.50)
			part(m, BALL, Vector3.new(L * 0.64, TH, L * 0.88), lobe, tone, GRASS)
			-- бледный шеврон: два штриха углом, вершина к черешку, плечи
			-- к долям. Штрихи лежат в раме ЛИСТОЧКА, не доли: так их концы
			-- сходятся на оси и читаются одной галочкой
			part(m, BALL, Vector3.new(L * 0.14, 0.4, L * 0.44),
				face * CFrame.new(s * L * 0.17, TH * 0.42, -L * 0.40) * CFrame.Angles(0, -s * math.rad(52), 0),
				chev, GRASS)
		end
	end

	-- Тройчатый (или четырёхлистный) лист на своём черешке. Черешок идёт
	-- от `base` на насыпи к `hub` дугой наружу. Рама головки: −Z наружу,
	-- нормаль наклонена наружу на `tilt` — внешний край опущен, внутренний
	-- поднят, лицо к зрителю. Внутри головки листочки ещё чуть приподняты
	-- (`CUP`), лист — мелкая чаша, а не плоскость.
	local CUP = 10
	local function clover(base, hub, dirOut, tilt, L, n, tone, tone2, chev, spin, dia)
		local mid = base:Lerp(hub, 0.5) + dirOut * (L * 0.22) - Vector3.new(0, 0.3, 0)
		tube(m, { base, mid, hub }, dia, dia * 0.7, STEMC, STEM_D, GRASS)
		part(m, BALL, Vector3.new(dia * 1.3, dia * 1.1, dia * 1.3), CFrame.new(hub), STEM_D, GRASS)
		local F = CFrame.lookAt(hub, hub + dirOut) * CFrame.Angles(math.rad(-tilt), 0, 0)
		for l = 0, n - 1 do
			local la = spin + (l / n) * math.pi * 2
			local face = F * CFrame.Angles(0, -la, 0) * CFrame.Angles(math.rad(CUP), 0, 0)
			leaflet(face, L, (l % 2 == 0) and tone or tone2, chev)
		end
	end

	-- Подушка: листья по спирали золотого угла, чтобы покрыть круг ровно
	-- и без рядов. Высота растёт к середине, наклон — к краю: крайние
	-- листья почти ложатся на землю лицом наружу, средние стоят повыше
	-- и смотрят вверх. Черешок стартует на насыпи ближе к центру, чем
	-- головка, — все черешки расходятся из одной куртины.
	local r = Random.new(1401)
	local N = many(36, 16)
	local R0 = 9.2
	for i = 1, N do
		local t = (i - 0.5) / N
		local rad = R0 * math.sqrt(t) * r:NextNumber(0.9, 1.06)
		local yaw = i * 2.39996 + r:NextNumber(-0.25, 0.25)
		local dirOut = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local k = math.clamp(rad / R0, 0, 1)
		-- профиль купола, не конуса: первый проход с (1 − k^1.5) стоял шатром
		local lift = 3.2 + 10.0 * (1 - k * k) ^ 0.7 + r:NextNumber(-1.0, 1.0)
		-- каждый третий лист — во внутренний слой, вдвое ниже: с одной
		-- высотой на радиус подушка была скорлупой, и сбоку сквозь неё
		-- читался пучок голых черешков
		if i % 3 == 0 then lift = 3.0 + (lift - 3.2) * 0.5 end
		local hub = dirOut * rad + Vector3.new(0, domeY(RX, rad) + lift, 0)
		local base = dirOut * (rad * 0.45) + Vector3.new(0, domeY(RX, rad * 0.45) - 0.4, 0)
		local L = 4.0 + 1.1 * (1 - k) + r:NextNumber(-0.3, 0.3)
		local tilt = 12 + 20 * k + r:NextNumber(-4, 4)
		clover(base, hub, dirOut, tilt, L, 3,
			(i % 3 == 0) and LEAF_L or LEAF, (i % 2 == 0) and LEAF_D or LEAF, CHEV,
			r:NextNumber(-0.5, 0.5), 0.9)
	end

	-- Четырёхлистные: крупнее и ярче, стоят чуть выше соседей. Самый
	-- высокий — по центру, и над ним золотая искристая пыль: мелкие
	-- неоновые крупинки, без лампы — на лугу свет только у подсолнуха.
	local lucky = {
		{ rad = 0.9, yaw = 0.7, lift = 17.4, tilt = 8 },
		{ rad = 4.6, yaw = 2.4, lift = 12.4, tilt = 20 },
		{ rad = 6.2, yaw = 4.4, lift = 10.2, tilt = 26 },
		{ rad = 3.4, yaw = 5.7, lift = 13.6, tilt = 16 },
	}
	for li = 1, many(#lucky, 2) do
		local h = lucky[li]
		local dirOut = Vector3.new(math.cos(h.yaw), 0, math.sin(h.yaw))
		local hub = dirOut * h.rad + Vector3.new(0, domeY(RX, h.rad) + h.lift, 0)
		local base = dirOut * (h.rad * 0.4 + 0.5) + Vector3.new(0, domeY(RX, h.rad * 0.4) - 0.4, 0)
		clover(base, hub, dirOut, h.tilt, 5.4, 4, LUCKY, LUCKY_L, CHEV_L, 0.4 + li, 1.0)
		if li == 1 then
			ring(m, hub + Vector3.new(0, 1.6, 0), 4.2, 8, 0.8, { GOLD, GOLD_L }, 1451, NEON, 2.4, 1.0)
			speck(m, hub + Vector3.new(0, 3.4, 0), 2.8, 1.8, 6, 0.55, { GOLD_L, GOLD }, 1452, NEON)
		end
	end

	-- Соцветие: помпон из тонких эллипсоидов-цветочков, торчащих наружу
	-- по сфере (спираль Фибоначчи — без полюсов и без рядов). Рама одна,
	-- её +Y — ось головки, наклонена наружу на `tilt`. Нижнее кольцо
	-- цветков отцвело и побурело — это и датирует головку. Под ней
	-- воротничок чашелистиков, стебель входит снизу.
	local function head(base, top, dirOut, tilt, R, seed, bud)
		local H = CFrame.lookAt(top, top + dirOut) * CFrame.Angles(math.rad(-tilt), 0, 0)
		local stemEnd = H:PointToWorldSpace(Vector3.new(0, -R * 0.7, 0))
		local mid = base:Lerp(stemEnd, 0.5) + dirOut * 1.2
		tube(m, { base, mid, stemEnd }, 0.85, 0.6, STEMC, STEM_D, GRASS)
		local rr = Random.new(seed)
		local n = many(bud and 9 or 34, bud and 5 or 14)
		for i = 0, n - 1 do
			local y = 1 - 2 * (i + 0.5) / n
			if bud then y = 0.2 + 0.8 * (1 - (i + 0.5) / n) end
			local rw = math.sqrt(math.max(0, 1 - y * y))
			local phi = i * 2.39996 + rr:NextNumber(-0.15, 0.15)
			local d = Vector3.new(rw * math.cos(phi) + 0.01, y, rw * math.sin(phi))
			local at = H:PointToWorldSpace(d * (R * 0.56))
			local dw = H:VectorToWorldSpace(d)
			local col
			if bud then
				col = (i % 2 == 0) and PET_D or CALYX
			elseif y < -0.4 then
				col = (rr:NextNumber() > 0.4) and SPENT or PET_D
			else
				col = (rr:NextNumber() > 0.4) and PET or PINK
			end
			-- цветок короткий и толстый: длинный тонкий луч делал из помпона звезду
			-- ромашка — это дюжина широких лепестков в одной плоскости; помпон —
			-- три дюжины узких по всей сфере поверх крупного ядра
			part(m, BALL, Vector3.new(0.9, 0.9, R * (bud and 0.7 or 0.96)), CFrame.lookAt(at, at + dw), col, FABRIC)
		end
		-- ядро в тон цветков: кремовое читалось мячом с шипами
		part(m, BALL, Vector3.new(R * 1.24, R * 1.24, R * 1.24), H, bud and CALYX or CORE, FABRIC)
		ring(m, H:PointToWorldSpace(Vector3.new(0, -R * 0.72, 0)), R * 0.55, 5, 1.1, { LEAF_D, STEM_D }, seed + 30, GRASS, 0.3, 0.7)
	end

	-- Десять головок над подушкой и два бутона. Ближние к центру выше,
	-- крайние ниже и сильнее наклонены наружу; стебли расходятся из
	-- куртины, как и черешки.
	local heads = {
		{ rad = 2.6, yaw = 0.3, top = 30.0, tilt = 14 },
		{ rad = 7.4, yaw = 1.0, top = 20.6, tilt = 28 },
		{ rad = 4.8, yaw = 1.8, top = 25.6, tilt = 20 },
		{ rad = 8.2, yaw = 2.5, top = 18.4, tilt = 32 },
		{ rad = 1.8, yaw = 3.3, top = 28.4, tilt = 12 },
		{ rad = 6.4, yaw = 3.9, top = 22.4, tilt = 26 },
		{ rad = 8.6, yaw = 4.6, top = 17.8, tilt = 34 },
		{ rad = 4.0, yaw = 5.3, top = 26.4, tilt = 18 },
		{ rad = 7.6, yaw = 5.9, top = 19.8, tilt = 30 },
		{ rad = 5.6, yaw = 6.5, top = 23.6, tilt = 22 },
		{ rad = 7.8, yaw = 0.65, top = 17.0, tilt = 30, bud = true },
		{ rad = 6.0, yaw = 4.25, top = 19.4, tilt = 24, bud = true },
	}
	local tops = {}
	for hi = 1, many(#heads, 6) do
		local h = heads[hi]
		local dirOut = Vector3.new(math.cos(h.yaw), 0, math.sin(h.yaw))
		local top = dirOut * h.rad + Vector3.new(0, h.top, 0)
		local base = dirOut * (h.rad * 0.35 + 0.4) + Vector3.new(0, domeY(RX, h.rad * 0.35) - 0.4, 0)
		head(base, top, dirOut, h.tilt, h.bud and 1.7 or 2.7, 1410 + hi, h.bud)
		tops[hi] = top
	end

	-- Пчела: полосатое тельце, тёмная голова, два стеклянных крыла.
	-- Висит у головки, а не на ней — на помпоне её съедают цветки.
	local function bee(at, yaw)
		local B = CFrame.new(at) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(-8), 0, 0)
		part(m, BALL, Vector3.new(1.25, 1.1, 2.0), B, BEE, FABRIC)
		for _, z in ipairs({ 0.1, 0.6 }) do
			part(m, BALL, Vector3.new(1.32, 1.16, 0.34), B * CFrame.new(0, 0, z), BEE_D, FABRIC)
		end
		part(m, BALL, Vector3.new(0.9, 0.9, 0.9), B * CFrame.new(0, 0.05, -1.2), BEE_D, FABRIC)
		part(m, BALL, Vector3.new(0.3, 0.3, 0.6), B * CFrame.new(0, -0.05, 1.15), BEE_D, FABRIC)
		for sd = -1, 1, 2 do
			local w = part(m, BALL, Vector3.new(1.6, 0.12, 0.8),
				B * CFrame.new(sd * 0.8, 0.6, 0.05) * CFrame.Angles(0, sd * 0.45, sd * 0.3), WING, GLASS)
			w.Transparency = 0.45
		end
	end
	if tops[1] then bee(tops[1] + Vector3.new(2.6, 2.4, -1.6), 2.2) end
	if tops[6] then bee(tops[6] + Vector3.new(-2.2, 2.0, 2.4), 5.1) end

	-- Столоны: три побега ползут по земле за край насыпи и дают по
	-- молодому листу — так подушка не кончается обрывом. Лежат на
	-- отметке земли (GroundY), а не на куполе: купол тонет в грядке.
	local runs = { 0.9, 3.0, 5.2 }
	for ri = 1, many(#runs, 2) do
		local yaw = runs[ri]
		local dirOut = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local side = Vector3.new(-dirOut.Z, 0, dirOut.X)
		local pts = {}
		for j = 0, 3 do
			local rad = 6.5 + j * 1.9
			pts[j + 1] = dirOut * rad + side * math.sin(j * 1.7) * 0.9
				+ Vector3.new(0, math.max(domeY(RX, rad), GROUND) + 0.3, 0)
		end
		tube(m, pts, 0.8, 0.6, STEM_D, STEMC, GRASS)
		local tip = pts[4]
		local hub = tip + dirOut * 1.2 + Vector3.new(0, 2.6, 0)
		clover(tip, hub, dirOut, 30, 3.2, 3, LEAF_L, LEAF, CHEV, 0.3 + ri, 0.7)
	end
end
