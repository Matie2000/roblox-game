--!nonstrict
-- СЕМЕЧКИ СЕКРЕТОВ — у каждого секрета своё, тематическое (22 сентября
-- 2026; владелец: «то, что секретки у нас с яиц вылупляются, тоже такое
-- себе — сделай для каждого тематичное семечко и опять же больше деталей»).
-- Прежнее общее яйцо-обсидиан (Secrets.seed) остаётся запасным путём.
-- Мультяшный язык через Toon, 150–300 деталей при detail 1, у каждого
-- маленькая лампа — семечко секрета должно светиться в руках. Ключ —
-- id секрета из Secrets.list / CosmosSecrets.list / SkySecrets.list;
-- Plants/init.luau берёт отсюда, если есть, иначе яйцо.
local T = require(script.Parent.Toon)
local part, many, C = T.part, T.many, T.C
local BALL, BLOCK, CYL = T.BALL, T.BLOCK, T.CYL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON
local UP = CFrame.Angles(0, 0, rad(90))

local S = {}

local function lamp(p, col, range, bright)
	T.glow(p, col, range or 12, bright or 0.6)
end

-- мотыльки-искры вокруг
local function sparks(m, c, n, r, col, seed)
	T.motes(m, c, n, r, col, seed, 0.6, 0.2)
end

----------------------------------------------------------------
-- 3 · ДЖУНГЛИ · Idol of the Jungle — нефритовая голова-идол на мшистой
-- каменной плите, золотые глаза, лозы с цветами, светящаяся трещина
----------------------------------------------------------------
function S.IdolTree(m)
	local MOSS, MOSS_L = C(100, 180, 90), C(140, 210, 120)
	local JADE, JADE_D, JADE_L = C(70, 170, 120), C(40, 120, 90), C(120, 210, 160)
	local GD = C(255, 200, 70)
	T.seedPad(m, C(120, 96, 70), C(96, 74, 54), 12)
	-- плита с бороздами и мхом
	part(m, BLOCK, V3(11, 2.4, 9), CFrame.new(0, 1.8, 0) * CFrame.Angles(0, rad(12), 0), C(150, 160, 150))
	part(m, BLOCK, V3(9.6, 0.6, 7.6), CFrame.new(0, 3.2, 0) * CFrame.Angles(0, rad(12), 0), C(170, 180, 170))
	for k = 1, many(6, 3) do
		part(m, BALL, V3(0.4, 0.5, 2.2 + (k % 2)), CFrame.new(-4 + k * 1.4, 3.5, (k % 3) * 1.6 - 1.6) * CFrame.Angles(0, rad(12) + k * 0.3, 0), C(110, 120, 110))
	end
	T.moss(m, V3(4.2, 3.2, -2.6), 3.2, MOSS, MOSS_L, 3)
	T.moss(m, V3(-4.4, 3.2, 2.8), 2.6, MOSS, MOSS_L, 4)
	-- голова: нефритовый блок с чертами
	local hf = CFrame.new(0, 8.4, 0) * CFrame.Angles(rad(-6), rad(8), 0)
	part(m, BLOCK, V3(7.6, 9, 6.4), hf, JADE)
	part(m, BALL, V3(8.2, 3.4, 7), hf * CFrame.new(0, 4.6, 0), JADE_D)
	part(m, BALL, V3(4.4, 1.6, 3), hf * CFrame.new(0, 5.6, 0.4), JADE_L)
	for k = 1, 5 do
		part(m, BLOCK, V3(1.0, 2.6, 1.0), hf * CFrame.new(-2.4 + k * 0.8, 6.2, 0), (k % 2 == 0) and GD or JADE_L)
	end
	part(m, BLOCK, V3(6, 1.6, 1.0), hf * CFrame.new(0, 2.2, 3.0), JADE_D)
	for s = -1, 1, 2 do
		part(m, BALL, V3(2.2, 1.6, 1.0), hf * CFrame.new(s * 1.9, 1.0, 3.2), JADE_D)
		local eye = part(m, BALL, V3(1.4, 1.0, 0.8), hf * CFrame.new(s * 1.9, 1.0, 3.4), GD, NEON)
		eye.Transparency = 0.1
		part(m, BLOCK, V3(2.2, 0.6, 0.8), hf * CFrame.new(s * 2.0, -2.6, 3.2) * CFrame.Angles(0, 0, s * rad(15)), JADE_D)
		part(m, BALL, V3(1.2, 2.6, 1.6), hf * CFrame.new(s * 3.8, 0.6, 0.4), JADE_D)
	end
	part(m, BLOCK, V3(2.0, 2.4, 1.2), hf * CFrame.new(0, -0.6, 3.3), JADE_L)
	part(m, BLOCK, V3(3.6, 0.9, 1.0), hf * CFrame.new(0, -2.6, 3.3), JADE_D)
	for k = 1, 4 do
		part(m, BLOCK, V3(0.5, 0.7, 0.6), hf * CFrame.new(-1.2 + k * 0.6, -2.4, 3.6), C(240, 236, 220))
	end
	local core = part(m, BALL, V3(1.6, 1.6, 1.6), hf * CFrame.new(0, 1, 0), GD, NEON)
	core.Transparency = 0.5
	lamp(core, GD, 14, 0.6)
	-- трещина светится на щеке
	local cr = part(m, BALL, V3(0.4, 4.4, 0.5), hf * CFrame.new(2.6, 2.4, 3.3) * CFrame.Angles(0, 0, rad(20)), GD, NEON)
	cr.Transparency = 0.15
	-- лозы с цветами по голове и плите
	local pts = { V3(4.4, 3.4, 2), V3(4.6, 7, 3.2), V3(2.6, 12.6, 3.4), V3(-1, 14.4, 2) }
	T.rope(m, pts, 0.9, 0.5, C(80, 150, 70), MOSS_L)
	for k = 2, 4 do
		part(m, BALL, V3(2.2, 0.5, 3.2), CFrame.new(pts[k] + V3(0.8, 0.3, 0.6)) * CFrame.Angles(0, k, rad(-25)), MOSS_L)
		if k % 2 == 0 then
			T.flower(m, T.faceAlong(pts[k] + V3(0, 0.6, 0.8), V3(0.3, 0.6, 1).Unit), 5, 1.6, 1.2, C(255, 120, 150), C(255, 180, 200), 0.7, GD, 10)
		end
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, { C(150, 160, 150), C(110, 120, 110) }, 0.7)
	sparks(m, V3(0, 10, 0), 5, 6, GD, 3)
	T.beetle(m, CFrame.new(-3.4, 3.6, 2.6) * CFrame.Angles(0, rad(40), 0), 0.9, C(60, 140, 200))
