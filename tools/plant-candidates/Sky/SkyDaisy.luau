--!nonstrict
-- НЕБЕСНЫЕ ОСТРОВА · слот 1 · B · Sky Daisy · Common
-- Замысел (docs/sky-cosmos.md): ромашка с лепестками-перьями,
-- сердцевина золотая.
--
-- Как собрано: розетка перистых листьев у земли, четыре головы на
-- гнутых стеблях и два пуховых бутона. Голова целиком строится в ОДНОЙ
-- раме (`face`: локальный +Y — нормаль), наклонённой по направлению
-- своего стебля: главная смотрит в +Z (к зрителю: стенд и камера
-- миниатюр смотрят со стороны бо́льшего Z), вторая в −Z, две вбок —
-- с любой стороны ближняя голова смотрит на зрителя. Лепесток — ПЕРО: белая
-- пластина, золотой стержень по оси, бородки парами на пластине,
-- зачёсанные к кончику, и лазурный пух на острие; сердцевина —
-- золотой купол неоном с цветками по спирали Ферма (биом 9 светится
-- золотом). Вокруг — опавшие перья-лепестки в воздухе и на земле
-- (парящее — у неба перья) и пух. Счётчики через Common.many:
-- на грядке (0.4) лепестков вдвое меньше, но голова остаётся головой.
local Common = require(script.Parent.Parent.Common)
local Kit = require(script.Parent.Kit)
local part, limb, tube, mound = Common.part, Common.limb, Common.tube, Common.mound
local vein, ring, speck, many = Common.vein, Common.ring, Common.speck, Common.many
local kernel, seam, tuft = Common.kernel, Common.seam, Common.tuft
local C = Common.C
local BALL = Common.BALL
local GRASS, FABRIC, NEON, PEBBLE = Common.GRASS, Common.FABRIC, Common.NEON, Common.PEBBLE
local SP = Enum.Material.SmoothPlastic
local V3 = Vector3.new
local domeY = Kit.domeY

local M = {}

local STEM, STEM_D = C(126, 196, 112), C(94, 164, 92)
local LEAF, LEAF_L, LEAF_U, RIB = C(118, 200, 120), C(150, 220, 146), C(146, 210, 196), C(104, 180, 126)
local PET, PET_W, BARB, BARB_A = C(252, 252, 250), C(240, 244, 250), C(255, 250, 236), C(214, 236, 255)
local TIP, TIP_D = C(150, 214, 255), Kit.AZURE
local SPINE = Kit.GOLD_D
local CORE_N, CORE, CORE_L, CORE_D = C(214, 156, 32), C(248, 206, 76), C(252, 232, 132), C(206, 150, 40)
local STONE, STONE_L = Kit.STONE, C(214, 214, 220)

-- ПЕРИСТЫЙ ЛИСТ: стержень и пары овальных листочков, отогнутых вперёд,
-- листочек на конце. `cf` у черешка, −Z к кончику, +Y — верх.
local function plume(m, cf, len, wid, top, under, pairs)
	limb(m, cf.Position, (cf * CFrame.new(0, 0, -len)).Position, 0.3, RIB, GRASS)
	local n = many(pairs, 2)
	for j = 1, n do
		local t = 0.14 + (j - 0.5) / n * 0.72
		local ll = wid * 0.5 * (0.7 + 0.3 * math.sin(t * math.pi))
		for s = -1, 1, 2 do
			local leaf = cf * CFrame.new(s * ll * 0.42, 0.05, -len * t) * CFrame.Angles(0, -s * math.rad(48), 0)
			part(m, BALL, V3(ll * 0.5, 0.5, ll), leaf, (j % 2 == 0) and top or under, GRASS)
		end
	end
	part(m, BALL, V3(wid * 0.3, 0.5, wid * 0.44), cf * CFrame.new(0, 0.05, -len * 0.96), top, GRASS)
end

