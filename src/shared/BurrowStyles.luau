--!nonstrict
-- Венцы норы по биомам. Базовая форма — диск почвы, жерло, трещины и белое
-- свечение — живёт в Burrow и одинакова везде: по ней игрок узнаёт нору
-- и её размер. Стиль отвечает только за венец и за то, что насыпано вокруг.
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
local TURF_A, TURF_B = C(108, 172, 76), C(84, 140, 60)
local ROOT = C(158, 130, 96)

def("meadow_turf", "Дерновая пробка", function(m, c)
	local R, s, r = c.R, c.s, c.r
	-- обод: комья земли с травой сверху, будто пласт вынули целиком
	for i, p in ipairs(ring(11, R * 1.0, r, 0.10)) do
		local w = r:NextNumber(4.2, 6.4) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(2.0, 3.0) * s, w * 0.78),
			CFrame.new(p.x, 1.9 * s, p.z) * CFrame.Angles(0, -p.a, 0), c.soil, M.Ground)
		part(m, BALL, Vector3.new(w * 0.92, 1.1 * s, w * 0.72),
			CFrame.new(p.x, 3.1 * s, p.z) * CFrame.Angles(0, -p.a, 0), (i % 2 == 0) and TURF_A or TURF_B, M.Grass)
	end
	-- корешки, свисающие с внутренней кромки в жерло
	for _, p in ipairs(ring(8, R * 0.80, r, 0.22)) do
		Common.tube(m, {
			Vector3.new(p.x, 2.4 * s, p.z),
			Vector3.new(p.x * 0.82, 0.9 * s, p.z * 0.82),
			Vector3.new(p.x * 0.70, -0.4 * s, p.z * 0.70),
		}, 0.9 * s, 0.35 * s, ROOT, c.dark, M.SmoothPlastic)
	end
	-- отваленная крышка дёрна: пласт стоит на ребре, привалившись к ободу
	local a0 = r:NextNumber(0, 6.3)
	local lid = CFrame.new(math.cos(a0) * R * 1.44, 3.4 * s, math.sin(a0) * R * 1.44)
		* CFrame.Angles(0, -a0, 0) * CFrame.Angles(0, 0, math.rad(54))
	part(m, CYL, Vector3.new(2.2 * s, R * 1.30, R * 1.30), lid, c.soil, M.Ground)
	part(m, CYL, Vector3.new(0.8 * s, R * 1.26, R * 1.26), lid * CFrame.new(1.4 * s, 0, 0), TURF_A, M.Grass)
	for _ = 1, 5 do
		Kit.blade(m, math.cos(a0) * R * 1.44 + r:NextNumber(-2, 2) * s, math.sin(a0) * R * 1.44 + r:NextNumber(-2, 2) * s,
			r:NextNumber(3.0, 5.0) * s, r:NextNumber(0.7, 1.0) * s, r:NextNumber(0.3, 0.7), r:NextNumber(0, 6.3))
	end
end)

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

def("meadow_stones", "Каменное кольцо", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local ST = { C(158, 158, 150), C(140, 142, 136), C(172, 170, 160), C(126, 130, 124) }
	for i, p in ipairs(ring(9, R * 1.02, r, 0.09)) do
		local w = r:NextNumber(5.6, 8.4) * s
		local h = w * r:NextNumber(0.52, 0.78)
		part(m, BALL, Vector3.new(w, h, w * r:NextNumber(0.8, 1.05)),
			CFrame.new(p.x, 1.5 * s + h * 0.28, p.z) * CFrame.Angles(r:NextNumber(-0.12, 0.12), r:NextNumber(0, 3), r:NextNumber(-0.12, 0.12)),
			ST[(i % 4) + 1], M.Slate)
		-- мох на верхушке через один
		if i % 2 == 0 then
			part(m, BALL, Vector3.new(w * 0.72, h * 0.30, w * 0.60),
				CFrame.new(p.x, 1.5 * s + h * 0.66, p.z), C(104, 148, 78), M.Grass)
		end
	end
	for _, p in ipairs(ring(6, R * 1.36, r, 0.26)) do
		Kit.stone(m, p.x, p.z, 1.0 * s, r:NextNumber(2.4, 4.0) * s, r:NextNumber(1.0, 1.8) * s, r:NextNumber(0, 3), ST[r:NextInteger(1, 4)])
	end
	for _, p in ipairs(ring(7, R * 1.16, r, 0.30)) do
		for _ = 1, 2 do
			Kit.blade(m, p.x + r:NextNumber(-1.6, 1.6) * s, p.z + r:NextNumber(-1.6, 1.6) * s,
				r:NextNumber(3.4, 5.6) * s, r:NextNumber(0.7, 1.0) * s, r:NextNumber(0.25, 0.6), p.a + r:NextNumber(-0.8, 0.8))
		end
	end
end)

