--!nonstrict
-- НЕБО · слот 4 · Kite Vine · Uncommon. Мультяшный (Toon): лоза вьётся
-- по высокому шесту с перекладинами, листья-ромбы с прожилками, усики
-- завитками; с кончиков лозы на нитях улетают воздушные змеи — ромбы
-- с крестовиной и хвостом из бантиков; флажки на перекладине.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, BLOCK = T.BALL, T.BLOCK
local V3, rad = Vector3.new, math.rad

local LV, LV_L, LV_D = C(100, 190, 110), C(140, 220, 140), C(70, 150, 90)
local WOOD, WOOD_D = C(200, 160, 110), C(160, 120, 80)
local KITES = { { C(255, 120, 140), C(255, 200, 210) }, { C(120, 190, 255), C(200, 230, 255) }, { C(255, 210, 90), C(255, 240, 180) }, { C(180, 140, 255), C(220, 200, 255) } }

-- змей в раме f (лицом по +Z рамы, хвост вниз по −Y)
local function kite(m, f, s, cols)
	part(m, BLOCK, V3(4.4 * s, 4.4 * s, 0.4), f * CFrame.Angles(0, 0, rad(45)), cols[1])
	part(m, BLOCK, V3(2.2 * s, 2.2 * s, 0.5), f * CFrame.new(0, 0.6 * s, 0) * CFrame.Angles(0, 0, rad(45)), cols[2])
	part(m, BALL, V3(0.4, 6.4 * s, 0.6), f * CFrame.new(0, -0.2 * s, 0.3), WOOD_D)
	part(m, BALL, V3(6.2 * s, 0.4, 0.6), f * CFrame.new(0, 0.4 * s, 0.3), WOOD_D)
	part(m, BALL, V3(0.7 * s, 0.7 * s, 0.7 * s), f * CFrame.new(0, 0.4 * s, 0.4), T.WHITE)
	local last = f * CFrame.new(0, -3.2 * s, 0)
	for k = 1, many(5, 3) do
		local nxt = f * CFrame.new(math.sin(k * 1.3) * 1.4 * s, -3.2 * s - k * 2.2 * s, math.cos(k * 0.9) * 0.6 * s)
		T.cyl(m, last.Position, nxt.Position, 0.18, C(240, 240, 240), 0.2)
		for j = -1, 1, 2 do
			part(m, BALL, V3(1.2 * s, 0.5 * s, 0.7 * s), nxt * CFrame.Angles(0, 0, j * rad(35)) * CFrame.new(j * 0.6 * s, 0, 0), (k % 2 == 0) and cols[1] or cols[2])
		end
		last = nxt
	end
end

