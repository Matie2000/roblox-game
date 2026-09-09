--!nonstrict
-- The seed burrow: a crown of angular clay shards leaning inward, dark soil
-- around it and a soft white glow in the throat. Size says how big the seed
-- underneath is; the mutation stays hidden until it is dug out.
--
-- Two densities. The testbed builds at full detail, the live map at "lean":
-- same silhouette, roughly half the parts, because a hundred burrows at full
-- detail do not fit in the part budget.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Common = require(ReplicatedStorage.Shared.Plants.Common)

local part = Common.part
local C, BALL, BLOCK, CYL = Common.C, Common.BALL, Common.BLOCK, Common.CYL
local NEON, SLATE, GRASS = Common.NEON, Common.SLATE, Common.GRASS
local GROUND = Enum.Material.Ground

local Burrow = {}

local CLAY = {
	C(216, 198, 168), C(200, 180, 150), C(228, 212, 186),
	C(186, 166, 138), C(208, 190, 162),
}
local GRASS_A, GRASS_B = C(126, 190, 84), C(96, 158, 68)
local LIGHT = C(255, 255, 252)

-- One shard: a wedge tipped inward plus a cut top face and a chipped corner.
-- A single block reads as a tooth; three at different angles read as broken clay.
local function shard(m, at, centre, w, h, d, lean, roll, colA, colB)
	local base = CFrame.lookAt(at, Vector3.new(centre.X, at.Y, centre.Z)) * CFrame.Angles(-lean, 0, roll)
	part(m, BLOCK, Vector3.new(w, h, d), base * CFrame.new(0, h * 0.5, 0), colA, SLATE)
	part(m, BLOCK, Vector3.new(w * 0.78, h * 0.62, d * 0.72),
		base * CFrame.new(0, h * 0.92, -d * 0.16) * CFrame.Angles(math.rad(-16), math.rad(10), 0), colB, SLATE)
	part(m, BLOCK, Vector3.new(w * 0.44, h * 0.4, d * 0.5),
		base * CFrame.new(w * 0.26, h * 1.16, -d * 0.24) * CFrame.Angles(math.rad(-26), math.rad(-14), 0), colA, SLATE)
end

local function blade(m, x, z, h, w, lean, yaw)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	part(m, BALL, Vector3.new(w, h * 0.66, w * 0.55),
		base * CFrame.Angles(lean * 0.3, 0, 0) * CFrame.new(0, h * 0.32, 0), GRASS_B, GRASS)
	part(m, BALL, Vector3.new(w * 0.72, h * 0.5, w * 0.42),
		base * CFrame.Angles(lean * 0.95, 0, 0) * CFrame.new(0, h * 0.76, 0), GRASS_A, GRASS)
end

-- Скол на скате внутрь: одна плитка, лежащая на стенке жерла. Снизу её
-- подсвечивает свечение, поэтому венец читается не силуэтом, а объёмом.
local function chip(m, at, aim, w, h, d, tilt, roll, col)
	local base = CFrame.lookAt(at, aim) * CFrame.Angles(tilt, 0, roll)
	part(m, BLOCK, Vector3.new(w, h, d), base * CFrame.new(0, h * 0.35, 0), col, SLATE)
end

-- Трещина, разбегающаяся от обода: два сужающихся звена, лежащих плашмя.
-- Одним звеном выходит нарисованная чёрточка, двумя — разлом.
local function crack(m, a, from, len, w, y, col)
	local function seg(d0, d1, ww)
		local mid = (d0 + d1) / 2
		local at = Vector3.new(math.cos(a) * mid, y, math.sin(a) * mid)
		part(m, BLOCK, Vector3.new(ww, y * 1.2, d1 - d0),
			CFrame.lookAt(at, Vector3.new(0, y, 0)), col, GROUND)
	end
	seg(from, from + len * 0.6, w)
	seg(from + len * 0.58, from + len, w * 0.5)
end