end

----------------------------------------------------------------
-- 4 · ОКЕАН · Crown Jelly — раскрытая раковина, в ней светящийся
-- полип-медузка с короной шипов, жемчужины, пузыри
----------------------------------------------------------------
function S.AuroraJelly(m)
	local SH, SH_D, SH_L = C(255, 220, 200), C(230, 180, 160), C(255, 240, 230)
	local JL, JL_L = C(150, 200, 255), C(200, 235, 255)
	local MG = C(240, 120, 220)
	T.seedPad(m, C(230, 214, 170), C(200, 184, 140), 12)
	-- нижняя створка с рёбрами
	local lf = CFrame.new(0, 2.4, 0) * CFrame.Angles(rad(-8), rad(20), 0)
	part(m, BALL, V3(13, 3.2, 12), lf, SH)
	for k = 1, many(9, 5) do
		local a = (k / 9 - 0.5) * 2.4
		part(m, BALL, V3(1.0, 1.0, 6.2), lf * CFrame.Angles(0, -a, 0) * CFrame.new(0, 1.2, -3.2), SH_D)
	end
	part(m, BALL, V3(4, 2, 3), lf * CFrame.new(0, 0.6, 5.2), SH_D)
	-- верхняя створка раскрыта назад: петля у задней кромки (−Z), створка
	-- стоит и откинута от зрителя — медузка внутри видна с +Z
	local uf = lf * CFrame.new(0, 1.2, -5.4) * CFrame.Angles(rad(70), 0, 0)
	part(m, BALL, V3(13, 3.2, 12), uf * CFrame.new(0, 0, -5.4), SH_L)
	for k = 1, many(9, 5) do
		local a = (k / 9 - 0.5) * 2.4
		part(m, BALL, V3(1.0, 1.0, 6.2), uf * CFrame.new(0, 0, -5.4) * CFrame.Angles(0, -a, 0) * CFrame.new(0, -1.2, -3.2), SH_D)
	end
	-- медузка: купол светится, шипы короны, щупальца, пятна
	local jc = lf * CFrame.new(0, 5.4, -0.6)
	local dome = part(m, BALL, V3(7.6, 5.8, 7.6), jc, JL)
	dome.Transparency = 0.2
	local core = part(m, BALL, V3(3.2, 2.6, 3.2), jc * CFrame.new(0, -0.4, 0), MG, NEON)
	core.Transparency = 0.3
	lamp(core, MG, 14, 0.7)
	part(m, BALL, V3(2.2, 1.4, 1.6), jc * CFrame.new(-1.8, 1.9, -1.6), T.WHITE)
	for k = 1, many(8, 4) do
		local a = k * 0.785
		part(m, BALL, V3(1.0, 0.4, 1.0), jc * CFrame.new(math.cos(a) * 2.8, 1.6, math.sin(a) * 2.8), JL_L)
	end
	for k = 1, many(8, 5) do
		local a = k * 0.785 + 0.4
		local sp = part(m, BLOCK, V3(0.6, 2.6, 0.6), jc * CFrame.new(math.cos(a) * 2.4, 3.4, math.sin(a) * 2.4) * CFrame.Angles(0, -a, rad(-25)), MG, NEON)
		sp.Transparency = 0.2
	end
	for k = 1, many(8, 4) do
		local a = k * 0.785 + 0.2
		local p0 = jc * CFrame.new(math.cos(a) * 3.2, -2.4, math.sin(a) * 3.2)
		T.rope(m, { p0.Position, p0.Position + V3(math.cos(a) * 1.2, -2.2, math.sin(a) * 1.2), p0.Position + V3(math.cos(a) * 2.2, -3.8, math.sin(a) * 2.2) }, 0.5, 0.25, JL, JL_L)
	end
	-- жемчужины и пузыри
	for k = 1, 3 do
		local a = k * 2.1
		part(m, BALL, V3(1.6, 1.6, 1.6), lf * CFrame.new(math.cos(a) * 4.4, 1.9, math.sin(a) * 4.4), C(250, 248, 240))
		part(m, BALL, V3(0.5, 0.3, 0.5), lf * CFrame.new(math.cos(a) * 4.4 - 0.4, 2.6, math.sin(a) * 4.4 - 0.3), T.WHITE)
	end
	for k = 1, many(8, 4) do
		local a = k * 0.785
		local b = part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(math.cos(a) * 5, 8 + (k % 3) * 3, math.sin(a) * 5), C(200, 235, 255))
		b.Transparency = 0.4
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, { C(230, 214, 170), C(255, 200, 150), C(200, 184, 140) }, 1.4)
end

