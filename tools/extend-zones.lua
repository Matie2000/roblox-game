-- УДЛИНЕНИЕ ЛОКАЦИЙ С ТЕМ ЖЕ УБРАНСТВОМ — «плитками» (Edit, MCP execute_luau
-- или командная строка Studio; `require` не нужен, всё в одном файле).
--
-- Отличие от tools/stretch-zones.lua: та растяжка РАЗРЕЖАЕТ декор (кластеры
-- переезжают на растянутые места, между ними пустота), эта — ПОВТОРЯЕТ его.
-- Владелец (16 сентября 2026, ночь): «в 1.8 раза длиннее локи, и чтобы
-- визуал оставался таким же — просто увеличь длину и добавь на эту длину
-- такой же интерьер, как на локе был».
--
-- Как: локация k из [z0, z1] длиной L становится [z0', z0' + F·L].
--   * ДЛИННОЕ вдоль Z (земля, стены, изнанка, полосы воды и песка, подложки
--     и карнизы кладки, любая полоса ≥ LONG студов) — тянется за оба конца
--     кусочно-линейным ремапом, как раньше: щелей не бывает.
--   * КОМПАКТНОЕ (декор, кирпичи, камни тропы, задник) — переезжает на сдвиг
--     своей локации целиком, форма не меняется, а всё, что стояло в первых
--     (F − 1)·L студах локации, КЛОНИРУЕТСЯ на L вперёд — и хвост локации
--     [z0' + L, z1'] получает ту же плотность и тот же набор, что её начало.
--     Шов один, на старом конце локации, и там встречаются «конец» и «начало»
--     одной и той же локации — того же цвета и того же набора.
--   * Камни тропы — особый случай: клон куска тропы дал бы скачок кривой
--     на шве. Камни растягиваются по ремапу (кривая цела, шаг ×F), и в каждый
--     промежуток между соседями вставляется клон предыдущего камня по
--     середине: шаг снова ≈ 0.9 от прежнего.
--   * Мост через океан не трогается: его сносит и кладёт заново
--     tools/build-bridge.lua под новые границы.
--   * Всё за концом карты едет на общий сдвиг. Layout.ZoneEnd переписывается.
--     Config.zones (z0/z1, spots) править руками после.
--   * КЛАДКА СТЕН (<тема>_masonry) НЕ ТРОГАЕТСЯ — после прогона её
--     пересобирает tools/build-masonry.lua. Первый прогон вёз кирпичи
--     плитками: грань стены внутри локации ступенчатая, и клоны легли
--     в стену или повисли перед ней (тёмные проёмы в океане, грибах,
--     пещере, вулкане), а кирпичи длиннее LONG (джунгли, сакура после
--     прежних растяжек по кирпичу) растянулись брусьями поверх соседей.
-- DRY = true — только счёт, без правок.
local DRY = true
local F = 1.8
local OLD = { 576, 876, 1213.2, 1821.9, 2309.7, 2884.6, 3572.1, 4391.1, 5350.7 }
local NZ = #OLD - 1
local NEW = { OLD[1] }
for i = 1, NZ do NEW[i + 1] = NEW[i] + (OLD[i + 1] - OLD[i]) * F end
local END, NEWEND = OLD[NZ + 1], NEW[NZ + 1]
local DELTA = NEWEND - END
local LONG = 40          -- полоса от стольких студов вдоль Z тянется, не переезжает
-- (в земле, стенах и изнанке порога длины НЕТ: тянется всё вдоль Z, см. ниже)
local SEA_LONG = 15      -- полосы воды и песка (17.5) тянутся, пена (7–13) и камни едут

local function zoneOf(z)
	if z < OLD[1] then return nil end
	for k = 1, NZ do
		if z < OLD[k + 1] then return k end
	end
	return NZ + 1
end
local function remap(z)
	if z <= OLD[1] then return z end
	if z >= END then return z + DELTA end
	local k = zoneOf(z)
	return NEW[k] + (z - OLD[k]) * F
end
-- сдвиг компактного: своя локация едет целиком на NEW[k] − OLD[k]
local function shiftOf(z)
	local k = zoneOf(z)
	if not k then return 0 end
	if k > NZ then return DELTA end
	return NEW[k] - OLD[k]
end
-- клон: если центр стоял в первых (F−1)·L студах локации — повторить на L вперёд
local function cloneOffset(z)
	local k = zoneOf(z)
	if not k or k > NZ then return nil end
	local L = OLD[k + 1] - OLD[k]
	if z < OLD[k] + (F - 1) * L then return L end
	return nil
end

