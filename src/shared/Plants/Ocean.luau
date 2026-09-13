--!nonstrict
-- Biome 4: ocean. Translucency stops being a special effect and becomes the
-- material of the biome. Everything sways, drifts or filters light. Glow is
-- still reserved for the rarest slot.

local Common = require(script.Parent.Common)
local part, trunk, limb = Common.part, Common.trunk, Common.limb
local glow, petals, stem = Common.glow, Common.petals, Common.stem
local C = Common.C
local tube, arc, blade, fruit, mound, foliage =
	Common.tube, Common.arc, Common.blade, Common.fruit, Common.mound, Common.foliage
-- Second-order kit. `ring` is aliased away from its own name because
-- SeaAnemone already spends `ring` on a loop variable.
local vein, ringOf, motes, many = Common.vein, Common.ring, Common.speck, Common.many
local BALL, BLOCK, CYL = Common.BALL, Common.BLOCK, Common.CYL
local GRASS, WOOD, FABRIC, GLASS, NEON, SLATE, SAND = Common.GRASS, Common.WOOD, Common.FABRIC, Common.GLASS, Common.NEON, Common.SLATE, Common.SAND

local Ocean = { seeds = {}, plants = {} }
Ocean.name = "Ocean"

Ocean.order = {
	{ slot = 1, seed = "KelpSeed",     plant = "KelpFrond" },
	{ slot = 2, seed = "SeagrassSeed", plant = "SeagrassBed" },
	{ slot = 3, seed = "CoralSeed",    plant = "BrainCoral" },
	-- clam and anemone swapped by the owner: the anemone is the rarer one
	{ slot = 4, seed = "ClamSeed",     plant = "GiantClam" },
	{ slot = 5, seed = "BubbleSeed",   plant = "BubbleWeed" },
	{ slot = 6, seed = "FanSeed",      plant = "SeaFan" },
	{ slot = 7, seed = "AnemoneSeed",  plant = "SeaAnemone" },
	{ slot = 8, seed = "AbyssSeed",    plant = "AbyssBloom" },
}

local ROCK, ROCK_D = C(126, 130, 128), C(92, 96, 96)
local SANDC = C(224, 210, 176)
local SHELLC, SHELL_GRIT = C(238, 228, 210), C(206, 192, 158)
-- Turf algae. Every rock underwater is furred with it; bare stone reads dry.
local ALGAE, ALGAE_D, ALGAE_L = C(86, 128, 74), C(58, 94, 56), C(126, 170, 96)

-- Height of Common.mound's dome at radius r, so litter and small animals
-- sit ON the sand rather than inside the lens (same as Jungle.soilTop).
local function soilTop(rx: number, r: number): number
	return rx * 0.22 + rx * 0.35 * math.sqrt(math.max(0, 1 - (math.min(r, rx) / rx) ^ 2))
end

local function jelly(p, tr, refl)
	p.Transparency = tr or 0.45
	p.Reflectance = refl or 0.18
	return p
end

----------------------------------------------------------------
-- Семечки. Гладкие; в океане семечко — чаще зачаток или обломок:
-- поплавок ламинарии, зёрнышко взморника в ножнах, почка коралла
-- на камне, крошечная тридакна, гроздь пузырей, веточка горгонарии,
-- бутон актинии, светящаяся капсула бездны.
----------------------------------------------------------------

local kernel, seam, freckle, tuft = Common.kernel, Common.seam, Common.freckle, Common.tuft

function Ocean.seeds.KelpSeed(m)
	local A, B, L = C(88, 112, 58), C(62, 84, 42), C(140, 168, 88)
	local POD, POD_L = C(178, 198, 118), C(214, 230, 158)
	-- кусок стипеса с пузырём-поплавком наверху и двумя лентами
	tube(m, { Vector3.new(0.4, 0.6, 0.2), Vector3.new(-0.2, 5.0, 0.4), Vector3.new(0.4, 9.6, -0.2) }, 3.0, 2.2, B, A, GRASS)
	part(m, BALL, Vector3.new(4.2, 1.4, 4.2), CFrame.new(0, 5.0, 0.2), B, GRASS)
	local pod = part(m, BALL, Vector3.new(7.4, 8.6, 7.4), CFrame.new(0.4, 13.4, -0.2), POD, FABRIC)
	pod.Transparency = 0.12
	part(m, BALL, Vector3.new(4.4, 3.4, 4.4), CFrame.new(-0.6, 15.6, -1.4), POD_L, FABRIC)
	seam(m, CFrame.new(0.4, 13.4, -0.2), 3.75, 4.35, 3.75, math.rad(90), -0.8, 0.8, 6, 0.6, A, GRASS)
	seam(m, CFrame.new(0.4, 13.4, -0.2), 3.75, 4.35, 3.75, math.rad(-90), -0.8, 0.8, 6, 0.6, A, GRASS)
	-- две ленты из макушки пузыря, волной вверх
	for sd = -1, 1, 2 do
		local pts = arc(Vector3.new(0.4, 17.4, -0.2), 1.2 + sd * 1.57, 7.4, 4.0, 1.0, 3, sd * 0.4)
		tube(m, pts, 1.2, 0.5, B, A, GRASS)
		blade(m, pts, 3.2, 26, (sd > 0) and A or L, B, nil, GRASS)
	end
	-- корешки-ризоиды у обрыва стипеса
	for k = 0, 4 do
		local a = k * 1.26 + 0.4
		tube(m, { Vector3.new(0.4, 1.4, 0.2), Vector3.new(math.cos(a) * 3.4, 0.5, math.sin(a) * 3.4) }, 1.1, 0.5, B, A, GRASS)
	end
end

function Ocean.seeds.SeagrassSeed(m)
	local A, B, L = C(110, 158, 96), C(74, 118, 66), C(150, 194, 118)
	local SEED, SEED_D = C(184, 168, 108), C(140, 124, 76)
	-- зерно в ножнах листа: два листа-створки обнимают жёлтое семечко
	local base = CFrame.new(0, 6.0, 0) * CFrame.Angles(math.rad(-4), math.rad(20), math.rad(6))
	kernel(m, base, 2.6, 4.6, 2.4, SEED, SEED_D, C(214, 200, 140), FABRIC)
	seam(m, base, 2.65, 4.65, 2.45, math.rad(90), -0.8, 0.8, 5, 0.5, SEED_D, FABRIC)
	for _, sx in ipairs({ -1, 1 }) do
		local cf = base * CFrame.new(sx * 1.8, 1.4, -0.4) * CFrame.Angles(0, 0, sx * math.rad(-10))
		part(m, BALL, Vector3.new(3.6, 12.4, 2.0), cf, (sx > 0) and A or B, GRASS)
		part(m, BALL, Vector3.new(2.4, 9.4, 1.4), cf * CFrame.new(sx * 0.4, 0.6, 0.6), (sx > 0) and L or A, GRASS)
		vein(m, (cf * CFrame.new(0, -5.4, 1.0)).Position, (cf * CFrame.new(0, 5.6, 1.0)).Position, 0.4, L, GRASS)
	end
	-- макушки листьев расходятся и заламываются наружу
	for _, sx in ipairs({ -1, 1 }) do
		local from = (base * CFrame.new(sx * 2.2, 7.4, -0.2)).Position
		local d = Vector3.new(sx * 0.55, 0.8, -0.1).Unit
		part(m, BALL, Vector3.new(2.6, 0.9, 6.0), CFrame.lookAt(from + d * 2.4, from + d * 6), (sx > 0) and A or L, GRASS)
	end
	-- корневище и корешки внизу
	part(m, BALL, Vector3.new(6.4, 2.2, 4.4), CFrame.new(0.2, 1.0, 0) * CFrame.Angles(0, 0.4, 0), B, GRASS)
	for k = 0, 3 do
		local a = k * 1.6 + 0.3
		tube(m, { Vector3.new(0.2, 0.8, 0), Vector3.new(math.cos(a) * 3.6, 0.3, math.sin(a) * 3.0) }, 0.8, 0.4, C(196, 186, 140), C(170, 160, 120), FABRIC)
	end
end

function Ocean.seeds.CoralSeed(m)
	local A, B, TIP, MOUTH = C(232, 140, 148), C(186, 92, 104), C(250, 206, 206), C(140, 62, 88)
	-- почка коралла на обломке камня: молодой мозговик размером с кулак
	part(m, BALL, Vector3.new(11.4, 4.4, 9.4), CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0.5, 0), ROCK, SLATE)
	part(m, BALL, Vector3.new(6.0, 2.6, 5.0), CFrame.new(-2.4, 2.8, 1.6), ROCK_D, SLATE)
	freckle(m, CFrame.new(0, 2.0, 0), 5.7, 2.2, 4.7, 8, 1.0, { ALGAE_L, ALGAE }, 4301, GRASS, { 0.2, 0.9 })
	local head = Vector3.new(0.6, 7.8, -0.4)
	part(m, BALL, Vector3.new(9.4, 8.0, 9.0), CFrame.new(head), B, SLATE)
	part(m, BALL, Vector3.new(7.4, 6.2, 7.0), CFrame.new(head + Vector3.new(0, 0.8, 0)), A, SLATE)
	-- извилины: три меандра по куполу
	for line = 0, 2 do
		local lat = -0.1 + line * 0.5
		local pts = {}
		for i = 0, 7 do
			local t = i / 7
			local a = line * 2.1 + t * 3.0
			local e = lat + math.sin(t * 8 + line) * 0.18
			local ce = math.cos(e)
			pts[i + 1] = head + Vector3.new(math.cos(a) * ce * 4.4, math.sin(e) * 3.8, math.sin(a) * ce * 4.2)
		end
		tube(m, pts, 1.5, 1.2, A, TIP, SLATE)
		tube(m, pts, 0.7, 0.6, MOUTH, MOUTH, SLATE)
	end
	-- полипы с раскрытыми щупальцами по краю
	for k = 1, many(5, 3) do
		local a = k * 1.25
		local at = head + Vector3.new(math.cos(a) * 3.8, 1.2, math.sin(a) * 3.6)
		ringOf(m, at, 0.9, 6, 0.55, { TIP, C(255, 226, 226) }, 4310 + k, FABRIC, 0.5, 0.8)
	end
end