----------------------------------------------------------------
-- 5 · САКУРА · Golden Dragon — жемчужина дракона в золотой лапе на красной
-- подушке с кисточками, вокруг лепестки сакуры
----------------------------------------------------------------
function S.GoldenDragon(m)
	local GD, GD_D, GD_L = C(255, 200, 70), C(220, 160, 40), C(255, 236, 150)
	local RD, RD_D = C(210, 50, 60), C(160, 30, 40)
	local PK, PK_L = C(244, 150, 190), C(255, 200, 222)
	T.seedPad(m, C(126, 186, 104), C(104, 160, 88), 12)
	-- подушка с кантом и кисточками
	part(m, BALL, V3(12, 3.4, 12), CFrame.new(0, 2.2, 0) * CFrame.Angles(0, rad(45), 0), RD)
	part(m, BALL, V3(9, 2.2, 9), CFrame.new(0, 3.4, 0) * CFrame.Angles(0, rad(45), 0), RD_D)
	for k = 1, 4 do
		local a = k * 1.57 + 0.78
		local at = V3(math.cos(a) * 6.4, 2.2, math.sin(a) * 6.4)
		part(m, BALL, V3(1.0, 1.0, 1.0), CFrame.new(at), GD)
		for j = 1, 3 do
			part(m, BALL, V3(0.4, 2.0, 0.4), CFrame.new(at + V3(math.cos(a + j) * 0.5, -1.2, math.sin(a + j) * 0.5)), GD_L)
		end
	end
	T.hoop(m, CFrame.new(0, 3.2, 0), 5.6, 16, 0.8, GD_D)
	-- лапа: ладонь и четыре пальца с когтями, чешуя
	local pf = CFrame.new(0, 5, 0) * CFrame.Angles(rad(-10), rad(20), 0)
	part(m, BALL, V3(6, 3, 5), pf, GD)
	T.speckle(m, pf, 6, 3, 5, 10, 0.9, { GD_D }, 5, { 0.2, 0.9 })
	for k = 1, 4 do
		local a = (k - 2.5) * 0.6
		local f0 = pf * CFrame.new(math.sin(a) * 2.4, 0.8, math.cos(a) * 2.4)
		local f1 = f0 * CFrame.new(math.sin(a) * 1.4, 2.4, math.cos(a) * 1.4)
		local f2 = f1 * CFrame.new(-math.sin(a) * 1.2, 2.2, -math.cos(a) * 1.2)
		T.rope(m, { f0.Position, f1.Position, f2.Position }, 1.6, 1.1, GD, GD_D)
		part(m, BALL, V3(0.6, 2.2, 0.6), CFrame.new(f2.Position + V3(-math.sin(a) * 0.8, 0.9, -math.cos(a) * 0.8)) * CFrame.Angles(rad(-30), a, 0), C(250, 246, 236))
	end
	-- жемчужина светится
	local pearl = part(m, BALL, V3(6.4, 6.4, 6.4), pf * CFrame.new(0, 4.4, 0), C(255, 250, 240))
	part(m, BALL, V3(1.8, 1.2, 1.4), pf * CFrame.new(-1.6, 6.6, -1.6), T.WHITE)
	local core = part(m, BALL, V3(3, 3, 3), pf * CFrame.new(0, 4.4, 0), GD_L, NEON)
	core.Transparency = 0.5
	lamp(core, GD_L, 16, 0.8)
	local _ = pearl
	-- язычок пламени над жемчужиной и лепестки
	local fl = part(m, BALL, V3(1.6, 3.4, 1.2), pf * CFrame.new(0, 9, 0), C(255, 150, 60), NEON)
	fl.Transparency = 0.2
	T.litter(m, 0.6, 8, 4.4, 5.8, { PK, PK_L }, 0.9, 1.8)
	sparks(m, V3(0, 8, 0), 6, 6, GD_L, 6)
end

----------------------------------------------------------------
-- 6 · ГРИБЫ · Spore Gate — две шляпки сомкнулись аркой, в арке спиральный
-- вихрь спор, мицелий по земле
----------------------------------------------------------------
function S.SporeGate(m)
	local ST, ST_D = C(240, 228, 206), C(206, 190, 166)
	local CAP, CAP_L = C(150, 90, 200), C(200, 150, 240)
	local GL = C(200, 160, 255)
	T.seedPad(m, C(178, 152, 200), C(150, 126, 176), 12)
	for s = -1, 1, 2 do
		local cf = CFrame.new(s * 4.2, 1, 0) * CFrame.Angles(0, 0, s * rad(-28))
		part(m, CYL, V3(8, 2.6, 2.6), cf * CFrame.new(0, 4, 0) * UP, ST)
		part(m, BALL, V3(3.4, 1.6, 3.4), cf * CFrame.new(0, 0.5, 0), ST)
		part(m, BALL, V3(3.6, 0.8, 3.6), cf * CFrame.new(0, 5.4, 0), ST_D)
		local cc = cf * CFrame.new(0, 8.4, 0)
		part(m, BALL, V3(7.6, 4.4, 7.6), cc, CAP)
		part(m, BALL, V3(3, 1.4, 3), cc * CFrame.new(-1, 1.6, -1), CAP_L)
		for k = 1, 4 do
			local a = k * 1.57 + s
			part(m, BALL, V3(1.2, 0.5, 1.2), cc * CFrame.new(math.cos(a) * 2.4, 1.4, math.sin(a) * 2.4), T.WHITE)
		end
		part(m, CYL, V3(0.4, 7, 7), cc * CFrame.new(0, -1.6, 0) * UP, C(226, 200, 170))
		for k = 1, many(8, 4) do
			local a = k * 0.785
			part(m, BALL, V3(2.6, 0.35, 0.5), cc * CFrame.new(math.cos(a) * 2, -1.8, math.sin(a) * 2) * CFrame.Angles(0, -a, 0), C(200, 170, 140))
		end
	end
	-- вихрь спор между шляпками: диски и спираль
	local vc = CFrame.new(0, 9.2, 0) * CFrame.Angles(0, rad(90), 0)
	for k = 1, 3 do
		local d = part(m, CYL, V3(0.3, 7 - k * 1.8, 7 - k * 1.8), vc * CFrame.new((k % 2) * 0.1, 0, 0) * UP, (k % 2 == 0) and GL or C(150, 100, 220), NEON)
		d.Transparency = 0.35 + k * 0.1
	end
	local core = part(m, BALL, V3(1.8, 1.8, 1.8), vc, T.WHITE, NEON)
	lamp(core, GL, 14, 0.7)
	for i = 0, many(14, 7) do
		local t = i / 14
		local a = t * math.pi * 3
		local r = 3.2 * (1 - t * 0.8)
		local sp = part(m, BALL, V3(0.7, 0.7, 0.7), vc * CFrame.new(0, math.sin(a) * r, math.cos(a) * r), GL, NEON)
		sp.Transparency = 0.2
	end
	-- мицелий по земле и грибки-крошки
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.3
		T.cyl(m, V3(0, 0.8, 0), V3(math.cos(a) * 5.2, 0.9, math.sin(a) * 5.2), 0.6, T.WHITE, 0.2)
		part(m, BALL, V3(1.0, 0.7, 1.0), CFrame.new(math.cos(a) * 5.2, 1.0, math.sin(a) * 5.2), ST_D)
	end
	for k = 1, 3 do
		local a = k * 2.1 + 0.5
		local at = V3(math.cos(a) * 4.6, 0.8, math.sin(a) * 4.6)
		part(m, CYL, V3(2.0, 0.8, 0.8), CFrame.new(at + V3(0, 1, 0)) * UP, ST)
		part(m, BALL, V3(1.8, 1.2, 1.8), CFrame.new(at + V3(0, 2, 0)), CAP)
	end
	T.moss(m, V3(3.6, 0.7, -4), 2.6, C(120, 200, 140), C(90, 170, 120), 5)
	sparks(m, V3(0, 12, 0), 8, 6, GL, 7)
