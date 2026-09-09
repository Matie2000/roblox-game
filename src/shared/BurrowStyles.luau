--!nonstrict
-- Венцы норы по биомам, по одному на локацию. Базовая форма — диск почвы,
-- жерло, трещины и белое свечение — живёт в Burrow и одинакова везде: по ней
-- игрок узнаёт нору и её размер. Стиль отвечает только за венец и за то,
-- что насыпано вокруг. Какой венец в какой локации — в Config.zones.
--
-- Отобраны из двадцати четырёх проб; отвергнутые шестнадцать лежат в истории
-- git, в коммите «Венцы норы по биомам: 24 пробных варианта».
--
-- Правило, которое стиль ломать не имеет права: свет остаётся белым.
-- Цвет свечения зарезервирован под мутацию, и биом на него не претендует.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.BurrowKit)

local Common = Kit.Common
local part = Kit.part
local C, BALL, BLOCK, CYL = Kit.C, Kit.BALL, Kit.BLOCK, Kit.CYL
local M = Enum.Material
local CLAY = Kit.CLAY
local ring = Kit.ring

local Styles = {}
local by = {}
Styles.by = by

local function def(key, ru, rim)
	by[key] = { key = key, ru = ru, rim = rim }
end

----------------------------------------------------------------
-- Базовый венец: он же то, что стоит на карте сейчас
----------------------------------------------------------------
def("default", "Глиняные осколки", function(m, c)
	local R, s, r, lean = c.R, c.s, c.r, c.lean
	local centre = Vector3.zero
	local N = math.clamp(math.floor(R * (lean and 1.3 or 1.9)) + 6, lean and 9 or 12, lean and 18 or 24)
	for k = 0, N - 1 do
		local a = (k / N) * math.pi * 2 + r:NextNumber(-0.05, 0.05)
		local big = (k % 2 == 0)
		local rad = R * (big and 0.94 or 1.04) * r:NextNumber(0.95, 1.06)
		local at = Vector3.new(math.cos(a) * rad, 1.6 * s, math.sin(a) * rad)
		Kit.shard(m, at, centre,
			(big and r:NextNumber(5.4, 6.8) or r:NextNumber(3.8, 4.8)) * s,
			(big and r:NextNumber(4.4, 5.6) or r:NextNumber(3.0, 4.0)) * s,
			r:NextNumber(3.0, 4.4) * s,
			math.rad(r:NextNumber(26, 40)), math.rad(r:NextNumber(-9, 9)),
			CLAY[r:NextInteger(1, 5)], CLAY[r:NextInteger(1, 5)])
	end
	if not lean then
		local N2 = math.floor(N * 0.7)
		for k = 0, N2 - 1 do
			local a = (k / N2) * math.pi * 2 + 0.22
			local at = Vector3.new(math.cos(a) * R * 1.24, 1.3 * s, math.sin(a) * R * 1.24)
			Kit.shard(m, at, centre, r:NextNumber(3.4, 4.6) * s, r:NextNumber(1.8, 2.8) * s, r:NextNumber(2.4, 3.4) * s,
				math.rad(r:NextNumber(14, 26)), math.rad(r:NextNumber(-12, 12)),
				CLAY[r:NextInteger(1, 5)], CLAY[r:NextInteger(1, 5)])
		end
	end
	local NL = math.clamp(math.floor(R * 0.9) + 4, lean and 6 or 9, lean and 12 or 16)
	for k = 0, NL - 1 do
		local a = (k / NL) * math.pi * 2 + r:NextNumber(-0.18, 0.18)
		local rad = R * r:NextNumber(0.60, 0.76)
		Kit.chip(m, Vector3.new(math.cos(a) * rad, 0.95 * s, math.sin(a) * rad), Vector3.new(0, 0.3 * s, 0),
			r:NextNumber(2.6, 4.2) * s, r:NextNumber(0.9, 1.6) * s, r:NextNumber(2.0, 3.2) * s,
			math.rad(r:NextNumber(-18, 10)), math.rad(r:NextNumber(-14, 14)), CLAY[r:NextInteger(1, 5)])
	end
	local tufts = math.clamp(math.floor(R * 0.5) + 3, 3, lean and 7 or 9)
	for k = 0, tufts - 1 do
		local a = (k / tufts) * math.pi * 2 + r:NextNumber(-0.25, 0.25)
		local d = R * r:NextNumber(1.02, 1.3)
		for _ = 1, r:NextInteger(2, lean and 2 or 3) do
			Kit.blade(m, math.cos(a) * d + r:NextNumber(-1.2, 1.2) * s, math.sin(a) * d + r:NextNumber(-1.2, 1.2) * s,
				r:NextNumber(3.4, 6.0) * s, r:NextNumber(0.7, 1.1) * s, r:NextNumber(0.25, 0.6), a + r:NextNumber(-0.8, 0.8))
		end
	end
end)