----------------------------------------------------------------
-- 2 · Тропики
----------------------------------------------------------------
local SAND_A, SAND_B = C(236, 216, 172), C(214, 190, 146)
local SHELL = C(246, 236, 218)

def("tropics_funnel", "Песчаная воронка", function(m, c)
	local R, s, r = c.R, c.s, c.r
	-- вал осыпающегося песка: гряды, а не осколки
	for i, p in ipairs(ring(14, R * 1.04, r, 0.08)) do
		local w = r:NextNumber(5.0, 7.2) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.8, 2.8) * s, w * 0.62),
			CFrame.new(p.x, 1.8 * s, p.z) * CFrame.Angles(0, -p.a, 0),
			(i % 2 == 0) and SAND_A or SAND_B, M.Sand)
	end
	-- струйки песка, стекающие внутрь
	for _, p in ipairs(ring(8, R * 0.82, r, 0.22)) do
		part(m, BALL, Vector3.new(1.4 * s, 0.7 * s, R * 0.44),
			CFrame.new(p.x * 0.94, 1.1 * s, p.z * 0.94) * CFrame.Angles(0, -p.a, math.rad(-14)), SAND_B, M.Sand)
	end
	-- ракушки и обломки коралла по краю
	for _, p in ipairs(ring(6, R * 1.28, r, 0.30)) do
		local w = r:NextNumber(2.2, 3.6) * s
		part(m, BALL, Vector3.new(w, w * 0.26, w * 0.8),
			CFrame.new(p.x, 1.1 * s, p.z) * CFrame.Angles(r:NextNumber(-0.3, 0.3), r:NextNumber(0, 3), 0), SHELL, M.SmoothPlastic)
	end
	for k = 1, 3 do
		local a = r:NextNumber(0, 6.3)
		local x, z = math.cos(a) * R * 1.42, math.sin(a) * R * 1.42
		Common.tube(m, { Vector3.new(x, 0.9 * s, z), Vector3.new(x + 1.6 * s, 3.0 * s, z + 1.0 * s), Vector3.new(x + 2.6 * s, 4.4 * s, z - 0.8 * s) },
			1.1 * s, 0.5 * s, C(240, 168, 152), C(228, 144, 132), M.SmoothPlastic)
	end
end)

def("tropics_coconut", "Кокосовая скорлупа", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local HUSK_O, HUSK_I = C(86, 58, 36), C(226, 214, 190)
	for i, p in ipairs(ring(8, R * 1.00, r, 0.08)) do
		local w = r:NextNumber(5.4, 7.0) * s
		local cf = CFrame.new(p.x, 2.2 * s, p.z) * CFrame.Angles(0, -p.a, 0) * CFrame.Angles(math.rad(r:NextNumber(24, 46)), 0, 0)
		part(m, BALL, Vector3.new(w, w * 0.62, w * 0.92), cf, HUSK_O, M.Wood)
		part(m, BALL, Vector3.new(w * 0.76, w * 0.44, w * 0.70), cf * CFrame.new(0, 0.7 * s, 0), HUSK_I, M.SmoothPlastic)
	end
	-- сухие листья пальмы, брошенные вокруг
	for k = 1, 3 do
		local a = r:NextNumber(0, 6.3)
		local o = Vector3.new(math.cos(a) * R * 1.15, 1.2 * s, math.sin(a) * R * 1.15)
		local pts = Common.arc(o, a, R * 1.5, 0.9 * s, 1.2 * s, 5, 0.25)
		Common.tube(m, pts, 0.8 * s, 0.3 * s, C(168, 138, 88), C(148, 120, 76), M.SmoothPlastic)
		Kit.frondlets(m, pts, a, R * 0.40, 1.5 * s, C(186, 158, 102), C(160, 132, 84), M.SmoothPlastic)
	end
end)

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
local BARK = C(96, 74, 52)