end

----------------------------------------------------------------
-- 7 · КРИСТАЛЛЫ · Fallen Star — осколок звезды в дымящемся кратере:
-- пятилучевая светящаяся звезда, вросшая в камень, след падения
----------------------------------------------------------------
function S.FallenStar(m)
	local STONE, STONE_D, STONE_L = C(150, 150, 176), C(118, 118, 146), C(186, 186, 208)
	local STAR, STAR_L = C(255, 220, 90), C(255, 245, 190)
	T.seedPad(m, STONE_D, STONE, 12)
	-- кратер: обод из камней, чаша, трещины светятся
	part(m, BALL, V3(11, 1.6, 10), CFrame.new(0, 1.2, 0), STONE_D)
	for k = 1, many(10, 5) do
		local a = k * 0.63
		part(m, BALL, V3(2.6, 1.6, 2.0), CFrame.new(math.cos(a) * 5.2, 1.6, math.sin(a) * 4.8) * CFrame.Angles(0, -a, rad(-15)), (k % 2 == 0) and STONE or STONE_L)
	end
	for k = 1, many(6, 3) do
		local a = k * 1.05 + 0.3
		local v = part(m, BALL, V3(0.4, 0.4, 3.4), CFrame.new(math.cos(a) * 3.2, 1.9, math.sin(a) * 3.2) * CFrame.Angles(0, -a + rad(90), 0), STAR, NEON)
		v.Transparency = 0.2
	end
	-- звезда наклонно в камне
	local sf = CFrame.new(0.4, 6.4, 0) * CFrame.Angles(rad(-20), rad(15), rad(-24))
	for k = 0, 4 do
		part(m, BLOCK, V3(2.2, 7, 2.0), sf * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 2.6, 0), STAR)
		part(m, BALL, V3(2.2, 2.2, 2.2), sf * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 5.6, 0), STAR_L)
		part(m, BLOCK, V3(0.5, 5, 0.5), sf * CFrame.Angles(0, 0, k * math.pi * 2 / 5) * CFrame.new(0, 2.6, 1.05), STAR_L)
	end
	part(m, BALL, V3(5, 5, 4), sf, STAR)
	local core = part(m, BALL, V3(2.6, 2.6, 2.6), sf, T.WHITE, NEON)
	core.Transparency = 0.1
	lamp(core, STAR_L, 16, 0.8)
	-- дымок и след падения (искры дугой)
	for k = 1, many(4, 2) do
		local s = part(m, BALL, V3(2 + k * 0.5, 1.8 + k * 0.4, 2 + k * 0.5), CFrame.new(-2 - k * 0.6, 8 + k * 2.4, 1), C(180, 176, 196))
		s.Transparency = 0.4 + k * 0.1
	end
	for k = 1, many(8, 4) do
		local t = k / 8
		local sp = part(m, BALL, V3(0.8 - t * 0.3, 0.8 - t * 0.3, 0.8 - t * 0.3), CFrame.new(2 + t * 8, 8 + t * 9, -1 - t * 3), (k % 2 == 0) and STAR_L or STAR, NEON)
		sp.Transparency = 0.15 + t * 0.4
	end
	T.pebbles(m, 0.6, 4, 5, 5.6, { STONE, STONE_D, STONE_L }, 0.6)
end

----------------------------------------------------------------
-- 7 · КРИСТАЛЛЫ · Aurora Tree — кристальный саженец в жеоде, над ним
-- ленты сияния
----------------------------------------------------------------
function S.AuroraTree(m)
	local STONE, STONE_D = C(150, 150, 176), C(118, 118, 146)
	local AU = { C(120, 255, 200), C(120, 200, 255), C(200, 140, 255) }
	local CR, CR_L = C(200, 236, 255), C(240, 250, 255)
	T.seedPad(m, STONE_D, STONE, 12)
	-- жеода-чаша с ободом кристаллов
	part(m, BALL, V3(12, 5, 11), CFrame.new(0, 2.4, 0), STONE)
	part(m, BALL, V3(9, 2.4, 8), CFrame.new(0, 4.4, 0), C(60, 50, 80))
	part(m, CYL, V3(0.5, 9.6, 9.6), CFrame.new(0, 4.8, 0) * UP, C(120, 100, 160))
	for k = 1, many(12, 6) do
		local a = k * 0.52
		local kf = CFrame.new(math.cos(a) * 4.4, 5.2, math.sin(a) * 4.0) * CFrame.Angles(0, -a, rad(30))
		local c = part(m, BLOCK, V3(1.0, 2.6 + (k % 3) * 0.6, 1.0), kf * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, rad(45), 0), AU[(k % 3) + 1])
		c.Transparency = 0.2
	end
	-- саженец: стеклянный ствол, ветки, листья-кристаллы
	local top = V3(0.4, 12, 0)
	T.cyl(m, V3(0, 4.6, 0), top, 1.6, CR, 0.4)
	part(m, BALL, V3(2.2, 2.2, 2.2), CFrame.new(top), CR_L)
	for k = 1, many(6, 4) do
		local a = k * 1.05 + 0.3
		local to = top + V3(math.cos(a) * 3.4, 1.6 + (k % 2), math.sin(a) * 3.4)
		T.cyl(m, top, to, 0.8, CR, 0.3)
		local lf = part(m, BLOCK, V3(1.2, 3.2, 0.5), CFrame.new(to + V3(0, 1.4, 0)) * CFrame.Angles(0, -a, rad(20)), AU[(k % 3) + 1])
		lf.Transparency = 0.2
		part(m, BALL, V3(0.6, 0.6, 0.6), CFrame.new(to + V3(0, 3.2, 0)), T.WHITE, NEON)
	end
	local core = part(m, BALL, V3(1.6, 1.6, 1.6), CFrame.new(top), T.WHITE, NEON)
	lamp(core, AU[1], 14, 0.7)
	-- ленты сияния над саженцем
	for j = 1, 3 do
		local col = AU[j]
		local last
		for i = 0, many(8, 5) do
			local t = i / 8
			local p = V3(-6 + t * 12, 16 + j * 1.6 + math.sin(t * 6 + j) * 1.4, (j - 2) * 2 + math.cos(t * 4) * 1.0)
			if last then
				local seg = part(m, BALL, V3(1.6, 0.4, (p - last).Magnitude + 0.6), CFrame.lookAt(last:Lerp(p, 0.5), p), col, NEON)
				seg.Transparency = 0.4
			end
			last = p
		end
	end
	sparks(m, V3(0, 14, 0), 8, 6, CR_L, 8)
	T.pebbles(m, 0.6, 3, 5, 5.6, { STONE, STONE_D }, 1.1)