function Ocean.seeds.ClamSeed(m)
	local SHELL, SHELL_D, RIB = C(214, 208, 226), C(160, 156, 182), C(240, 238, 250)
	local MANTLE, MANTLE_L = C(64, 156, 176), C(126, 226, 230)
	-- тридакна с ладонь: две рифлёные створки, приоткрытые, мантия между
	local hingeAt = Vector3.new(0, 4.6, -4.0)
	for _, side in ipairs({ -1, 1 }) do
		local hinge = CFrame.new(hingeAt) * CFrame.Angles(math.rad(side * 26), 0, 0)
		local valve = hinge * CFrame.new(0, side * 2.2, 4.6)
		part(m, BALL, Vector3.new(11.4, 4.4, 10.0), valve, SHELL_D, SLATE)
		part(m, BALL, Vector3.new(9.4, 3.2, 8.4), valve * CFrame.new(0, side * 0.4, 0), SHELL, SLATE)
		local ribs = many(7, 5)
		for ri = 1, ribs do
			local k = -3 + (ri - 1) * 6 / math.max(1, ribs - 1)
			local a = k * 0.2
			local dir = Vector3.new(math.sin(a), 0, math.cos(a))
			local q = math.clamp(1 - (dir.X * 4.0 / 5.7) ^ 2 - (dir.Z * 3.4 / 5.0) ^ 2, 0, 1)
			part(m, BALL, Vector3.new(1.4, 1.4, 6.0),
				valve * CFrame.new(dir.X * 3.0, side * (1.6 + 2.2 * math.sqrt(q) * 0.3), dir.Z * 2.6 - 0.6) * CFrame.Angles(0, -a, 0),
				(ri % 2 == 0) and RIB or SHELL, SLATE)
			part(m, BALL, Vector3.new(2.2, 1.8, 2.0), valve * CFrame.new(dir.X * 5.4, side * 1.4, dir.Z * 4.6) * CFrame.Angles(0, -a, 0), SHELL_D, SLATE)
		end
	end
	-- мантия: волнистая губа между створками
	for i = 1, many(7, 4) do
		local x = -4.2 + (i - 1) * 8.4 / 6
		local q = math.max(0.1, 1 - (x / 4.8) ^ 2)
		part(m, BALL, Vector3.new(2.2, 1.6, 2.6), CFrame.new(x, 5.0, 0.4 + math.sqrt(q) * 4.4), (i % 3 == 0) and MANTLE_L or MANTLE, FABRIC)
	end
	part(m, BALL, Vector3.new(7.4, 2.0, 5.4), CFrame.new(0, 5.0, 1.0), MANTLE, FABRIC)
	local pearl = part(m, BALL, Vector3.new(2.6, 2.6, 2.6), CFrame.new(0.4, 5.6, 1.2), C(250, 248, 252), FABRIC)
	pearl.Reflectance = 0.5
	-- камень, к которому она приросла
	part(m, BALL, Vector3.new(10.4, 3.0, 8.4), CFrame.new(0, 1.3, 0.6), ROCK_D, SLATE)
end

function Ocean.seeds.BubbleSeed(m)
	local A, B, NECK = C(96, 172, 146), C(64, 132, 116), C(56, 116, 106)
	local SKIN, SKIN_L = C(168, 232, 232), C(214, 246, 250)
	-- гроздь пузырей на короткой ножке: три крупных и россыпь мелких
	tube(m, { Vector3.new(0.4, 0.6, 0.2), Vector3.new(-0.2, 3.4, 0.4), Vector3.new(0.3, 6.6, -0.2) }, 2.4, 1.4, B, A, GRASS)
	for k = 0, 3 do
		local a = k * 1.6 + 0.4
		tube(m, { Vector3.new(0.4, 1.0, 0.2), Vector3.new(math.cos(a) * 3.4, 0.4, math.sin(a) * 3.4) }, 1.0, 0.5, B, A, GRASS)
	end
	local pods = { { 0.3, 10.4, -0.2, 7.0 }, { -3.6, 7.4, 1.6, 4.6 }, { 3.2, 7.0, -1.4, 4.2 } }
	for i, o in ipairs(pods) do
		local at = Vector3.new(o[1], o[2], o[3])
		local d = o[4]
		local bl = part(m, BALL, Vector3.new(d, d * 1.1, d), CFrame.new(at), SKIN, GLASS)
		bl.Transparency, bl.Reflectance = 0.42, 0.22
		local cap = part(m, BALL, Vector3.new(d * 0.55, d * 0.45, d * 0.55), CFrame.new(at + Vector3.new(-d * 0.1, d * 0.3, -d * 0.1)), SKIN_L, GLASS)
		cap.Transparency = 0.3
		part(m, BALL, Vector3.new(d * 0.36, d * 0.3, d * 0.36), CFrame.new(at - Vector3.new(0, d * 0.5, 0)), NECK, GRASS)
		if i > 1 then
			tube(m, { Vector3.new(0, 5.0, 0), at - Vector3.new(0, d * 0.5, 0) }, 1.0, 0.7, B, A, GRASS)
		end
		for v = 1, many(3, 2) do
			local va = (v / 3) * math.pi * 2 + i
			vein(m, at + Vector3.new(math.cos(va) * d * 0.4, -d * 0.3, math.sin(va) * d * 0.4),
				at + Vector3.new(math.cos(va) * d * 0.26, d * 0.42, math.sin(va) * d * 0.26), d * 0.09, SKIN_L, GLASS)
		end
	end
	-- пара листочков у ножки
	for sd = -1, 1, 2 do
		local pts = arc(Vector3.new(0, 4.4, 0), 0.8 + sd * 1.57, 5.4, 2.0, 2.4, 3, sd * 0.3)
		blade(m, pts, 2.4, 26, A, B, nil, GRASS)
	end
	-- мелкие пузырьки, всплывающие над гроздью
	for i = 1, many(5, 3) do
		local a = i * 1.9
		local d = 1.0 + (i % 3) * 0.5
		local b = part(m, BALL, Vector3.new(d, d, d), CFrame.new(math.cos(a) * 3.4, 13.4 + i * 1.2, math.sin(a) * 3.0), C(214, 240, 250), GLASS)
		b.Transparency, b.Reflectance = 0.6, 0.2
	end
end

function Ocean.seeds.FanSeed(m)
	local A, B, TIP, POLYP = C(226, 118, 78), C(176, 74, 46), C(250, 178, 130), C(252, 216, 188)
	-- обломок веера: камешек-подошва и веточка с тремя развилками
	part(m, BALL, Vector3.new(9.4, 3.4, 7.4), CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0.4, 0), ROCK_D, SLATE)
	part(m, BALL, Vector3.new(5.4, 3.0, 4.6), CFrame.new(0.4, 3.0, 0.2), B, SLATE)
	local function branch(from, dir, len, dia, depth)
		if depth > 3 then return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.8, (depth % 2 == 0) and A or B, TIP, FABRIC)
		if depth == 3 then
			part(m, BALL, Vector3.new(dia * 1.6, dia * 2.0, dia * 1.6), CFrame.new(to), TIP, FABRIC)
			return
		end
		for _, turn in ipairs({ -0.5, 0.5 }) do
			local nd = Vector3.new(dir.X * math.cos(turn) - dir.Y * math.sin(turn),
				dir.X * math.sin(turn) + dir.Y * math.cos(turn), dir.Z * 0.3 + turn * 0.15).Unit
			branch(to, nd, len * 0.7, dia * 0.75, depth + 1)
		end
		-- полипы вдоль звена
		for i = 1, many(2, 1) do
			local at = from:Lerp(to, i / 3)
			part(m, BALL, Vector3.new(1.1, 1.1, 1.1), CFrame.new(at + Vector3.new(0.8, 0, 0.6)), TIP, FABRIC)
		end
	end
	branch(Vector3.new(0.4, 3.6, 0.2), Vector3.new(0.08, 1, 0).Unit, 6.4, 2.2, 0)
	-- один полип с раскрытым венчиком
	ringOf(m, Vector3.new(2.2, 9.4, 1.2), 1.2, 6, 0.7, { POLYP, TIP }, 4601, FABRIC, 0.5, 0.8)
end

function Ocean.seeds.AnemoneSeed(m)
	local COL, COL_D, TENT, TENT_T = C(186, 48, 122), C(140, 24, 92), C(236, 132, 176), C(150, 232, 226)
	-- молодая актиния, ещё сжатая: столбик с бородавками, венчик едва раскрыт
	local base = CFrame.new(0, 0, 0)
	for i = 0, 3 do
		local t = i / 3
		local w = 8.0 - t * 2.4
		part(m, BALL, Vector3.new(w, 4.4, w), base * CFrame.new(0, 2.4 + t * 6.0, 0), (i % 2 == 0) and COL or COL_D, FABRIC)
	end
	freckle(m, base * CFrame.new(0, 5.4, 0), 3.7, 4.2, 3.7, 12, 1.2, { C(196, 74, 140), C(224, 152, 190) }, 4401, FABRIC, { -0.7, 0.6 })
	part(m, BALL, Vector3.new(9.4, 2.4, 9.4), base * CFrame.new(0, 1.2, 0), C(224, 152, 190), FABRIC)
	part(m, BALL, Vector3.new(7.4, 3.0, 7.4), base * CFrame.new(0, 9.4, 0), COL, FABRIC)
	part(m, BALL, Vector3.new(3.4, 1.6, 3.4), base * CFrame.new(0, 10.4, 0), C(96, 16, 62), FABRIC)
	-- щупальца: два кольца, короткие, ещё загнутые внутрь
	for rg = 0, 1 do
		local n = many(10 - rg * 3, 5)
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + rg * 0.4
			local rad = 3.2 - rg * 1.2
			local from = base * CFrame.new(math.cos(a) * rad, 10.0 + rg * 0.6, math.sin(a) * rad)
			local pts = { from.Position,
				from.Position + Vector3.new(math.cos(a) * 1.6, 2.6, math.sin(a) * 1.6),
				from.Position + Vector3.new(math.cos(a) * 1.4, 5.0, math.sin(a) * 1.4) }
			tube(m, pts, 1.3, 0.7, (k % 2 == 0) and TENT or C(196, 74, 140), TENT, FABRIC)
			part(m, BALL, Vector3.new(1.3, 1.6, 1.3), CFrame.new(pts[3]), TENT_T, FABRIC)
		end
	end
end

function Ocean.seeds.AbyssSeed(m)
	-- редчайшее в океане: единственное семечко ряда со светом внутри
	local A, B = C(52, 62, 96), C(30, 38, 64)
	local LIGHT, LIGHT_W = C(120, 220, 250), C(150, 234, 250)
	local base = CFrame.new(0, 7.6, 0) * CFrame.Angles(math.rad(6), math.rad(24), math.rad(-5))
	jelly(part(m, BALL, Vector3.new(13.4, 15.4, 13.4), base, C(96, 132, 190), GLASS), 0.42, 0.26)
	kernel(m, base, 3.6, 4.4, 3.6, A, B, C(84, 96, 132), FABRIC)
	local n = many(6, 4)
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		seam(m, base, 3.65, 4.45, 3.65, a, -0.8, 0.8, 6, 0.55, (i % 2 == 0) and C(84, 96, 132) or B, FABRIC)
	end
	local core = part(m, BALL, Vector3.new(4.6, 5.0, 4.6), base * CFrame.new(0, 0.2, 0), LIGHT, NEON)
	core.Transparency = 0.35
	-- нити с огоньками на концах, расходящиеся от макушки капсулы
	local nf = many(6, 3)
	for k = 0, nf - 1 do
		local a = (k / nf) * math.pi * 2
		local from = (base * CFrame.new(0, 4.4, 0)).Position
		local pts = { from,
			from + Vector3.new(math.cos(a) * 2.4, 2.6, math.sin(a) * 2.4),
			from + Vector3.new(math.cos(a) * 4.4, 4.6 + (k % 2) * 1.4, math.sin(a) * 4.4) }
		tube(m, pts, 0.8, 0.4, A, C(84, 96, 132), FABRIC)
		part(m, BALL, Vector3.new(1.8, 1.8, 1.8), CFrame.new(pts[3]), LIGHT_W, NEON)
	end
	motes(m, base.Position, 6.0, 5.0, 8, 0.5, { LIGHT_W, LIGHT }, 4801, NEON)
	part(m, BALL, Vector3.new(8.4, 2.4, 7.0), CFrame.new(0, 1.0, 0.4) * CFrame.Angles(0, 0.5, 0), C(44, 52, 70), SLATE)