----------------------------------------------------------------
-- 1 · Луг
----------------------------------------------------------------

def("meadow_mole", "Кротовина", function(m, c)
	local R, s, r = c.R, c.s, c.r
	-- насыпь рыхлой земли кольцом: комья округлые, не осколки
	for i, p in ipairs(ring(13, R * 1.02, r, 0.12)) do
		local w = r:NextNumber(4.6, 7.4) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(3.4, 5.4) * s, w * r:NextNumber(0.78, 1.05)),
			CFrame.new(p.x, 2.6 * s, p.z) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(i % 3 == 0) and c.dark or c.soil, M.Ground)
	end
	for _, p in ipairs(ring(9, R * 1.30, r, 0.20)) do
		local w = r:NextNumber(3.0, 5.0) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.6, 2.6) * s, w * 0.9),
			CFrame.new(p.x, 1.5 * s, p.z) * CFrame.Angles(0, r:NextNumber(0, 3), 0), c.soil, M.Ground)
	end
	-- покосившиеся ромашки по краю насыпи
	for k = 1, 3 do
		local a = r:NextNumber(0, 6.3)
		local x, z = math.cos(a) * R * 1.42, math.sin(a) * R * 1.42
		local tip = Vector3.new(x + math.cos(a) * 2 * s, 8.0 * s, z + math.sin(a) * 2 * s)
		Common.tube(m, { Vector3.new(x, 1.4 * s, z), Vector3.new(x, 5.0 * s, z), tip },
			0.5 * s, 0.35 * s, C(120, 176, 84), C(102, 156, 70), M.SmoothPlastic)
		for j = 0, 6 do
			local b = (j / 7) * math.pi * 2
			part(m, BALL, Vector3.new(2.0 * s, 0.28 * s, 0.9 * s),
				CFrame.new(tip + Vector3.new(math.cos(b) * 1.2 * s, 0, math.sin(b) * 1.2 * s))
					* CFrame.Angles(0, -b, 0), C(250, 250, 244), M.SmoothPlastic)
		end
		part(m, BALL, Vector3.new(1.3 * s, 0.6 * s, 1.3 * s), CFrame.new(tip), C(246, 206, 74), M.SmoothPlastic)
	end
end)


----------------------------------------------------------------
-- 2 · Тропики
----------------------------------------------------------------


def("tropics_woven", "Плетёная горловина", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local BAM_A, BAM_B, LASH = C(206, 196, 128), C(184, 176, 112), C(122, 92, 56)
	for i, p in ipairs(ring(12, R * 1.00, r, 0.05)) do
		local h = r:NextNumber(6.0, 8.6) * s
		local cf = CFrame.new(p.x, 1.4 * s + h * 0.5, p.z) * CFrame.Angles(0, -p.a, 0) * CFrame.Angles(math.rad(-8), 0, 0)
		part(m, CYL, Vector3.new(h, 1.5 * s, 1.5 * s), cf * CFrame.Angles(0, 0, math.rad(90)),
			(i % 2 == 0) and BAM_A or BAM_B, M.Wood)
		-- узлы бамбука
		part(m, CYL, Vector3.new(0.5 * s, 1.8 * s, 1.8 * s), cf * CFrame.new(0, h * 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)), BAM_B, M.Wood)
	end
	-- лианная оплётка двумя кольцами
	for _, y in ipairs({ 3.4, 6.6 }) do
		local pts = {}
		for k = 0, 16 do
			local a = (k / 16) * math.pi * 2
			pts[k + 1] = Vector3.new(math.cos(a) * R * 1.08, (y + math.sin(a * 3) * 0.4) * s, math.sin(a) * R * 1.08)
		end
		Common.tube(m, pts, 0.7 * s, 0.7 * s, LASH, C(100, 76, 46), M.SmoothPlastic)
	end
end)

----------------------------------------------------------------
-- 3 · Джунгли
----------------------------------------------------------------
local MOSS_A, MOSS_B = C(94, 138, 66), C(72, 112, 52)