end

----------------------------------------------------------------
-- 8 · ВУЛКАН · Wyrm Skull — клык дракона в обугленной челюсти, золотой
-- колпачок, угли и лава в швах
----------------------------------------------------------------
function S.DragonSkull(m)
	local BONE, BONE_D = C(236, 226, 200), C(200, 186, 160)
	local CHAR = C(58, 52, 56)
	local LAVA, LAVA_L = C(255, 120, 40), C(255, 200, 90)
	local GD = C(255, 200, 70)
	T.seedPad(m, C(96, 88, 92), C(70, 62, 66), 12)
	-- обломок челюсти: дуга кости с лунками зубов, обугленный край
	local jf = CFrame.new(0, 2.6, 0) * CFrame.Angles(0, rad(20), rad(-6))
	part(m, BALL, V3(12, 3.4, 5), jf, BONE)
	part(m, BALL, V3(11, 2.2, 3.6), jf * CFrame.new(0, -1.2, 0.6), BONE_D)
	part(m, BALL, V3(6, 2.4, 3), jf * CFrame.new(4.4, -0.4, 0), CHAR)
	for k = 1, 4 do
		local x = -4.4 + k * 1.8
		part(m, BALL, V3(1.0, 1.6, 1.0), jf * CFrame.new(x, 1.8, 0.6), BONE)
		part(m, BALL, V3(0.6, 0.8, 0.6), jf * CFrame.new(x, 1.0, 1.2), CHAR)
	end
	for k = 1, many(4, 2) do
		local v = part(m, BALL, V3(0.4, 0.4, 3), jf * CFrame.new(-3 + k * 1.6, 0.6, 2.3) * CFrame.Angles(0, k * 0.7, 0), LAVA, NEON)
		v.Transparency = 0.2
	end
	-- клык: изогнутый, с золотым колпачком и трещиной лавы
	local pts = { (jf * CFrame.new(-1.2, 1.4, 0)).Position, (jf * CFrame.new(-1.0, 6, 0.4)).Position, (jf * CFrame.new(0.4, 10.4, 1.0)).Position, (jf * CFrame.new(2.4, 13.4, 1.6)).Position }
	T.rope(m, pts, 4.4, 1.4, BONE, BONE_D)
	part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(pts[4] + V3(0.6, 0.8, 0.2)), BONE_D)
	part(m, BALL, V3(5.2, 2.4, 5.2), CFrame.new(pts[1] + V3(0, 0.6, 0)), GD)
	part(m, BALL, V3(4.4, 1.2, 4.4), CFrame.new(pts[1] + V3(0, 1.6, 0)), C(255, 224, 120))
	T.hoop(m, CFrame.new(pts[1] + V3(0, 1.2, 0)), 2.4, 10, 0.6, C(220, 160, 40))
	for k = 1, 3 do
		local at = pts[k]:Lerp(pts[k + 1], 0.5)
		local cr = part(m, BALL, V3(0.4, 2.6, 0.5), CFrame.new(at + V3(1.6, 0, 0.6)) * CFrame.Angles(0, 0, rad(10)), LAVA, NEON)
		cr.Transparency = 0.15
	end
	local core = part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(pts[2]), LAVA_L, NEON)
	core.Transparency = 0.6
	lamp(core, LAVA, 14, 0.6)
	-- угли и дымок
	for k = 1, many(6, 3) do
		local a = k * 1.05
		local e = part(m, BALL, V3(1.6, 0.8, 1.2), CFrame.new(math.cos(a) * 5, 1.0, math.sin(a) * 4.6) * CFrame.Angles(0, a, 0), (k % 2 == 0) and LAVA or LAVA_L, NEON)
		e.Transparency = 0.1
	end
	for k = 1, many(3, 2) do
		local s = part(m, BALL, V3(1.8 + k * 0.5, 1.6 + k * 0.4, 1.8 + k * 0.5), CFrame.new(4.4 + k * 0.4, 5 + k * 2.2, 1), C(150, 140, 150))
		s.Transparency = 0.4 + k * 0.1
	end
	sparks(m, V3(0, 9, 0), 6, 6, LAVA_L, 9)
	T.pebbles(m, 0.6, 3, 5, 5.6, { C(84, 76, 80), CHAR, C(120, 110, 114) }, 0.4)
end