end

----------------------------------------------------------------
-- Plants
----------------------------------------------------------------

----------------------------------------------------------------
-- Plants. Smooth language throughout. The ocean reads as a step up from the
-- jungle through translucency: glass and jelly appear here for the first time
-- in quantity, and every silhouette is soft because water has no hard edges.
----------------------------------------------------------------

-- Sea floor: sand with rounded stones pressed into it, shell grit washed up
-- against the mound and short turf algae filling the gaps. The turf is what
-- stops the ground reading as a bare grey pat under every plant.
local function floor2(m, rx, tone, tone2, seed)
	mound(m, rx, tone, tone2, SLATE)
	local r = Random.new(seed)
	for _ = 1, many(12, 4) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.35, rx * 0.92)
		local s = r:NextNumber(3, 7)
		local at = Vector3.new(math.cos(a) * d, rx * 0.34, math.sin(a) * d)
		part(m, BALL, Vector3.new(s, s * 0.6, s * 0.85), CFrame.new(at) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(r:NextNumber() > 0.5) and ROCK or ROCK_D, SLATE)
		-- the bigger stones carry a film of algae: underwater rock is never bare
		if s > 4.8 then
			part(m, BALL, Vector3.new(s * 0.66, s * 0.3, s * 0.58),
				CFrame.new(at + Vector3.new(0, s * 0.2, 0)) * CFrame.Angles(0, r:NextNumber(0, 3), 0), ALGAE_L, SLATE)
		end
	end
	ringOf(m, Vector3.new(0, rx * 0.3, 0), rx * 0.84, 15, 2.0,
		{ SANDC, SHELLC, SHELL_GRIT, ROCK_D }, seed + 3, SLATE, 0.9, 0.5)
	for i = 1, many(10, 3) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(rx * 0.3, rx * 0.95)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local h = r:NextNumber(3.0, 6.5)
		tube(m, { Vector3.new(x, rx * 0.3, z),
			Vector3.new(x + r:NextNumber(-1.8, 1.8), rx * 0.3 + h, z + r:NextNumber(-1.8, 1.8)) },
			1.4, 0.5, (i % 2 == 0) and ALGAE or ALGAE_D, ALGAE_L, GRASS)
	end
end

-- Bubbles drifting off a plant, which is what tells the eye this is underwater.
-- Each one carries a highlight and a string of smaller ones below it: bubbles
-- rise in trains, and a lone glass ball reads as a marble.
local function bubbles(m, rx, y0, y1, count, seed)
	local r = Random.new(seed)
	for _ = 1, many(count, 3) do
		local x, z = r:NextNumber(-rx, rx), r:NextNumber(-rx, rx)
		local y = r:NextNumber(y0, y1)
		local d = r:NextNumber(1.6, 4.4)
		local b = part(m, BALL, Vector3.new(d, d, d), CFrame.new(x, y, z), C(214, 240, 250), GLASS)
		b.Transparency, b.Reflectance = 0.62, 0.2
		local hi = part(m, BALL, Vector3.new(d * 0.34, d * 0.3, d * 0.34),
			CFrame.new(x - d * 0.22, y + d * 0.26, z - d * 0.2), C(248, 255, 255), GLASS)
		hi.Transparency = 0.34
		for k = 1, many(2, 1) do
			local s = d * r:NextNumber(0.3, 0.5)
			local t = part(m, BALL, Vector3.new(s, s, s),
				CFrame.new(x + r:NextNumber(-2.2, 2.2), y - k * r:NextNumber(3, 6), z + r:NextNumber(-2.2, 2.2)),
				C(226, 246, 252), GLASS)
			t.Transparency, t.Reflectance = 0.66, 0.22
		end
	end
end

function Ocean.plants.KelpFrond(m)
	local A, B, L = C(88, 112, 58), C(62, 84, 42), C(140, 168, 88)
	local POD, POD_L = C(178, 198, 118), C(214, 230, 158)
	local BACK = C(116, 146, 74)
	-- Three stipes, not four, and the blades RISE off them instead of
	-- drooping: kelp floats. The first pass hung twenty-two-stud blades
	-- down off four stipes packed into nine studs, and the whole plant was
	-- one green heap with no stipe visible in it. Mound 15 → 9.
	floor2(m, 9, ROCK, ROCK_D, 4110)
	local r = Random.new(4111)
	for k = 1, 3 do
		local a = (k / 3) * math.pi * 2 + 0.3
		local x, z = math.cos(a) * r:NextNumber(3.4, 5.4), math.sin(a) * r:NextNumber(3.4, 5.4)
		local h = r:NextNumber(46, 64)
		-- the holdfast: a knot of roots gripping the rock
		part(m, BALL, Vector3.new(7.4, 5.0, 7.0), CFrame.new(x, 4.6, z), B, GRASS)
		local roots = many(8, 4)
		for hf = 1, roots do
			local ha = (hf / roots) * math.pi * 2 + r:NextNumber(-0.22, 0.22)
			local hr = r:NextNumber(5.0, 7.4)
			tube(m, { Vector3.new(x, 5, z), Vector3.new(x + math.cos(ha) * hr, 2.4, z + math.sin(ha) * hr) },
				2.2, 1.2, B, A, GRASS)
		end
		local pts = {}
		for i = 0, 9 do
			local t = i / 9
			pts[i + 1] = Vector3.new(x + math.sin(t * 3.4 + k) * 9, 4 + t * h, z + math.cos(t * 2.6 + k) * 6)
		end
		tube(m, pts, 3.0, 1.6, A, B, GRASS)
		-- growth collars: kelp leaves a ring scar where every blade split off
		local collars = many(8, 3)
		for c = 1, collars do
			local i = 2 + math.floor((c - 0.5) / collars * 8)
			local d = 3.0 + (1.6 - 3.0) * ((i - 1) / 8)
			part(m, BALL, Vector3.new(d + 1.0, 1.1, d + 1.0), CFrame.new(pts[i]), B, GRASS)
		end
		local whorls = many(4, 2)
		for w = 1, whorls do
			local i = 3 + math.floor((w - 0.5) / whorls * 7)
			local t = (i - 1) / 9
			local at = pts[i]
			-- gas bladder at the base of every blade, the way kelp floats
			local pod = part(m, BALL, Vector3.new(4.4, 5.4, 4.4), CFrame.new(at + Vector3.new(0, 1.4, 0)), POD, FABRIC)
			pod.Transparency = 0.15
			local lit = part(m, BALL, Vector3.new(2.8, 2.0, 2.8), CFrame.new(at + Vector3.new(0, 3.4, 0)), POD_L, FABRIC)
			lit.Transparency = 0.1
			part(m, BALL, Vector3.new(2.2, 1.7, 2.2), CFrame.new(at - Vector3.new(0, 1.2, 0)), B, GRASS)
			for s = -1, 1, 2 do
				local by = k + i * 0.7 + (s + 1) * 1.57
				local pts2 = arc(at, by, 15, 13, 3, 4, s * 0.5)
				tube(m, pts2, 1.3, 0.5, B, A, GRASS)
				blade(m, pts2, 5.4 * (0.6 + t * 0.5), 30, (i % 2 == 0) and A or L, B, BACK, GRASS)
				-- the midrib: without it a blade is two rows of green lozenges
				for v = 1, many(3, 1) do
					vein(m, pts2[v], pts2[v + 1], 1.1, L, GRASS)
				end
			end
		end
	end
	-- new growth: short blades sprouting from the rock beside the mature stipes
	for _ = 1, many(5, 2) do
		local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(5.4, 8.2)
		local base = Vector3.new(math.cos(a) * d, 3.6, math.sin(a) * d)
		local pts = arc(base, a, r:NextNumber(7, 11), 6, 1.5, 3, r:NextNumber(-0.4, 0.4))
		tube(m, pts, 1.3, 0.5, B, A, GRASS)
		blade(m, pts, 3.4, 26, L, A, nil, GRASS)
	end
	-- blades torn loose and settled on the seabed
	ringOf(m, Vector3.new(0, 3.4, 0), 6.8, 8, 3.4, { A, B, L }, 4113, GRASS, 0.6, 0.24)
	-- a few limpets and a sea snail on the holdfast rock
	for k = 1, many(4, 2) do
		local a = k * 1.7 + 0.2
		local at = Vector3.new(math.cos(a) * 6.4, 3.4, math.sin(a) * 6.4)
		part(m, BALL, Vector3.new(2.2, 1.2, 2.0), CFrame.new(at) * CFrame.Angles(0, a, 0), SHELLC, SLATE)
		part(m, BALL, Vector3.new(1.0, 0.8, 0.9), CFrame.new(at + Vector3.new(0, 0.5, 0)), SHELL_GRIT, SLATE)
	end
	motes(m, Vector3.new(0, 34, 0), 14, 22, 12, 1.1, { C(210, 232, 196), C(180, 210, 170) }, 4114, GRASS)
	bubbles(m, 12, 20, 66, 12, 4112)
end