def("jungle_slab", "Разбитая плита майя", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local STONE_A, STONE_B = C(150, 152, 132), C(128, 132, 114)
	-- четыре четверти плиты, разошедшиеся крестом и завалившиеся внутрь
	local gap = R * 0.16
	for k = 0, 3 do
		local a = math.rad(45 + 90 * k)
		local d = R * 0.86
		local cf = CFrame.new(math.cos(a) * d, 2.4 * s, math.sin(a) * d)
			* CFrame.Angles(0, -a + math.pi / 2, 0)
			* CFrame.Angles(math.rad(r:NextNumber(9, 17)), 0, math.rad(r:NextNumber(-6, 6)))
		part(m, BLOCK, Vector3.new(R * 1.10, 1.8 * s, R * 1.10), cf, (k % 2 == 0) and STONE_A or STONE_B, M.Concrete)
		-- резьба: две канавки поперёк
		for j = -1, 1, 2 do
			part(m, BLOCK, Vector3.new(R * 0.86, 0.5 * s, 1.0 * s),
				cf * CFrame.new(0, 1.0 * s, j * R * 0.22), C(108, 112, 96), M.Concrete)
		end
		part(m, BLOCK, Vector3.new(1.0 * s, 0.5 * s, R * 0.62), cf * CFrame.new(R * 0.24, 1.0 * s, 0), C(108, 112, 96), M.Concrete)
	end
	-- мох в швах и по краю
	for i, p in ipairs(ring(10, R * 1.24, r, 0.2)) do
		local w = r:NextNumber(2.6, 4.4) * s
		part(m, BALL, Vector3.new(w, 1.0 * s, w * 0.8), CFrame.new(p.x, 1.6 * s, p.z), (i % 2 == 0) and MOSS_A or MOSS_B, M.Grass)
	end
	-- обломки, отколовшиеся от плиты
	for _, p in ipairs(ring(5, R * 1.48, r, 0.3)) do
		part(m, BLOCK, Vector3.new(r:NextNumber(2.4, 4.0) * s, 1.2 * s, r:NextNumber(2.0, 3.4) * s),
			CFrame.new(p.x, 1.1 * s, p.z) * CFrame.Angles(0, r:NextNumber(0, 3), 0), STONE_B, M.Concrete)
	end
end)


----------------------------------------------------------------
-- 4 · Океан
----------------------------------------------------------------
local CORAL_1, CORAL_2, CORAL_3 = C(240, 146, 150), C(244, 186, 118), C(178, 142, 216)



def("ocean_coral", "Кольцо кораллов", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local tones = { CORAL_1, CORAL_2, CORAL_3 }
	for i, p in ipairs(ring(9, R * 1.02, r, 0.10)) do
		local col = tones[(i % 3) + 1]
		local base = Vector3.new(p.x, 1.4 * s, p.z)
		-- ветвистый кустик: ствол и две отходящие ветки
		local top = base + Vector3.new(math.cos(p.a) * 1.2 * s, r:NextNumber(5.0, 7.4) * s, math.sin(p.a) * 1.2 * s)
		Common.tube(m, { base, base:Lerp(top, 0.55), top }, 2.0 * s, 0.9 * s, col, col:Lerp(C(255, 255, 255), 0.18), M.SmoothPlastic)
		for j = -1, 1, 2 do
			local br = top + Vector3.new(math.cos(p.a + j * 1.1) * 2.4 * s, 2.2 * s, math.sin(p.a + j * 1.1) * 2.4 * s)
			Common.tube(m, { base:Lerp(top, 0.6), br }, 1.1 * s, 0.5 * s, col, col, M.SmoothPlastic)
		end
	end
	-- актинии
	for k = 1, 2 do
		local a = r:NextNumber(0, 6.3)
		local x, z = math.cos(a) * R * 1.36, math.sin(a) * R * 1.36
		part(m, BALL, Vector3.new(3.4 * s, 2.2 * s, 3.4 * s), CFrame.new(x, 1.9 * s, z), C(206, 118, 176), M.SmoothPlastic)
		for j = 0, 8 do
			local b = (j / 9) * math.pi * 2
			part(m, BALL, Vector3.new(0.7 * s, 3.0 * s, 0.7 * s),
				CFrame.new(x + math.cos(b) * 1.4 * s, 3.6 * s, z + math.sin(b) * 1.4 * s) * CFrame.Angles(math.cos(b) * 0.5, 0, math.sin(b) * 0.5),
				C(236, 176, 210), M.SmoothPlastic)
		end
	end
	for k = 1, 5 do
		local b = part(m, BALL, Vector3.new(1.2 * s, 1.2 * s, 1.2 * s),
			CFrame.new(r:NextNumber(-R, R) * 0.6, (6 + k * 2.6) * s, r:NextNumber(-R, R) * 0.6), C(224, 244, 250), M.Glass)
		b.Transparency = 0.55
	end
end)

