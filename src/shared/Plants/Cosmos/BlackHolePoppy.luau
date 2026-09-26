--!nonstrict
-- КОСМОС · слот 6 · Black Hole Poppy · Rare. Мультяшный (Toon): мак
-- на тёмном стебле с листьями, лепестки лиловые в два ряда с чёрной
-- сердцевиной-дырой и светящимся аккреционным кольцом; вокруг втягиваемые
-- искры и обломки, бутоны, розетка листьев у земли.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL, CYL, BLOCK = T.BALL, T.CYL, T.BLOCK
local V3, rad = Vector3.new, math.rad
local NEON = T.NEON

local ST, LF, LF_L = C(50, 44, 70), C(70, 60, 100), C(90, 80, 130)
local PT, PT_L, RING = C(150, 80, 230), C(200, 140, 255), C(255, 170, 80)

local function poppy(m, top, yaw, pitch, s)
	local face = T.face(top, yaw, pitch)
	T.flower(m, face, 7, 7 * s, 5 * s, PT, PT_L, 0, nil, 18, 2)
	-- чёрная дыра: сфера, аккреционное кольцо неоном в два обода, искры
	-- по спирали, обломки, затянутые в кольцо
	part(m, BALL, V3(4.4 * s, 4.4 * s, 4.4 * s), face * CFrame.new(0, 0.8 * s, 0), T.INK)
	local ring = part(m, CYL, V3(0.5, 7 * s, 7 * s), face * CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(0, 0, rad(90)), RING, NEON)
	ring.Transparency = 0.15
	local ring2 = part(m, CYL, V3(0.3, 8.6 * s, 8.6 * s), face * CFrame.new(0, 0.7 * s, 0) * CFrame.Angles(0, 0, rad(90)), C(255, 220, 140), NEON)
	ring2.Transparency = 0.5
	for k = 1, many(8, 4) do
		local a = k * 0.785
		local rr = (2.6 + (k % 3) * 0.6) * s
		local sp = part(m, BALL, V3(0.6, 0.6, 0.6), face * CFrame.new(math.cos(a) * rr, 1.4 * s + (k % 2) * 0.6, math.sin(a) * rr), C(255, 220, 140), NEON)
		sp.Transparency = 0.2
		if k % 2 == 0 then
			part(m, BLOCK, V3(0.5 * s, 0.9 * s, 0.4 * s), face * CFrame.new(math.cos(a + 0.4) * 3.9 * s, 1.0 * s, math.sin(a + 0.4) * 3.9 * s) * CFrame.Angles(a, k, 0), C(90, 84, 110))
		end
	end
	-- ДИСК АККРЕЦИИ: спираль втягиваемой пыли в плоскости кольца,
	-- струи-джеты вверх и вниз по оси, гнутое кольцо света за дырой
	for k = 1, many(16, 8) do
		local t2 = k / 16
		local a = t2 * math.pi * 3.2
		local rr = (7.4 - t2 * 4.4) * s
		local d = part(m, BALL, V3(1.6 * s * (1 - t2 * 0.5), 0.5, 0.9 * s), face * CFrame.new(math.cos(a) * rr, (0.9 - t2 * 0.2) * s, math.sin(a) * rr) * CFrame.Angles(0, -a + rad(90), 0), (k % 2 == 0) and RING or C(255, 220, 140), NEON)
		d.Transparency = 0.2 + t2 * 0.35
	end
	for sgn = -1, 1, 2 do
		for k = 1, many(3, 2) do
			local jt = part(m, BALL, V3((1.9 - k * 0.35) * s, (2.4 + k * 0.4) * s, (1.9 - k * 0.35) * s), face * CFrame.new(0, (0.9 + sgn * (2.2 + k * 2.1)) * s, 0), (k % 2 == 0) and C(255, 240, 200) or RING, NEON)
			jt.Transparency = 0.4 + k * 0.16
		end
	end
	-- светящийся ореол позади дыры (линза)
	local lens = part(m, BALL, V3(9.4 * s, 9.4 * s, 0.8), face * CFrame.new(0, 0.85 * s, 0) * CFrame.Angles(rad(90), 0, 0), C(255, 200, 120), NEON)
	lens.Transparency = 0.78
	-- чашечка под цветком
	for k = 1, 5 do
		part(m, BALL, V3(1.6 * s, 0.6, 3.0 * s), face * CFrame.Angles(0, k * 1.26, 0) * CFrame.new(0, -0.6, -2.4 * s) * CFrame.Angles(rad(-20), 0, 0), LF)
	end
	return face
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.DUST, K.DUST_D)
	part(m, BALL, V3(9, 4, 9), CFrame.new(0, G + 1.5, 0), LF)
	T.rosette(m, V3(0, G + 1, 0), 9, 9, 3.4, LF, LF_L, rad(-20), 0.4, true)
	T.rosette(m, V3(0, G + 2.4, 0), 6, 6, 2.6, LF_L, LF, rad(-34), 0.9, true)
	local heads = { { V3(0, G + 24, 2), rad(90), rad(45), 1.3 }, { V3(8, G + 17, -3), rad(-30), rad(50), 0.85 }, { V3(-8, G + 18, -2), rad(210), rad(50), 0.8 } }
	for i, h in ipairs(heads) do
		local base = V3(h[1].X * 0.2, G + 2, h[1].Z * 0.2)
		local mid = base:Lerp(h[1], 0.5) + V3(1.5, 0, 0)
		T.rope(m, { base, mid, h[1] }, 1.6 * h[4], 1.1 * h[4], ST, LF)
		for k = 1, 2 do
			local at = base:Lerp(h[1], k / 3) + V3(1.2, 0, 0)
			part(m, BALL, V3(1.5 * h[4], 1.0, 1.5 * h[4]), CFrame.new(at), LF_L)
			local lf = CFrame.new(at) * CFrame.Angles(0, i + k * 2, rad(-25))
			part(m, BALL, V3(3, 0.7, 5), lf * CFrame.new(0, 0, -2.5), (k % 2 == 0) and LF or LF_L)
			part(m, BALL, V3(0.4, 0.5, 4), lf * CFrame.new(0, 0.3, -2.5), (k % 2 == 0) and LF_L or LF)
		end
		local face = poppy(m, h[1], h[2], h[3], h[4])
		if i == 1 then
			local lamp = part(m, BALL, V3(1.2, 1.2, 1.2), face * CFrame.new(0, 3.2, 0), RING, NEON)
			lamp.Transparency = 0.6
			T.glow(lamp, RING, 12, 0.4)
		end
	end
	-- бутоны с чашелистиками и втягиваемые искры
	for i = 1, 4 do
		local a = i * 1.57 + 0.5
		local p = V3(math.cos(a) * 6, G + 10 + i * 2, math.sin(a) * 6)
		T.cyl(m, V3(math.cos(a) * 2, G + 2, math.sin(a) * 2), p, 1.0, ST, 0.4)
		part(m, BALL, V3(3, 4.4, 3), CFrame.new(p), C(90, 60, 140))
		part(m, BALL, V3(1.4, 1.4, 1.4), CFrame.new(p + V3(0, 2.6, 0)), PT_L)
		for k = 1, 3 do
			part(m, BALL, V3(1.0, 2.6, 0.7), CFrame.new(p - V3(0, 1, 0)) * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, 0, -1.4) * CFrame.Angles(rad(-18), 0, 0), LF)
		end
	end
	-- втягиваемые искры спиралью к главному цветку и обломки по кругу
	for i = 1, many(20, 10) do
		local t2 = i / 20
		local a = t2 * math.pi * 4
		local rr = 16 - t2 * 9
		local sp = part(m, BALL, V3(0.9 - t2 * 0.3, 0.9 - t2 * 0.3, 0.9 - t2 * 0.3), CFrame.new(math.cos(a) * rr, G + 8 + t2 * 15, math.sin(a) * rr), (i % 2 == 0) and C(255, 220, 140) or PT_L, NEON)
		sp.Transparency = 0.2 + t2 * 0.25
	end
	for i = 1, many(8, 4) do
		local a = i * 0.785 + 0.3
		local r = 11 + (i % 3) * 2
		part(m, BLOCK, V3(1.2, 2.0, 1.0), CFrame.new(math.cos(a) * r, G + 12 + (i % 4) * 4, math.sin(a) * r) * CFrame.Angles(a, i, rad(20)), (i % 2 == 0) and C(90, 84, 110) or C(60, 56, 80))
	end
	K.floor(m, G, 0.6, { glow = RING, dust = C(255, 220, 140) })