-- R is the burrow radius. soil is a pair of colours for the biome.
-- lean = true builds the reduced version used on the live map.
function Burrow.build(R: number, seed: number, soil: { Color3 }?, lean: boolean?): Model
	local m = Instance.new("Model")
	m.Name = "Burrow"
	local r = Random.new(seed)
	local s = R / 12
	local centre = Vector3.zero
	local SOIL = (soil and soil[1]) or C(66, 46, 34)
	local SOIL_D = (soil and soil[2]) or C(46, 32, 24)

	-- Толщина диска и его подъём идут через s, как и всё остальное. Абсолютные
	-- 1.6 и 0.8 верны только для R=12: на мелкой лунке они делали чёрный столбик
	-- выше, чем сама лунка в ширину.
	part(m, CYL, Vector3.new(1.6 * s, R * 2.55, R * 2.55),
		CFrame.new(0, 0.8 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL, GROUND)

	-- средний уступ: кратер получает две ступени вместо одной плоской плиты
	part(m, CYL, Vector3.new(1.1 * s, R * 1.78, R * 1.78),
		CFrame.new(0, 1.18 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), SOIL_D, GROUND)

	-- torn soil edge
	local NE = math.clamp(math.floor(R * 1.1) + 5, lean and 9 or 12, lean and 16 or 22)
	for k = 0, NE - 1 do
		local a = (k / NE) * math.pi * 2 + r:NextNumber(-0.08, 0.08)
		local d = R * r:NextNumber(1.12, 1.34)
		local sz = r:NextNumber(3.4, 6.4) * s
		part(m, BLOCK, Vector3.new(sz, r:NextNumber(1.2, 2.2) * s, sz * r:NextNumber(0.7, 1.2)),
			CFrame.new(math.cos(a) * d, 1.1 * s, math.sin(a) * d) * CFrame.Angles(0, -a + r:NextNumber(-0.5, 0.5), 0),
			(k % 3 == 0) and SOIL_D or SOIL, GROUND)
	end
	-- выброшенная крошка: раньше её видел только стенд, но без неё края
	-- норы обрываются слишком чисто
	local ND = lean and math.clamp(math.floor(R * 0.6) + 3, 4, 9) or 10
	for _ = 1, ND do
		local a, d = r:NextNumber(0, 6.3), r:NextNumber(R * 1.25, R * 1.7)
		local sz = r:NextNumber(1.6, 3.4) * s
		part(m, BLOCK, Vector3.new(sz, 1.0 * s, sz * 0.8),
			CFrame.new(math.cos(a) * d, 0.9 * s, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0), SOIL_D, GROUND)
	end

	-- трещины от обода наружу
	local NC = math.clamp(math.floor(R * 0.7) + 4, 5, lean and 9 or 12)
	for k = 0, NC - 1 do
		local a = (k / NC) * math.pi * 2 + r:NextNumber(-0.3, 0.3)
		crack(m, a, R * 1.14, r:NextNumber(4.0, 9.5) * s, r:NextNumber(0.7, 1.2) * s, 0.62 * s, SOIL_D)
	end

	-- галька вокруг: несколько окатышей, чтобы земля не была пустой
	local NP = math.clamp(math.floor(R * 0.5) + 2, 3, lean and 7 or 10)
	for _ = 1, NP do
		local a, d = r:NextNumber(0, 6.3), R * r:NextNumber(1.35, 2.0)
		local sz = r:NextNumber(1.2, 2.6) * s
		part(m, BALL, Vector3.new(sz, sz * r:NextNumber(0.45, 0.7), sz * r:NextNumber(0.8, 1.2)),
			CFrame.new(math.cos(a) * d, 0.5 * s, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			CLAY[r:NextInteger(1, 5)], SLATE)
	end

	-- dark throat, so the hole reads as depth and not as a decal
	part(m, CYL, Vector3.new(2.2 * s, R * 1.12, R * 1.12),
		CFrame.new(0, 1.0 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), C(28, 20, 15), GROUND)

	-- the crown. Inner ring is taller and tipped further in; the outer ring
	-- gives the crown thickness so it does not read as a picket fence.
	-- shard count follows the size: fourteen shards on a two stud burrow is
	-- detail nobody will ever see, and it is paid for a hundred times over
	local N = math.clamp(math.floor(R * (lean and 1.3 or 1.9)) + 6, lean and 9 or 12, lean and 18 or 24)
	for k = 0, N - 1 do
		local a = (k / N) * math.pi * 2 + r:NextNumber(-0.05, 0.05)
		local big = (k % 2 == 0)
		-- radius wanders so the throat comes out irregular, not a clean circle
		local rad = R * (big and 0.94 or 1.04) * r:NextNumber(0.95, 1.06)
		local at = Vector3.new(math.cos(a) * rad, 1.6 * s, math.sin(a) * rad)
		local h = (big and r:NextNumber(4.4, 5.6) or r:NextNumber(3.0, 4.0)) * s
		local w = (big and r:NextNumber(5.4, 6.8) or r:NextNumber(3.8, 4.8)) * s
		shard(m, at, centre, w, h, r:NextNumber(3.0, 4.4) * s,
			math.rad(r:NextNumber(26, 40)), math.rad(r:NextNumber(-9, 9)),
			CLAY[r:NextInteger(1, 5)], CLAY[r:NextInteger(1, 5)])
	end
	if not lean then
		local N2 = math.floor(N * 0.7)
		for k = 0, N2 - 1 do
			local a = (k / N2) * math.pi * 2 + 0.22
			local at = Vector3.new(math.cos(a) * R * 1.24, 1.3 * s, math.sin(a) * R * 1.24)
			shard(m, at, centre, r:NextNumber(3.4, 4.6) * s, r:NextNumber(1.8, 2.8) * s, r:NextNumber(2.4, 3.4) * s,
				math.rad(r:NextNumber(14, 26)), math.rad(r:NextNumber(-12, 12)),
				CLAY[r:NextInteger(1, 5)], CLAY[r:NextInteger(1, 5)])
		end
	end

	-- сколы на внутренней стенке, подсвеченные снизу
	local NL = math.clamp(math.floor(R * 0.9) + 4, lean and 6 or 9, lean and 12 or 16)
	for k = 0, NL - 1 do
		local a = (k / NL) * math.pi * 2 + r:NextNumber(-0.18, 0.18)
		local rad = R * r:NextNumber(0.60, 0.76)
		local at = Vector3.new(math.cos(a) * rad, 0.95 * s, math.sin(a) * rad)
		chip(m, at, Vector3.new(0, 0.3 * s, 0),
			r:NextNumber(2.6, 4.2) * s, r:NextNumber(0.9, 1.6) * s, r:NextNumber(2.0, 3.2) * s,
			math.rad(r:NextNumber(-18, 10)), math.rad(r:NextNumber(-14, 14)),
			CLAY[r:NextInteger(1, 5)])
	end

	-- Свет рваным пятном, а не диском. Ровный круг читается лампой, вкрученной
	-- в землю; пролом даёт неровный контур. Пятно собирается из нескольких
	-- перекрывающихся эллипсоидов, их объединение и даёт эту неровность.
	-- Ореол убран совсем: поверх тёмного жерла он читался серым ободком,
	-- обводящим свет по кругу и выдающим, что это диск. Нижний отсвет тоже
	-- убран — он лежал внутри диска почвы и не был виден ни разу.
	-- Долек нужно много и разного размера. Пять ровных даёт мультяшное
	-- облачко, а не пролом: бугры выходят одинаковые и расставлены по кругу.
	local NG = math.clamp(math.floor(R * 0.35) + 7, 7, 11)
	local gr = R * 0.34
	for k = 0, NG - 1 do
		local a = (k / NG) * math.pi * 2 + r:NextNumber(-0.42, 0.42)
		local d = gr * r:NextNumber(0.26, 0.74)
		local w = gr * r:NextNumber(0.80, 1.60)
		local g = part(m, BALL, Vector3.new(w, R * 0.36, w * r:NextNumber(0.80, 1.26)),
			CFrame.new(math.cos(a) * d, 0.98 * s, math.sin(a) * d) * CFrame.Angles(0, r:NextNumber(0, 3), 0),
			LIGHT, NEON)
		g.Transparency = 0
	end

	-- a few blades pushing up between the shards
	local tufts = math.clamp(math.floor(R * 0.5) + 3, 3, lean and 7 or 9)
	for k = 0, tufts - 1 do
		local a = (k / tufts) * math.pi * 2 + r:NextNumber(-0.25, 0.25)
		local d = R * r:NextNumber(1.02, 1.3)
		for _ = 1, r:NextInteger(2, lean and 2 or 3) do
			blade(m, math.cos(a) * d + r:NextNumber(-1.2, 1.2) * s, math.sin(a) * d + r:NextNumber(-1.2, 1.2) * s,
				r:NextNumber(3.4, 6.0) * s, r:NextNumber(0.7, 1.1) * s, r:NextNumber(0.25, 0.6), a + r:NextNumber(-0.8, 0.8))
		end
	end

	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CastShadow = false
		end
	end
	return m
end

-- Lowest point of the model in world Y. Measuring by Size alone ignores
-- rotation: a flat disc laid on its side reports its diameter as height.
function Burrow.floorY(m: Model): number
	local lo = math.huge
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, sz = p.CFrame, p.Size
			local ex = math.abs(cf.RightVector.Y) * sz.X / 2
				+ math.abs(cf.UpVector.Y) * sz.Y / 2
				+ math.abs(cf.LookVector.Y) * sz.Z / 2
			lo = math.min(lo, cf.Position.Y - ex)
		end
	end
	return lo
end

-- Drops the model so its lowest point rests at groundY.
function Burrow.place(m: Model, x: number, groundY: number, z: number)
	local lift = groundY - Burrow.floorY(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Position = p.Position + Vector3.new(x, lift, z)
		end
	end
end

return Burrow