-- ЛЕПЕСТОК-ПЕРО в раме пластины (`pf`: центр пластины, −Z к кончику,
-- +Y — лицо). Пластина, золотой стержень чуть над ней, бородки парами
-- ПО КРОМКЕ — под 55° к оси, зачёсаны к кончику и выступают за край
-- пластины на десятую ширины, — пух на острие. Первая версия клала
-- бородки на середину пластины: они читались леденцами на лепестке,
-- а перо узнаётся по зубчатому контуру.
local function featherPetal(m, pf, l, w, plateCol)
	part(m, BALL, V3(w * 0.84, 0.5, l), pf, plateCol, FABRIC)
	vein(m, (pf * CFrame.new(0, 0.3, l * 0.42)).Position, (pf * CFrame.new(0, 0.3, -l * 0.47)).Position, 0.24, SPINE, SP)
	local pairs = many(4, 2)
	for k = 1, pairs do
		local t = (k - 0.5) / pairs
		local zc = l * (0.32 - t * 0.7)
		local bl = w * (0.64 - 0.1 * t)
		for s = -1, 1, 2 do
			part(m, BALL, V3(w * 0.15, 0.36, bl),
				pf * CFrame.new(s * w * 0.4, 0.1, zc) * CFrame.Angles(0, -s * math.rad(55), 0),
				(k % 2 == 0) and BARB_A or BARB, FABRIC)
		end
	end
	part(m, BALL, V3(w * 0.5, 0.42, w * 0.46), pf * CFrame.new(0, 0.12, -l * 0.5), TIP, FABRIC)
end

-- ГОЛОВА в раме `face` (+Y — нормаль): чашечка с прицветниками, ложе,
-- перья-лепестки веером, золотой купол неоном и цветки по спирали.
local function head(m, face, s, seed)
	local r = Random.new(seed)
	part(m, BALL, V3(4.6 * s, 2.0 * s, 4.6 * s), face * CFrame.new(0, -1.0 * s, 0), STEM_D, GRASS)
	local nbr = many(8, 4)
	for k = 0, nbr - 1 do
		local a = (k / nbr) * math.pi * 2 + seed * 0.3
		part(m, BALL, V3(1.3 * s, 0.5, 3.2 * s),
			face * CFrame.Angles(0, -a, 0) * CFrame.new(0, -0.9 * s, -3.0 * s) * CFrame.Angles(math.rad(-16), 0, 0),
			(k % 2 == 0) and STEM_D or LEAF, GRASS)
	end
	part(m, BALL, V3(6.0 * s, 0.9, 6.0 * s), face * CFrame.new(0, -0.1 * s, 0), CORE_D, FABRIC)
	local dr = 2.7 * s
	local n = many(9, 6)
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2 + r:NextNumber(-0.04, 0.04)
		local l = 7.4 * s * r:NextNumber(0.94, 1.06)
		local w = 2.5 * s
		local pitch = 8 + r:NextNumber(-5, 5)
		local pf = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.14, -(dr * 0.55 + l * 0.5)) * CFrame.Angles(math.rad(pitch), 0, 0)
		featherPetal(m, pf, l, w, (k % 3 == 0) and PET_W or PET)
	end
	-- купол сердцевины: неон тёмным золотом — светлый неон выбеливается
	-- в белый шар; сверху цветки по спирали Ферма, у края ряд раскрытых
	local dt = 1.3 * s
	local dome = part(m, BALL, V3(dr * 2, dt * 2, dr * 2), face * CFrame.new(0, 0.5 * s, 0), CORE_N, NEON)
	dome.Transparency = 0.05
	local nf = many(14, 8)
	for i = 1, nf do
		local t = i / nf
		local rad = 2.3 * s * math.sqrt(t)
		local a = i * 2.39996
		local y = 0.5 * s + dt * math.sqrt(math.max(0, 1 - (rad / dr) ^ 2)) - 0.1 * s
		local sz = 0.7 * s * r:NextNumber(0.85, 1.15)
		part(m, BALL, V3(sz, sz * 0.9, sz), face * CFrame.new(math.cos(a) * rad, y, math.sin(a) * rad),
			(i % 3 == 0) and CORE_L or CORE, FABRIC)
	end
	local nr = many(8, 5)
	for k = 1, nr do
		local a = (k / nr) * math.pi * 2 + 0.3
		part(m, BALL, V3(0.95 * s, 0.85 * s, 0.95 * s), face * CFrame.new(math.cos(a) * 2.55 * s, 0.8 * s, math.sin(a) * 2.55 * s), CORE_L, FABRIC)
	end
end