def("jungle_roots", "Провал в корнях", function(m, c)
	local R, s, r = c.R, c.s, c.r
	-- корни перекидываются через нору снаружи внутрь и ныряют в жерло
	for _, p in ipairs(ring(7, R * 1.46, r, 0.14)) do
		local inx, inz = p.x * 0.44, p.z * 0.44
		Common.tube(m, {
			Vector3.new(p.x, 0.9 * s, p.z),
			Vector3.new(p.x * 0.80, 4.6 * s, p.z * 0.80),
			Vector3.new(p.x * 0.60, 3.6 * s, p.z * 0.60),
			Vector3.new(inx, 0.4 * s, inz),
		}, 2.0 * s, 0.7 * s, BARK, C(78, 60, 42), M.Wood)
	end
	-- мох по ободу
	for i, p in ipairs(ring(12, R * 1.08, r, 0.16)) do
		local w = r:NextNumber(3.6, 5.6) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.2, 2.0) * s, w * 0.8),
			CFrame.new(p.x, 1.8 * s, p.z) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			(i % 2 == 0) and MOSS_A or MOSS_B, M.Grass)
	end
	-- редкие листья, пробившиеся между корней
	for _, p in ipairs(ring(4, R * 1.24, r, 0.4)) do
		local pts = Common.arc(Vector3.new(p.x, 1.6 * s, p.z), p.a, R * 0.72, 2.4 * s, 1.6 * s, 4, 0.2)
		Kit.leaf(m, pts, R * 0.26, MOSS_A, MOSS_B, M.SmoothPlastic)
	end
end)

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

def("jungle_pitcher", "Горловина непентеса", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local FLESH_A, FLESH_B = C(196, 92, 74), C(150, 160, 74)
	-- мясистый воротник вокруг жерла
	for i, p in ipairs(ring(14, R * 0.98, r, 0.05)) do
		local w = r:NextNumber(4.0, 5.2) * s
		local cf = CFrame.new(p.x, 2.2 * s, p.z) * CFrame.Angles(0, -p.a, 0) * CFrame.Angles(math.rad(28), 0, 0)
		part(m, BALL, Vector3.new(w, w * 0.56, w * 1.15), cf, (i % 2 == 0) and FLESH_A or FLESH_B, M.SmoothPlastic)
		-- рёбра воротника
		part(m, BALL, Vector3.new(w * 0.22, w * 0.30, w * 1.05), cf * CFrame.new(0, 0.5 * s, 0), C(122, 44, 40), M.SmoothPlastic)
	end
	-- капли на внутренней кромке
	for _, p in ipairs(ring(9, R * 0.74, r, 0.2)) do
		local d = part(m, BALL, Vector3.new(1.2 * s, 1.8 * s, 1.2 * s), CFrame.new(p.x, 1.2 * s, p.z), C(226, 244, 236), M.Glass)
		d.Transparency = 0.35
	end
	-- усики, уходящие в сторону
	for k = 1, 2 do
		local a = r:NextNumber(0, 6.3)
		local pts = {}
		for j = 0, 12 do
			local t = j / 12
			local ang = a + t * 5.0
			local rad = R * (1.2 + t * 0.5)
			pts[j + 1] = Vector3.new(math.cos(ang) * rad, (1.4 + math.sin(t * 6) * 1.4 + t * 2.0) * s, math.sin(ang) * rad)
		end
		Common.tube(m, pts, 1.0 * s, 0.4 * s, FLESH_B, C(126, 138, 62), M.SmoothPlastic)
	end
end)