----------------------------------------------------------------
-- 5 · Сакура
----------------------------------------------------------------
local PETAL_A, PETAL_B = C(246, 198, 214), C(238, 172, 196)



def("sakura_tsukubai", "Треснувшая цукубаи", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local HEWN_A, HEWN_B = C(148, 148, 138), C(126, 128, 118)
	-- тёсаный обод: блоки с плоским верхом, подогнанные друг к другу
	for i, p in ipairs(ring(10, R * 1.06, r, 0.03)) do
		local h = (i == 3) and 2.2 * s or r:NextNumber(3.4, 4.6) * s
		part(m, BLOCK, Vector3.new(R * 0.62, h, R * 0.42),
			CFrame.new(p.x, 1.5 * s + h * 0.5, p.z) * CFrame.Angles(0, -p.a + math.pi / 2, 0),
			(i % 2 == 0) and HEWN_A or HEWN_B, M.Concrete)
	end
	-- скол на одном камне, через него «перелилось»
	part(m, BLOCK, Vector3.new(R * 0.30, 1.0 * s, R * 0.46),
		CFrame.new(math.cos(1.88) * R * 1.06, 2.6 * s, math.sin(1.88) * R * 1.06) * CFrame.Angles(math.rad(12), -1.88 + math.pi / 2, 0),
		C(104, 106, 98), M.Concrete)
	-- бамбуковый жёлоб над чашей
	local a0 = 4.2
	Common.tube(m, {
		Vector3.new(math.cos(a0) * R * 1.9, 9.0 * s, math.sin(a0) * R * 1.9),
		Vector3.new(math.cos(a0) * R * 1.1, 7.2 * s, math.sin(a0) * R * 1.1),
		Vector3.new(math.cos(a0) * R * 0.7, 6.4 * s, math.sin(a0) * R * 0.7),
	}, 1.8 * s, 1.5 * s, C(198, 190, 124), C(176, 170, 108), M.Wood)
	part(m, CYL, Vector3.new(9.0 * s, 2.0 * s, 2.0 * s),
		CFrame.new(math.cos(a0) * R * 2.0, 5.0 * s, math.sin(a0) * R * 2.0) * CFrame.Angles(0, 0, math.rad(90)),
		C(186, 178, 116), M.Wood)
	for k = 1, 8 do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(0.5, 0.9)
		Kit.petal(m, math.cos(a) * d, 1.1 * s, math.sin(a) * d,
			r:NextNumber(1.6, 2.4) * s, r:NextNumber(0, 6.3), 0, (k % 2 == 0) and PETAL_A or PETAL_B)
	end
end)

----------------------------------------------------------------
-- 6 · Грибы
----------------------------------------------------------------
local CAP_1, CAP_2, CAP_3 = C(206, 92, 108), C(150, 108, 196), C(224, 168, 96)
local MYC = C(238, 240, 226)

def("mushroom_ring", "Ведьмино кольцо", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local tones = { CAP_1, CAP_2, CAP_3 }
	for i, p in ipairs(ring(12, R * 1.06, r, 0.10)) do
		Kit.mushroom(m, p.x, p.z, r:NextNumber(4.0, 7.0) * s, r:NextNumber(1.8, 2.8) * s,
			C(232, 226, 208), tones[(i % 3) + 1], C(250, 246, 226))
	end
	-- мелочь второго круга
	for _, p in ipairs(ring(7, R * 1.44, r, 0.26)) do
		Kit.mushroom(m, p.x, p.z, r:NextNumber(2.0, 3.4) * s, r:NextNumber(1.0, 1.6) * s,
			C(226, 220, 202), tones[r:NextInteger(1, 3)], nil)
	end
	-- подушка грибницы по ободу
	for i, p in ipairs(ring(10, R * 1.00, r, 0.14)) do
		local w = r:NextNumber(3.4, 5.0) * s
		part(m, BALL, Vector3.new(w, 1.2 * s, w * 0.8), CFrame.new(p.x, 1.7 * s, p.z), MYC, M.SmoothPlastic)
	end
end)



