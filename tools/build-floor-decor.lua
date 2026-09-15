--!nocheck
-- МЕЛОЧЬ НА ПОЛУ ПОСЛЕДНИХ ТРЁХ ЛОКАЦИЙ (сентябрь 2026). Владелец: «докинуть
-- небольшую декорацию на саму территорию на последних трёх локациях —
-- не на стены, а плюс-минус в центре, небольшой интерьер, чтобы не
-- выглядело так пусто». Правило «декор живёт у стен, центр пустой»
-- здесь ослаблено по его слову, но ослаблено ОСТОРОЖНО: всё низкое
-- (до 6–7 студов, редкие акценты до 9), проходимое насквозь
-- (CanCollide = false; CanQuery остаётся — по нему Zones.clutterAt
-- и GetPartBoundsInBox уводят норы с декора), кучками раз в полсотни
-- студов, и ни одна кучка не ближе 20 студов к камням тропы и 24 —
-- к стене (там своя одёжка build-scenery). Лежит в
-- Map.Scenery.<зона>.<тема>_floor; строитель сносит только эту модель.
--
--   грибы    — ведьмины кольца мелких грибов на мху, стебли со светящимися
--              спорами, брёвна с полками, лиловые лужи, пара грибов повыше
--   кристаллы— друзы на камне (стекло и неон), светящиеся жилы по полу,
--              сталагмиты-пирамидки, россыпи самоцветов, кристальные цветки
--   вулкан   — лавовые трещины зигзагом, кучи пепла с углями, пеньки
--              базальта, обсидиановые осколки, две дымящие фумаролы
-- ~1100 деталей на три локации (второй проход: гуще и грибы крупнее), 3 эмиттера, ламп нет.
--
-- ЗАПУСК: вставить в консоль (Edit) целиком; откат Ctrl+Z.
local CHS = game:GetService("ChangeHistoryService")
local map = workspace.Map
local rng = Random.new(6178)

local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local PLASTIC, NEON, GLASS, GRASS, WOOD, SLATE, BASALT = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Grass, Enum.Material.Wood, Enum.Material.Slate, Enum.Material.Basalt
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local UP = CFrame.Angles(0, 0, math.rad(90))

local function raw(parent, p, size, cf, color, mat)
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or PLASTIC
	p.Parent = parent
	return p