function Ocean.plants.SeagrassBed(m)
	local A, B, L = C(104, 154, 92), C(72, 118, 64), C(150, 194, 118)
	local SHELL, SHELL_D, PEARLY = C(238, 228, 210), C(206, 192, 168), C(246, 240, 232)
	local BLOOM = C(228, 234, 172)
	floor2(m, 9.5, SANDC, C(206, 192, 158), 4210)
	local r = Random.new(4211)
	-- clumps rather than an even scatter: seagrass grows in tufts. Denser
	-- tufts of narrower ribbons than the first pass: eight fat blades read
	-- as a handful of straps, twelve thin ones read as grass
	for cl = 1, many(7, 3) do
		local ca, cd = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 6.4)
		local cx, cz = math.cos(ca) * cd, math.sin(ca) * cd
		-- the rhizome knot every tuft grows out of
		part(m, BALL, Vector3.new(4.6, 2.2, 4.2), CFrame.new(cx, soilTop(9.5, cd) - 0.4, cz) * CFrame.Angles(0, ca, 0), B, GRASS)
		for _ = 1, many(12, 4) do
			local a, d = r:NextNumber(0, math.pi * 2), r:NextNumber(0, 3.4)
			local x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
			local h = r:NextNumber(20, 40)
			local sway = r:NextNumber(-0.5, 0.5)
			local pts = {}
			for i = 0, 4 do
				local t = i / 4
				pts[i + 1] = Vector3.new(x + sway * t * t * 13, 4 + t * h, z + sway * t * t * 6)
			end
			-- a ribbon blade: wide, thin, no midrib
			for i = 2, 5 do
				local t = (i - 1) / 4
				-- the tip segment aims on along the blade: with nothing ahead
				-- of it to look at, the old code left it unrotated, and every
				-- blade ended in a piece lying sideways
				local at = pts[i]
				local dir = (i < 5) and (pts[i + 1] - at) or (at - pts[i - 1])
				local cf = CFrame.lookAt(at, at + dir)
				part(m, BALL, Vector3.new(2.6 * (1.1 - t * 0.5), 0.9, h / 3.4), cf,
					({ A, B, L })[((i + cl) % 3) + 1], GRASS)
			end
			-- two pale ribs down the ribbon, the way a real blade is grained
			for v = 1, many(2, 1) do
				vein(m, pts[v + 1], pts[v + 2], 0.7, L, GRASS)
			end
		end
		-- every other tuft carries a flowering spike gone to seed
		if cl % 2 == 0 then
			local sa = r:NextNumber(0, math.pi * 2)
			local base = Vector3.new(cx + math.cos(sa) * 2.2, 5, cz + math.sin(sa) * 2.2)
			local top = base + Vector3.new(math.cos(sa) * 5, r:NextNumber(26, 34), math.sin(sa) * 5)
			tube(m, { base, base:Lerp(top, 0.55), top }, 1.6, 0.9, B, A, GRASS)
			for sd = 1, many(5, 2) do
				local t = 0.55 + sd * 0.08
				part(m, BALL, Vector3.new(2.4, 3.2, 2.4), CFrame.new(base:Lerp(top, t)), BLOOM, GRASS)
			end
		end
	end
	-- a couple of shells half buried in the sand
	for k = 0, 2 do
		local a = k * 2.1 + 0.4
		local at = Vector3.new(math.cos(a) * 7.6, soilTop(9.5, 7.6) - 0.6, math.sin(a) * 7.6)
		local face = CFrame.new(at) * CFrame.Angles(0, -a, math.rad(14))
		part(m, BALL, Vector3.new(9.4, 3.4, 8.4), face, SHELL, SLATE)
		for rib = 1, many(7, 4) do
			local kx = -3 + (rib - 1) * 6 / 6
			part(m, BALL, Vector3.new(1.6, 2.6, 7.4), face * CFrame.new(kx * 1.3, 0.6, 0), SHELL_D, SLATE)
		end
		-- the thickened lip and the nacre showing inside it
		part(m, BALL, Vector3.new(9.8, 1.6, 2.4), face * CFrame.new(0, 0.4, 3.6), PEARLY, SLATE)
		part(m, BALL, Vector3.new(5.4, 1.2, 4.4), face * CFrame.new(0, 1.4, -0.6), PEARLY, SLATE)
	end
	ringOf(m, Vector3.new(0, 3.4, 0), 8.6, 10, 2.2, { SHELL, SHELL_D, SANDC }, 4213, SLATE, 0.7, 0.5)
	-- a starfish on the sand and a sea snail crawling the rhizomes: the
	-- bed is a habitat, not a lawn
	local star = Vector3.new(5.4, soilTop(9.5, 5.4) - 0.2, -4.4)
	local STAR, STAR_D = C(232, 122, 84), C(196, 88, 60)
	part(m, BALL, Vector3.new(3.4, 1.6, 3.4), CFrame.new(star), STAR, FABRIC)
	for k = 0, 4 do
		local a = k * 1.2566 + 0.3
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		tube(m, { star + d * 0.8, star + d * 3.4 + Vector3.new(0, 0.2, 0), star + d * 5.6 + Vector3.new(0, 0.6, 0) }, 1.6, 0.7, STAR, STAR_D, FABRIC)
		for j = 1, 3 do
			part(m, BALL, Vector3.new(0.6, 0.5, 0.6), CFrame.new(star + d * (1.4 + j * 1.3) + Vector3.new(0, 0.8 + j * 0.05, 0)), C(250, 176, 120), FABRIC)
		end
	end
	local snail = Vector3.new(-6.4, soilTop(9.5, 6.4) + 0.4, 3.0)
	for i = 0, 5 do
		local t = i / 5
		local a = t * 4.4
		local rr = 1.2 * (1 - t * 0.7)
		part(m, BALL, Vector3.new(2.6 - t * 1.6, 2.4 - t * 1.5, 2.6 - t * 1.6),
			CFrame.new(snail + Vector3.new(math.cos(a) * rr, 1.2 + t * 1.0, math.sin(a) * rr)), (i % 2 == 0) and SHELL or SHELL_D, SLATE)
	end
	part(m, BALL, Vector3.new(3.6, 1.0, 1.8), CFrame.new(snail + Vector3.new(1.4, 0.3, 0)), C(150, 138, 110), FABRIC)
	for sd = -1, 1, 2 do
		limb(m, snail + Vector3.new(2.8, 0.6, sd * 0.3), snail + Vector3.new(4.0, 1.8, sd * 0.8), 0.3, C(150, 138, 110), FABRIC)
	end
	motes(m, Vector3.new(0, 22, 0), 12, 16, 12, 0.9, { C(226, 218, 186), C(198, 208, 172) }, 4214, GRASS)
	bubbles(m, 9, 12, 40, 8, 4212)
end

function Ocean.plants.BrainCoral(m)
	-- the whole model is one idea: a dome wearing meandering ridges. Get the
	-- meander right and nothing else matters.
	local A, B, GROOVE = C(226, 146, 158), C(190, 104, 124), C(140, 62, 88)
	local RIDGE_L, MOUTH = C(242, 184, 190), C(112, 44, 72)
	local CRUST = C(150, 134, 132)
	floor2(m, 6.5, ROCK, ROCK_D, 4310)
	-- the dead crust the living head is growing on top of, and it IS the
	-- footprint now: the head is the plant, the sand under it was a plinth
	part(m, BALL, Vector3.new(30, 9, 28), CFrame.new(0, 5.8, 0), CRUST, SLATE)
	part(m, BALL, Vector3.new(36, 30, 34), CFrame.new(0, 16, 0), B, SLATE)
	part(m, BALL, Vector3.new(29, 22, 28), CFrame.new(0, 19.4, 0), A, SLATE)
	local r = Random.new(4311)
	local lines = many(14, 6)
	for line = 0, lines - 1 do
		local phase = r:NextNumber(0, math.pi * 2)
		local lat = -0.25 + (line / lines) * 1.25
		local pts = {}
		for i = 0, 11 do
			local t = i / 11
			local a = phase + t * 3.1
			local e = lat + math.sin(t * 9 + phase) * 0.2
			local ce = math.cos(e)
			pts[i + 1] = Vector3.new(math.cos(a) * ce * 18, 16 + math.sin(e) * 15, math.sin(a) * ce * 17)
		end
		tube(m, pts, 3.8, 3.0, A, RIDGE_L, SLATE)
		tube(m, pts, 1.7, 1.4, GROOVE, GROOVE, SLATE)
		-- polyp mouths sunk along the valley: the ridges are the walls between
		-- them — and every third one has its tentacles out
		local mouths = many(6, 2)
		for p = 1, mouths do
			local at = pts[1 + math.floor((p - 0.5) / mouths * 11)]
			part(m, BALL, Vector3.new(1.5, 0.9, 1.5), CFrame.new(at + Vector3.new(0, 0.7, 0)), MOUTH, SLATE)
			if (p + line) % 3 == 0 then
				ringOf(m, at + Vector3.new(0, 1.3, 0), 0.9, 6, 0.55, { RIDGE_L, C(255, 224, 224) }, 4320 + line * 7 + p, FABRIC, 0.4, 0.8)
			end
		end
	end
	-- The crown of the head: three extra meanders laid tight over the top,
	-- where the long lines thin out, and polyp crowns open between them.
	-- From the tag's height the top was a plain pink dome.
	for line = 0, many(3, 2) - 1 do
		local phase = r:NextNumber(0, math.pi * 2)
		local pts = {}
		for i = 0, 9 do
			local t = i / 9
			local a = phase + t * 4.2
			local e = 1.05 + math.sin(t * 7 + phase) * 0.14 - line * 0.09
			local ce = math.cos(e)
			pts[i + 1] = Vector3.new(math.cos(a) * ce * 18.6, 16 + math.sin(e) * 15.2, math.sin(a) * ce * 17.6)
		end
		tube(m, pts, 3.4, 2.8, A, RIDGE_L, SLATE)
		tube(m, pts, 1.5, 1.3, GROOVE, GROOVE, SLATE)
		for p = 1, many(4, 2) do
			local at = pts[1 + math.floor((p - 0.5) / 4 * 9)]
			part(m, BALL, Vector3.new(1.4, 0.9, 1.4), CFrame.new(at + Vector3.new(0, 0.7, 0)), MOUTH, SLATE)
			ringOf(m, at + Vector3.new(0, 1.3, 0), 0.9, 6, 0.55, { RIDGE_L, C(255, 224, 224) }, 4360 + line * 7 + p, FABRIC, 0.4, 0.8)
		end
	end
	-- a Christmas-tree worm pair on the summit, and a blenny sunning beside them
	for k = 1, many(2, 1) do
		local at = Vector3.new(-3 + k * 4, 30.4, 2 - k * 3)
		tube(m, { at + Vector3.new(0, -2, 0), at + Vector3.new(0, 1.6, 0) }, 1.2, 1.0, C(150, 122, 108), C(120, 96, 86), FABRIC)
		for sp = 0, 2 do
			local rr = 2.2 - sp * 0.6
			ringOf(m, at + Vector3.new(0, 1.8 + sp * 1.2, 0), rr, 8, 0.6, { (k == 1) and C(250, 200, 80) or C(120, 160, 250), C(250, 240, 220) },
				4370 + k * 5 + sp, FABRIC, 0.6, 1.4)
		end
	end
	local fish = CFrame.new(5.4, 31.4, -3) * CFrame.Angles(0, math.rad(35), 0)
	part(m, BALL, Vector3.new(6.4, 2.4, 2.2), fish, C(196, 150, 84), FABRIC)
	part(m, BALL, Vector3.new(2.2, 2.0, 1.2), fish * CFrame.new(-3.6, 0.2, 0), C(170, 126, 66), FABRIC)
	part(m, BALL, Vector3.new(3.0, 0.7, 1.8), fish * CFrame.new(0.6, 1.3, 0), C(226, 176, 96), FABRIC)
	for sd = -1, 1, 2 do
		part(m, BALL, Vector3.new(0.8, 0.8, 0.8), fish * CFrame.new(2.2, 0.6, sd * 0.9), C(30, 30, 34), FABRIC)
	end
	-- a younger lobe budding off the side: a brain coral grows by splitting
	local bud = Vector3.new(16, 11, -10)
	part(m, BALL, Vector3.new(17, 14, 16), CFrame.new(bud), B, SLATE)
	part(m, BALL, Vector3.new(13, 10, 12), CFrame.new(bud + Vector3.new(0, 1.6, 0)), A, SLATE)
	local budLines = many(5, 2)
	for line = 0, budLines - 1 do
		local phase = r:NextNumber(0, math.pi * 2)
		local lat = -0.2 + (line / budLines) * 1.1
		local pts = {}
		for i = 0, 7 do
			local t = i / 7
			local a = phase + t * 3.0
			local e = lat + math.sin(t * 8 + phase) * 0.22
			local ce = math.cos(e)
			pts[i + 1] = bud + Vector3.new(math.cos(a) * ce * 7.6, math.sin(e) * 6.4, math.sin(a) * ce * 7.2)
		end
		tube(m, pts, 2.2, 1.6, A, RIDGE_L, SLATE)
		tube(m, pts, 1.0, 0.8, GROOVE, GROOVE, SLATE)
	end
	-- feather-duster worms living in the crust, crowns out; a reef head is
	-- never the only animal on it
	for k = 1, many(4, 2) do
		local a = k * 1.55 + 0.6
		local base = Vector3.new(math.cos(a) * 12.4, 9.0, math.sin(a) * 11.4)
		local top = base + Vector3.new(math.cos(a) * 1.6, 5.4, math.sin(a) * 1.6)
		tube(m, { base, top }, 1.6, 1.2, C(120, 96, 86), C(150, 122, 108), FABRIC)
		ringOf(m, top + Vector3.new(0, 0.6, 0), 2.0, 9, 0.7, { C(250, 230, 200), C(230, 160, 120) }, 4330 + k, FABRIC, 1.2, 1.4)
		ringOf(m, top + Vector3.new(0, 0.4, 0), 1.1, 6, 0.6, { C(250, 230, 200) }, 4340 + k, FABRIC, 0.9, 1.4)
	end
	-- small encrusting sponges in orange and violet at the foot
	for k = 1, many(5, 3) do
		local a = k * 1.3 + 0.2
		local at = Vector3.new(math.cos(a) * 14.4, 6.2, math.sin(a) * 13.4)
		part(m, BALL, Vector3.new(4.4, 2.6, 3.6), CFrame.new(at) * CFrame.Angles(0, a, 0), (k % 2 == 0) and C(226, 132, 72) or C(150, 96, 178), SLATE)
		part(m, BALL, Vector3.new(1.2, 1.4, 1.2), CFrame.new(at + Vector3.new(0.6, 1.2, 0.4)), C(60, 40, 50), SLATE)
	end
	-- the encrusting skirt where the head has spread over the rock
	ringOf(m, Vector3.new(0, 5.4, 0), 13.6, 15, 4.0, { B, CRUST, GROOVE }, 4313, SLATE, 0.9, 0.36)
	motes(m, Vector3.new(0, 28, 0), 20, 14, 12, 1.0, { C(236, 196, 200), C(214, 176, 186) }, 4314, SLATE)
	bubbles(m, 13, 32, 52, 6, 4312)
