--!nonstrict
-- Венцы норы по локациям, по одному на каждую. Базовая форма — две плоские
-- ступени почвы, вал из комьев, жерло и свечение — живёт в Burrow
-- и одинакова везде: по ней игрок узнаёт нору и её размер. Стиль отвечает
-- только за венец и за то, что насыпано вокруг. Какой венец в какой
-- локации — в Config.zones.
--
-- МУЛЬТЯШНЫЙ ЯЗЫК (22 сентября 2026; владелец: «переделай норки так, чтобы
-- подходили под наш дизайн карты»). Прежние венцы писаны под фактурную
-- землю: осколки глины, гранёные призмы, мох на Grass, стекло с отражением,
-- по два десятка мелких деталей на кольцо. На плоской мультяшной карте это
-- читалось мусором. Правила те же, что у карты (docs/cartoon-style.md):
--   * материал ТОЛЬКО SmoothPlastic, светится — Neon; ни Grass, ни Rock,
--     ни Slate, ни Glass (стекло во вьюпорте и на солнце молочное);
--   * крупные окатанные массы, 6–10 штук на кольцо вместо 12–24 мелких;
--   * два тона через один плюс светлая макушка — так набран весь утёс базы;
--   * палитра — цвета своей локации из build-cartoon-zones (THEMES);
--   * ничего тоньше 0.25·R: мелочь на плоском цвете не читается.
-- Кирпичики венца лежат здесь же (`clod`, `dome`, `peg`, `shroom`, `crystal`,
-- `puffy`): BurrowKit оставлен ради `ring` и старых помощников, но гритти
-- `shard`/`chip`/`crack` больше не зовутся.
--
-- Правило, которое стиль ломать не имеет права: свет остаётся белым.
-- Цвет свечения зарезервирован под редкость (Burrow.glow), и биом
-- на него не претендует.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.BurrowKit)

local Common = Kit.Common
local part = Kit.part
local C, BALL, BLOCK, CYL = Kit.C, Kit.BALL, Kit.BLOCK, Kit.CYL
local ring = Kit.ring
local SP = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local V3 = Vector3.new
local rad = math.rad

local Styles = {}
local by = {}
Styles.by = by

local function def(key, ru, rim)
	by[key] = { key = key, ru = ru, rim = rim }
end

----------------------------------------------------------------
-- Кирпичики мультяшного венца
----------------------------------------------------------------

-- КОМ: окатанная масса с светлой макушкой. Всё, что «камень», «земля»,
-- «облако» и «коралловый куст», собирается из него.
local function clod(m, at, w, h, yaw, col, top, squash)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, V3(w, h, w * (squash or 0.9)), cf, col, SP)
	if top then
		part(m, BALL, V3(w * 0.5, h * 0.44, w * 0.42), cf * CFrame.new(-w * 0.12, h * 0.4, 0), top, SP)
	end
	return cf
end

-- КУПОЛ: полусфера с пояском — шляпка гриба, камень цукубаи, облако.
local function dome(m, at, w, h, col, rim)
	part(m, BALL, V3(w, h * 2, w), CFrame.new(at), col, SP)
	if rim then
		part(m, CYL, V3(h * 0.22, w * 0.96, w * 0.96), CFrame.new(at) * CFrame.Angles(0, 0, rad(90)), rim, SP)
	end
end

-- СТОЛБИК: цилиндр стоймя со скруглённой шапкой — бамбук, базальт, свая.
local function peg(m, at, d, h, yaw, tilt, col, cap)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, tilt or 0)
	part(m, CYL, V3(h, d, d), cf * CFrame.new(0, h * 0.5, 0) * CFrame.Angles(0, 0, rad(90)), col, SP)
	part(m, BALL, V3(d * 1.04, d * 0.7, d * 1.04), cf * CFrame.new(0, h, 0), cap or col, SP)
	return cf
end