----------------------------------------------------------------
-- 8 · ВУЛКАН · Little Sun — крошечное солнце: светящийся шар с лепестками
-- пламени, две орбиты с планетками, протуберанцы
----------------------------------------------------------------
function S.SolarBloom(m)
	local SUN, SUN_L, SUN_D = C(255, 170, 40), C(255, 230, 120), C(240, 100, 30)
	T.seedPad(m, C(96, 88, 92), C(70, 62, 66), 12)
	-- подставка: чёрный камень с трещинами лавы
	part(m, BALL, V3(8, 2.6, 7), CFrame.new(0, 1.6, 0), C(58, 52, 56))
	for k = 1, many(4, 2) do
		local v = part(m, BALL, V3(0.4, 0.4, 3.4), CFrame.new(0, 2.6, 0) * CFrame.Angles(0, k * 0.8, 0) * CFrame.new(0, 0, 2.2), SUN, NEON)
		v.Transparency = 0.2
	end
	local c = V3(0, 9, 0)
	part(m, BALL, V3(7, 7, 7), CFrame.new(c), SUN)
	local core = part(m, BALL, V3(4.4, 4.4, 4.4), CFrame.new(c), SUN_L, NEON)
	core.Transparency = 0.2
	lamp(core, SUN, 18, 1.0)
	part(m, BALL, V3(1.8, 1.2, 1.4), CFrame.new(c + V3(-1.6, 2.2, -1.6)), T.WHITE)
	-- лепестки пламени по кругу и протуберанцы-петли
	for k = 1, many(12, 6) do
		local a = k * 0.52
		local f = part(m, BALL, V3(1.6, 3.6, 1.2), CFrame.new(c) * CFrame.Angles(0, 0, -a) * CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, rad((k % 2) * 16 - 8)), (k % 2 == 0) and SUN_D or SUN_L, NEON)
		f.Transparency = 0.15
	end
	for j = 1, 3 do
		local a0 = j * 2.1
		local base0 = c + T.dir(a0, 0.3) * 3.5
		local pts = { base0, base0 + T.dir(a0, 0.3) * 2.4 + V3(0, 1.5, 0), base0 + T.dir(a0 + 0.5, 0.3) * 3.2 + V3(0, 1, 0), c + T.dir(a0 + 0.8, 0.3) * 3.5 }
		T.rope(m, pts, 0.7, 0.4, SUN_D, SUN_L, NEON)
	end
	-- две орбиты с планетками
	for j, o in ipairs({ { 7.4, rad(20), rad(10), C(120, 200, 255) }, { 9.6, rad(-30), rad(35), C(200, 120, 240) } }) do
		local of = CFrame.new(c) * CFrame.Angles(o[2], 0, o[3])
		T.hoop(m, of, o[1], 24, 0.35, C(255, 220, 150))
		local pl = of * CFrame.new(math.cos(j * 2) * o[1], 0, math.sin(j * 2) * o[1])
		part(m, BALL, V3(1.8, 1.8, 1.8), pl, o[4])
		part(m, BALL, V3(0.6, 0.4, 0.6), pl * CFrame.new(-0.4, 0.6, -0.4), T.WHITE)
		if j == 2 then
			part(m, CYL, V3(0.2, 3.2, 3.2), pl * CFrame.Angles(rad(20), 0, rad(90)), C(255, 230, 170))
		end
	end
	sparks(m, c, 8, 7, SUN_L, 10)
	for k = 1, many(4, 2) do
		local e = part(m, BALL, V3(1.4, 0.7, 1.0), CFrame.new(math.cos(k * 1.57) * 5, 0.9, math.sin(k * 1.57) * 4.6), SUN_D, NEON)
		e.Transparency = 0.15
	end
end

----------------------------------------------------------------
-- 9 · КОСМОС · UFO Garden — крошечная тарелка с куполом, под куполом
-- росток, луч света в землю, огни по ободу
----------------------------------------------------------------
function S.UFOGarden(m)
	local MET, MET_D, MET_L = C(180, 190, 210), C(120, 130, 150), C(220, 226, 236)
	local GL = C(120, 255, 200)
	T.seedPad(m, C(70, 62, 110), C(50, 44, 84), 12)
	-- луч в землю и круг света
	local beam = part(m, CYL, V3(7.4, 5, 5), CFrame.new(0, 4.6, 0) * UP, GL, NEON)
	beam.Transparency = 0.55
	local ring = part(m, CYL, V3(0.3, 7, 7), CFrame.new(0, 0.9, 0) * UP, GL, NEON)
	ring.Transparency = 0.3
	-- тарелка: два диска, обод с огнями, купол
	local sc = CFrame.new(0, 9, 0) * CFrame.Angles(rad(-6), 0, rad(4))
	part(m, BALL, V3(12, 2.6, 12), sc, MET)
	part(m, BALL, V3(9, 2.0, 9), sc * CFrame.new(0, -1.2, 0), MET_D)
	part(m, CYL, V3(0.6, 12.4, 12.4), sc * UP, MET_D)
	for k = 1, many(10, 5) do
		local a = k / 10 * math.pi * 2
		local l = part(m, BALL, V3(1.0, 0.8, 1.0), sc * CFrame.new(math.cos(a) * 5.4, 0.4, math.sin(a) * 5.4), (k % 3 == 0) and C(255, 120, 200) or ((k % 3 == 1) and GL or C(255, 230, 120)), NEON)
		l.Transparency = 0.1
	end
	for k = 1, 3 do
		local a = k * 2.1
		T.cyl(m, (sc * CFrame.new(math.cos(a) * 3.6, -1.2, math.sin(a) * 3.6)).Position, (sc * CFrame.new(math.cos(a) * 4.8, -3.4, math.sin(a) * 4.8)).Position, 0.5, MET_D, 0.3)
		part(m, BALL, V3(1.2, 0.5, 1.2), sc * CFrame.new(math.cos(a) * 4.8, -3.5, math.sin(a) * 4.8), MET_L)
	end
	local dome = part(m, BALL, V3(6.4, 5.6, 6.4), sc * CFrame.new(0, 2.4, 0), C(200, 240, 255))
	dome.Transparency = 0.4
	part(m, BALL, V3(1.6, 1.0, 1.2), sc * CFrame.new(-1.4, 4.4, -1.4), T.WHITE)
	-- росток под куполом с двумя листьями и светящейся почкой
	part(m, BALL, V3(3.4, 1.0, 3.4), sc * CFrame.new(0, 1.4, 0), C(120, 100, 160))
	T.cyl(m, (sc * CFrame.new(0, 1.6, 0)).Position, (sc * CFrame.new(0.3, 4.2, 0)).Position, 0.5, C(80, 180, 120), 0.3)
	for s = -1, 1, 2 do
		part(m, BALL, V3(1.4, 0.4, 2.2), sc * CFrame.new(s * 0.9, 3.2, 0) * CFrame.Angles(0, s * rad(30), s * rad(-25)), C(120, 220, 160))
	end
	local bud = part(m, BALL, V3(1.4, 1.4, 1.4), sc * CFrame.new(0.3, 4.6, 0), GL, NEON)
	lamp(bud, GL, 14, 0.7)
	-- антенна с шариком
	T.cyl(m, (sc * CFrame.new(0, 5.2, 0)).Position, (sc * CFrame.new(0, 7.4, 0)).Position, 0.3, MET_D, 0.2)
	part(m, BALL, V3(0.9, 0.9, 0.9), sc * CFrame.new(0, 7.6, 0), C(255, 120, 200), NEON)
	sparks(m, V3(0, 10, 0), 6, 7, T.WHITE, 11)
	T.pebbles(m, 0.6, 3, 5, 5.6, { C(120, 110, 160), C(96, 88, 130) }, 1.3)
end