local stats = { moved = 0, stretched = 0, cloned = 0, models = 0, clustersRigid = 0, clustersLong = 0, pathStones = 0, pathAdded = 0, skipped = 0, unions = 0 }
-- UnionOperation из песочницы MCP не клонируется («cannot extend Capabilities»):
-- всё, где есть юнион (84 бурых гриба из Store в грибах), только переезжает.
local function hasUnion(parts)
	for _, p in ipairs(parts) do if p:IsA("UnionOperation") then return true end end
	return false
end

local function zInfo(p)
	local cf, sz = p.CFrame, p.Size
	local rx, ux, lx = math.abs(cf.RightVector.Z), math.abs(cf.UpVector.Z), math.abs(cf.LookVector.Z)
	local half = rx * sz.X / 2 + ux * sz.Y / 2 + lx * sz.Z / 2
	local axis = (rx >= ux and rx >= lx) and "X" or (ux >= lx and "Y" or "Z")
	local along = math.max(rx, ux, lx)
	return half, axis, along
end
local function isRound(p)
	if p:IsA("Part") and (p.Shape == Enum.PartType.Ball or p.Shape == Enum.PartType.Cylinder) then return true end
	local m = p:FindFirstChildWhichIsA("SpecialMesh")
	return m ~= nil and m.MeshType == Enum.MeshType.Sphere
end
local function stretchPart(p)
	local half, axis, along = zInfo(p)
	local z = p.Position.Z
	local a, b = remap(z - half), remap(z + half)
	local newHalf = (b - a) / 2
	local k = newHalf / half
	if not DRY then
		local sz = p.Size
		if axis == "X" then sz = Vector3.new(sz.X * k, sz.Y, sz.Z)
		elseif axis == "Y" then sz = Vector3.new(sz.X, sz.Y * k, sz.Z)
		else sz = Vector3.new(sz.X, sz.Y, sz.Z * k) end
		p.Size = sz
		p.CFrame = p.CFrame + Vector3.new(0, 0, (a + b) / 2 - z)
	end
	stats.stretched += 1
end
local function isLong(p, minLen)
	local half, _, along = zInfo(p)
	return half * 2 >= minLen and along > 0.9 and not isRound(p)
end
-- одиночная компактная деталь: переезд плюс клон
local function tilePart(p)
	local z = p.Position.Z
	local dz = shiftOf(z)
	local off = cloneOffset(z)
	if off and p:IsA("UnionOperation") then off = nil; stats.unions += 1 end
	if not DRY then
		if dz ~= 0 then p.CFrame = p.CFrame + Vector3.new(0, 0, dz) end
		if off then
			local c = p:Clone()
			c.CFrame = p.CFrame + Vector3.new(0, 0, off)
			c.Parent = p.Parent
		end
	end
	stats.moved += 1
	if off then stats.cloned += 1 end
end
-- группа деталей едет целиком по центроиду; клон группы — в модель-близнец
local function tileGroup(parts, parentForClone, name)
	local cz, n = 0, 0
	for _, p in ipairs(parts) do cz += p.Position.Z; n += 1 end
	if n == 0 then return end
	cz /= n
	local dz = shiftOf(cz)
	local off = cloneOffset(cz)
	if off and hasUnion(parts) then off = nil; stats.unions += n end
	if not DRY then
		local twin
		if off then
			twin = Instance.new("Model")
			twin.Name = name or "ext"
		end
		for _, p in ipairs(parts) do
			if dz ~= 0 then p.CFrame = p.CFrame + Vector3.new(0, 0, dz) end
			if twin then
				local c = p:Clone()
				c.CFrame = p.CFrame + Vector3.new(0, 0, off)
				c.Parent = twin
			end
		end
		if twin then twin.Parent = parentForClone end
	end
	stats.moved += n
	if off then stats.cloned += n end
end
-- целая модель-украшение: переезд и клон модели целиком
local function tileModel(m, parts)
	local cz = 0
	for _, p in ipairs(parts) do cz += p.Position.Z end
	cz /= #parts
	local dz = shiftOf(cz)
	local off = cloneOffset(cz)
	if off and hasUnion(parts) then off = nil; stats.unions += #parts end
	if not DRY then
		if dz ~= 0 then m:PivotTo(m:GetPivot() + Vector3.new(0, 0, dz)) end
		if off then
			local c = m:Clone()
			c:PivotTo(m:GetPivot() + Vector3.new(0, 0, off))
			c.Parent = m.Parent
		end
	end
	stats.moved += #parts
	if off then stats.cloned += #parts end
end