-- ГРИБ мультяшный: ножка, юбка, шляпка с губой и крупные точки.
local function shroom(m, at, h, capW, stem, cap, dots)
	part(m, CYL, V3(h, capW * 0.32, capW * 0.32), CFrame.new(at + V3(0, h * 0.5, 0)) * CFrame.Angles(0, 0, rad(90)), stem, SP)
	part(m, BALL, V3(capW * 0.52, capW * 0.2, capW * 0.52), CFrame.new(at + V3(0, h * 0.72, 0)), stem, SP)
	part(m, BALL, V3(capW, capW * 0.86, capW), CFrame.new(at + V3(0, h, 0)), cap, SP)
	part(m, CYL, V3(capW * 0.1, capW * 0.92, capW * 0.92), CFrame.new(at + V3(0, h - capW * 0.16, 0)) * CFrame.Angles(0, 0, rad(90)), cap:Lerp(C(255, 255, 255), 0.3), SP)
	if dots then
		for k = 1, 3 do
			local a = k * 2.1
			part(m, BALL, V3(capW * 0.2, capW * 0.1, capW * 0.2),
				CFrame.new(at + V3(math.cos(a) * capW * 0.26, h + capW * 0.28, math.sin(a) * capW * 0.26)), dots, SP)
		end
	end
end

-- КРИСТАЛЛ: шестигранная призма из трёх блоков с клином-макушкой — та же
-- огранка, что у растений кристаллов; единственная угловатость в наборе.
local function crystal(m, cf, d, h, col, glow)
	for k = 0, 2 do
		part(m, BLOCK, V3(d, h, d * 0.58), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0), col, SP)
	end
	local tip = d * 0.85
	for k = 0, 2 do
		Common.wedge(m, V3(d, tip, d * 0.58), cf * CFrame.new(0, h + tip / 2, 0) * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0, 0, -d * 0.29), col)
		Common.wedge(m, V3(d, tip, d * 0.58), cf * CFrame.new(0, h + tip / 2, 0) * CFrame.Angles(0, k * math.pi / 3 + math.pi, 0) * CFrame.new(0, 0, -d * 0.29), col)
	end
	if glow then
		local g = part(m, CYL, V3(h * 0.6, d * 0.3, d * 0.3), cf * CFrame.new(0, h * 0.5, 0) * CFrame.Angles(0, 0, rad(90)), glow, NEON)
		g.Transparency = 0.15
	end
end

-- ОБЛАКО: три кома в ряд, светлая макушка на среднем.
local function puffy(m, at, w, h, yaw, col, top)
	local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, V3(w, h, w * 0.8), cf, col, SP)
	part(m, BALL, V3(w * 0.66, h * 0.8, w * 0.6), cf * CFrame.new(-w * 0.42, -h * 0.1, 0), col, SP)
	part(m, BALL, V3(w * 0.58, h * 0.7, w * 0.56), cf * CFrame.new(w * 0.44, -h * 0.14, 0), col, SP)
	if top then
		part(m, BALL, V3(w * 0.54, h * 0.5, w * 0.46), cf * CFrame.new(0, h * 0.34, 0), top, SP)
	end
end

----------------------------------------------------------------
-- Базовый венец: земляные комья (нора без своей локации)
----------------------------------------------------------------
def("default", "Земляные комья", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local A, B = C(178, 134, 92), C(146, 104, 68)
	local L = C(214, 178, 134)
	for i, p in ipairs(ring(lean and 7 or 9, R * 1.16, r, 0.08)) do
		clod(m, V3(p.x, 2.2 * s, p.z), R * r:NextNumber(0.40, 0.54), R * r:NextNumber(0.38, 0.50),
			r:NextNumber(0, 3), (i % 2 == 0) and A or B, (i % 2 == 0) and L or nil)
	end
	for _, p in ipairs(ring(lean and 4 or 5, R * 1.54, r, 0.24)) do
		clod(m, V3(p.x, 1.4 * s, p.z), R * r:NextNumber(0.22, 0.32), R * r:NextNumber(0.20, 0.28),
			r:NextNumber(0, 3), B, nil)
	end
end)