function M.plant(m)
	local RX = 9.5
	-- земля сада ляжет на GroundY = 0.52·RX; всё, что ниже, тонет в грядке
	local G = RX * 0.52
	mound(m, RX, C(112, 184, 100), C(92, 160, 90), GRASS)
	ring(m, V3(0, domeY(RX, 8.0) - 0.5, 0), 8.0, 9, 1.6, { STONE_L, STONE, LEAF_U }, 9601, PEBBLE, 0.4, 0.6)
	local rng = Random.new(9602)

	-- розетка перистых листьев: чуть выше отметки земли, к кончику вверх
	local rosette = many(8, 5)
	for k = 0, rosette - 1 do
		local yaw = (k / rosette) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local len = rng:NextNumber(8, 10.5)
		local base = dir * 1.5 + V3(0, G + 0.5, 0)
		local tip = base + dir * len + V3(0, 1.6 + rng:NextNumber(0, 1.4), 0)
		plume(m, CFrame.lookAt(base, tip) * CFrame.Angles(0, 0, rng:NextNumber(-0.2, 0.2)),
			len, rng:NextNumber(3.6, 4.4), (k % 2 == 0) and LEAF or LEAF_L, LEAF_U, 4)
	end
	for k = 1, many(4, 2) do
		local a = k * 1.6 + 0.3
		local at = V3(math.cos(a) * 4.6, G + 0.2, math.sin(a) * 4.6)
		tuft(m, at, V3(math.cos(a) * 0.3, 1, math.sin(a) * 0.3), 5, 2.6, 0.28, 0.7, { LEAF_L, LEAF }, 9610 + k, GRASS)
	end

	-- Головы: { рыскание, вынос, высота, масштаб, наклон }. Главная
	-- в +Z (к зрителю, рыскание π/2), вторая в −Z, две вбок; между
	-- центрами не меньше 14 — диск головы ~20 в поперечнике. Первая
	-- сборка ставила главную в −Z (док писал «зритель на −Z»), весь
	-- венец голов и бутонов развёрнут на π вокруг вертикали
	local heads = {
		{ 1.57, 7, 27, 1.05, 34 }, { 4.71, 9, 21, 0.95, 40 },
		{ 3.39, 10, 18, 0.85, 42 }, { 0.16, 9, 23.5, 0.9, 36 },
	}
	for hi = 1, many(#heads, 3) do
		local h = heads[hi]
		local yaw, reach, lift, s, tilt = h[1], h[2], h[3], h[4], h[5]
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local side = V3(-dir.Z, 0, dir.X)
		local top = dir * reach + V3(0, lift, 0)
		-- рыскание снаружи, наклон внутри: наклон внутри рыскания нормаль
		-- не трогает, и все головы смотрели бы в одну сторону
		local face = CFrame.new(top) * CFrame.Angles(0, math.pi / 2 - yaw, 0) * CFrame.Angles(math.rad(tilt), 0, 0)
		local nrm = face.UpVector
		local wob = side * rng:NextNumber(-2, 2)
		local pts = {
			dir * 1.2 + V3(0, G - 0.6, 0),
			dir * (reach * 0.4) + V3(0, lift * 0.42, 0) + wob,
			top - nrm * 4.4,
			top - nrm * 1.1,
		}
		tube(m, pts, 0.9 * s + 0.15, 0.6 * s + 0.1, STEM, STEM_D, GRASS)
		-- один перистый лист на колене стебля, вбок и вверх
		do
			local at = pts[1]:Lerp(pts[2], 0.6)
			local sg = (hi % 2 == 0) and 1 or -1
			local d = (dir * 0.5 + side * sg * 0.85 + V3(0, 0.55, 0)).Unit
			plume(m, CFrame.lookAt(at, at + d * 5) * CFrame.Angles(0, 0, sg * math.rad(14)), 5.4 * s, 2.4 * s, LEAF, LEAF_U, 3)
		end
		head(m, face, s, 9620 + hi)
	end

	-- пуховые бутоны: чашечка, бутон в лазурный пух, перья ещё сложены
	local budsAt = { { 5.54, 8, 15, 0.9 }, { 2.46, 9, 18, 1.0 } }
	for b = 1, many(#budsAt, 1) do
		local yaw, reach, lift, s = budsAt[b][1], budsAt[b][2], budsAt[b][3], budsAt[b][4]
		local dir = V3(math.cos(yaw), 0, math.sin(yaw))
		local top = dir * reach + V3(0, lift, 0)
		tube(m, { dir * 1.0 + V3(0, G - 0.6, 0), dir * (reach * 0.45) + V3(0, lift * 0.5, 0), top }, 1.2, 0.8, STEM, STEM_D, GRASS)
		part(m, BALL, V3(3.0 * s, 3.4 * s, 3.0 * s), CFrame.new(top + V3(0, 1.2, 0)), PET_W, FABRIC)
		local ns = many(7, 4)
		for k = 1, ns do
			local a = (k / ns) * math.pi * 2 + b
			part(m, BALL, V3(1.2 * s, 0.5, 3.4 * s),
				CFrame.new(top + V3(math.cos(a) * 1.4 * s, 1.0, math.sin(a) * 1.4 * s))
					* CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(62), 0, 0), (k % 2 == 0) and STEM_D or LEAF, GRASS)
		end
		part(m, BALL, V3(1.6 * s, 1.3 * s, 1.6 * s), CFrame.new(top + V3(0, 3.0 * s, 0)), TIP, FABRIC)
		for k = 1, many(4, 2) do
			local a = k * 1.6 + 0.4
			local d = V3(math.cos(a) * 0.5, 1, math.sin(a) * 0.5).Unit
			part(m, BALL, V3(0.5, 0.3, 1.6), CFrame.lookAt(top + V3(0, 2.6 * s, 0) + d * 0.9, top + V3(0, 2.6 * s, 0) + d * 3), BARB_A, FABRIC)
		end
	end

	-- опавшее перо кружит в воздухе сбоку от голов
	Kit.feather(m, V3(9.5, G + 12, 3), V3(-0.55, -0.25, 0.8), 5.6, 2.2, PET, BARB, TIP_D, SPINE)
	-- пух в воздухе и золотая пыльца у голов
	speck(m, V3(0, 24, 0), 12, 9, 12, 0.5, { PET, BARB_A }, 9631, SP)
	speck(m, V3(0, 27, 0), 10, 6, 10, 0.4, { Kit.GOLD, CORE_L }, 9632, NEON)
end

-- СЕМЕЧКО: семянка-парашют — ребристое золотистое зерно стоит на носу
-- в пучке травы, из макушки веером три настоящих пера (Kit.feather):
-- ромашка неба разлетается перьями, как одуванчик — пухом. 15–18 в высоту.
function M.seed(m)
	local ACH, ACH_D, ACH_L = C(226, 196, 120), C(178, 144, 76), C(246, 230, 170)
	local RIBC, CAP = C(150, 112, 50), C(214, 190, 120)
	tuft(m, V3(0, 0.4, 0), V3(0, 1, 0), 5, 3.6, 0.32, 1.1, { LEAF_L, LEAF }, 9701, GRASS)
	local base = CFrame.new(0.2, 6.2, 0) * CFrame.Angles(math.rad(-5), math.rad(12), math.rad(-10))
	kernel(m, base, 2.9, 5.6, 2.9, ACH, ACH_D, ACH_L, FABRIC)
	part(m, BALL, V3(4.4, 5.0, 4.4), base * CFrame.new(0, 2.0, 0), ACH, FABRIC)
	part(m, BALL, V3(2.4, 2.4, 2.4), base * CFrame.new(0, -4.8, 0), ACH_D, FABRIC)
	-- рёбра тонкие и частые: широкие (0.42) в три звена читались
	-- гранями, а не бороздками; пять звеньев на семечке в 11 студов
	-- ещё ломались лесенкой — девять и тон ближе к зерну
	local ribs = many(3, 3)
	for i = 1, ribs do
		local a = (i / ribs) * math.pi * 2 + 0.4
		seam(m, base, 3.0, 5.7, 3.0, a, -0.7, 0.8, 9, 0.2, RIBC:Lerp(ACH_D, 0.4), FABRIC)
	end
	-- воротничок и парашют: три пера веером вверх и наружу
	local top = (base * CFrame.new(0, 5.4, 0)).Position
	part(m, BALL, V3(2.8, 1.2, 2.8), base * CFrame.new(0, 5.4, 0), CAP, FABRIC)
	local up = base.UpVector
	for i = 0, 2 do
		local a = i * 2.094 + 0.9
		local out = V3(math.cos(a), 0, math.sin(a))
		local d = (up * 1.0 + out * 0.62).Unit
		Kit.feather(m, top + d * 0.4, d, 8.4, 3.2, PET, BARB, TIP_D, SPINE)
	end
	-- две золотые пылинки у зерна
	speck(m, V3(0, 9, 0), 4, 3, 3, 0.36, { Kit.GOLD, CORE_L }, 9702, NEON)
end

return M