local function clusters(parts)
	local cell = 6
	local grid, boxes = {}, {}
	for i, p in ipairs(parts) do
		local cf, sz = p.CFrame, p.Size
		local hx = math.abs(cf.RightVector.X) * sz.X / 2 + math.abs(cf.UpVector.X) * sz.Y / 2 + math.abs(cf.LookVector.X) * sz.Z / 2
		local hy = math.abs(cf.RightVector.Y) * sz.X / 2 + math.abs(cf.UpVector.Y) * sz.Y / 2 + math.abs(cf.LookVector.Y) * sz.Z / 2
		local hz = math.abs(cf.RightVector.Z) * sz.X / 2 + math.abs(cf.UpVector.Z) * sz.Y / 2 + math.abs(cf.LookVector.Z) * sz.Z / 2
		local c = cf.Position
		boxes[i] = { c.X - hx, c.X + hx, c.Y - hy, c.Y + hy, c.Z - hz, c.Z + hz }
		for gx = math.floor((c.X - hx) / cell), math.floor((c.X + hx) / cell) do
			for gy = math.floor((c.Y - hy) / cell), math.floor((c.Y + hy) / cell) do
				for gz = math.floor((c.Z - hz) / cell), math.floor((c.Z + hz) / cell) do
					local key = gx .. ":" .. gy .. ":" .. gz
					local b = grid[key]; if not b then b = {}; grid[key] = b end
					b[#b + 1] = i
				end
			end
		end
	end
	local parent = {}
	for i = 1, #parts do parent[i] = i end
	local function find(i) while parent[i] ~= i do parent[i] = parent[parent[i]]; i = parent[i] end return i end
	local PAD = 0.35
	for _, bucket in pairs(grid) do
		for a = 1, #bucket do
			local i = bucket[a]; local bi = boxes[i]
			for b = a + 1, #bucket do
				local j = bucket[b]
				if find(i) ~= find(j) then
					local bj = boxes[j]
					if bi[1] <= bj[2] + PAD and bj[1] <= bi[2] + PAD and bi[3] <= bj[4] + PAD and bj[3] <= bi[4] + PAD and bi[5] <= bj[6] + PAD and bj[5] <= bi[6] + PAD then
						parent[find(i)] = find(j)
					end
				end
			end
		end
	end
	local groups = {}
	for i = 1, #parts do
		local r = find(i)
		local g = groups[r]; if not g then g = { parts = {}, zmin = math.huge, zmax = -math.huge }; groups[r] = g end
		g.parts[#g.parts + 1] = parts[i]
		g.zmin = math.min(g.zmin, boxes[i][5]); g.zmax = math.max(g.zmax, boxes[i][6])
	end
	return groups
end
local function partsOf(inst)
	local out = {}
	if inst:IsA("BasePart") then out[1] = inst end
	for _, d in ipairs(inst:GetDescendants()) do if d:IsA("BasePart") then out[#out + 1] = d end end
	return out
end
local function inRange(parts)
	for _, p in ipairs(parts) do if p.Position.Z > OLD[1] - 1 then return true end end
	return false
end
local LONG_CLUSTER = 100
local RIGID_MODEL = 120   -- модель до стольких деталей — одно украшение, едет и клонируется целиком
local function sceneryModel(m)
	local parts = partsOf(m)
	if #parts == 0 or not inRange(parts) then stats.skipped += 1; return end
	stats.models += 1
	if #parts <= RIGID_MODEL then
		tileModel(m, parts)
		stats.clustersRigid += 1
		return
	end
	for _, g in pairs(clusters(parts)) do
		if g.zmax - g.zmin >= LONG_CLUSTER then
			stats.clustersLong += 1
			for _, p in ipairs(g.parts) do
				if isLong(p, LONG) then stretchPart(p) else tilePart(p) end
			end
		else
			stats.clustersRigid += 1
			tileGroup(g.parts, m, m.Name .. "_ext")
		end
	end
end

local CHS = game:GetService("ChangeHistoryService")
if not DRY then pcall(function() CHS:SetWaypoint("before zone extend") end) end
local map = workspace.Map

-- земля, стены, изнанка: ВСЁ, что лежит вдоль Z, тянется за оба конца —
-- и короткое тоже. Первый прогон тянул только от WALL_LONG (8), а куски
-- короче переезжали центром: полосы шва пола (3 студа) и шовные сегменты
-- стен (3–6) оказались между растянутыми соседями с щелями по 2–3.5 студа
-- с каждой стороны — провал в пол на 2.4 на КАЖДОЙ границе локаций и дыра
-- в стене пещера/вулкан на 4 студа (владелец утром: «почини стыки между
-- локами»). Заплатки: полосы дорощены до соседних плит, сегмент стены —
-- до границы локации, кладка пересобрана. Круглое и повёрнутое поперёк
-- (брус карниза, у которого длина на локальной X) по-прежнему едет.
for _, name in ipairs({ "Ground", "Walls", "Underside" }) do
	local f = map:FindFirstChild(name)
	if f then
		for _, ch in ipairs(f:GetChildren()) do
			local parts = partsOf(ch)
			if inRange(parts) then
				for _, p in ipairs(parts) do
					local _, _, along = zInfo(p)
					if along > 0.9 and not isRound(p) then stretchPart(p) else
						local z = p.Position.Z
						if not DRY then p.CFrame = p.CFrame + Vector3.new(0, 0, remap(z) - z) end
						stats.moved += 1
					end
				end
			else stats.skipped += 1 end
		end
	end
end

-- тропа: камни по ремапу плюс клон в каждый промежуток; мелочь тропы — кластерами
local path = map:FindFirstChild("Path")
if path then
	local stones = {}
	for _, ch in ipairs(path:GetChildren()) do
		if ch:IsA("BasePart") then
			if ch.Position.Z > OLD[1] - 1 then stones[#stones + 1] = ch end
		else
			sceneryModel(ch)
		end
	end
	table.sort(stones, function(a, b) return a.Position.Z < b.Position.Z end)
	local newZ = {}
	for i, s in ipairs(stones) do
		newZ[i] = remap(s.Position.Z)
		if not DRY then s.CFrame = s.CFrame + Vector3.new(0, 0, newZ[i] - s.Position.Z) end
		stats.pathStones += 1
	end
	if not DRY then
		for i = 1, #stones - 1 do
			local a, b = stones[i], stones[i + 1]
			local mid = (a.Position + b.Position) / 2
			local c = a:Clone()
			c.CFrame = a.CFrame + (mid - a.Position)
			c.Parent = path
			stats.pathAdded += 1
		end
	else
		stats.pathAdded = math.max(0, #stones - 1)
	end
end

-- убранство локаций: кладка — по деталям, остальное — моделями и кластерами;
-- мост не трогаем (перекладывается). МОРЕ — БЕЗ КЛОНОВ: отмели у торцов —
-- примета конца локации, клон начала положил бы их посреди воды, а новый
-- торец остался бы без них. Полосы воды и песка тянутся, пена и камни
-- едут по ремапу (реже в 1.8 раза — на воде это не читается).
local scenery = map:FindFirstChild("Scenery")
if scenery then
	for _, zone in ipairs(scenery:GetChildren()) do
		if zone.Name == "Sea" then
			for _, ch in ipairs(zone:GetChildren()) do
				if ch.Name == "Bridge" then
					stats.skipped += 1
				else
					for _, p in ipairs(partsOf(ch)) do
						if p.Position.Z > OLD[1] - 1 then
							if isLong(p, SEA_LONG) then stretchPart(p) else
								local z = p.Position.Z
								if not DRY then p.CFrame = p.CFrame + Vector3.new(0, 0, remap(z) - z) end
								stats.moved += 1
							end
						end
					end
				end
			end
		elseif zone.Name ~= "0_base" then
			for _, m in ipairs(zone:GetChildren()) do
				-- кладка остаётся как есть и пересобирается строителем (см. шапку)
				if m.Name:match("_masonry$") then stats.skipped += 1 else sceneryModel(m) end
			end
		end
	end
end

-- задник: острова, облака, птицы — единицами
local backdrop = map:FindFirstChild("Backdrop")
if backdrop then
	for _, group in ipairs(backdrop:GetChildren()) do
		if group:IsA("BasePart") then
			if group.Position.Z > OLD[1] - 1 then tilePart(group) end
		elseif group:IsA("Model") then
			sceneryModel(group)
		else
			for _, ch in ipairs(group:GetChildren()) do
				if ch:IsA("BasePart") then
					if ch.Position.Z > OLD[1] - 1 then tilePart(ch) end
				else
					local parts = partsOf(ch)
					if #parts > 0 and inRange(parts) then tileModel(ch, parts); stats.models += 1 else stats.skipped += 1 end
				end
			end
		end
	end
end

local layout = map:FindFirstChild("Layout")
if layout and not DRY then
	local was = tonumber(layout:GetAttribute("ZoneEnd"))
	if was then layout:SetAttribute("ZoneEnd", remap(was)) end
end
if not DRY then pcall(function() CHS:SetWaypoint("after zone extend") end) end
local bounds = {}
for i = 1, NZ + 1 do bounds[i] = string.format("%.1f", NEW[i]) end
return string.format("DRY=%s F=%.2f bounds %s delta %.1f | moved %d stretched %d cloned %d models %d rigid %d long %d path %d+%d skipped %d unions-not-cloned %d",
	tostring(DRY), F, table.concat(bounds, " "), DELTA, stats.moved, stats.stretched, stats.cloned, stats.models,
	stats.clustersRigid, stats.clustersLong, stats.pathStones, stats.pathAdded, stats.skipped, stats.unions)
