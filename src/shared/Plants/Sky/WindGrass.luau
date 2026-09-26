--!nonstrict
-- НЕБО · слот 2 · Wind Grass · Common. Мультяшный (Toon): пучок высокой
-- бледно-зелёной травы, все лезвия наклонены ветром в одну сторону,
-- метёлки-колосья с пушком, одуванчики-пуховки, завитки ветра, летящие
-- пушинки.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad

local GR, GR_L, GR_D = C(150, 220, 150), C(190, 240, 180), C(110, 190, 120)
local PUFF = C(255, 255, 255)

local function blade(m, base, len, s, lean, yaw)
	local d = V3(math.cos(yaw), 0, math.sin(yaw))
	local pts = { base, base + V3(0, len * 0.4, 0) + d * len * 0.08 * lean, base + V3(0, len * 0.75, 0) + d * len * 0.3 * lean, base + V3(0, len * 0.9, 0) + d * len * 0.6 * lean }
	for i = 1, 3 do
		local p, q = pts[i], pts[i + 1]
		local sf = CFrame.lookAt(p:Lerp(q, 0.5), q) * CFrame.Angles(rad(90), 0, 0)
		part(m, BALL, V3((3.0 - i * 0.6) * s, (q - p).Magnitude + 1.4, 0.45), sf, (i == 3) and GR_L or GR)
		part(m, BALL, V3(0.35 * s, (q - p).Magnitude + 1.0, 0.35), sf * CFrame.new(0, 0, 0.18), GR_D)
	end
	return pts[4], d
end

-- метёлка: стержень с зёрнами-пушинками
local function panicle(m, tip, d, s)
	local q = tip + d * 2.4 * s + V3(0, 0.6 * s, 0)
	T.cyl(m, tip, q, 0.4 * s, GR_D, 0.2)
	for k = 1, many(7, 4) do
		local t = k / 7
		local at = tip:Lerp(q, t)
		part(m, BALL, V3(0.9 * s, 1.1 * s, 0.7 * s), CFrame.new(at + V3(math.cos(k * 2.1) * 0.5 * s, 0.4 * s, math.sin(k * 2.1) * 0.5 * s)), (k % 2 == 0) and C(240, 230, 190) or C(220, 210, 170))
		local f = part(m, BALL, V3(0.4 * s, 1.6 * s, 0.4 * s), CFrame.new(at + V3(math.cos(k * 2.1) * 0.5 * s, 1.2 * s, math.sin(k * 2.1) * 0.5 * s)) * CFrame.Angles(0, 0, rad(15)), PUFF)
		f.Transparency = 0.2
	end
end

-- одуванчик-пуховка: шар из пушинок на стебле
local function puffball(m, base, h, s)
	local top = base + V3(0.4 * s, h, 0)
	T.cyl(m, base, top, 0.5 * s, GR_D, 0.3)
	part(m, BALL, V3(1.4 * s, 1.0 * s, 1.4 * s), CFrame.new(top), C(220, 210, 170))
	local n = many(16, 8)
	for k = 1, n do
		local a = k * 2.4
		local e = -0.8 + (k / n) * 1.6
		local dir = T.dir(a, e)
		local q = top + dir * 2.6 * s
		T.cyl(m, top, q, 0.15 * s, PUFF, 0, nil)
		local f = part(m, BALL, V3(1.0 * s, 0.6 * s, 1.0 * s), CFrame.new(q), PUFF)
		f.Transparency = 0.15
	end
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.MINT, K.MINT_D)
	part(m, BALL, V3(11, 4, 11), CFrame.new(0, G + 1.4, 0), GR_D)
	local n = many(22, 10)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local r = (i % 3) * 2.4
		local base = V3(math.cos(a) * r, G + 1.5, math.sin(a) * r)
		local tip, d = blade(m, base, 18 + (i % 4) * 4, 0.9 + (i % 2) * 0.3, 1.0, rad(30) + (i % 5) * 0.12)
		if i % 2 == 0 then
			panicle(m, tip, d, 0.9 + (i % 3) * 0.15)
		end
	end
	for i = 1, many(10, 5) do
		local a = i * 0.63 + 0.3
		blade(m, V3(math.cos(a) * 7.2, G + 0.8, math.sin(a) * 7.2), 7 + (i % 3) * 2, 0.5, 1.3, rad(30) + i * 0.2)
	end
	puffball(m, V3(-5, G + 1.5, 4), 16, 1.1)
	puffball(m, V3(6, G + 1.5, -4), 12, 0.9)
	puffball(m, V3(2, G + 1.5, 7), 9, 0.7)
	-- летящие пушинки и завитки ветра
	for i = 1, many(10, 5) do
		local a = i * 0.7
		local at = V3(6 + (i % 3) * 3, G + 12 + (i % 4) * 4, (i % 5) * 2 - 4)
		local f = part(m, BALL, V3(0.9, 0.6, 0.9), CFrame.new(at), PUFF)
		f.Transparency = 0.2
		for k = 1, 3 do
			local ka = k * 2.1 + a
			T.cyl(m, at, at + V3(math.cos(ka) * 1.2, 0.8, math.sin(ka) * 1.2), 0.12, PUFF, 0, nil)
		end
	end
	K.wind(m, V3(-6, G + 14, -6), 1.8, rad(30), 2)
	K.wind(m, V3(-9, G + 22, 3), 1.4, rad(30), 3)
	K.floor(m, G, 1.7, { wind = false })
	T.butterfly(m, V3(9, G + 20, 6), rad(-30), C(255, 240, 150), C(255, 200, 90))
end

function M.seed(m)
	K.seedPad(m)
	-- одуванчик-пуховка крупно на стебле с листом, пара улетающих пушинок
	part(m, BALL, V3(2.4, 0.6, 6), CFrame.new(-2, 1.2, 2) * CFrame.Angles(0, rad(30), rad(-6)), GR)
	part(m, BALL, V3(0.3, 0.5, 5), CFrame.new(-2, 1.5, 2) * CFrame.Angles(0, rad(30), rad(-6)), GR_L)
	puffball(m, V3(0, 1, 0), 9, 2.2)
	for i = 1, many(4, 2) do
		local at = V3(5 + i * 1.6, 8 + (i % 2) * 3, (i % 3) * 2 - 2)
		local f = part(m, BALL, V3(1.4, 0.9, 1.4), CFrame.new(at), PUFF)
		f.Transparency = 0.2
		T.cyl(m, at, at - V3(0, 2.2, 0), 0.2, C(220, 210, 170), 0, nil)
		part(m, BALL, V3(0.7, 1.0, 0.5), CFrame.new(at - V3(0, 2.4, 0)), C(200, 190, 150))
	end
	K.wind(m, V3(3, 6, 5), 1.2, rad(-20), 5)
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.4)
end

return M