end

function Ocean.plants.SeaAnemone(m)
	local COL, COL_D = C(186, 48, 122), C(140, 24, 92)
	local TENT, TENT_T, TENT_B = C(236, 132, 176), C(150, 232, 226), C(196, 74, 140)
	local FOOT, FOLD = C(224, 152, 190), C(150, 34, 92)
	floor2(m, 9, ROCK_D, ROCK, 4410)
	-- the pedal disc: the flat sucker an anemone grips the rock with
	part(m, BALL, Vector3.new(20, 4.0, 19), CFrame.new(0, 4.4, 0), FOOT, FABRIC)
	ringOf(m, Vector3.new(0, 4.8, 0), 9.6, 13, 2.8, { FOOT, COL_D }, 4413, FABRIC, 0.5, 0.44)
	-- the column: a smooth muscular stalk, widest at the foot
	for i = 0, 6 do
		local t = i / 6
		local w = 20 - t * 6
		part(m, BALL, Vector3.new(w, 7, w), CFrame.new(0, 5 + t * 20, 0), (i % 2 == 0) and COL or COL_D, FABRIC)
	end
	-- the longitudinal muscle grooves running the height of the column.
	-- Evenly spaced they read as the staves of a barrel, so angle, width and
	-- how far up each one runs all wander.
	local r = Random.new(4411)
	local grooves = many(10, 4)
	for g = 1, grooves do
		local a = (g / grooves) * math.pi * 2 + r:NextNumber(-0.16, 0.16)
		local top = r:NextNumber(21, 25.4)
		vein(m, Vector3.new(math.cos(a) * 9.6, r:NextNumber(6.0, 7.4), math.sin(a) * 9.6),
			Vector3.new(math.cos(a) * 7.4, top, math.sin(a) * 7.4), r:NextNumber(1.3, 2.0), COL_D, FABRIC)
	end
	-- the verrucae: sticky bumps that ring an anemone's column
	for v = 1, many(34, 10) do
		local a, y = r:NextNumber(0, math.pi * 2), r:NextNumber(6, 24)
		local d = (20 - (y - 5) / 20 * 6) * 0.5
		part(m, BALL, Vector3.new(3.4, 2.6, 3.4), CFrame.new(math.cos(a) * d, y, math.sin(a) * d), TENT_B, FABRIC)
		if v % 2 == 0 then
			-- the grit each sticky bump has picked up
			part(m, BALL, Vector3.new(1.7, 1.3, 1.7),
				CFrame.new(math.cos(a) * (d + 0.9), y + 0.4, math.sin(a) * (d + 0.9)), TENT, FABRIC)
		end
	end
	part(m, BALL, Vector3.new(26, 9, 26), CFrame.new(0, 27, 0), COL, FABRIC)
	part(m, BALL, Vector3.new(11, 5, 11), CFrame.new(0, 29, 0), C(96, 16, 62), FABRIC)
	-- the radial folds feeding into the mouth
	local folds = many(8, 4)
	for f = 1, folds do
		local a = (f / folds) * math.pi * 2
		vein(m, Vector3.new(math.cos(a) * 3.4, 30.6, math.sin(a) * 3.4),
			Vector3.new(math.cos(a) * 11, 29.6, math.sin(a) * 11), 1.5, FOLD, FABRIC)
	end
	-- tentacles in rings, longest at the rim, tipped a different colour
	for rg = 0, 3 do
		local n = many(20 - rg * 3, 6)
		local rad = 12.4 - rg * 2.4
		local len = 22 - rg * 3.2
		for k = 0, n - 1 do
			local a = (k / n) * math.pi * 2 + rg * 0.3
			-- no two the same length: an even ring reads as a machined part
			local wob = 0.92 + (k % 3) * 0.09
			local base = Vector3.new(math.cos(a) * rad, 28 + rg * 0.9, math.sin(a) * rad)
			local pts = {}
			for i = 0, 4 do
				local t = i / 4
				pts[i + 1] = base + Vector3.new(math.cos(a) * t * len * wob * 0.62,
					t * len * 0.72 - t * t * len * 0.24, math.sin(a) * t * len * wob * 0.62)
			end
			tube(m, pts, 2.8, 1.2, (k % 2 == 0) and TENT or TENT_B, TENT, FABRIC)
			-- Fabric, not neon: glow belongs to slot 8, and 62 neon tips read as
			-- one white wall rather than as mint-tipped tentacles.
			part(m, BALL, Vector3.new(2.4, 3.4, 2.4), CFrame.new(pts[5]), TENT_T, FABRIC)
			if k % 2 == 0 then
				-- the stinging batteries banded along a tentacle
				for bd = 1, many(2, 1) do
					part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pts[2 + bd]), TENT_T, FABRIC)
				end
			end
		end
	end
	-- a clone budding off beside the parent: anemones split, and the small one
	-- is the cheapest way to show a stage rather than a specimen
	local bud = Vector3.new(11, 5.8, 8)
	part(m, BALL, Vector3.new(9.4, 8, 9.4), CFrame.new(bud), COL_D, FABRIC)
	part(m, BALL, Vector3.new(7.6, 3.6, 7.6), CFrame.new(bud + Vector3.new(0, 3.8, 0)), COL, FABRIC)
	local budTents = many(11, 5)
	for k = 1, budTents do
		local a = (k / budTents) * math.pi * 2
		local base = bud + Vector3.new(math.cos(a) * 3.2, 4.8, math.sin(a) * 3.2)
		tube(m, { base, base + Vector3.new(math.cos(a) * 4.0, 5.0, math.sin(a) * 4.0) }, 1.2, 0.6, TENT, TENT_B, FABRIC)
	end
	-- the clownfish that lives in it. Body, two white bars with black
	-- edges, a tail and a dorsal, one eye each side: nine parts that make
	-- the anemone a home and not a specimen
	local fish = CFrame.new(-6.4, 33, 8.4) * CFrame.Angles(0, math.rad(-40), math.rad(-14))
	local ORANGE, ORANGE_D, WHITE, INK = C(240, 120, 40), C(200, 88, 28), C(250, 250, 246), C(30, 26, 26)
	part(m, BALL, Vector3.new(7.0, 3.6, 2.6), fish, ORANGE, FABRIC)
	part(m, BALL, Vector3.new(4.4, 2.4, 2.0), fish * CFrame.new(0.4, -0.8, 0), ORANGE_D, FABRIC)
	for _, bx in ipairs({ -1.4, 1.4 }) do
		part(m, BALL, Vector3.new(0.9, 3.7, 2.7), fish * CFrame.new(bx, 0, 0), WHITE, FABRIC)
		part(m, BALL, Vector3.new(1.2, 3.75, 2.75), fish * CFrame.new(bx, 0, 0), INK, FABRIC)
		part(m, BALL, Vector3.new(0.7, 3.8, 2.8), fish * CFrame.new(bx, 0, 0), WHITE, FABRIC)
	end
	part(m, BALL, Vector3.new(2.6, 3.0, 0.6), fish * CFrame.new(-4.2, 0, 0), ORANGE_D, FABRIC)
	part(m, BALL, Vector3.new(3.4, 1.4, 0.5), fish * CFrame.new(0.4, 2.2, 0), ORANGE_D, FABRIC)
	for sd = -1, 1, 2 do
		part(m, BALL, Vector3.new(0.7, 0.7, 0.7), fish * CFrame.new(2.6, 0.5, sd * 1.1), INK, FABRIC)
	end
	motes(m, Vector3.new(0, 36, 0), 14, 12, 12, 1.0, { C(244, 176, 208), C(196, 226, 224) }, 4414, FABRIC)
	bubbles(m, 12, 34, 52, 6, 4412)
