--!nonstrict
-- Кирпичики норы. Ими пользуется и базовая форма в Burrow, и стили биомов
-- в BurrowStyles, поэтому они вынесены отдельно: иначе два модуля потянули
-- бы друг друга по кругу.
--
-- Все размеры приходят уже помноженными на s = R/12. Правило то же, что и
-- в моделях растений: ничего абсолютного, иначе мелкая нора разваливается.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Common = require(ReplicatedStorage.Shared.Plants.Common)

local Kit = {}

local part = Common.part
local C, BALL, BLOCK, CYL = Common.C, Common.BALL, Common.BLOCK, Common.CYL
local SLATE, GRASS, NEON = Common.SLATE, Common.GRASS, Common.NEON

Kit.Common = Common
Kit.part = part
Kit.C, Kit.BALL, Kit.BLOCK, Kit.CYL = C, BALL, BLOCK, CYL

Kit.CLAY = {
	C(216, 198, 168), C(200, 180, 150), C(228, 212, 186),
	C(186, 166, 138), C(208, 190, 162),
}
Kit.LIGHT = C(255, 255, 252)
Kit.GRASS_A, Kit.GRASS_B = C(126, 190, 84), C(96, 158, 68)

-- Один осколок: клин, завалившийся внутрь, плюс срезанная верхушка и
-- отбитый угол. Один блок читается зубом, три под разными углами — битой глиной.
function Kit.shard(m, at, centre, w, h, d, lean, roll, colA, colB, mat)
	local base = CFrame.lookAt(at, Vector3.new(centre.X, at.Y, centre.Z)) * CFrame.Angles(-lean, 0, roll)
	part(m, BLOCK, Vector3.new(w, h, d), base * CFrame.new(0, h * 0.5, 0), colA, mat or SLATE)
	part(m, BLOCK, Vector3.new(w * 0.78, h * 0.62, d * 0.72),
		base * CFrame.new(0, h * 0.92, -d * 0.16) * CFrame.Angles(math.rad(-16), math.rad(10), 0), colB, mat or SLATE)
	part(m, BLOCK, Vector3.new(w * 0.44, h * 0.4, d * 0.5),
		base * CFrame.new(w * 0.26, h * 1.16, -d * 0.24) * CFrame.Angles(math.rad(-26), math.rad(-14), 0), colA, mat or SLATE)
end

-- Скол на скате внутрь: плитка, лежащая на стенке жерла. Снизу её подсвечивает
-- свечение, поэтому венец читается объёмом, а не силуэтом.
function Kit.chip(m, at, aim, w, h, d, tilt, roll, col, mat)
	local base = CFrame.lookAt(at, aim) * CFrame.Angles(tilt, 0, roll)
	part(m, BLOCK, Vector3.new(w, h, d), base * CFrame.new(0, h * 0.35, 0), col, mat or SLATE)
end

-- Травинка из двух долек: нижняя стоит почти прямо, верхняя завалена.
function Kit.blade(m, x, z, h, w, lean, yaw, colA, colB, mat)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, Vector3.new(w, h * 0.66, w * 0.55),
		base * CFrame.Angles(lean * 0.3, 0, 0) * CFrame.new(0, h * 0.32, 0), colB or Kit.GRASS_B, mat or GRASS)
	part(m, BALL, Vector3.new(w * 0.72, h * 0.5, w * 0.42),
		base * CFrame.Angles(lean * 0.95, 0, 0) * CFrame.new(0, h * 0.76, 0), colA or Kit.GRASS_A, mat or GRASS)
end

-- Трещина от обода наружу: два сужающихся звена плашмя. Одним звеном
-- выходит нарисованная чёрточка, двумя — разлом.
function Kit.crack(m, a, from, len, w, y, col, mat)
	local function seg(d0, d1, ww)
		local mid = (d0 + d1) / 2
		local at = Vector3.new(math.cos(a) * mid, y, math.sin(a) * mid)
		part(m, BLOCK, Vector3.new(ww, y * 1.2, d1 - d0),
			CFrame.lookAt(at, Vector3.new(0, y, 0)), col, mat or Enum.Material.Ground)
	end
	seg(from, from + len * 0.6, w)
	seg(from + len * 0.58, from + len, w * 0.5)
end

