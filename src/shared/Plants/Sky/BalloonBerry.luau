--!nonstrict
-- НЕБО · слот 3 · Balloon Berry · Uncommon. Мультяшный (Toon): куст
-- с круглыми листьями, ягоды — воздушные шарики (роза, лаванда, лазурь)
-- на ниточках, тянутся вверх, у каждого блик и узелок; несколько улетели
-- выше кроны; бантики, гусеница на листе.
local T = require(script.Parent.Parent.Toon)
local K = require(script.Parent.Kit)
local part, many, C = T.part, T.many, T.C
local BALL = T.BALL
local V3, rad = Vector3.new, math.rad

local LV, LV_L, LV_D = C(110, 200, 130), C(150, 226, 160), C(80, 160, 100)
local BAL = { C(255, 150, 190), C(200, 170, 255), C(130, 200, 255), C(255, 220, 120) }

local function balloon(m, at, d, col, knotTo)
	part(m, BALL, V3(d, d * 1.15, d), CFrame.new(at), col)
	part(m, BALL, V3(d * 0.32, d * 0.22, d * 0.26), CFrame.new(at + V3(-d * 0.24, d * 0.32, -d * 0.24)), C(255, 255, 255))
	part(m, BALL, V3(d * 0.22, d * 0.2, d * 0.22), CFrame.new(at - V3(0, d * 0.62, 0)), col:Lerp(T.INK, 0.25))
	if knotTo then
		T.cyl(m, at - V3(0, d * 0.62, 0), knotTo, 0.18, C(240, 240, 240), 0.2)
		for k = 1, 2 do
			part(m, BALL, V3(0.9, 0.35, 0.5), CFrame.new(at - V3(0, d * 0.7, 0)) * CFrame.Angles(0, 0, k * rad(70) - rad(35)) * CFrame.new(k * 0.7 - 1.05, 0, 0), col:Lerp(T.WHITE, 0.3))
		end
	end
end

local M = {}

function M.plant(m)
	local G = T.mound(m, 9.5, K.MINT, K.MINT_D)
	local c = V3(0, G + 9, 0)
	part(m, BALL, V3(8, 4, 8), CFrame.new(0, G + 1.6, 0), LV_D)
	for i = 1, many(7, 4) do
		local a = i * 0.9 + 0.2
		local to = c + V3(math.cos(a) * 7, (i % 3) * 2 - 2, math.sin(a) * 7)
		T.rope(m, { V3(0, G + 1, 0), V3(math.cos(a) * 3, G + 5, math.sin(a) * 3), to }, 1.8, 1.0, LV_D, LV)
	end
	local skin = T.crown(m, c, {
		{ 0, 0, 0, 20, 14, 18, LV },
		{ 7, 2, 4, 14, 10, 12, LV_L },
		{ -7, 1, -3, 14, 10, 12, LV_D },
		{ 2, -2, -8, 12, 9, 10, LV },
		{ -2, 5, 2, 12, 8, 10, LV_L },
	}, 26, 4.0, LV_L, LV_D, 33)
	-- шарики-ягоды по коже кроны на ниточках вверх
	local r = Random.new(33)
	for i = 1, many(16, 8) do
		local a, e = r:NextNumber(0, math.pi * 2), r:NextNumber(-0.2, 1.2)
		local dir = T.dir(a, e)
		local root = c + dir * (skin(dir) - 0.5)
		local up = root + V3(dir.X * 1.5, 4 + r:NextNumber(0, 3), dir.Z * 1.5)
		balloon(m, up, 3 + r:NextNumber(0, 1.2), BAL[(i % 4) + 1], root)
	end
	-- улетевшие шарики над кроной с длинными нитями
	for i = 1, many(4, 2) do
		local a = i * 1.57 + 0.6
		local at = c + V3(math.cos(a) * 9, 14 + i * 2.4, math.sin(a) * 9)
		balloon(m, at, 3.4, BAL[((i + 1) % 4) + 1], c + V3(math.cos(a) * 6, 6, math.sin(a) * 6))
	end
	-- гусеница на листе и бантики
	local cat = CFrame.new(c + V3(8, 6.4, 6)) * CFrame.Angles(0, rad(40), 0)
	for k = 0, 4 do
		part(m, BALL, V3(1.4, 1.2, 1.4), cat * CFrame.new(0, 0.3 + (k % 2) * 0.3, k * 1.1 - 2.2), (k % 2 == 0) and C(120, 220, 120) or C(160, 240, 140))
	end
	part(m, BALL, V3(0.35, 0.35, 0.35), cat * CFrame.new(0.4, 0.9, -2.6), T.INK)
	part(m, BALL, V3(0.35, 0.35, 0.35), cat * CFrame.new(-0.4, 0.9, -2.6), T.INK)
	K.floor(m, G, 1.1)
	T.butterfly(m, V3(-10, G + 22, 6), rad(50), BAL[1], BAL[2])
end

function M.seed(m)
	K.seedPad(m)
	-- ягода-шарик с узелком на стебле с двумя листьями, ниточка привязана
	-- к камешку, два малых шарика рядом
	part(m, BALL, V3(4, 2.2, 3.6), CFrame.new(3, 1.6, 2), C(200, 196, 190))
	T.cyl(m, V3(-3, 1, 0), V3(-1.4, 5, 0.4), 1.2, LV_D, 0.4)
	for k = -1, 1, 2 do
		part(m, BALL, V3(3, 0.6, 4.4), CFrame.new(-2.2 + k * 1.6, 3.6, 0.2 + k) * CFrame.Angles(0, k * rad(40), rad(-20)), (k > 0) and LV or LV_L)
	end
	balloon(m, V3(-0.4, 10.6, 0), 8, BAL[1], V3(3, 2.6, 2))
	balloon(m, V3(5.4, 6.4, -3), 3.4, BAL[3], V3(3, 2.6, 2))
	balloon(m, V3(-5.6, 7, 3.4), 3.0, BAL[2], V3(3, 2.6, 2))
	T.pebbles(m, 0.6, 3, 5, 5.6, K.PEB, 0.8)
end

return M