end

function Ocean.plants.BubbleWeed(m)
	local A, B = C(96, 172, 146), C(64, 132, 116)
	local SKIN, SKIN_L, NECK = C(168, 232, 232), C(214, 246, 250), C(56, 116, 106)
	local BACK = C(126, 196, 168)
	floor2(m, 9, ROCK, SANDC, 4510)
	local r = Random.new(4511)
	for k = 1, 4 do
		local a = (k / 4) * math.pi * 2 + 0.4
		local x, z = math.cos(a) * r:NextNumber(2.4, 6.0), math.sin(a) * r:NextNumber(2.4, 6.0)
		local h = r:NextNumber(30, 48)
		-- a holdfast at the foot of every stem, so it grips the rock
		part(m, BALL, Vector3.new(4.4, 2.4, 4.0), CFrame.new(x, 3.8, z), B, GRASS)
		for hf = 1, many(5, 3) do
			local ha = (hf / 5) * math.pi * 2 + k
			tube(m, { Vector3.new(x, 4.0, z), Vector3.new(x + math.cos(ha) * 3.4, 2.6, z + math.sin(ha) * 3.4) }, 1.2, 0.5, B, A, GRASS)
		end
		local pts = {}
		for i = 0, 7 do
			local t = i / 7
			pts[i + 1] = Vector3.new(x + math.sin(t * 3 + k) * 7, 4 + t * h, z + math.cos(t * 2 + k) * 5)
		end
		tube(m, pts, 2.6, 1.4, B, A, GRASS)
		-- the bladders: translucent, each with a lighter cap where light passes
		local pods = many(4, 2)
		for w = 1, pods do
			local i = 2 + math.floor((w - 0.5) / pods * 7)
			local at = pts[i]
			local d = r:NextNumber(6.4, 10)
			local bl = part(m, BALL, Vector3.new(d, d * 1.1, d), CFrame.new(at), SKIN, GLASS)
			bl.Transparency, bl.Reflectance = 0.42, 0.22
			local cap = part(m, BALL, Vector3.new(d * 0.6, d * 0.5, d * 0.6), CFrame.new(at + Vector3.new(0, d * 0.28, 0)), SKIN_L, GLASS)
			cap.Transparency = 0.3
			-- the pinched neck it hangs off the stem by
			part(m, BALL, Vector3.new(d * 0.36, d * 0.32, d * 0.36), CFrame.new(at - Vector3.new(0, d * 0.5, 0)), NECK, GRASS)
			-- ribs over the skin: a bare glass ball reads as a marble
			local ribs = many(6, 3)
			for v = 1, ribs do
				local va = (v / ribs) * math.pi * 2
				vein(m, at + Vector3.new(math.cos(va) * d * 0.42, -d * 0.32, math.sin(va) * d * 0.42),
					at + Vector3.new(math.cos(va) * d * 0.28, d * 0.44, math.sin(va) * d * 0.28), d * 0.09, SKIN_L, GLASS)
			end
			-- a tiny snail riding every other bladder
			if w % 2 == 0 then
				local sn = at + Vector3.new(d * 0.36, d * 0.36, d * 0.2)
				part(m, BALL, Vector3.new(2.0, 1.8, 2.0), CFrame.new(sn), C(214, 196, 160), SLATE)
				part(m, BALL, Vector3.new(1.2, 1.1, 1.2), CFrame.new(sn + Vector3.new(0.4, 0.6, 0.2)), C(176, 150, 110), SLATE)
			end
			for s = -1, 2 do
				local pts2 = arc(at, k + i * 0.8 + (s + 1) * 1.57, 10, 3, 6, 3, 0)
				-- the stalk the leaflet hangs off: it used to start in mid-water
				tube(m, pts2, 1.1, 0.5, B, A, GRASS)
				blade(m, pts2, 4.6, 26, A, B, nil, GRASS)
				vein(m, pts2[1], pts2[3], 0.7, BACK, GRASS)
			end
		end
		-- young bladders still budding at the foot of the stem
		for j = 1, many(4, 2) do
			local ja, jd = r:NextNumber(0, math.pi * 2), r:NextNumber(2.4, 4.2)
			local bb = part(m, BALL, Vector3.new(jd, jd * 1.1, jd),
				CFrame.new(x + math.cos(ja) * 3.6, 5.6 + j * 1.4, z + math.sin(ja) * 3.6), SKIN, GLASS)
			bb.Transparency, bb.Reflectance = 0.46, 0.2
		end
	end
	motes(m, Vector3.new(0, 30, 0), 14, 22, 12, 1.0, { C(198, 240, 236), C(160, 214, 196) }, 4513, GRASS)
	bubbles(m, 11, 16, 56, 13, 4512)
end