end
local function part(parent, shape, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Shape = shape
	if shape == BALL and (size.X ~= size.Y or size.Y ~= size.Z) then
		p.Shape = BLOCK
		local mesh = Instance.new("SpecialMesh"); mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = p
	end
	return raw(parent, p, size, cf, color, mat)
end
local function corner(parent, size, cf, color, mat) return raw(parent, Instance.new("CornerWedgePart"), size, cf, color, mat) end
local function pyramid(parent, w, h, cf, color, mat)
	for k = 0, 3 do
		corner(parent, Vector3.new(w / 2, h, w / 2), cf * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(-w / 4, h / 2, w / 4), color, mat)
	end
end

-- x камня тропы у этого z
local pathStones = {}
for _, p in ipairs(map.Path:GetChildren()) do if p:IsA("BasePart") then table.insert(pathStones, p) end end
local function pathX(z)
	local best, bx = math.huge, 0
	for _, p in ipairs(pathStones) do
		local d = math.abs(p.Position.Z - z)
		if d < best then best, bx = d, p.Position.X end
	end
	return bx
end
-- половина ширины коридора у этого z (грань стены)
local function halfWidth(z)
	local hw = 60
	for _, p in ipairs(map.Walls:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Y > 40 and math.abs(p.Position.Z - z) < p.Size.Z / 2 and p.Position.X > 0 then
			hw = p.Position.X - p.Size.X / 2
		end
	end
	return hw
end

-- Границы локаций ПОСЛЕ ужатия карты ×0.8 (сентябрь 2026): те же, что
-- в Config.zones. Сам декор строится в прежних студах — на ужатой карте
-- он читается крупнее, чего владелец и просил («грибы побольше»).
local ZONES = {
	{ key = "6_mushroom", theme = "mushroom", z0 = 2518.8, z1 = 3073.2 },
	{ key = "7_crystal",  theme = "crystal",  z0 = 3073.2, z1 = 3703.2 },
	{ key = "8_volcano",  theme = "volcano",  z0 = 3703.2, z1 = 4408.8 },
}

----------------------------------------------------------------
-- грибы
----------------------------------------------------------------
local CAPS = { C(214, 70, 70), C(150, 90, 220), C(80, 190, 220), C(246, 190, 60), C(236, 110, 160) }
local MOSS, MOSS2 = C(84, 132, 78), C(104, 160, 88)
-- Гриб: ножка с кольцом-юбкой, шляпка, пластинки снизу (диск темнее
-- шляпки), три-четыре пятна; светящиеся — с неоновым ободом снизу.
-- Второй проход (владелец: «грибы более детальные и чуть побольше»).
local function smallMushroom(m, x, z, h, d, cap, glow)
	h, d = h * 1.3, d * 1.35
	part(m, CYL, Vector3.new(h, d * 0.42, d * 0.42), CFrame.new(x, h / 2, z) * UP, C(238, 228, 210))
	part(m, CYL, Vector3.new(0.25, d * 0.6, d * 0.6), CFrame.new(x, h * 0.62, z) * UP, C(226, 214, 192))
	part(m, BALL, Vector3.new(d, d * 0.6, d), CFrame.new(x, h + d * 0.12, z), cap)
	part(m, CYL, Vector3.new(0.14, d * 0.86, d * 0.86), CFrame.new(x, h + 0.02, z) * UP, glow or cap:Lerp(C(40, 30, 40), 0.45), glow and NEON or PLASTIC)
	for i = 1, 3 do
		local a = i * 2.1 + x
		part(m, BALL, Vector3.new(d * 0.22, d * 0.1, d * 0.22), CFrame.new(x + math.cos(a) * d * 0.28, h + d * 0.36, z + math.sin(a) * d * 0.28), C(250, 244, 232))
	end
end
local function fairyRing(m, x, z)
	part(m, BALL, Vector3.new(11, 0.9, 10), CFrame.new(x, 0.1, z), MOSS, GRASS)
	local n = rng:NextInteger(7, 9)
	local r = rng:NextNumber(3.6, 4.8)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		smallMushroom(m, x + math.cos(a) * r, z + math.sin(a) * r, rng:NextNumber(1.0, 2.0), rng:NextNumber(1.3, 2.3),
			CAPS[rng:NextInteger(1, #CAPS)], (i % 3 == 0) and C(230, 240, 255) or nil)
	end
end
local function sporeStalks(m, x, z)
	part(m, BALL, Vector3.new(7, 0.8, 6), CFrame.new(x, 0.1, z), MOSS2, GRASS)
	for i = 1, rng:NextInteger(3, 5) do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0.6, 2.4)
		local h = rng:NextNumber(2.2, 4.4)
		local sx, sz = x + math.cos(a) * d, z + math.sin(a) * d
		part(m, CYL, Vector3.new(h, 0.28, 0.28), CFrame.new(sx, h / 2, sz) * UP * CFrame.Angles(0, 0, rng:NextNumber(-0.15, 0.15)), C(200, 214, 190))
		part(m, BALL, Vector3.new(1, 1, 1) * rng:NextNumber(0.8, 1.4), CFrame.new(sx, h + 0.4, sz), (i % 2 == 0) and C(150, 230, 255) or C(200, 150, 255), NEON)
	end
	smallMushroom(m, x + 2.4, z - 1.8, 1.2, 1.5, CAPS[rng:NextInteger(1, #CAPS)])
end
local function shelfLog(m, x, z)
	local yaw = rng:NextNumber(0, 3.14)
	local len = rng:NextNumber(8, 12)
	local cf = CFrame.new(x, 1.1, z) * CFrame.Angles(0, yaw, 0)
	part(m, CYL, Vector3.new(len, 2.2, 2.2), cf, C(96, 68, 48), WOOD)
	part(m, CYL, Vector3.new(0.3, 2.0, 2.0), cf * CFrame.new(len / 2 + 0.05, 0, 0), C(150, 116, 84), WOOD)
	part(m, BALL, Vector3.new(len * 0.7, 0.6, 2.4), cf * CFrame.new(0, 1.0, 0), MOSS2, GRASS)
	for i = 1, 3 do
		local t = (i - 2) * len * 0.3
		part(m, BALL, Vector3.new(1.8, 0.7, 2.6), cf * CFrame.new(t, 0.5, 1.3) * CFrame.Angles(math.rad(-30), 0, 0), C(236, 170, 90))
	end
	smallMushroom(m, x + 3, z + 3, 1.4, 1.8, CAPS[rng:NextInteger(1, #CAPS)], C(230, 240, 255))
end
local function puddle(m, x, z)
	local d = rng:NextNumber(5, 8)
	local p = part(m, CYL, Vector3.new(0.2, d, d), CFrame.new(x, 0.12, z) * UP, C(120, 96, 180), GLASS)
	p.Transparency = 0.3
	part(m, BALL, Vector3.new(2, 0.3, 2), CFrame.new(x + d * 0.25, 0.28, z - d * 0.1), C(130, 200, 120))
	part(m, BALL, Vector3.new(1.5, 0.3, 1.5), CFrame.new(x - d * 0.3, 0.28, z + d * 0.2), C(150, 210, 140))
	smallMushroom(m, x + d * 0.6, z + d * 0.4, 1.0, 1.4, CAPS[rng:NextInteger(1, #CAPS)])
end
local function tallMushroom(m, x, z)
	local h, d = rng:NextNumber(6, 8), rng:NextNumber(6, 8.5)
	local cap = CAPS[rng:NextInteger(1, #CAPS)]
	part(m, CYL, Vector3.new(h, 1.9, 1.9), CFrame.new(x, h / 2, z) * UP, C(238, 228, 210))
	part(m, CYL, Vector3.new(0.4, 2.7, 2.7), CFrame.new(x, h * 0.66, z) * UP, C(226, 214, 192))
	part(m, BALL, Vector3.new(2.8, 1.2, 2.8), CFrame.new(x, 0.5, z), C(226, 214, 192))
	part(m, BALL, Vector3.new(d, d * 0.55, d), CFrame.new(x, h + d * 0.1, z), cap)
	part(m, CYL, Vector3.new(0.2, d * 0.9, d * 0.9), CFrame.new(x, h - 0.02, z) * UP, C(230, 240, 255), NEON)
	for i = 1, 5 do
		local a = i * 1.26 + x
		local r = d * rng:NextNumber(0.18, 0.34)
		part(m, BALL, Vector3.new(1.3, 0.45, 1.3), CFrame.new(x + math.cos(a) * r, h + d * 0.3 + (0.34 - r / d) * 1.5, z + math.sin(a) * r), C(250, 244, 232))
	end
	part(m, BALL, Vector3.new(7, 0.9, 6), CFrame.new(x, 0.1, z), MOSS, GRASS)
	smallMushroom(m, x + 3.2, z + 1.5, 1.2, 1.5, cap)
	smallMushroom(m, x - 2.6, z - 2.2, 0.9, 1.2, CAPS[rng:NextInteger(1, #CAPS)], C(230, 240, 255))
end
local MUSHROOM = { fairyRing, sporeStalks, shelfLog, puddle, fairyRing, sporeStalks, tallMushroom }

----------------------------------------------------------------
-- кристаллы
----------------------------------------------------------------
local CRY = { C(120, 220, 255), C(200, 120, 255), C(150, 230, 255), C(230, 150, 255) }
local STONE, STONE2 = C(118, 128, 156), C(100, 108, 136)
local function shard(m, x, y, z, h, yaw, pitch, color, mat)
	local p = part(m, BLOCK, Vector3.new(h * 0.26, h, h * 0.26), CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, math.rad(45), 0), color, mat)
	if mat == GLASS then p.Transparency = 0.15 end
	return p
end
local function druse(m, x, z)
	part(m, BALL, Vector3.new(6.5, 2.2, 5.5), CFrame.new(x, 0.6, z), STONE, SLATE)
	for i = 1, rng:NextInteger(3, 6) do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0, 1.8)
		local h = rng:NextNumber(1.8, 4.6)
		shard(m, x + math.cos(a) * d, 1.2 + h * 0.4, z + math.sin(a) * d, h, a, rng:NextNumber(-0.5, 0.5), CRY[rng:NextInteger(1, #CRY)], (i % 3 == 0) and NEON or GLASS)
	end
end
local function veins(m, x, z)
	local color = CRY[rng:NextInteger(1, #CRY)]
	for i = 1, 3 do
		local a = i * 2.09 + rng:NextNumber(-0.4, 0.4)
		local len = rng:NextNumber(4, 7)
		part(m, BLOCK, Vector3.new(len, 0.14, 0.4), CFrame.new(x + math.cos(a) * len / 2, 0.07, z + math.sin(a) * len / 2) * CFrame.Angles(0, -a, 0), color, NEON)
		part(m, BLOCK, Vector3.new(len * 0.5, 0.14, 0.3), CFrame.new(x + math.cos(a) * len, 0.07, z + math.sin(a) * len) * CFrame.Angles(0, -a + 0.7, 0) * CFrame.new(len * 0.25, 0, 0), color, NEON)
	end
	part(m, BALL, Vector3.new(1.4, 1.0, 1.4), CFrame.new(x, 0.4, z), color, NEON)
end
local function stalagmites(m, x, z)
	part(m, BALL, Vector3.new(7, 1.4, 6), CFrame.new(x, 0.3, z), STONE2, SLATE)
	for i = 1, 3 do
		local a = i * 2.1
		local h = rng:NextNumber(2, 4.2)
		pyramid(m, h * 0.7, h, CFrame.new(x + math.cos(a) * 1.8, 0.6, z + math.sin(a) * 1.8) * CFrame.Angles(0, a, 0), STONE)
	end
	shard(m, x, 1.6, z, 2.4, 0.4, 0, CRY[2], NEON)
end
local function gems(m, x, z)
	for i = 1, rng:NextInteger(5, 7) do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0.5, 3.2)
		local s = rng:NextNumber(0.5, 0.9)
		part(m, BALL, Vector3.new(s, s, s), CFrame.new(x + math.cos(a) * d, s * 0.35, z + math.sin(a) * d), CRY[rng:NextInteger(1, #CRY)], NEON)
	end
end
local function crystalFlower(m, x, z)
	part(m, BALL, Vector3.new(5, 1.6, 5), CFrame.new(x, 0.5, z), STONE2, SLATE)
	local color = CRY[rng:NextInteger(1, #CRY)]
	for i = 1, 6 do
		local a = i * 1.047
		shard(m, x + math.cos(a) * 0.9, 2.6, z + math.sin(a) * 0.9, 5.2, a, math.rad(35), color, (i % 2 == 0) and NEON or GLASS)
	end
	shard(m, x, 3.6, z, 6.6, 0, 0, C(230, 250, 255), NEON)
end
local CRYSTAL = { druse, veins, stalagmites, gems, druse, crystalFlower, veins }

----------------------------------------------------------------
-- вулкан
----------------------------------------------------------------
local ASH, ASH2, LAVA, LAVA2 = C(48, 44, 46), C(66, 60, 60), C(255, 110, 20), C(255, 170, 40)
local emitters = 0
local function lavaCrack(m, x, z)
	local a = rng:NextNumber(0, 6.28)
	local px, pz = x, z
	for i = 1, 5 do
		local len = rng:NextNumber(5, 9)
		local nx, nz = px + math.cos(a) * len, pz + math.sin(a) * len
		local cf = CFrame.new((px + nx) / 2, 0.08, (pz + nz) / 2) * CFrame.Angles(0, -a, 0)
		part(m, BLOCK, Vector3.new(len + 0.6, 0.12, 2.2), cf, ASH2, BASALT)
		part(m, BLOCK, Vector3.new(len, 0.18, 0.9), cf, (i % 2 == 0) and LAVA or LAVA2, NEON)
		px, pz = nx, nz
		a += rng:NextNumber(-1.1, 1.1)
	end
end
local function emberPile(m, x, z)
	for i = 1, 3 do
		local a, d = i * 2.1, rng:NextNumber(0.6, 1.6)
		part(m, BALL, Vector3.new(3.2, 1.4, 2.8), CFrame.new(x + math.cos(a) * d, 0.5, z + math.sin(a) * d) * CFrame.Angles(0, a, 0), (i == 2) and ASH2 or ASH, BASALT)
	end
	for i = 1, 4 do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(0.4, 2.2)
		local s = rng:NextNumber(0.5, 0.9)
		part(m, BALL, Vector3.new(s, s * 0.7, s), CFrame.new(x + math.cos(a) * d, 0.9, z + math.sin(a) * d), (i % 2 == 0) and LAVA or LAVA2, NEON)
	end
end
local function basaltStubs(m, x, z)
	for i = 1, rng:NextInteger(4, 6) do
		local a, d = i * 1.1 + rng:NextNumber(-0.3, 0.3), rng:NextNumber(0.8, 2.4)
		local h = rng:NextNumber(1.4, 5.0)
		local w = rng:NextNumber(1.8, 2.6)
		part(m, CYL, Vector3.new(h, w, w), CFrame.new(x + math.cos(a) * d, h / 2, z + math.sin(a) * d) * UP, (i % 2 == 0) and C(58, 56, 62) or C(72, 70, 76), BASALT)
	end
end
local function obsidianShards(m, x, z)
	part(m, BALL, Vector3.new(5.5, 1.6, 4.5), CFrame.new(x, 0.4, z), ASH2, BASALT)
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(-0.3, 0.3)
		local h = rng:NextNumber(2, 4.4)
		part(m, BLOCK, Vector3.new(h * 0.28, h, h * 0.28), CFrame.new(x + math.cos(a) * 1.2, 0.8 + h * 0.4, z + math.sin(a) * 1.2) * CFrame.Angles(0, a, 0) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, 0) * CFrame.Angles(0, math.rad(45), 0), C(30, 28, 36))
	end
	part(m, BALL, Vector3.new(0.8, 0.5, 0.8), CFrame.new(x + 1.8, 0.9, z - 1.4), LAVA, NEON)
end
local function fumarole(m, x, z)
	pyramid(m, 6, 3.6, CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), ASH, BASALT)
	local mouth = part(m, CYL, Vector3.new(0.4, 2.2, 2.2), CFrame.new(x, 3.2, z) * UP, LAVA, NEON)
	if emitters < 3 then
		emitters += 1
		local s = Instance.new("ParticleEmitter")
		s.Texture = "rbxasset://textures/particles/smoke_main.dds"
		s.Color = ColorSequence.new(C(120, 110, 110), C(180, 176, 176))
		s.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) })
		s.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		s.Lifetime = NumberRange.new(3, 5)
		s.Rate = 2
		s.Speed = NumberRange.new(3, 5)
		s.SpreadAngle = Vector2.new(12, 12)
		s.Parent = mouth
	end
	emberPile(m, x + 4, z + 3)
end
local VOLCANO = { lavaCrack, emberPile, basaltStubs, obsidianShards, lavaCrack, fumarole, emberPile }

----------------------------------------------------------------
-- раскладка
----------------------------------------------------------------
local SETS = { mushroom = MUSHROOM, crystal = CRYSTAL, volcano = VOLCANO }
local total = 0
local function layout(zone)
	local folder = map.Scenery[zone.key]
	local old = folder:FindFirstChild(zone.theme .. "_floor"); if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = zone.theme .. "_floor"; m.Parent = folder
	local set = SETS[zone.theme]
	local placed = {}
	local z = zone.z0 + 40
	local i = 0
	-- на каждом шаге по z — кучка слева от тропы и (в семи случаях из
	-- десяти) кучка справа: одна на полсотни студов читалась пусто
	while z < zone.z1 - 30 do
		local hw = halfWidth(z)
		local px = pathX(z)
		for _, side in ipairs({ -1, 1 }) do
			local x
			for _ = 1, 30 do
				local cand = side < 0 and rng:NextNumber(-(hw - 26), px - 20) or rng:NextNumber(px + 20, hw - 26)
				if math.abs(cand) > hw - 26 then continue end
				local ok = true
				for _, q in ipairs(placed) do
					if (Vector2.new(cand, z + side * 9) - q).Magnitude < 24 then ok = false break end
				end
				if ok then x = cand break end
			end
			if x then
				i += 1
				set[(i - 1) % #set + 1](m, x, z + side * 9)
				table.insert(placed, Vector2.new(x, z + side * 9))
			end
		end
		z += rng:NextNumber(34, 46)
	end
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then total += 1 end end
	return i
end

CHS:SetWaypoint("floor decor: before")
local out = {}
for _, zone in ipairs(ZONES) do table.insert(out, zone.theme .. ": " .. layout(zone) .. " кучек") end
CHS:SetWaypoint("floor decor: after")
return table.concat(out, ", ") .. (" — %d деталей"):format(total)