----------------------------------------------------------------
-- 4 · Океан
----------------------------------------------------------------
local SEA_SAND_A, SEA_SAND_B = C(226, 220, 198), C(202, 200, 182)
local CORAL_1, CORAL_2, CORAL_3 = C(240, 146, 150), C(244, 186, 118), C(178, 142, 216)

def("ocean_funnel", "Воронка в песке", function(m, c)
	local R, s, r = c.R, c.s, c.r
	for i, p in ipairs(ring(13, R * 1.04, r, 0.08)) do
		local w = r:NextNumber(5.0, 7.0) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.6, 2.6) * s, w * 0.60),
			CFrame.new(p.x, 1.8 * s, p.z) * CFrame.Angles(0, -p.a, 0),
			(i % 2 == 0) and SEA_SAND_A or SEA_SAND_B, M.Sand)
	end
	-- створки-веера по краю
	for _, p in ipairs(ring(5, R * 1.22, r, 0.28)) do
		local w = r:NextNumber(3.2, 4.6) * s
		local cf = CFrame.new(p.x, 1.2 * s, p.z) * CFrame.Angles(0, -p.a, 0) * CFrame.Angles(math.rad(r:NextNumber(-16, 16)), 0, 0)
		part(m, BALL, Vector3.new(w, w * 0.22, w * 0.86), cf, C(248, 238, 224), M.SmoothPlastic)
		for j = -2, 2 do
			part(m, BALL, Vector3.new(w * 0.10, w * 0.12, w * 0.78), cf * CFrame.new(j * w * 0.16, w * 0.10, 0), C(228, 210, 196), M.SmoothPlastic)
		end
	end
	-- морская звезда
	local a0 = r:NextNumber(0, 6.3)
	local sx, sz = math.cos(a0) * R * 1.44, math.sin(a0) * R * 1.44
	part(m, BALL, Vector3.new(2.2 * s, 0.7 * s, 2.2 * s), CFrame.new(sx, 1.1 * s, sz), C(244, 152, 96), M.SmoothPlastic)
	for j = 0, 4 do
		local b = a0 + (j / 5) * math.pi * 2
		part(m, BALL, Vector3.new(3.4 * s, 0.55 * s, 1.5 * s),
			CFrame.new(sx + math.cos(b) * 2.0 * s, 1.1 * s, sz + math.sin(b) * 2.0 * s) * CFrame.Angles(0, -b, 0),
			C(240, 136, 84), M.SmoothPlastic)
	end
	-- обломки коралла
	for _, p in ipairs(ring(4, R * 1.56, r, 0.4)) do
		Common.tube(m, { Vector3.new(p.x, 0.9 * s, p.z), Vector3.new(p.x + 1.2 * s, 3.4 * s, p.z + 0.8 * s) },
			1.2 * s, 0.6 * s, CORAL_1, CORAL_2, M.SmoothPlastic)
	end
end)

def("ocean_clam", "Приоткрытая тридакна", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local SH_A, SH_B = C(238, 232, 214), C(212, 204, 186)
	local MANTLE = C(96, 172, 196)
	local a0 = r:NextNumber(0, 6.3)
	-- нижняя створка лежит, верхняя приоткрыта на петле
	for side = 0, 1 do
		local tilt = side == 0 and math.rad(-6) or math.rad(30)
		local lift = side == 0 and 1.6 or 3.4
		local cf = CFrame.new(0, lift * s, 0) * CFrame.Angles(0, -a0, 0) * CFrame.Angles(tilt, 0, 0)
		part(m, BALL, Vector3.new(R * 2.10, R * 0.44, R * 1.70), cf, side == 0 and SH_B or SH_A, M.SmoothPlastic)
		-- рёбра створки
		for j = -2, 2 do
			part(m, BALL, Vector3.new(R * 0.16, R * 0.20, R * 1.62),
				cf * CFrame.new(j * R * 0.34, R * 0.16 * (side == 0 and -1 or 1), 0), side == 0 and SH_A or SH_B, M.SmoothPlastic)
		end
	end
	-- мантия волной по кромке щели
	for k = 0, 10 do
		local t = (k / 10 - 0.5) * 2
		part(m, BALL, Vector3.new(R * 0.20, R * 0.14, R * 0.24),
			CFrame.new(0, (2.4 + math.sin(k * 1.7) * 0.5) * s, 0) * CFrame.Angles(0, -a0, 0)
				* CFrame.new(t * R * 0.90, 0, R * 0.72), MANTLE, M.SmoothPlastic)
	end
	-- пузырьки
	for k = 1, 5 do
		local b = part(m, BALL, Vector3.new(r:NextNumber(0.8, 1.6) * s, r:NextNumber(0.8, 1.6) * s, r:NextNumber(0.8, 1.6) * s),
			CFrame.new(r:NextNumber(-R * 0.5, R * 0.5), (5 + k * 2.4) * s, r:NextNumber(-R * 0.5, R * 0.5)), C(224, 244, 250), M.Glass)
		b.Transparency = 0.5
	end
end)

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
local ZEN_A, ZEN_B = C(232, 226, 210), C(214, 206, 188)
local PETAL_A, PETAL_B = C(246, 198, 214), C(238, 172, 196)