----------------------------------------------------------------
-- 7 · Кристаллы
----------------------------------------------------------------
local GEM_1, GEM_2, GEM_3 = C(168, 194, 240), C(196, 168, 236), C(150, 220, 224)

def("crystal_geode", "Жеода", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local tones = { GEM_1, GEM_2, GEM_3 }
	-- крупные призмы растут из обода внутрь
	for i, p in ipairs(ring(6, R * 1.02, r, 0.08)) do
		Kit.prism(m, Vector3.new(p.x, 1.5 * s, p.z), r:NextNumber(6.0, 9.0) * s, r:NextNumber(2.4, 3.6) * s,
			math.rad(r:NextNumber(24, 40)), 0, -p.a + math.pi / 2, tones[(i % 3) + 1], M.Glass)
	end
	-- мелкие грани между ними
	for i, p in ipairs(ring(9, R * 1.16, r, 0.16)) do
		part(m, BLOCK, Vector3.new(r:NextNumber(1.6, 2.8) * s, r:NextNumber(3.0, 5.0) * s, r:NextNumber(1.6, 2.6) * s),
			CFrame.new(p.x, 2.6 * s, p.z) * CFrame.Angles(math.rad(r:NextNumber(-24, 24)), r:NextNumber(0, 3), math.rad(r:NextNumber(-24, 24))),
			tones[(i % 3) + 1], M.Glass)
	end
	-- корка вокруг: жеода снаружи невзрачный камень
	for i, p in ipairs(ring(11, R * 1.36, r, 0.12)) do
		local w = r:NextNumber(3.4, 5.2) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.6, 2.6) * s, w * 0.86),
			CFrame.new(p.x, 1.4 * s, p.z) * CFrame.Angles(0, r:NextNumber(0, 3), 0), C(146, 138, 128), M.Slate)
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == M.Glass then d.Transparency = 0.22; d.Reflectance = 0.28 end
	end
end)



----------------------------------------------------------------
-- 8 · Вулкан
----------------------------------------------------------------
local BASALT_A, BASALT_B = C(48, 46, 50), C(66, 62, 66)


def("volcano_columns", "Столбчатый колодец", function(m, c)
	local R, s, r = c.R, c.s, c.r
	for i, p in ipairs(ring(9, R * 1.04, r, 0.05)) do
		Kit.prism(m, Vector3.new(p.x, 1.4 * s, p.z), r:NextNumber(4.0, 9.0) * s, r:NextNumber(2.6, 3.6) * s,
			math.rad(r:NextNumber(-5, 5)), math.rad(r:NextNumber(-5, 5)), -p.a + math.pi / 2,
			(i % 2 == 0) and BASALT_A or BASALT_B, M.Basalt)
	end
	-- второй ряд пониже, чтобы колодец читался ступенями
	for i, p in ipairs(ring(11, R * 1.38, r, 0.07)) do
		Kit.prism(m, Vector3.new(p.x, 1.0 * s, p.z), r:NextNumber(2.0, 4.4) * s, r:NextNumber(2.2, 3.2) * s,
			0, 0, -p.a + math.pi / 2, (i % 2 == 0) and BASALT_B or BASALT_A, M.Basalt)
	end
end)


----------------------------------------------------------------
-- Порядок для стенда
----------------------------------------------------------------
Styles.list = {
	{ biome = "meadow",   ru = "1 · Луг",       ground = { C(126, 188, 88), M.Grass },  key = "meadow_mole" },
	{ biome = "tropics",  ru = "2 · Тропики",   ground = { C(232, 210, 164), M.Sand },  key = "tropics_woven" },
	{ biome = "jungle",   ru = "3 · Джунгли",   ground = { C(84, 124, 62), M.Grass },   key = "jungle_slab" },
	{ biome = "ocean",    ru = "4 · Океан",     ground = { C(214, 210, 190), M.Sand },  key = "ocean_coral" },
	{ biome = "sakura",   ru = "5 · Сакура",    ground = { C(224, 218, 202), M.Sand },  key = "sakura_tsukubai" },
	{ biome = "mushroom", ru = "6 · Грибы",     ground = { C(78, 66, 60), M.Ground },   key = "mushroom_ring" },
	{ biome = "crystal",  ru = "7 · Кристаллы", ground = { C(132, 132, 142), M.Slate }, key = "crystal_geode" },
	{ biome = "volcano",  ru = "8 · Вулкан",    ground = { C(62, 58, 60), M.Basalt },   key = "volcano_columns" }
}

return Styles