function Ocean.plants.SeaFan(m)
	local A, B, TIP = C(226, 108, 72), C(184, 68, 46), C(248, 186, 150)
	local POLYP = C(252, 216, 188)
	floor2(m, 9, ROCK_D, ROCK, 4610)
	-- A gorgonian is a lattice, but a colony is never ONE lattice: the first
	-- pass grew a single fan in a single plane and from the side it vanished
	-- into a line. Now three fans stand off one holdfast, each in its own
	-- plane (`plane` rotates the branching about the vertical), and every
	-- branch gets a little out-of-plane wobble, so the thing has a body
	local nodes, tier = {}, {}
	local function branch(from, dir, len, dia, depth, seed, plane)
		if depth > 5 or len < 2.5 then return end
		local to = from + dir * len
		tube(m, { from, to }, dia, dia * 0.8, (depth % 2 == 0) and A or B, TIP, FABRIC)
		nodes[#nodes + 1] = to
		tier[depth] = tier[depth] or {}
		table.insert(tier[depth], to)
		if depth == 5 then
			part(m, BALL, Vector3.new(dia * 1.6, dia * 2.2, dia * 1.6), CFrame.new(to), TIP, FABRIC)
			return
		end
		local r = Random.new(seed)
		for _, turn in ipairs({ -0.44, 0.44 }) do
			-- rotate the direction in the fan's own plane, then let the fan
			-- plane itself turn about Y
			local local2 = Vector3.new(dir.X * math.cos(plane) + dir.Z * math.sin(plane), dir.Y, -dir.X * math.sin(plane) + dir.Z * math.cos(plane))
			local nd2 = Vector3.new(local2.X * math.cos(turn) - local2.Y * math.sin(turn),
				local2.X * math.sin(turn) + local2.Y * math.cos(turn), local2.Z * 0.35 + r:NextNumber(-0.18, 0.18)).Unit
			local nd = Vector3.new(nd2.X * math.cos(-plane) + nd2.Z * math.sin(-plane), nd2.Y, -nd2.X * math.sin(-plane) + nd2.Z * math.cos(-plane))
			branch(to, nd, len * r:NextNumber(0.66, 0.78), dia * 0.76, depth + 1, seed + depth * 7 + 3, plane)
		end
	end
	part(m, BALL, Vector3.new(12, 6.6, 10), CFrame.new(0, 4.6, 0), B, SLATE)
	ringOf(m, Vector3.new(0, 5.0, 0), 6.4, 10, 3.0, { B, ROCK, C(214, 120, 96) }, 4614, SLATE, 0.8, 0.5)
	branch(Vector3.new(0, 5.6, 0), Vector3.new(0.04, 1, 0).Unit, 16, 4.2, 0, 4611, 0)
	-- two younger fans off the same holdfast in other planes
	part(m, BALL, Vector3.new(7, 4.4, 6), CFrame.new(-6, 4.6, 1.4), B, SLATE)
	branch(Vector3.new(-6, 5.4, 1.4), Vector3.new(-0.3, 1, 0.1).Unit, 11, 2.8, 2, 4615, 1.1)
	part(m, BALL, Vector3.new(6, 4.0, 5.4), CFrame.new(4.4, 4.6, -3.4), B, SLATE)
	branch(Vector3.new(4.4, 5.2, -3.4), Vector3.new(0.26, 1, -0.2).Unit, 9.4, 2.4, 2, 4618, -1.0)
	-- sponges and a brittle star wrapped round the base of the trunk
	for k = 1, many(4, 2) do
		local a = k * 1.5 + 0.3
		local at = Vector3.new(math.cos(a) * 5.4, 5.6, math.sin(a) * 4.8)
		part(m, BALL, Vector3.new(3.2, 2.2, 2.8), CFrame.new(at), (k % 2 == 0) and C(226, 196, 72) or C(96, 84, 178), SLATE)
	end
	local bs = Vector3.new(2.4, 7.0, 1.6)
	part(m, BALL, Vector3.new(2.2, 1.2, 2.2), CFrame.new(bs), C(78, 74, 88), FABRIC)
	for k = 0, 4 do
		local a = k * 1.2566 + 0.5
		local d = Vector3.new(math.cos(a), 0.3, math.sin(a)).Unit
		tube(m, { bs + d * 0.8, bs + d * 3.0 + Vector3.new(0, -0.6, 0), bs + d * 5.0 + Vector3.new(0, -1.8, 0) }, 0.8, 0.3, C(78, 74, 88), C(110, 104, 122), FABRIC)
	end
	-- the struts a gorgonian fuses between neighbouring branches. That mesh is
	-- the whole difference between a sea fan and a bush.
	local struts = {}
	for depth = 2, 4 do
		local row = tier[depth]
		if row then
			for i = 1, #row - 1 do
				if (row[i] - row[i + 1]).Magnitude < 13 then
					struts[#struts + 1] = { row[i], row[i + 1] }
				end
			end
		end
	end
	if #struts > 0 then
		local keep = many(#struts, 4)
		for i = 1, keep do
			local p = struts[1 + math.floor((i - 1) * #struts / keep)]
			tube(m, { p[1], p[2] }, 1.1, 1.1, B, A, FABRIC)
		end
	end
	-- polyps studded along every branch, the detail that says living coral
	local r = Random.new(4612)
	for _, n in ipairs(nodes) do
		for _ = 1, many(3, 1) do
			part(m, BALL, Vector3.new(2.0, 2.0, 2.0),
				CFrame.new(n + Vector3.new(r:NextNumber(-2, 2), r:NextNumber(-4, 4), r:NextNumber(-1.4, 1.4))), TIP, FABRIC)
		end
	end
	-- and a handful with their crown of tentacles out, so not every polyp is shut
	for i = 1, many(14, 4) do
		local n = nodes[((i * 5) % #nodes) + 1]
		ringOf(m, n + Vector3.new(0, 2.4, 0), 1.9, 6, 1.1, { POLYP, TIP }, 4616 + i, FABRIC, 0.7, 0.7)
	end
	motes(m, Vector3.new(0, 34, 0), 14, 20, 12, 1.0, { C(250, 200, 168), C(226, 168, 140) }, 4617, FABRIC)
	bubbles(m, 11, 26, 54, 7, 4613)
end

function Ocean.plants.GiantClam(m)
	local SHELL, SHELL_D, RIB = C(214, 208, 226), C(160, 156, 182), C(240, 238, 250)
	local MANTLE, MANTLE_L, MANTLE_D = C(64, 156, 176), C(126, 226, 230), C(28, 96, 128)
	local CRUST, EYE = C(146, 166, 148), C(16, 58, 84)
	floor2(m, 10, ROCK_D, SANDC, 4710)
	-- REBUILT. The first tridacna opened only twenty-four degrees and hung
	-- its ribs, growth bands and rim beads in stacked rows: from the front,
	-- where the row is looked at, it read as a pile of ribbed rings. Now the
	-- lower valve lies on the rock, the upper one gapes forty degrees, the
	-- flutes run hinge-to-rim as one long lozenge each, the rim is scalloped
	-- by the flute ends alone, and the mantle spills out over the lip as a
	-- wavy, spotted band — which is the whole tridacna.
	local HX = Vector3.new(0, 7.0, -8)
	local function valve(side, pitch)
		local hinge = CFrame.new(HX) * CFrame.Angles(math.rad(pitch), 0, 0)
		local vc = hinge * CFrame.new(0, side * 3.0, 10)
		part(m, BALL, Vector3.new(30, 8.0, 24), vc, SHELL_D, SLATE)
		part(m, BALL, Vector3.new(26, 6.0, 20), vc * CFrame.new(0, side * 0.9, 0.4), SHELL, SLATE)
		-- flutes: nine ridges hinge to rim, riding the valve's dome
		local ribs = many(9, 7)
		for ri = 1, ribs do
			local k = -4 + (ri - 1) * 8 / (ribs - 1)
			local a = k * 0.21
			local dir = Vector3.new(math.sin(a), 0, math.cos(a))
			local pts = {}
			for seg = 0, 4 do
				local t = 0.15 + seg * 0.2
				local dx, dz = dir.X * 12.5 * t, dir.Z * 11 * t - 5
				local q = math.clamp(1 - (dx / 15) ^ 2 - (dz / 12) ^ 2, 0, 1)
				pts[seg + 1] = (hinge * CFrame.new(dx, side * (3.0 + 4.0 * math.sqrt(q) + 0.5), 10 + dz)).Position
			end
			tube(m, pts, 3.4, 2.4, (ri % 2 == 0) and RIB or SHELL, (ri % 2 == 0) and RIB or SHELL, SLATE)
			-- the scallop at the rim: the flute end swells and turns outward
			part(m, BALL, Vector3.new(4.4, 3.4, 4.0), CFrame.new(pts[5]) * CFrame.Angles(0, -a, 0), SHELL_D, SLATE)
			-- the same flutes show through on the INSIDE of the gaping upper
			-- valve, fainter: that face is the one the row is looked at from
			if side == 1 then
				local inner = {}
				for seg = 0, 4 do
					local t = 0.2 + seg * 0.19
					local dx, dz = dir.X * 12.5 * t, dir.Z * 11 * t - 5
					local q = math.clamp(1 - (dx / 15) ^ 2 - (dz / 12) ^ 2, 0, 1)
					inner[seg + 1] = (hinge * CFrame.new(dx, 3.0 - 4.0 * math.sqrt(q) - 0.4, 10 + dz)).Position
				end
				tube(m, inner, 2.4, 1.8, (ri % 2 == 0) and SHELL or RIB, (ri % 2 == 0) and SHELL or RIB, SLATE)
			end
		end
		-- two growth bands only, faint, across the flutes
		for _, t in ipairs({ 0.45, 0.75 }) do
			for ri = 1, many(7, 4) do
				local a = (-3.6 + (ri - 1) * 7.2 / 6) * 0.21
				local dir = Vector3.new(math.sin(a), 0, math.cos(a))
				local dx, dz = dir.X * 12.5 * t, dir.Z * 11 * t - 5
				local q = math.clamp(1 - (dx / 15) ^ 2 - (dz / 12) ^ 2, 0, 1)
				part(m, BALL, Vector3.new(2.6, 1.2, 1.8), hinge * CFrame.new(dx, side * (3.0 + 4.0 * math.sqrt(q) + 1.6), 10 + dz) * CFrame.Angles(0, -a, 0), SHELL_D, SLATE)
			end
		end
		-- algae and a barnacle or two on the outside
		local r2 = Random.new(4713 + side)
		for _ = 1, many(5, 3) do
			local a = r2:NextNumber(-0.9, 0.9)
			local dir = Vector3.new(math.sin(a), 0, math.cos(a))
			local t = r2:NextNumber(0.3, 0.9)
			local dx, dz = dir.X * 12.5 * t, dir.Z * 11 * t - 5
			local q = math.clamp(1 - (dx / 15) ^ 2 - (dz / 12) ^ 2, 0, 1)
			local sz = r2:NextNumber(2.2, 4.0)
			part(m, BALL, Vector3.new(sz, sz * 0.5, sz * 0.8),
				hinge * CFrame.new(dx, side * (3.0 + 4.0 * math.sqrt(q) + 2.2), 10 + dz) * CFrame.Angles(0, -a, 0),
				(r2:NextNumber() > 0.5) and CRUST or ALGAE_L, SLATE)
		end
		return hinge
	end
	-- CFrame.Angles(pitch, 0, 0) with a POSITIVE pitch tips local +Z DOWN,
	-- so the gaping upper valve takes the negative angle and the lower
	-- valve the small positive one. With the signs the other way round
	-- both valves lay on the rock and the mantle sat on the roof.
	valve(-1, 6)
	valve(1, -40)
	-- the mantle: a thick wavy lip along the lower valve's rim and a spotted
	-- carpet inside, with siphons and the eye spots along the folds
	local lipN = many(13, 7)
	for i = 1, lipN do
		local k = -6 + (i - 1) * 12 / (lipN - 1)
		local a = k * 0.19
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local at = HX + Vector3.new(dir.X * 12.6, 1.6 + math.sin(i * 1.7) * 0.6, dir.Z * 11.4 + 2.0)
		part(m, BALL, Vector3.new(3.6, 2.6, 3.2), CFrame.new(at) * CFrame.Angles(0, -a, 0), (i % 3 == 0) and MANTLE_L or MANTLE, FABRIC)
		if i % 2 == 0 then
			part(m, BALL, Vector3.new(1.3, 0.9, 1.3), CFrame.new(at + Vector3.new(0, 1.3, 0)), MANTLE_L, FABRIC)
		end
		if i % 3 == 1 then
			part(m, BALL, Vector3.new(0.9, 0.7, 0.9), CFrame.new(at + Vector3.new(0.8, 1.2, 0.6)), EYE, FABRIC)
		end
	end
	part(m, BALL, Vector3.new(24, 5.0, 18), CFrame.new(HX + Vector3.new(0, 2.0, 9)), MANTLE_D, FABRIC)
	local r = Random.new(4711)
	for row = 0, many(3, 2) - 1 do
		local cols = many(8, 4)
		for c = 1, cols do
			local k = -3.5 + (c - 1) * 7 / (cols - 1)
			local d = r:NextNumber(3.0, 5.0)
			local at = CFrame.new(HX + Vector3.new(k * 2.8 + r:NextNumber(-0.8, 0.8), 3.6 + row * 0.5, 3.0 + row * 3.0)) * CFrame.Angles(0, r:NextNumber(0, 3), 0)
			part(m, BALL, Vector3.new(d, d * 0.6, d * 1.1), at, ((row + c) % 3 == 0) and MANTLE_L or MANTLE, FABRIC)
			if (row + c) % 3 == 1 then
				part(m, BALL, Vector3.new(d * 0.4, d * 0.3, d * 0.45), at * CFrame.new(0, d * 0.3, 0), MANTLE_L, FABRIC)
			end
		end
	end
	local folds = many(7, 4)
	for f = 1, folds do
		local x = -9 + (f - 1) * 18 / (folds - 1)
		vein(m, HX + Vector3.new(x, 4.6, 2), HX + Vector3.new(x * 0.7, 4.2, 12), 1.2, MANTLE_D, FABRIC)
	end
	-- the two siphons: one draws water in, the other blows it back out
	part(m, BALL, Vector3.new(5.4, 3.8, 5.4), CFrame.new(HX + Vector3.new(-5, 5.6, 10)), MANTLE_D, FABRIC)
	part(m, BALL, Vector3.new(2.4, 1.6, 2.4), CFrame.new(HX + Vector3.new(-5, 7.2, 10)), C(16, 58, 84), FABRIC)
	part(m, BALL, Vector3.new(3.8, 3.0, 3.8), CFrame.new(HX + Vector3.new(6, 5.4, 9)), MANTLE_D, FABRIC)
	-- and the pearl it is guarding
	local pearl = part(m, BALL, Vector3.new(7.4, 7.4, 7.4), CFrame.new(HX + Vector3.new(0.6, 6.4, 7)), C(250, 248, 252), FABRIC)
	pearl.Reflectance = 0.5
	local small = part(m, BALL, Vector3.new(3.0, 3.0, 3.0), CFrame.new(HX + Vector3.new(-6.4, 5.0, 5.4)), C(244, 242, 250), FABRIC)
	small.Reflectance = 0.44
	-- a shrimp cleaning the mantle: the detail that makes it a live animal
	local sh = CFrame.new(HX + Vector3.new(7.4, 5.6, 4.0)) * CFrame.Angles(0, math.rad(50), 0)
	part(m, BALL, Vector3.new(3.4, 1.2, 1.1), sh, C(240, 96, 88), FABRIC)
	part(m, BALL, Vector3.new(1.4, 1.0, 1.0), sh * CFrame.new(-2.0, 0.2, 0), C(250, 240, 236), FABRIC)
	for sd = -1, 1, 2 do
		limb(m, (sh * CFrame.new(1.6, 0.2, sd * 0.3)).Position, (sh * CFrame.new(5.0, 1.4, sd * 1.2)).Position, 0.22, C(250, 240, 236), FABRIC)
	end
	motes(m, Vector3.new(0, 22, 2), 14, 12, 12, 1.0, { C(190, 232, 236), C(226, 224, 240) }, 4714, FABRIC)
	bubbles(m, 11, 18, 40, 8, 4712)
end

function Ocean.plants.AbyssBloom(m)
	-- rarest of the ocean: the only one that lights the sea floor
	local STALKC, STALK_D = C(38, 52, 78), C(24, 34, 56)
	local BELL, BELL_D = C(56, 86, 132), C(32, 54, 92)
	local LIGHT, LIGHT_W = C(120, 226, 250), C(206, 246, 255)
	floor2(m, 11, ROCK_D, C(44, 52, 70), 4810)
	-- a collar of grit dragged into a ring by the stalk
	ringOf(m, Vector3.new(0, 4.0, 0), 6.4, 11, 2.4, { STALKC, BELL_D, BELL }, 4812, FABRIC, 0.9, 0.55)
	-- vent worms round the foot: white tubes with red plumes, the only
	-- other life this deep, and the reason the bloom's light has an audience
	for k = 1, many(6, 3) do
		local a = k * 1.05 + 0.4
		local d = 6.0 + (k % 2) * 2.4
		local base = Vector3.new(math.cos(a) * d, soilTop(11, d) - 0.4, math.sin(a) * d)
		local top = base + Vector3.new(math.cos(a) * 1.4, 6.4 + (k % 3) * 2.0, math.sin(a) * 1.4)
		tube(m, { base, base:Lerp(top, 0.5) + Vector3.new(0.4, 0, 0.3), top }, 2.2, 1.6, C(224, 220, 210), C(196, 190, 176), FABRIC)
		part(m, BALL, Vector3.new(2.8, 3.4, 2.8), CFrame.new(top + Vector3.new(0, 1.4, 0)), C(214, 46, 52), FABRIC)
		ringOf(m, top + Vector3.new(0, 1.6, 0), 1.4, 7, 0.8, { C(232, 70, 70), C(190, 30, 40) }, 4820 + k, FABRIC, 1.2, 1.6)
	end

	-- the stalk stands on the middle of the mound and sways gently either
	-- way: the old curve began four studs off centre and leaned six more,
	-- so the bell hung to one side and the whole model sat off its pad
	local spine = {}
	for i = 0, 8 do
		local t = i / 8
		spine[i + 1] = Vector3.new(math.sin(t * 2.6) * 2.4, 4 + t * 44, (math.cos(t * 2.2) - 1) * 1.6)
	end
	tube(m, spine, 9.4, 5.4, STALKC, STALK_D, FABRIC)
	-- light bleeding through the seams of the stalk
	local seams = many(8, 4)
	for s = 1, seams do
		local i = 2 + math.floor((s - 0.5) / seams * 8)
		local d = 9.4 + (5.4 - 9.4) * ((i - 1) / 8)
		local seam = part(m, BALL, Vector3.new(d + 1.4, 1.6, d + 1.4), CFrame.new(spine[i]), LIGHT, NEON)
		seam.Transparency = 0.42
	end
	-- and the knots of dead tissue between them, so the stalk is not a smooth pipe
	local knots = many(6, 3)
	for kn = 1, knots do
		local i = 2 + math.floor((kn - 0.5) / knots * 7)
		local d = 9.4 + (5.4 - 9.4) * ((i - 1) / 8)
		part(m, BALL, Vector3.new(d + 2.6, 3.2, d + 2.6), CFrame.new(spine[i] + Vector3.new(0, 1.6, 0)), STALK_D, FABRIC)
	end
	local crown = spine[9]

	-- the bell: a smooth dome, lit from underneath
	part(m, BALL, Vector3.new(38, 24, 38), CFrame.new(crown + Vector3.new(0, 6, 0)), BELL, FABRIC)
	part(m, BALL, Vector3.new(28, 16, 28), CFrame.new(crown + Vector3.new(0, 11, 0)), BELL_D, FABRIC)
	part(m, BALL, Vector3.new(19, 9, 19), CFrame.new(crown + Vector3.new(0, 15.4, 0)), BELL, FABRIC)
	local under = part(m, BALL, Vector3.new(32, 9, 32), CFrame.new(crown + Vector3.new(0, 1.4, 0)), LIGHT, NEON)
	under.Transparency = 0.3
	glow(under, LIGHT_W, 44, 2.8)
	-- The radial canals of the bell. They have to RIDE ITS SURFACE: a straight
	-- rib strung from apex to rim is a chord, and a chord under a dome this
	-- deep sinks a good two studs inside it and shows nothing.
	local ribs = many(10, 4)
	for v = 1, ribs do
		local a = (v / ribs) * math.pi * 2
		local pts = {}
		for i = 0, 3 do
			local rr = 3.4 + (i / 3) * 14.6
			pts[i + 1] = crown + Vector3.new(math.cos(a) * rr,
				6.8 + 12.4 * math.sqrt(math.max(0, 1 - (rr / 19) ^ 2)), math.sin(a) * rr)
		end
		tube(m, pts, 2.4, 1.4, BELL_D, BELL, FABRIC)
	end
	-- Photophores: rows of lit warts climbing the ribs of the bell, thicker
	-- toward the apex, and a crown of them on top. The dome was a plain
	-- blue helmet from above, and above is where the tag makes you look.
	local pr = Random.new(4816)
	for v = 1, ribs do
		local a = (v / ribs) * math.pi * 2 + 0.16
		for i = 1, many(4, 2) do
			local rr = 2.4 + i * 3.6
			local y = 6.8 + 12.4 * math.sqrt(math.max(0, 1 - (rr / 19) ^ 2))
			local sz = 1.6 + pr:NextNumber(0, 0.9)
			local dot = part(m, BALL, Vector3.new(sz, sz * 0.7, sz), CFrame.new(crown + Vector3.new(math.cos(a) * rr, y + 0.6, math.sin(a) * rr)),
				(i % 2 == 0) and LIGHT or LIGHT_W, NEON)
			dot.Transparency = 0.18
		end
	end
	-- the apex: a lit knob ringed by stubby tentacles that stand up like a
	-- crown, and warts of dark tissue in the hollows between the canals
	local apex = crown + Vector3.new(0, 19.6, 0)
	local knob = part(m, BALL, Vector3.new(5.4, 4.4, 5.4), CFrame.new(apex), LIGHT_W, NEON)
	knob.Transparency = 0.2
	part(m, BALL, Vector3.new(7.4, 3.0, 7.4), CFrame.new(apex + Vector3.new(0, -1.4, 0)), BELL_D, FABRIC)
	for k = 1, many(8, 4) do
		local a = (k / 8) * math.pi * 2
		local from = apex + Vector3.new(math.cos(a) * 2.6, -0.4, math.sin(a) * 2.6)
		local to = from + Vector3.new(math.cos(a) * 2.2, 4.4 + (k % 2) * 1.6, math.sin(a) * 2.2)
		tube(m, { from, from:Lerp(to, 0.5) + Vector3.new(math.cos(a + 1.5) * 0.8, 0, math.sin(a + 1.5) * 0.8), to }, 1.3, 0.7, BELL, LIGHT, FABRIC)
		part(m, BALL, Vector3.new(1.3, 1.3, 1.3), CFrame.new(to), LIGHT_W, NEON)
	end
	for _ = 1, many(14, 6) do
		local a, rr = pr:NextNumber(0, math.pi * 2), pr:NextNumber(4, 16)
		local y = 6.8 + 12.4 * math.sqrt(math.max(0, 1 - (rr / 19) ^ 2))
		local sz = pr:NextNumber(2.0, 3.6)
		part(m, BALL, Vector3.new(sz, sz * 0.5, sz), CFrame.new(crown + Vector3.new(math.cos(a) * rr, y + 0.3, math.sin(a) * rr)),
			(pr:NextNumber() > 0.5) and BELL_D or C(44, 70, 112), FABRIC)
	end
	local spokes = many(20, 8)
	for k = 0, spokes - 1 do
		local a = (k / spokes) * math.pi * 2
		part(m, BALL, Vector3.new(3.4, 1.6, 13),
			CFrame.lookAt(crown + Vector3.new(math.cos(a) * 12, 0.6, math.sin(a) * 12),
				crown + Vector3.new(math.cos(a) * 20, -1.4, math.sin(a) * 20)), LIGHT_W, NEON)
	end
	-- a fringe of lit beads along the rim itself
	ringOf(m, crown + Vector3.new(0, 1.4, 0), 18.4, 16, 2.2, { LIGHT_W, LIGHT }, 4813, NEON, 0.9, 0.9)
	-- lanterns hanging off the rim on long threads
	local lamps = many(9, 4)
	for k = 0, lamps - 1 do
		local a = (k / lamps) * math.pi * 2 + 0.3
		local from = crown + Vector3.new(math.cos(a) * 17, 0, math.sin(a) * 17)
		local drop = 16 + (k % 3) * 9
		local pts = { from }
		for i = 1, 4 do
			local t = i / 4
			pts[i + 1] = from + Vector3.new(math.cos(a) * t * 5, -drop * t, math.sin(a) * t * 5)
		end
		tube(m, pts, 1.4, 0.9, STALK_D, STALKC, FABRIC)
		-- beads strung down the thread, brightening towards the lantern
		for bd = 1, many(3, 1) do
			part(m, BALL, Vector3.new(1.6, 1.6, 1.6), CFrame.new(pts[1 + bd]), BELL, FABRIC)
		end
		local lamp = part(m, BALL, Vector3.new(7.4, 9.4, 7.4), CFrame.new(pts[5]), LIGHT, NEON)
		lamp.Transparency = 0.24
		part(m, BALL, Vector3.new(9.4, 5.4, 9.4), CFrame.new(pts[5] + Vector3.new(0, 4.4, 0)), BELL_D, FABRIC)
	end
	-- and the tentacles trailing under the bell
	local trails = many(12, 5)
	for k = 0, trails - 1 do
		local a = (k / trails) * math.pi * 2 + 0.15
		local from = crown + Vector3.new(math.cos(a) * 9, -1.4, math.sin(a) * 9)
		local pts = { from }
		for i = 1, 5 do
			local t = i / 5
			pts[i + 1] = from + Vector3.new(math.cos(a + t * 1.4) * t * 11, -t * 30, math.sin(a + t * 1.4) * t * 11)
		end
		tube(m, pts, 2.2, 0.8, BELL, LIGHT, FABRIC)
		for bd = 1, many(3, 1) do
			part(m, BALL, Vector3.new(1.5, 1.5, 1.5), CFrame.new(pts[2 + bd]), LIGHT, FABRIC)
		end
	end
	-- plankton caught in the light. Neon is deliberate here and only here:
	-- this is the slot the whole biome's glow budget is spent on.
	motes(m, crown + Vector3.new(0, -12, 0), 22, 26, 16, 1.0, { LIGHT_W, LIGHT }, 4814, NEON)
	-- a lantern fish drawn to the light, hanging in the dark under the bell
	local fish = CFrame.new(crown + Vector3.new(14, -14, 6)) * CFrame.Angles(0, math.rad(-60), math.rad(8))
	part(m, BALL, Vector3.new(5.4, 2.6, 2.0), fish, C(40, 48, 72), FABRIC)
	part(m, BALL, Vector3.new(2.0, 2.2, 0.5), fish * CFrame.new(-3.2, 0, 0), C(30, 38, 60), FABRIC)
	for sd = -1, 1, 2 do
		part(m, BALL, Vector3.new(0.9, 0.9, 0.9), fish * CFrame.new(1.8, 0.4, sd * 0.9), LIGHT_W, NEON)
	end
	for i = 1, 4 do
		part(m, BALL, Vector3.new(0.5, 0.5, 0.5), fish * CFrame.new(-1.6 + i * 0.9, -1.0, 0.9), LIGHT, NEON)
	end
	bubbles(m, 14, 20, 74, 16, 4811)
end

return Ocean