-- Шестигранная призма: три повёрнутых блока. Это не пиксельность, а природа
-- самого предмета — сглаженный кристалл превращается в окатыш.
function Kit.prism(m, at, h, w, tiltX, tiltZ, yaw, col, mat)
	local base = CFrame.new(at) * CFrame.Angles(tiltX, yaw, tiltZ)
	for i = 0, 2 do
		part(m, BLOCK, Vector3.new(w, h, w * 0.58),
			base * CFrame.Angles(0, math.rad(60 * i), 0) * CFrame.new(0, h * 0.5, 0), col, mat)
	end
end

-- Плоская окатанная галька, наполовину утопленная в землю.
function Kit.stone(m, x, z, y, w, hgt, yaw, col, mat)
	part(m, BALL, Vector3.new(w, hgt, w * 0.82),
		CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0), col, mat or SLATE)
end

-- Лепесток: тонкая долька, лежащая плашмя со случайным поворотом.
function Kit.petal(m, x, y, z, len, yaw, tilt, col)
	part(m, BALL, Vector3.new(len, len * 0.13, len * 0.62),
		CFrame.new(x, y, z) * CFrame.Angles(tilt, yaw, 0), col, Enum.Material.SmoothPlastic)
end

-- Гриб: ножка сужающейся трубкой и шляпка сплюснутым эллипсоидом.
-- Пластинки снизу отдельной неоновой долькой — свет идёт из-под шляпки.
function Kit.mushroom(m, x, z, hgt, capR, stemCol, capCol, gillCol)
	part(m, CYL, Vector3.new(hgt, capR * 0.30, capR * 0.30),
		CFrame.new(x, hgt * 0.5, z) * CFrame.Angles(0, 0, math.rad(90)), stemCol, Enum.Material.SmoothPlastic)
	if gillCol then
		local g = part(m, BALL, Vector3.new(capR * 1.5, capR * 0.26, capR * 1.5),
			CFrame.new(x, hgt * 0.92, z), gillCol, NEON)
		g.Transparency = 0.12
	end
	part(m, BALL, Vector3.new(capR * 1.9, capR * 0.95, capR * 1.9),
		CFrame.new(x, hgt * 1.06, z), capCol, Enum.Material.SmoothPlastic)
end

-- Перья листа. Common.leaflets и Common.blade брать нельзя: в них зашиты
-- абсолютные 3.6, 2.5 и 1.1, посчитанные под растение в двадцать студов.
-- На норе в четыре студа перо выходит шире самой норы.
function Kit.frondlets(m, pts, yaw, len, wid, colA, colB, mat)
	local n = #pts
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local ll = len * (0.35 + math.sin(t * math.pi * 0.96) * 0.65)
		local at = pts[i]
		for sgn = -1, 1, 2 do
			local sweep = yaw + sgn * 1.06
			local d = Vector3.new(math.cos(sweep), -0.40 - t * 0.34, math.sin(sweep)).Unit
			local mid = at + d * (ll * 0.5)
			part(m, BALL, Vector3.new(wid, wid * 0.30, ll), CFrame.lookAt(mid, at + d * ll),
				(i % 2 == 0) and colA or colB, mat or Enum.Material.SmoothPlastic)
		end
	end
end

-- Узкий лист: две дольки по бокам хребта, сложенные желобом.
function Kit.leaf(m, pts, wid, colA, colB, mat)
	local n = #pts
	local step = (pts[2] - pts[1]).Magnitude * 2.2
	for i = 2, n do
		local t = (i - 1) / (n - 1)
		local w = wid * math.sin(t * math.pi * 0.94) ^ 0.55
		local ahead = pts[math.min(i + 1, n)]
		local at = pts[i]
		local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CFrame.new(at)
		for sgn = -1, 1, 2 do
			part(m, BALL, Vector3.new(w, w * 0.22, step),
				cf * CFrame.new(sgn * w * 0.27, 0, 0) * CFrame.Angles(0, 0, math.rad(sgn * 16)),
				(i % 2 == 0) and colA or colB, mat or Enum.Material.SmoothPlastic)
		end
	end
end

-- Кольцо точек вокруг центра: чтобы стили не переписывали один и тот же цикл.
function Kit.ring(n, radius, r, jitter)
	local out = {}
	for k = 0, n - 1 do
		local a = (k / n) * math.pi * 2 + (jitter and r:NextNumber(-jitter, jitter) or 0)
		out[k + 1] = { a = a, x = math.cos(a) * radius, z = math.sin(a) * radius }
	end
	return out
end

return Kit