----------------------------------------------------------------
-- 1 · Луг — кротовина с ромашками
----------------------------------------------------------------
def("meadow_mole", "Кротовина", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local EARTH, EARTH_D, EARTH_L = C(168, 122, 80), C(138, 96, 62), C(206, 168, 120)
	local GRASS, GRASS_D = C(104, 206, 78), C(84, 178, 62)
	-- насыпь кротовины: крупные комья вплотную, через один светлее
	for i, p in ipairs(ring(lean and 8 or 10, R * 1.12, r, 0.06)) do
		clod(m, V3(p.x, 2.4 * s, p.z), R * r:NextNumber(0.46, 0.60), R * r:NextNumber(0.42, 0.56),
			r:NextNumber(0, 3), (i % 2 == 0) and EARTH or EARTH_D, (i % 2 == 0) and EARTH_L or nil)
	end
	-- травяные шапки на насыпи: плоские зелёные комья
	for i, p in ipairs(ring(lean and 4 or 6, R * 1.30, r, 0.22)) do
		clod(m, V3(p.x, 1.8 * s, p.z), R * r:NextNumber(0.28, 0.40), R * r:NextNumber(0.24, 0.32),
			r:NextNumber(0, 3), (i % 2 == 0) and GRASS or GRASS_D, nil, 0.95)
	end
	-- три крупные ромашки по краю
	for _ = 1, (lean and 2 or 3) do
		local a = r:NextNumber(0, 6.3)
		local x, z = math.cos(a) * R * 1.42, math.sin(a) * R * 1.42
		local h = R * r:NextNumber(0.42, 0.56)
		part(m, CYL, V3(h, R * 0.07, R * 0.07), CFrame.new(x, 1.3 * s + h / 2, z) * CFrame.Angles(0, 0, rad(90)), GRASS_D, SP)
		local tip = V3(x, 1.3 * s + h, z)
		for j = 0, 5 do
			local b = (j / 6) * math.pi * 2
			part(m, BALL, V3(R * 0.26, R * 0.07, R * 0.13),
				CFrame.new(tip + V3(math.cos(b) * R * 0.15, 0, math.sin(b) * R * 0.15)) * CFrame.Angles(0, -b, 0),
				C(252, 250, 244), SP)
		end
		part(m, BALL, V3(R * 0.17, R * 0.1, R * 0.17), CFrame.new(tip), C(250, 206, 74), SP)
	end
end)

----------------------------------------------------------------
-- 2 · Пустыня — глиняный горшок в песке
----------------------------------------------------------------
def("tropics_woven", "Глиняный обод", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local CLAY, CLAY_D, CLAY_L = C(226, 150, 92), C(196, 118, 68), C(244, 190, 140)
	local SAND = C(238, 208, 140)
	-- обод из скруглённых блоков-кирпичей, через один утопленных
	for i, p in ipairs(ring(lean and 8 or 10, R * 1.10, r, 0.03)) do
		local h = R * ((i % 2 == 0) and 0.60 or 0.44)
		local cf = CFrame.new(p.x, 1.4 * s + h * 0.5, p.z) * CFrame.Angles(0, -p.a + math.pi / 2, 0)
		part(m, BALL, V3(R * 0.52, h, R * 0.34), cf, (i % 2 == 0) and CLAY or CLAY_D, SP)
		part(m, BALL, V3(R * 0.36, h * 0.3, R * 0.22), cf * CFrame.new(0, h * 0.4, 0), CLAY_L, SP)
	end
	-- песчаные наносы снаружи
	for i, p in ipairs(ring(lean and 5 or 7, R * 1.48, r, 0.2)) do
		clod(m, V3(p.x, 1.3 * s, p.z), R * r:NextNumber(0.3, 0.42), R * r:NextNumber(0.20, 0.28),
			r:NextNumber(0, 3), (i % 2 == 0) and SAND or CLAY_L, nil, 1.05)
	end
	-- два кактусика у края
	for _ = 1, (lean and 1 or 2) do
		local a = r:NextNumber(0, 6.3)
		local x, z = math.cos(a) * R * 1.5, math.sin(a) * R * 1.5
		local h = R * 0.72
		peg(m, V3(x, 1.2 * s, z), R * 0.24, h, 0, 0, C(92, 190, 80), C(120, 210, 96))
		peg(m, V3(x + R * 0.16, 1.2 * s + h * 0.4, z), R * 0.11, h * 0.42, 0, rad(18), C(92, 190, 80), C(120, 210, 96))
	end
end)