def("sakura_rake", "Разрыв в граблях", function(m, c)
	local R, s, r = c.R, c.s, c.r
	-- расчёсанный песок расходится кольцами: стопка дисков, а не сотня блоков
	for k = 4, 1, -1 do
		local rad = R * (1.15 + k * 0.30)
		part(m, CYL, Vector3.new(0.5 * s, rad * 2, rad * 2),
			CFrame.new(0, (0.9 + (5 - k) * 0.16) * s, 0) * CFrame.Angles(0, 0, math.rad(90)),
			(k % 2 == 0) and ZEN_A or ZEN_B, M.Sand)
	end
	-- невысокий вал у самой кромки
	for i, p in ipairs(ring(14, R * 1.02, r, 0.07)) do
		local w = r:NextNumber(4.4, 6.0) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.6, 2.4) * s, w * 0.58),
			CFrame.new(p.x, 2.1 * s, p.z) * CFrame.Angles(0, -p.a, 0), (i % 2 == 0) and ZEN_A or ZEN_B, M.Sand)
	end
	-- лепестки: часть нанесло в жерло
	for k = 1, 16 do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(0.55, 2.0)
		Kit.petal(m, math.cos(a) * d, (d < R * 0.9 and 1.0 or 2.5) * s, math.sin(a) * d,
			r:NextNumber(1.6, 2.6) * s, r:NextNumber(0, 6.3), r:NextNumber(-0.25, 0.25),
			(k % 2 == 0) and PETAL_A or PETAL_B)
	end
end)

def("sakura_stones", "Четыре камня", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local ST = { C(146, 148, 140), C(124, 128, 120), C(162, 160, 150), C(134, 136, 126) }
	for k = 0, 3 do
		local a = math.rad(38 + 90 * k) + r:NextNumber(-0.12, 0.12)
		local d = R * r:NextNumber(1.12, 1.30)
		local w = R * r:NextNumber(0.62, 0.92)
		part(m, BALL, Vector3.new(w, w * r:NextNumber(0.34, 0.50), w * r:NextNumber(0.72, 0.98)),
			CFrame.new(math.cos(a) * d, 1.8 * s, math.sin(a) * d)
				* CFrame.Angles(r:NextNumber(-0.10, 0.10), -a, r:NextNumber(-0.10, 0.10)), ST[k + 1], M.Slate)
	end
	part(m, BALL, Vector3.new(R * 0.34, R * 0.10, R * 0.30),
		CFrame.new(math.cos(0.66) * R * 1.20, 2.8 * s, math.sin(0.66) * R * 1.20), C(112, 152, 88), M.Grass)
	-- низкий песчаный вал по кромке
	for i, p in ipairs(ring(12, R * 1.00, r, 0.08)) do
		local w = r:NextNumber(4.0, 5.6) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.4, 2.2) * s, w * 0.56),
			CFrame.new(p.x, 2.0 * s, p.z) * CFrame.Angles(0, -p.a, 0), (i % 2 == 0) and ZEN_A or ZEN_B, M.Sand)
	end
	for k = 1, 12 do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(0.6, 1.5)
		Kit.petal(m, math.cos(a) * d, (d < R * 0.9 and 1.0 or 2.6) * s, math.sin(a) * d,
			r:NextNumber(1.6, 2.6) * s, r:NextNumber(0, 6.3), r:NextNumber(-0.2, 0.2),
			(k % 2 == 0) and PETAL_A or PETAL_B)
	end