----------------------------------------------------------------
-- 9 · КОСМОС · Wormhole — кольцевой портал стоймя на камне: обручи
-- концентрические, воронка внутрь, звёзды втягиваются
----------------------------------------------------------------
function S.Wormhole(m)
	local RK = C(120, 110, 160)
	local CY, MG, VI = C(120, 240, 255), C(240, 110, 220), C(140, 90, 220)
	T.seedPad(m, C(70, 62, 110), C(50, 44, 84), 12)
	part(m, BALL, V3(9, 3, 7), CFrame.new(0, 1.8, 0), RK)
	part(m, BALL, V3(5, 1.6, 4), CFrame.new(1, 3.2, -0.6), C(150, 140, 190))
	local pc = CFrame.new(0, 9.4, 0) * CFrame.Angles(0, rad(15), rad(-6))
	-- обручи от большего к меньшему, вглубь по −Z рамы (обруч — кольцо
	-- шаров, не диск: диск закрывал бы внутренние), тёмное дно, ядро
	local cols = { CY, VI, MG, VI, CY }
	for k = 1, 5 do
		local r = 6.6 - k * 1.05
		T.hoop(m, pc * CFrame.new(0, 0, -k * 0.55 + 0.3) * CFrame.Angles(rad(90), 0, 0), r, 18 - k * 2, 0.9 - k * 0.08, cols[k])
		local ring = part(m, CYL, V3(0.25, r * 2 + 0.6, r * 2 + 0.6), pc * CFrame.new(0, 0, -k * 0.55 + 0.3) * CFrame.Angles(0, rad(90), 0), cols[k], NEON)
		ring.Transparency = 0.7
	end
	local disc = part(m, CYL, V3(0.4, 4.4, 4.4), pc * CFrame.new(0, 0, -2.8) * CFrame.Angles(0, rad(90), 0), T.INK)
	local _ = disc
	local core = part(m, BALL, V3(1.6, 1.6, 1.6), pc * CFrame.new(0, 0, -2.4), T.WHITE, NEON)
	lamp(core, MG, 16, 0.8)
	-- каменный обод портала с рунами и шипами
	T.hoop(m, pc * CFrame.Angles(rad(90), 0, 0), 6.9, 14, 1.2, RK)
	for k = 1, many(8, 4) do
		local a = k * 0.785
		local rn = part(m, BLOCK, V3(0.5, 0.9, 0.3), pc * CFrame.new(math.cos(a) * 6.9, math.sin(a) * 6.9, 0.7) * CFrame.Angles(0, 0, rad(45)), CY, NEON)
		rn.Transparency = 0.2
		part(m, BLOCK, V3(0.8, 2.2, 0.8), pc * CFrame.new(math.cos(a + 0.4) * 7.4, math.sin(a + 0.4) * 7.4, 0) * CFrame.Angles(0, 0, -(a + 0.4) + rad(90)) * CFrame.Angles(0, 0, rad(-90)), C(96, 88, 130))
	end
	-- звёзды, втягиваемые в воронку, и искры вокруг
	for i = 0, many(10, 5) do
		local t = i / 10
		local a = t * math.pi * 3
		local r = 8 - t * 6
		local sp = part(m, BALL, V3(0.8 - t * 0.3, 0.8 - t * 0.3, 0.8 - t * 0.3), pc * CFrame.new(math.cos(a) * r, math.sin(a) * r * 0.8, 1.2 + t * 1.6), T.WHITE, NEON)
		sp.Transparency = 0.15
	end
	sparks(m, V3(0, 10, 0), 6, 7, MG, 12)
	T.pebbles(m, 0.6, 3, 5, 5.6, { RK, C(96, 88, 130) }, 0.5)
end

----------------------------------------------------------------
-- 10 · НЕБО · Castle in the Clouds — облачко, на нём башенка с окошком,
-- крышей и флажком, золотые ворота, лесенка
----------------------------------------------------------------
function S.CastleInTheClouds(m)
	local WALL, WALL_D = C(250, 244, 230), C(220, 210, 190)
	local ROOF, GD = C(120, 170, 255), C(255, 200, 70)
	T.seedPad(m, C(138, 222, 156), C(110, 196, 130), 12)
	-- облачко
	part(m, BALL, V3(13, 4.4, 11), CFrame.new(0, 2.6, 0), C(250, 251, 255))
	for k = 1, many(6, 3) do
		local a = k * 1.05
		part(m, BALL, V3(4.4, 3.4, 4), CFrame.new(math.cos(a) * 4.6, 2.8 + (k % 2), math.sin(a) * 4), C(250, 251, 255))
	end
	part(m, BALL, V3(12, 1.6, 10), CFrame.new(0, 1.0, 0), C(206, 216, 236))
	-- башня с зубцами, окошко, дверь, лесенка
	local tc = CFrame.new(0.4, 9.6, 0)
	part(m, CYL, V3(11, 6, 6), tc * UP, WALL)
	for k = 1, 2 do
		part(m, CYL, V3(0.5, 6.4, 6.4), tc * CFrame.new(0, -4 + k * 3, 0) * UP, WALL_D)
	end
	for k = 1, many(8, 4) do
		local a = k / 8 * math.pi * 2
		part(m, BLOCK, V3(1.4, 1.6, 1.2), tc * CFrame.new(math.cos(a) * 2.6, 6.2, math.sin(a) * 2.6) * CFrame.Angles(0, -a, 0), WALL)
	end
	part(m, CYL, V3(0.6, 7, 7), tc * CFrame.new(0, 5.6, 0) * UP, WALL_D)
	-- крыша-конус стопкой сужающихся эллипсоидов (мультяшный конус),
	-- черепица-полосы, флажок
	for k = 0, 4 do
		local w = 7.4 - k * 1.5
		part(m, BALL, V3(w, 2.4, w), tc * CFrame.new(0, 6.4 + k * 1.2, 0), (k % 2 == 0) and ROOF or C(100, 150, 240))
	end
	part(m, BALL, V3(1.6, 2.4, 1.6), tc * CFrame.new(0, 11.4, 0), ROOF)
	part(m, BALL, V3(1.4, 1.4, 1.4), tc * CFrame.new(0, 11.6, 0), GD)
	T.cyl(m, (tc * CFrame.new(0, 11.6, 0)).Position, (tc * CFrame.new(0, 14.4, 0)).Position, 0.3, WALL_D, 0.2)
	part(m, BLOCK, V3(2.6, 1.6, 0.2), tc * CFrame.new(1.3, 13.6, 0), C(255, 120, 140))
	-- окошко светится, дверь золотая с аркой
	local win = part(m, BALL, V3(1.4, 1.8, 0.6), tc * CFrame.new(0, 2, 3.0), C(255, 230, 150), NEON)
	lamp(win, C(255, 220, 140), 14, 0.7)
	part(m, BLOCK, V3(2.0, 2.4, 0.4), tc * CFrame.new(0, 2, 2.9), WALL_D)
	part(m, BLOCK, V3(2.2, 3.2, 0.5), tc * CFrame.new(0, -3.4, 3.0), GD)
	part(m, BALL, V3(2.2, 2.0, 0.5), tc * CFrame.new(0, -1.8, 3.0), GD)
	part(m, BALL, V3(0.4, 0.4, 0.4), tc * CFrame.new(0.6, -3.6, 3.3), C(220, 160, 40))
	for k = 1, 3 do
		part(m, BLOCK, V3(2.4, 0.5, 1.2), tc * CFrame.new(0, -5.4 - k * 0.6, 3.4 + k * 1.0), WALL_D)
	end
	-- флаг-вымпелы по кругу и птичка
	for k = 1, 3 do
		local a = k * 2.1 + 0.5
		local p0 = tc * CFrame.new(math.cos(a) * 3.2, 6.4, math.sin(a) * 3.2)
		T.cyl(m, p0.Position, p0.Position + V3(0, 2.4, 0), 0.25, WALL_D, 0.2)
		part(m, BLOCK, V3(1.6, 1.0, 0.2), p0 * CFrame.new(0.8, 2.0, 0) * CFrame.Angles(0, -a, 0), (k % 2 == 0) and ROOF or C(255, 120, 140))
	end
	sparks(m, V3(0, 12, 0), 6, 7, GD, 13)
	T.dew(m, CFrame.new(4.6, 1.2, 3.4), 1.0)
