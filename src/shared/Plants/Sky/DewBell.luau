--!nonstrict
-- НЕБО · слот 1 · Dew Bell · Common. Мультяшный (22 сентября 2026, Toon):
-- куст колокольчиков — дуги стеблей с лазурными колокольцами, в каждом
-- язычок-росинка светится, листья-сердечки с прожилкой, крупные капли
-- росы на листьях, облачка и мятная трава у подножия.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local BL, BL_L, BL_D = C(120, 200, 255), C(180, 230, 255), C(80, 150, 225)
local LV, LV_L = C(100, 190, 120), C(140, 220, 150)

-- колокольчик в раме f (+Y — вверх к стеблю, раструб вниз)
local function bell(m, f, s)
	part(m, BALL, V3(3.6 * s, 4.4 * s, 3.6 * s), f, BL)
	part(m, BALL, V3(4.2 * s, 1.6 * s, 4.2 * s), f * CFrame.new(0, -1.8 * s, 0), BL_D)
	for k = 1, 5 do
		local a = k * 1.26
		part(m, BALL, V3(1.4 * s, 1.2 * s, 1.0 * s), f * CFrame.new(math.cos(a) * 1.9 * s, -2.2 * s, math.sin(a) * 1.9 * s) * CFrame.Angles(0, -a, rad(-20)), BL_L)
		part(m, BALL, V3(0.3 * s, 3.4 * s, 0.4 * s), f * CFrame.new(math.cos(a) * 1.7 * s, -0.2 * s, math.sin(a) * 1.7 * s), BL_D)
	end
	part(m, BALL, V3(1.2 * s, 0.7 * s, 1.0 * s), f * CFrame.new(-0.9 * s, 1.2 * s, -0.8 * s), BL_L)
	part(m, BALL, V3(1.4 * s, 1.6 * s, 1.4 * s), f * CFrame.new(0, 2.4 * s, 0), LV)
	local cl = part(m, BALL, V3(1.0 * s, 1.4 * s, 1.0 * s), f * CFrame.new(0, -2.4 * s, 0), C(220, 245, 255), NEON)
	cl.Transparency = 0.2
end

-- лист-сердечко с прожилкой
local function heart(m, lf, s)
	for k = -1, 1, 2 do
		part(m, BALL, V3(2.2 * s, 0.6, 2.6 * s), lf * CFrame.new(k * 0.9 * s, 0, -1.2 * s), LV)
	end
	part(m, BALL, V3(2.4 * s, 0.6, 3.6 * s), lf * CFrame.new(0, 0, -2.4 * s), LV)
	part(m, BALL, V3(0.3, 0.5, 3.6 * s), lf * CFrame.new(0, 0.3, -2.4 * s), LV_L)
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.MINT, K.MINT_D)
	part(m, BALL, V3(10, 4, 10), CFrame.new(0, G + 1.4, 0), LV)
	T.rosette(m, V3(0, G + 1, 0), 8, 8, 3.4, LV, LV_L, rad(-20), 0.3, true)
	local n = many(9, 5)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.2
		local d = V3(math.cos(a), 0, math.sin(a))
		local h = 16 + (i % 3) * 4
		local pts = { V3(0, G + 2, 0), d * 1.2 + V3(0, G + h * 0.35, 0), d * 3 + V3(0, G + h * 0.65, 0), d * 5.2 + V3(0, G + h * 0.88, 0), d * 7.6 + V3(0, G + h, 0), d * 10 + V3(0, G + h - 2, 0) }
		T.rope(m, pts, 1.2, 0.7, LV, LV_L)
		for k = 1, 2 do
			local at = pts[k * 2 - 1]:Lerp(pts[k * 2], 0.55)
			heart(m, CFrame.new(at) * CFrame.Angles(0, -a + k * 1.4, rad(-25)), 1.1 - k * 0.15)
			if k == 1 then
				T.dew(m, CFrame.new(at + V3(0, 0.4, 0)) * CFrame.Angles(0, -a + 1.4, 0) * CFrame.new(0.6, 0, -2.4), 1.4)
			end
		end
		-- колокольцы свисают с дуги
		for k = 1, many(3, 2) do
			local at = pts[5]:Lerp(pts[6], (k - 0.5) / 3) - V3(0, 2, 0)
			T.cyl(m, at + V3(0, 2, 0), at, 0.4, LV_L, 0.2)
			bell(m, CFrame.new(at - V3(0, 2.4, 0)) * CFrame.Angles(rad((k % 2) * 12 - 6), 0, rad(8)), 0.8 + (i % 2) * 0.15)
		end
	end
	-- большой колокол в центре и бутоны
	T.cyl(m, V3(0, G + 2, 0), V3(1, G + 24, 0), 1.4, LV, 0.5)
	part(m, BALL, V3(2.2, 0.8, 2.2), CFrame.new(1, G + 24, 0), LV_L)
	bell(m, CFrame.new(1.4, G + 20.5, 0.4) * CFrame.Angles(rad(10), 0, rad(-6)), 1.4)
	for k = 1, 3 do
		local a = k * 2.1
		local p = V3(math.cos(a) * 4, G + 12 + k, math.sin(a) * 4)
		T.cyl(m, V3(math.cos(a) * 1.5, G + 2, math.sin(a) * 1.5), p, 0.7, LV, 0.3)
		part(m, BALL, V3(1.8, 2.8, 1.8), CFrame.new(p), BL_D)
		part(m, BALL, V3(1.0, 1.4, 1.0), CFrame.new(p + V3(0, 1.6, 0)), BL_L)
	end
	K.floor(m, G, 0.7, { motes = 6 })
	T.ladybug(m, CFrame.new(V3(5.6, G + 2.6, 4.2)) * CFrame.Angles(rad(-15), rad(30), 0), 1.0)
	T.bee(m, V3(-8, G + 16, 5), rad(40))
end

function M.seed(m)
	K.seedPad(m)
	-- капля росы с колокольчиком внутри на листе-сердечке
	heart(m, CFrame.new(0, 1.2, 3) * CFrame.Angles(0, rad(180), rad(4)), 1.8)
	local dr = part(m, BALL, V3(11, 13, 11), CFrame.new(0, 8, 0), C(200, 236, 255))
	dr.Transparency = 0.35
	part(m, BALL, V3(3.6, 4.6, 2.6), CFrame.new(-3.2, 11.6, -3), C(255, 255, 255))
	part(m, BALL, V3(3, 4.4, 3), CFrame.new(0, 14.6, 0), C(200, 236, 255)).Transparency = 0.35
	bell(m, CFrame.new(0, 8.4, 0) * CFrame.Angles(0, 0, rad(-6)), 1.1)
	for i = 1, many(6, 3) do
		local a = i * 1.05
		local sp = part(m, BALL, V3(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * 6.6, 6 + (i % 3) * 3, math.sin(a) * 6.6), C(220, 245, 255), NEON)
		sp.Transparency = 0.2
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 1.1)
end

return M