end)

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

def("mushroom_mycelium", "Прорванная грибница", function(m, c)
	local R, s, r = c.R, c.s, c.r
	-- тяжи мицелия разбегаются от кромки и ветвятся
	for _, p in ipairs(ring(11, R * 0.98, r, 0.14)) do
		local pts, n = {}, 5
		for j = 0, n do
			local t = j / n
			local ang = p.a + math.sin(t * 4 + p.a) * 0.34
			local rad = R * (1.0 + t * 1.05)
			pts[j + 1] = Vector3.new(math.cos(ang) * rad, (1.5 - t * 0.5) * s, math.sin(ang) * rad)
		end
		local t = Common.tube(m, pts, 1.3 * s, 0.35 * s, MYC, C(222, 226, 210), M.Neon)
		-- ответвление
		local br = pts[3]
		Common.tube(m, { br, br + Vector3.new(math.cos(p.a + 1.0) * R * 0.42, -0.2 * s, math.sin(p.a + 1.0) * R * 0.42) },
			0.7 * s, 0.3 * s, MYC, MYC, M.Neon)
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == M.Neon then d.Transparency = 0.22 end
	end
	-- фетровая подушка по ободу
	for i, p in ipairs(ring(13, R * 1.02, r, 0.10)) do
		local w = r:NextNumber(3.8, 5.4) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(1.6, 2.6) * s, w * 0.82),
			CFrame.new(p.x, 2.0 * s, p.z), (i % 2 == 0) and MYC or C(214, 216, 200), M.SmoothPlastic)
	end
	for _, p in ipairs(ring(4, R * 1.30, r, 0.3)) do
		Kit.mushroom(m, p.x, p.z, r:NextNumber(2.4, 3.8) * s, r:NextNumber(1.2, 1.8) * s, C(232, 228, 212), CAP_2, nil)
	end
end)