----------------------------------------------------------------
-- 3 · Джунгли — плита майя
----------------------------------------------------------------
def("jungle_slab", "Плита майя", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local STONE, STONE_D, STONE_L = C(136, 166, 120), C(108, 140, 96), C(170, 196, 150)
	local MOSS = C(58, 158, 64)
	-- четыре четверти плиты, завалившиеся внутрь; углы скруглены комьями
	for k = 0, 3 do
		local a = rad(45 + 90 * k)
		local d = R * 0.92
		local cf = CFrame.new(math.cos(a) * d, 2.2 * s, math.sin(a) * d)
			* CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(rad(12), 0, 0)
		part(m, BALL, V3(R * 1.12, R * 0.44, R * 0.74), cf, (k % 2 == 0) and STONE or STONE_D, SP)
		part(m, BALL, V3(R * 0.8, R * 0.14, R * 0.5), cf * CFrame.new(0, R * 0.2, 0), STONE_L, SP)
		-- резьба: две круглые ямки и поперечная борозда
		for j = -1, 1, 2 do
			part(m, BALL, V3(R * 0.18, R * 0.1, R * 0.18), cf * CFrame.new(j * R * 0.26, R * 0.23, 0), STONE_D, SP)
		end
		part(m, BALL, V3(R * 0.07, R * 0.09, R * 0.42), cf * CFrame.new(0, R * 0.23, 0), STONE_D, SP)
		-- мох по кромке плиты
		if not lean or k % 2 == 0 then
			part(m, BALL, V3(R * 0.42, R * 0.18, R * 0.26), cf * CFrame.new(-R * 0.28, R * 0.2, R * 0.2), MOSS, SP)
		end
	end
	-- обломки вокруг
	for i, p in ipairs(ring(lean and 4 or 6, R * 1.46, r, 0.24)) do
		clod(m, V3(p.x, 1.4 * s, p.z), R * r:NextNumber(0.24, 0.34), R * r:NextNumber(0.20, 0.28),
			r:NextNumber(0, 3), (i % 2 == 0) and STONE_D or STONE, (i % 2 == 0) and MOSS or nil)
	end
end)

----------------------------------------------------------------
-- 4 · Океан — кольцо кораллов
----------------------------------------------------------------
def("ocean_coral", "Кольцо кораллов", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local tones = { C(255, 130, 140), C(255, 170, 90), C(150, 140, 240) }
	for i, p in ipairs(ring(lean and 6 or 8, R * 1.10, r, 0.08)) do
		local col = tones[(i % 3) + 1]
		local h = R * r:NextNumber(0.62, 0.86)
		local base = V3(p.x, 1.4 * s, p.z)
		-- коралл-куст: толстый ствол и два пальца, всё комьями
		peg(m, base, R * 0.28, h, 0, 0, col, col:Lerp(C(255, 255, 255), 0.25))
		for j = -1, 1, 2 do
			local bx = base + V3(math.cos(p.a + j * 1.0) * R * 0.22, h * 0.62, math.sin(p.a + j * 1.0) * R * 0.22)
			peg(m, bx, R * 0.18, h * 0.5, 0, rad(j * 16), col, col:Lerp(C(255, 255, 255), 0.35))
		end
	end
	-- актиния и ракушки у края
	local a = r:NextNumber(0, 6.3)
	local x, z = math.cos(a) * R * 1.4, math.sin(a) * R * 1.4
	dome(m, V3(x, 1.7 * s, z), R * 0.42, R * 0.24, C(230, 120, 190), C(255, 190, 220))
	for j = 0, 5 do
		local b = (j / 6) * math.pi * 2
		part(m, BALL, V3(R * 0.08, R * 0.3, R * 0.08),
			CFrame.new(x + math.cos(b) * R * 0.16, 2.2 * s, z + math.sin(b) * R * 0.16) * CFrame.Angles(math.cos(b) * 0.4, 0, math.sin(b) * 0.4),
			C(255, 190, 220), SP)
	end
	for i, p in ipairs(ring(lean and 3 or 5, R * 1.5, r, 0.26)) do
		clod(m, V3(p.x, 1.3 * s, p.z), R * r:NextNumber(0.2, 0.3), R * r:NextNumber(0.16, 0.24),
			r:NextNumber(0, 3), (i % 2 == 0) and C(244, 232, 200) or C(226, 208, 168), nil, 1.05)
	end
end)