end

----------------------------------------------------------------
-- 10 · НЕБО · Sky Whale — китёнок на облачке с фонтанчиком и звёздочкой
----------------------------------------------------------------
function S.SkyWhale(m)
	local WH, WH_D, WH_L = C(110, 170, 240), C(80, 130, 210), C(200, 226, 250)
	local GD = C(255, 200, 70)
	T.seedPad(m, C(138, 222, 156), C(110, 196, 130), 12)
	-- облачко
	part(m, BALL, V3(13, 4, 10), CFrame.new(0, 2.4, 0), C(250, 251, 255))
	for k = 1, many(6, 3) do
		local a = k * 1.05
		part(m, BALL, V3(4.4, 3.2, 4), CFrame.new(math.cos(a) * 4.6, 2.6 + (k % 2) * 0.8, math.sin(a) * 3.6), C(250, 251, 255))
	end
	part(m, BALL, V3(12, 1.6, 9), CFrame.new(0, 0.9, 0), C(206, 216, 236))
	-- китёнок: тело, брюшко, хвост, плавники, глаза, улыбка
	local wf = CFrame.new(0, 7, 0) * CFrame.Angles(0, rad(-20), rad(6))
	part(m, BALL, V3(12, 6.6, 7), wf, WH)
	part(m, BALL, V3(10, 3.2, 5.6), wf * CFrame.new(0.6, -2.2, 0), WH_L)
	for k = 1, 3 do
		part(m, BALL, V3(0.4, 0.6, 5), wf * CFrame.new(1 + k * 1.2, -2.6, 0), WH_D)
	end
	part(m, BALL, V3(4.4, 3, 3.4), wf * CFrame.new(-6.2, 0.8, 0) * CFrame.Angles(0, 0, rad(20)), WH)
	for s = -1, 1, 2 do
		part(m, BALL, V3(3.6, 0.9, 2.6), wf * CFrame.new(-8.4, 2.2, s * 1.6) * CFrame.Angles(0, s * rad(30), rad(15)), WH)
		part(m, BALL, V3(3.0, 0.8, 1.8), wf * CFrame.new(1.4, -1.2, s * 3.6) * CFrame.Angles(0, 0, s * rad(-30)), WH)
		part(m, BALL, V3(1.4, 1.4, 1.0), wf * CFrame.new(4.2, 1.0, s * 2.6), T.WHITE)
		part(m, BALL, V3(0.7, 0.7, 0.5), wf * CFrame.new(4.4, 1.0, s * 2.9), T.INK)
		part(m, BALL, V3(0.25, 0.25, 0.3), wf * CFrame.new(4.55, 1.2, s * 3.1), T.WHITE)
		part(m, BALL, V3(1.2, 0.7, 0.6), wf * CFrame.new(4.0, -0.2, s * 2.9), C(255, 170, 190))
	end
	part(m, BALL, V3(2.6, 0.5, 0.5), wf * CFrame.new(5.4, -0.6, 0) * CFrame.Angles(0, 0, rad(10)), WH_D)
	part(m, BALL, V3(1.4, 0.8, 1.0), wf * CFrame.new(2.4, 3.2, 0), WH_D)
	-- фонтанчик: столбик и капли
	local sp = part(m, BALL, V3(1.0, 4.4, 1.0), wf * CFrame.new(2.4, 5.6, 0), C(200, 236, 255))
	sp.Transparency = 0.3
	for k = 1, many(6, 3) do
		local a = k * 1.05
		local d = part(m, BALL, V3(0.9, 1.2, 0.9), wf * CFrame.new(2.4 + math.cos(a) * 2.2, 8 + (k % 2), math.sin(a) * 2.2), C(200, 236, 255))
		d.Transparency = 0.25
	end
	-- звёздочка на носу светится, звёзды вокруг
	local star = part(m, BALL, V3(1.4, 1.4, 1.4), wf * CFrame.new(6.4, 2.4, 0), GD, NEON)
	lamp(star, GD, 14, 0.7)
	for k = 0, 3 do
		part(m, BLOCK, V3(0.5, 2.6, 0.5), wf * CFrame.new(6.4, 2.4, 0) * CFrame.Angles(0, 0, k * math.pi / 4) * CFrame.Angles(rad(90), 0, 0), GD, NEON)
	end
	sparks(m, V3(0, 10, 0), 6, 7, GD, 14)
	T.dew(m, CFrame.new(-4.6, 1.2, 3.2), 1.0)
end

return S