def("mushroom_puffball", "Лопнувший дождевик", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local HUSK_A, HUSK_B = C(214, 202, 176), C(184, 172, 146)
	-- рваная кожура: лоскуты, отогнутые наружу
	for i, p in ipairs(ring(9, R * 1.00, r, 0.08)) do
		local w = r:NextNumber(4.8, 6.8) * s
		local h = r:NextNumber(5.0, 7.6) * s
		local base = CFrame.new(p.x, 1.6 * s, p.z) * CFrame.Angles(0, -p.a, 0) * CFrame.Angles(math.rad(r:NextNumber(-38, -18)), 0, 0)
		part(m, BLOCK, Vector3.new(w, h, 1.0 * s), base * CFrame.new(0, h * 0.5, 0), (i % 2 == 0) and HUSK_A or HUSK_B, M.Fabric)
		-- рваный кончик лоскута
		part(m, BLOCK, Vector3.new(w * 0.52, h * 0.42, 0.8 * s),
			base * CFrame.new(w * 0.18, h * 1.06, 0) * CFrame.Angles(math.rad(-16), 0, math.rad(r:NextNumber(-18, 18))), HUSK_B, M.Fabric)
	end
	-- облачко спор
	for k = 1, 16 do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(0.3, 1.5)
		local sp = part(m, BALL, Vector3.new(r:NextNumber(0.7, 1.6) * s, r:NextNumber(0.7, 1.6) * s, r:NextNumber(0.7, 1.6) * s),
			CFrame.new(math.cos(a) * d, r:NextNumber(6, 20) * s, math.sin(a) * d), C(226, 220, 200), M.SmoothPlastic)
		sp.Transparency = r:NextNumber(0.35, 0.7)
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

def("crystal_mirror", "Разбитое зеркало", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local OBS_A, OBS_B = C(46, 44, 58), C(70, 66, 88)
	for i, p in ipairs(ring(11, R * 1.02, r, 0.09)) do
		local w = r:NextNumber(4.6, 7.2) * s
		local pl = part(m, BLOCK, Vector3.new(w, r:NextNumber(4.0, 7.0) * s, 0.9 * s),
			CFrame.new(p.x, 3.2 * s, p.z) * CFrame.Angles(0, -p.a + math.pi / 2, 0)
				* CFrame.Angles(math.rad(r:NextNumber(-34, -12)), 0, math.rad(r:NextNumber(-14, 14))),
			(i % 2 == 0) and OBS_A or OBS_B, M.Glass)
		pl.Reflectance = 0.55
	end
	-- крошка обсидиана вокруг
	for _, p in ipairs(ring(12, R * 1.34, r, 0.22)) do
		local ch = part(m, BLOCK, Vector3.new(r:NextNumber(1.0, 2.4) * s, r:NextNumber(0.6, 1.6) * s, r:NextNumber(1.0, 2.0) * s),
			CFrame.new(p.x, 1.1 * s, p.z) * CFrame.Angles(r:NextNumber(-0.4, 0.4), r:NextNumber(0, 3), r:NextNumber(-0.4, 0.4)),
			OBS_A, M.Glass)
		ch.Reflectance = 0.45
	end
end)

def("crystal_ice", "Промоина во льду", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local ICE_A, ICE_B = C(206, 232, 244), C(178, 214, 234)
	for i, p in ipairs(ring(10, R * 1.00, r, 0.07)) do
		local w = r:NextNumber(4.8, 7.0) * s
		local pl = part(m, BLOCK, Vector3.new(w, r:NextNumber(5.0, 8.0) * s, 1.4 * s),
			CFrame.new(p.x, 3.6 * s, p.z) * CFrame.Angles(0, -p.a + math.pi / 2, 0)
				* CFrame.Angles(math.rad(r:NextNumber(-32, -14)), 0, math.rad(r:NextNumber(-12, 12))),
			(i % 2 == 0) and ICE_A or ICE_B, M.Glass)
		pl.Transparency = r:NextNumber(0.42, 0.62)
		pl.Reflectance = 0.12
	end
	-- иней у подножия
	for i, p in ipairs(ring(13, R * 1.24, r, 0.16)) do
		local w = r:NextNumber(2.8, 4.6) * s
		local f = part(m, BALL, Vector3.new(w, r:NextNumber(0.8, 1.6) * s, w * 0.8),
			CFrame.new(p.x, 1.4 * s, p.z), C(228, 242, 248), M.Glass)
		f.Transparency = 0.3
	end
end)

----------------------------------------------------------------
-- 8 · Вулкан
----------------------------------------------------------------
local BASALT_A, BASALT_B = C(48, 46, 50), C(66, 62, 66)
local EMBER = C(226, 108, 44)

def("volcano_crust", "Корка над жерлом", function(m, c)
	local R, s, r = c.R, c.s, c.r
	-- плиты корки лежат внахлёст, между ними тлеющие швы
	for i, p in ipairs(ring(10, R * 1.04, r, 0.06)) do
		local w = r:NextNumber(6.0, 8.4) * s
		local cf = CFrame.new(p.x, 2.0 * s, p.z) * CFrame.Angles(0, -p.a + math.pi / 2, 0)
			* CFrame.Angles(math.rad(r:NextNumber(8, 20)), 0, math.rad(r:NextNumber(-8, 8)))
		part(m, BLOCK, Vector3.new(w, 1.6 * s, R * 0.62), cf, (i % 2 == 0) and BASALT_A or BASALT_B, M.Basalt)
		-- шов под краем плиты
		local sm = part(m, BLOCK, Vector3.new(w * 0.9, 0.6 * s, 0.7 * s), cf * CFrame.new(0, -0.9 * s, R * 0.30), EMBER, M.Neon)
		sm.Transparency = 0.25
	end
	-- пепел вокруг
	for i, p in ipairs(ring(12, R * 1.36, r, 0.18)) do
		local w = r:NextNumber(3.0, 5.0) * s
		part(m, BALL, Vector3.new(w, r:NextNumber(0.8, 1.6) * s, w * 0.82),
			CFrame.new(p.x, 1.1 * s, p.z), (i % 2 == 0) and C(96, 92, 94) or C(78, 74, 78), M.Sand)
	end
end)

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

def("volcano_flow", "Застывший потёк", function(m, c)
	local R, s, r = c.R, c.s, c.r
	local LAVA_A, LAVA_B = C(58, 44, 40), C(84, 62, 52)
	-- натёкшие доли лавы, оплывшие через обод
	for i, p in ipairs(ring(9, R * 1.02, r, 0.08)) do
		local w = r:NextNumber(5.4, 7.6) * s
		local cf = CFrame.new(p.x, 2.2 * s, p.z) * CFrame.Angles(0, -p.a, 0)
		part(m, BALL, Vector3.new(w, r:NextNumber(3.0, 4.6) * s, w * 1.1), cf, (i % 2 == 0) and LAVA_A or LAVA_B, M.Basalt)
		-- язык, стекающий наружу
		part(m, BALL, Vector3.new(w * 0.62, r:NextNumber(1.6, 2.6) * s, w * 1.2),
			cf * CFrame.new(0, -1.0 * s, R * 0.34), LAVA_B, M.Basalt)
		local seam = part(m, BALL, Vector3.new(w * 0.34, 0.5 * s, w * 0.9), cf * CFrame.new(0, 1.4 * s, 0), EMBER, M.Neon)
		seam.Transparency = 0.4
	end
	-- шлаковая крошка
	for _, p in ipairs(ring(12, R * 1.42, r, 0.22)) do
		part(m, BLOCK, Vector3.new(r:NextNumber(1.2, 2.6) * s, r:NextNumber(0.8, 1.8) * s, r:NextNumber(1.2, 2.4) * s),
			CFrame.new(p.x, 1.1 * s, p.z) * CFrame.Angles(r:NextNumber(-0.4, 0.4), r:NextNumber(0, 3), r:NextNumber(-0.4, 0.4)),
			C(62, 58, 60), M.Slate)
	end
end)

----------------------------------------------------------------
-- Порядок для стенда
----------------------------------------------------------------
Styles.list = {
	{ biome = "meadow",   ru = "1 · Луг",        ground = { C(126, 188, 88), M.Grass },
	  keys = { "meadow_turf", "meadow_mole", "meadow_stones" } },
	{ biome = "tropics",  ru = "2 · Тропики",    ground = { C(232, 210, 164), M.Sand },
	  keys = { "tropics_funnel", "tropics_coconut", "tropics_woven" } },
	{ biome = "jungle",   ru = "3 · Джунгли",    ground = { C(84, 124, 62), M.Grass },
	  keys = { "jungle_roots", "jungle_slab", "jungle_pitcher" } },
	{ biome = "ocean",    ru = "4 · Океан",      ground = { C(214, 210, 190), M.Sand },
	  keys = { "ocean_funnel", "ocean_clam", "ocean_coral" } },
	{ biome = "sakura",   ru = "5 · Сакура",     ground = { C(224, 218, 202), M.Sand },
	  keys = { "sakura_rake", "sakura_stones", "sakura_tsukubai" } },
	{ biome = "mushroom", ru = "6 · Грибы",      ground = { C(78, 66, 60), M.Ground },
	  keys = { "mushroom_ring", "mushroom_mycelium", "mushroom_puffball" } },
	{ biome = "crystal",  ru = "7 · Кристаллы",  ground = { C(132, 132, 142), M.Slate },
	  keys = { "crystal_geode", "crystal_mirror", "crystal_ice" } },
	{ biome = "volcano",  ru = "8 · Вулкан",     ground = { C(62, 58, 60), M.Basalt },
	  keys = { "volcano_crust", "volcano_columns", "volcano_flow" } },
}

return Styles