end

function M.seed(m)
	K.seedPad(m)
	-- чёрная сфера в двух кольцах на короткой ножке с узлом, лепестки-зачатки,
	-- искры по кольцу
	T.cyl(m, V3(0, 1, 0), V3(0.3, 5, 0), 1.8, ST, 0.4)
	part(m, BALL, V3(2.4, 1.2, 2.4), CFrame.new(0.15, 3, 0), LF_L)
	local c = V3(0.3, 10, 0)
	part(m, BALL, V3(8, 8, 8), CFrame.new(c), T.INK)
	local cf = CFrame.new(c) * CFrame.Angles(rad(-20), 0, rad(10))
	local ring = part(m, CYL, V3(0.6, 13, 13), cf * CFrame.Angles(0, 0, rad(90)), RING, NEON)
	ring.Transparency = 0.15
	local ring2 = part(m, CYL, V3(0.4, 15.6, 15.6), cf * CFrame.Angles(0, 0, rad(90)), C(255, 220, 140), NEON)
	ring2.Transparency = 0.5
	for i = 1, 5 do
		local a = i * 1.26
		part(m, BALL, V3(2.6, 4.4, 1.2), CFrame.new(c - V3(0, 3, 0)) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -3.4) * CFrame.Angles(rad(-30), 0, 0), PT)
		part(m, BALL, V3(0.4, 3.4, 0.6), CFrame.new(c - V3(0, 3, 0)) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.3, -3.4) * CFrame.Angles(rad(-30), 0, 0), PT_L)
	end
	for i = 1, many(8, 4) do
		local a = i * 0.785
		part(m, BALL, V3(0.7, 0.7, 0.7), cf * CFrame.new(math.cos(a) * 6.8, 0.3, math.sin(a) * 6.8), C(255, 220, 140), NEON)
	end
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 1.6)
end

return M