local function leaf(m, lf, s)
	part(m, BLOCK, V3(2.6 * s, 0.5, 2.6 * s), lf * CFrame.new(0, 0, -1.9 * s) * CFrame.Angles(0, rad(45), 0), LV)
	part(m, BALL, V3(0.3, 0.5, 3.4 * s), lf * CFrame.new(0, 0.3, -1.9 * s), LV_L)
	part(m, BALL, V3(1.6 * s, 0.4, 0.3), lf * CFrame.new(0, 0.3, -1.9 * s), LV_L)
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.MINT, K.MINT_D)
	-- шест с перекладинами и флажками
	local H = 30
	part(m, T.CYL, V3(H, 2.2, 2.2), CFrame.new(0, G + H / 2, 0) * CFrame.Angles(0, 0, rad(90)), WOOD)
	part(m, BALL, V3(4, 1.6, 4), CFrame.new(0, G + 0.6, 0), WOOD_D)
	part(m, BALL, V3(2.6, 2.6, 2.6), CFrame.new(0, G + H + 0.6, 0), WOOD_D)
	for i, y in ipairs({ 11, 19, 26 }) do
		local w = 16 - i * 2
		part(m, T.CYL, V3(w, 1.4, 1.4), CFrame.new(0, G + y, 0) * CFrame.Angles(0, i * 0.8, 0), WOOD)
		for s = -1, 1, 2 do
			local ef = CFrame.new(0, G + y, 0) * CFrame.Angles(0, i * 0.8, 0) * CFrame.new(s * w * 0.5, 0, 0)
			part(m, BALL, V3(1.8, 1.8, 1.8), ef, WOOD_D)
			part(m, BLOCK, V3(0.3, 2.0, 3.0), ef * CFrame.new(0, -1.4, 1.6) * CFrame.Angles(rad(-15), 0, 0), KITES[((i + s) % 4) + 1][1])
		end
	end
	-- лоза спиралью по шесту с листьями и усиками
	local prev = V3(2, G + 0.6, 0)
	for i = 1, many(20, 10) do
		local t = i / 20
		local a = t * math.pi * 5
		local nxt = V3(math.cos(a) * 1.8, G + 0.6 + t * (H - 2), math.sin(a) * 1.8)
		T.cyl(m, prev, nxt, 1.1, (i % 2 == 0) and LV or LV_D, 0.4)
		part(m, BALL, V3(1.3, 1.3, 1.3), CFrame.new(nxt), LV)
		local lf = CFrame.new(nxt) * CFrame.Angles(0, -a, 0) * CFrame.new(1.4, 0.3, 0) * CFrame.Angles(0, rad(-90), rad(-20))
		leaf(m, lf, 1.0 + (i % 3) * 0.2)
		if i % 4 == 0 then
			T.curl(m, CFrame.new(nxt) * CFrame.Angles(0, -a + 1.2, 0) * CFrame.new(1.2, 0.6, 0), 1.2, 1.5, 0.35, LV_L, 8)
		end
		prev = nxt
	end
	-- побеги с перекладин, на концах нити к змеям
	local kiteAt = { { 12, G + 34, 4, 1.2 }, { -11, G + 40, -3, 1.0 }, { 6, G + 44, -8, 0.9 }, { -7, G + 30, 8, 0.8 } }
	for i, o in ipairs(kiteAt) do
		local from = V3(math.cos(i * 1.6) * 1.8, G + 8 + i * 6, math.sin(i * 1.6) * 1.8)
		local tip = from + V3(o[1] * 0.35, 4, o[3] * 0.35)
		T.rope(m, { from, from + V3(o[1] * 0.15, 2.4, o[3] * 0.15), tip }, 1.0, 0.6, LV, LV_L)
		leaf(m, CFrame.new(tip) * CFrame.Angles(0, i, rad(-30)), 0.8)
		local kf = CFrame.new(o[1], o[2], o[3]) * CFrame.Angles(rad(-25), rad(i * 40), rad((i % 2) * 20 - 10))
		T.cyl(m, tip, (kf * CFrame.new(0, -1.6 * o[4], 0)).Position, 0.15, C(240, 240, 240), 0.2)
		kite(m, kf, o[4], KITES[(i % 4) + 1])
	end
	K.wind(m, V3(-12, G + 24, 2), 1.6, rad(10), 4)
	K.floor(m, G, 1.5, { wind = false })
	T.bee(m, V3(6, G + 14, 5), rad(20))
end

function M.seed(m)
	K.seedPad(m)
	-- семечко-змей: зерно в раме змея с крестовиной, хвост из бантиков,
	-- лист лозы и усик
	local kf = CFrame.new(0, 9.6, 0) * CFrame.Angles(rad(-20), rad(10), rad(6))
	kite(m, kf, 1.7, KITES[1])
	T.kernel(m, kf * CFrame.new(0, 0.6, 0.9), 3.6, 4.4, 2.2, C(150, 110, 70), C(190, 150, 100), C(110, 76, 48))
	T.cyl(m, V3(-3, 1, 1), (kf * CFrame.new(-1.4, -3.4, 0)).Position, 0.2, C(240, 240, 240), 0.2)
	T.cyl(m, V3(-4, 1, 1), V3(-2.4, 5, 0.4), 1.0, LV_D, 0.4)
	leaf(m, CFrame.new(-2.4, 5, 0.4) * CFrame.Angles(0, rad(150), rad(-25)), 1.4)
	T.curl(m, CFrame.new(-2.4, 5.4, 0.4) * CFrame.Angles(0, rad(40), 0), 1.2, 1.5, 0.35, LV_L, 8)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 1.5)
end

return M