----------------------------------------------------------------
-- 5 · Сакура — каменная чаша с лепестками
----------------------------------------------------------------
def("sakura_tsukubai", "Цукубаи", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local HEWN, HEWN_D, HEWN_L = C(212, 192, 198), C(180, 160, 168), C(238, 226, 230)
	local PETAL = C(250, 175, 205)
	-- обод чаши: скруглённые камни вплотную, один ниже — это скол
	for i, p in ipairs(ring(lean and 8 or 10, R * 1.10, r, 0.02)) do
		local h = (i == 3) and R * 0.34 or R * r:NextNumber(0.52, 0.66)
		local cf = CFrame.new(p.x, 1.4 * s + h * 0.5, p.z) * CFrame.Angles(0, -p.a + math.pi / 2, 0)
		part(m, BALL, V3(R * 0.5, h, R * 0.34), cf, (i % 2 == 0) and HEWN or HEWN_D, SP)
		part(m, BALL, V3(R * 0.34, h * 0.3, R * 0.22), cf * CFrame.new(0, h * 0.42, 0), HEWN_L, SP)
	end
	-- бамбуковый жёлоб над чашей
	local a0 = 4.2
	local from = V3(math.cos(a0) * R * 1.9, R * 0.78, math.sin(a0) * R * 1.9)
	local to = V3(math.cos(a0) * R * 0.72, R * 0.5, math.sin(a0) * R * 0.72)
	local mid = from:Lerp(to, 0.5)
	part(m, CYL, V3((to - from).Magnitude, R * 0.15, R * 0.15),
		CFrame.lookAt(mid, to) * CFrame.Angles(0, rad(90), 0), C(226, 208, 140), SP)
	part(m, BALL, V3(R * 0.18, R * 0.18, R * 0.18), CFrame.new(to), C(206, 188, 120), SP)
	peg(m, V3(from.X, 1.2 * s, from.Z), R * 0.14, R * 0.7, 0, 0, C(206, 188, 120), C(226, 208, 140))
	-- лепестки на воде и вокруг
	for k = 1, (lean and 5 or 8) do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(0.4, 1.4)
		part(m, BALL, V3(R * 0.16, R * 0.05, R * 0.1),
			CFrame.new(math.cos(a) * d, 1.75 * s, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(k % 2 == 0) and PETAL or C(255, 200, 222), SP)
	end
end)

----------------------------------------------------------------
-- 6 · Грибы — ведьмино кольцо
----------------------------------------------------------------
def("mushroom_ring", "Ведьмино кольцо", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local tones = { C(230, 70, 80), C(150, 90, 220), C(250, 160, 60) }
	local STEM, DOTS = C(238, 230, 214), C(255, 250, 240)
	for i, p in ipairs(ring(lean and 6 or 8, R * 1.14, r, 0.08)) do
		shroom(m, V3(p.x, 1.4 * s, p.z), R * r:NextNumber(0.50, 0.70), R * r:NextNumber(0.44, 0.58),
			STEM, tones[(i % 3) + 1], DOTS)
	end
	-- мелкие грибки вторым кругом
	for i, p in ipairs(ring(lean and 4 or 6, R * 1.52, r, 0.22)) do
		shroom(m, V3(p.x, 1.2 * s, p.z), R * 0.3, R * 0.3, STEM, tones[(i % 3) + 1], nil)
	end
	-- подушка грибницы по ободу, светится белым (цвет возьмёт редкость)
	for _, p in ipairs(ring(lean and 5 or 7, R * 1.02, r, 0.14)) do
		local g = part(m, BALL, V3(R * 0.32, R * 0.16, R * 0.26), CFrame.new(p.x, 1.78 * s, p.z), C(252, 252, 248), NEON)
		g.Transparency = 0.25
	end
end)

----------------------------------------------------------------
-- 7 · Кристаллы — жеода
----------------------------------------------------------------
def("crystal_geode", "Жеода", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local tones = { C(120, 200, 255), C(170, 140, 255), C(210, 230, 255) }
	local ROCK, ROCK_L = C(112, 122, 164), C(150, 160, 200)
	-- корка: окатанные камни по ободу
	for i, p in ipairs(ring(lean and 7 or 9, R * 1.20, r, 0.1)) do
		clod(m, V3(p.x, 1.7 * s, p.z), R * r:NextNumber(0.34, 0.46), R * r:NextNumber(0.30, 0.40),
			r:NextNumber(0, 3), (i % 2 == 0) and ROCK or ROCK_L, nil)
	end
	-- крупные призмы наклонены внутрь
	for i, p in ipairs(ring(lean and 5 or 6, R * 1.04, r, 0.06)) do
		crystal(m, CFrame.new(p.x, 1.6 * s, p.z) * CFrame.Angles(0, -p.a + math.pi / 2, 0) * CFrame.Angles(0, 0, rad(-26)),
			R * r:NextNumber(0.26, 0.34), R * r:NextNumber(0.60, 0.86), tones[(i % 3) + 1],
			(i % 2 == 0) and C(252, 252, 248) or nil)
	end
end)

----------------------------------------------------------------
-- 8 · Вулкан — базальтовый колодец
----------------------------------------------------------------
def("volcano_columns", "Базальтовый колодец", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local BAS, BAS_L = C(80, 72, 76), C(104, 94, 98)
	local LAVA = C(255, 110, 40)
	for i, p in ipairs(ring(lean and 7 or 9, R * 1.10, r, 0.04)) do
		local h = R * r:NextNumber(0.52, 0.92)
		peg(m, V3(p.x, 1.4 * s, p.z), R * 0.34, h, -p.a, 0, (i % 2 == 0) and BAS or BAS_L, BAS_L)
		-- лавовый шов между столбиками
		if i % 2 == 0 then
			local g = part(m, BALL, V3(R * 0.1, h * 0.7, R * 0.1),
				CFrame.new(p.x, 1.4 * s + h * 0.4, p.z) * CFrame.Angles(0, -p.a, 0) * CFrame.new(R * 0.16, 0, 0), LAVA, NEON)
			g.Transparency = 0.1
		end
	end
	-- второй ряд пониже
	for i, p in ipairs(ring(lean and 5 or 7, R * 1.48, r, 0.12)) do
		peg(m, V3(p.x, 1.2 * s, p.z), R * 0.26, R * r:NextNumber(0.26, 0.44), -p.a, 0,
			(i % 2 == 0) and BAS_L or BAS, BAS_L)
	end
	-- тлеющие угли у подножия
	for _ = 1, (lean and 2 or 4) do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(1.3, 1.6)
		local e = part(m, BALL, V3(R * 0.18, R * 0.12, R * 0.16),
			CFrame.new(math.cos(a) * d, 1.0 * s, math.sin(a) * d), LAVA, NEON)
		e.Transparency = 0.15
	end
end)

----------------------------------------------------------------
-- 9 · Космос — лунный кратер
----------------------------------------------------------------
def("cosmos_crater", "Лунный кратер", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local REG, REG_D, REG_L = C(96, 88, 152), C(72, 62, 112), C(140, 132, 190)
	local STAR = C(238, 240, 250)
	-- вал реголита
	for i, p in ipairs(ring(lean and 8 or 10, R * 1.14, r, 0.06)) do
		local cf = clod(m, V3(p.x, 2.2 * s, p.z), R * r:NextNumber(0.42, 0.56), R * r:NextNumber(0.38, 0.50),
			r:NextNumber(0, 3), (i % 2 == 0) and REG or REG_D, (i % 2 == 0) and REG_L or nil)
		if i % 3 == 0 then
			local st = part(m, BALL, V3(R * 0.08, R * 0.08, R * 0.08), cf * CFrame.new(0, R * 0.22, 0), STAR, NEON)
			st.Transparency = 0.15
		end
	end
	-- лучи выброса: цепочки мельчающих комьев
	local a0 = r:NextNumber(0, 6.3)
	local NR = lean and 3 or 4
	for k = 0, NR - 1 do
		local a = a0 + (k / NR) * math.pi * 2 + r:NextNumber(-0.2, 0.2)
		local dir = V3(math.cos(a), 0, math.sin(a))
		for j = 1, (lean and 3 or 4) do
			local t = j / 4
			local sz = R * (0.30 - 0.14 * t)
			local at = dir * (R * (1.4 + 0.75 * t))
			clod(m, V3(at.X, 0.95 * s + sz * 0.34, at.Z), sz, sz * 0.82, r:NextNumber(0, 3), REG_D, nil)
		end
	end
end)

----------------------------------------------------------------
-- 10 · Небо — облачный обод
----------------------------------------------------------------
def("sky_cloud", "Облачный обод", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local CLOUD, SHADE = C(252, 250, 246), C(214, 222, 240)
	local GOLD = C(255, 214, 120)
	-- облачные шапки по ободу
	for i, p in ipairs(ring(lean and 6 or 8, R * 1.14, r, 0.06)) do
		puffy(m, V3(p.x, 2.2 * s, p.z), R * r:NextNumber(0.46, 0.6), R * r:NextNumber(0.40, 0.52),
			-p.a + math.pi / 2, (i % 2 == 0) and CLOUD or SHADE, (i % 2 == 0) and CLOUD or nil)
	end
	-- золотые крапины-искорки и два пёрышка
	for _ = 1, (lean and 3 or 5) do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(1.3, 1.6)
		local g = part(m, BALL, V3(R * 0.12, R * 0.12, R * 0.12),
			CFrame.new(math.cos(a) * d, 1.4 * s, math.sin(a) * d), GOLD, NEON)
		g.Transparency = 0.2
	end
	for _ = 1, (lean and 1 or 2) do
		local a = r:NextNumber(0, 6.3)
		local at = V3(math.cos(a) * R * 1.44, 1.4 * s, math.sin(a) * R * 1.44)
		part(m, BALL, V3(R * 0.36, R * 0.12, R * 0.16), CFrame.new(at) * CFrame.Angles(0, -a, rad(12)), CLOUD, SP)
		part(m, BALL, V3(R * 0.2, R * 0.05, R * 0.06), CFrame.new(at) * CFrame.Angles(0, -a, rad(12)) * CFrame.new(R * 0.05, R * 0.03, 0), GOLD, SP)
	end
end)

----------------------------------------------------------------
-- Порядок для стенда (ground — цвет и материал земли локации
-- в мультяшной карте, build-cartoon-zones THEMES)
----------------------------------------------------------------
Styles.list = {
	{ biome = "meadow",   ru = "1 · Луг",       ground = { C(104, 206, 78), SP },  key = "meadow_mole" },
	{ biome = "tropics",  ru = "2 · Пустыня",   ground = { C(238, 208, 140), SP }, key = "tropics_woven" },
	{ biome = "jungle",   ru = "3 · Джунгли",   ground = { C(60, 152, 62), SP },   key = "jungle_slab" },
	{ biome = "ocean",    ru = "4 · Океан",     ground = { C(226, 208, 168), SP }, key = "ocean_coral" },
	{ biome = "sakura",   ru = "5 · Сакура",    ground = { C(232, 224, 214), SP }, key = "sakura_tsukubai" },
	{ biome = "mushroom", ru = "6 · Грибы",     ground = { C(122, 98, 140), SP },  key = "mushroom_ring" },
	{ biome = "crystal",  ru = "7 · Кристаллы", ground = { C(122, 134, 178), SP }, key = "crystal_geode" },
	{ biome = "volcano",  ru = "8 · Вулкан",    ground = { C(58, 50, 54), SP },    key = "volcano_columns" },
	{ biome = "cosmos",   ru = "9 · Космос",    ground = { C(38, 32, 66), SP },    key = "cosmos_crater" },
	{ biome = "sky",      ru = "10 · Небо",     ground = { C(138, 222, 156), SP }, key = "sky_cloud" },
}

return Styles
