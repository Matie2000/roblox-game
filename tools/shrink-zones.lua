--!nonstrict
-- УКОРОЧЕНИЕ ЛОКАЦИЙ 1…8 ×0.8 — СРЕЗОМ ХВОСТА (Edit, MCP execute_luau
-- или командная строка Studio; `require` не нужен, всё в одном файле).
--
-- 20 сентября 2026; владелец: «локации очень длинные — чуть покороче;
-- и чуть замедлить игроков, суммарную скорость, и локации чуть короче».
-- Родственник tools/extend-zones.lua и tools/stretch-zones.lua, но третий
-- приём: та РАЗРЕЖАЛА декор, та ПОВТОРЯЛА, эта его РЕЖЕТ. Не ремап: после
-- ×1.8 хвост каждой локации — клоны её начала, терять их не жалко,
-- а сжатие ремапом уплотнило бы декор и дало пересечения.
--
-- Как: локация k из [z0, z1] длиной L режется на C = z0 + F·L: всё, что
-- в хвосте [C, z1), удаляется, всё до C едет назад на сумму уже срезанных
-- хвостов S_k. Новый конец локации совпадает с новым началом следующей
-- (C_k − S_k = z0_{k+1} − S_{k+1}) — шов один, без щели.
--   * ДЕТАЛЬ ОТНОСИТСЯ К ЛОКАЦИИ по центру Z (в старых координатах).
--     База (Z < 576) не трогается; всё за старым концом карты (≥ 9170.5,
--     старые космос и небо) — тоже: их пересоберёт tools/build-zones-9-10
--     по новому Config. Задник — исключение, см. ниже.
--   * ДЛИННОЕ ВДОЛЬ Z (Map.Ground, Map.Walls, Map.Underside — без порога
--     длины, у брусьев карнизов длина на локальной X): пересекает C —
--     ОБРЕЗАЕТСЯ до C (размер и центр считаются от ИСХОДНОГО центра),
--     потом едет; целиком в хвосте — удаляется; целиком до C — едет.
--     Остаток короче студа остаётся (иначе у пола была бы щель).
--   * КОМПАКТНОЕ (модели убранства до RIGID_MODEL деталей — целиком,
--     крупнее — кластерами по касанию коробок, как в extend-zones; камни
--     тропы и Path/path_decor; кучки пола): центроид в хвосте — удалить,
--     до C — сдвинуть без изменения формы. Кластер, торчащий за C дальше
--     POKE студов, тоже удаляется: иначе крона дерева с конца джунглей
--     повисла бы над водой в начале океана. Кластер длиннее LONG_CLUSTER —
--     по деталям: длинное режется, компактное по центру.
--   * КЛАДКА (<тема>_masonry) и ДЕКОР НАД ЛОКАЦИЯМИ (overhead) сносятся:
--     кладку пересобирает tools/build-masonry.lua (1…8), overhead —
--     tools/build-overhead.lua по новому Config. Растяжки и срезы кладка
--     не переживает (грань стены ступенчатая), правило из NOTES.md.
--   * МОРЕ (Scenery.Sea): вырезается не хвост, а кусок ПЕРЕД дальней
--     отмелью — отмели у торцов океана делают переход к суше, и срез
--     хвоста оставил бы стену воды в 3.5 студа на границе с сакурой.
--     Полосы воды и песка режутся с обеих сторон куска, пена, камни
--     и водоросли — по центру. Мост сносится: его кладёт заново
--     tools/build-bridge.lua от камней тропы по новым границам.
--   * ЗАДНИК (Map.Backdrop): редкий, поэтому не режется, а едет ремапом
--     центра z' = z0'_k + (z − z0_k)·F внутри локаций и на −DELTA дальше
--     старого конца карты; модель — целиком по центроиду.
--   * Служебные папки (DigSpots, ZoneBarriers, Bounds, LooseSeeds, FX)
--     очищаются: сервер кладёт своё. Layout.ZoneEnd = конец неба по
--     новому Config, ZoneCount = 10.
-- DRY = true — только счёт, ничего не двигается. Waypoint до/после ставится
-- только не в DRY. Тул НЕ атомарен: упал на середине — сначала
-- ChangeHistoryService:Undo и сверка числа деталей, потом повтор.
-- Запуск: копия одним файлом в src/shared/ShrinkTool.luau, из песочницы
-- loadstring(Source) с setfenv, DRY снимается gsub-ом; файл удалить после.
--
-- История: 20 сентября 2026 — прогон на карте после ×1.8 (79 097 деталей):
-- переехало 31 675, обрезано 104, удалено 7 831 (+ кладка 5 225, overhead
-- 963, мост 2 737, море 46, тропа 517), кластеров 3 325 жёстких и 1 длинный
-- (борозды сада сакуры), швов заварено 13, камней тропы подведено 163;
-- 79 097 → 61 778, после пересборки кладки (1…8) и моста — 68 227. Границы
-- сошлись с Config.zones до 0.01. Пол/стены/изнанка проверены лучами
-- (4 125 / 8 250 / 2 061 без промаха), швы шагом 0.25.
local DRY = true
local F = 0.8
local OLD = { 576, 1116, 1723, 2818.6, 3696.7, 4731.5, 5969, 7443.2, 9170.5 }
local MAP_END = 11011.6 -- конец неба по новому Config.zones → Layout.ZoneEnd
local NZ = #OLD - 1
local CUT, SHIFT, NEW = {}, {}, { OLD[1] }
do
	local acc = 0
	for k = 1, NZ do
		local L = OLD[k + 1] - OLD[k]
		CUT[k] = OLD[k] + F * L
		SHIFT[k] = acc -- локация k едет на −SHIFT[k]
		acc += L - F * L
		NEW[k + 1] = NEW[k] + F * L
	end
end
local END = OLD[NZ + 1]
local DELTA = END - NEW[NZ + 1] -- сдвиг всего, что за старым концом карты (задник)

local LONG_CLUSTER = 100 -- кластер от стольких студов по Z — по деталям
local RIGID_MODEL = 120 -- модель до стольких деталей — одно украшение, едет целиком
local LONG_PART = 8 -- деталь убранства от стольких студов вдоль Z режется, короче — по центру
local POKE = 8 -- компактное, торчащее за срез дальше этого, удаляется
local PATH_BLEND = 120 -- камни тропы за столько студов до среза подводятся по X к следующей локации
local SEA_KEEP = 96 -- дальняя отмель океана (полосы песка и мелкой воды) остаётся

local stats = {
	moved = 0,
	cut = 0,
	deleted = 0,
	slivers = 0,
	poke = 0,
	models = 0,
	clustersRigid = 0,
	clustersLong = 0,
	masonry = 0,
	overhead = 0,
	bridge = 0,
	seaMoved = 0,
	seaCut = 0,
	seaDeleted = 0,
	backdropMoved = 0,
	runtime = 0,
	skipped = 0,
	welded = 0,
}
local notes = {} -- DRY: что после переезда торчит за шов (до POKE студов)
local pathStats = {
	moved = 0,
	cut = 0,
	deleted = 0,
	slivers = 0,
	poke = 0,
	models = 0,
	clustersRigid = 0,
	clustersLong = 0,
	skipped = 0,
	blended = 0,
	jumps = {},
}
local cur = stats -- куда пишут правила: коридор и убранство — в stats, тропа — в pathStats
local perZone = {}
for k = 1, NZ do
	perZone[k] = { moved = 0, cut = 0, deleted = 0 }
end
local function tally(k, what, n)
	if k and perZone[k] then
		perZone[k][what] += n or 1
	end
end

local function zoneOf(z)
	if z < OLD[1] then
		return nil
	end
	for k = 1, NZ do
		if z < OLD[k + 1] then
			return k
		end
	end
	return NZ + 1
end
-- ремап центра для задника
local function remapB(z)
	if z < OLD[1] then
		return z
	end
	if z >= END then
		return z - DELTA
	end
	local k = zoneOf(z)
	return NEW[k] + (z - OLD[k]) * F
end

local function zInfo(p)
	local cf, sz = p.CFrame, p.Size
	local rx, ux, lx =
		math.abs(cf.RightVector.Z), math.abs(cf.UpVector.Z), math.abs(cf.LookVector.Z)
	local half = rx * sz.X / 2 + ux * sz.Y / 2 + lx * sz.Z / 2
	local axis = (rx >= ux and rx >= lx) and "X" or (ux >= lx and "Y" or "Z")
	local along = math.max(rx, ux, lx)
	return half, axis, along
end
-- круглое не режется: шар, эллипсоид и цилиндр, лежащий ПОПЕРЁК. Цилиндр,
-- чья длина (локальная X) лежит вдоль Z, — это брус карниза на стене:
-- по длине он режется как брус (extend-zones считал его круглым и вёз
-- целиком — оттого брусья короче своих сегментов и с зазорами)
local function isRound(p)
	if p:IsA("Part") then
		if p.Shape == Enum.PartType.Ball then
			return true
		end
		if p.Shape == Enum.PartType.Cylinder then
			return math.abs(p.CFrame.RightVector.Z) < 0.9
		end
	end
	local m = p:FindFirstChildWhichIsA("SpecialMesh")
	return m ~= nil and m.MeshType == Enum.MeshType.Sphere
end
-- лежит ли деталь вдоль Z (тогда её можно резать по мировой Z)
local function alongZ(p, minLen)
	local half, _, along = zInfo(p)
	return half * 2 >= (minLen or 0) and along > 0.9 and not isRound(p)
end
local function movePart(p, dz)
	if dz ~= 0 and not DRY then
		p.CFrame = p.CFrame + Vector3.new(0, 0, dz)
	end
end
-- обрезать деталь по мировой Z: оставить [zmin, zmax] ∩ [lo, hi]; размер
-- и центр считаются от ИСХОДНОГО центра (правило разреза из NOTES.md)
local function trimPart(p, lo, hi)
	local half, axis = zInfo(p)
	local zc = p.Position.Z
	local a, b = math.max(zc - half, lo), math.min(zc + half, hi)
	local newHalf = (b - a) / 2
	if newHalf * 2 < 1 then
		cur.slivers += 1
	end
	if not DRY then
		local k = newHalf / half
		local sz = p.Size
		if axis == "X" then
			sz = Vector3.new(sz.X * k, sz.Y, sz.Z)
		elseif axis == "Y" then
			sz = Vector3.new(sz.X, sz.Y * k, sz.Z)
		else
			sz = Vector3.new(sz.X, sz.Y, sz.Z * k)
		end
		p.Size = sz
		p.CFrame = p.CFrame + Vector3.new(0, 0, (a + b) / 2 - zc)
	end
end
local function killPart(p)
	if not DRY then
		p:Destroy()
	end
end

-- длинная деталь коридора: срез хвоста своей локации по коробке, потом переезд
local function longRule(p)
	local half = zInfo(p)
	local zc = p.Position.Z
	local k = zoneOf(zc)
	if not k or k > NZ then
		cur.skipped += 1
		return
	end
	local zmin, zmax = zc - half, zc + half
	if zmin >= CUT[k] then
		killPart(p)
		cur.deleted += 1
		tally(k, "deleted")
		return
	end
	if zmax > CUT[k] then
		trimPart(p, -math.huge, CUT[k])
		cur.cut += 1
		tally(k, "cut")
	end
	movePart(p, -SHIFT[k])
	cur.moved += 1
	tally(k, "moved")
end
-- компактная деталь: по центру
local function compactRule(p)
	local zc = p.Position.Z
	local k = zoneOf(zc)
	if not k or k > NZ then
		cur.skipped += 1
		return
	end
	if zc >= CUT[k] then
		killPart(p)
		cur.deleted += 1
		tally(k, "deleted")
		return
	end
	movePart(p, -SHIFT[k])
	cur.moved += 1
	tally(k, "moved")
end
-- группа деталей едет или гибнет целиком по центроиду
local function groupRule(parts, zmax)
	local cz, n = 0, #parts
	if n == 0 then
		return
	end
	for _, p in ipairs(parts) do
		cz += p.Position.Z
	end
	cz /= n
	local k = zoneOf(cz)
	if not k or k > NZ then
		cur.skipped += n
		return
	end
	local kill = cz >= CUT[k]
	if not kill and zmax and zmax > CUT[k] + POKE then
		kill = true
		cur.poke += 1
	elseif not kill and zmax and zmax > CUT[k] + 2 then
		-- торчит за шов меньше POKE — остаётся, но в DRY об этом пишется
		local p = parts[1]
		notes[#notes + 1] = string.format(
			"z%d %s/%s +%.1f x%.0f",
			k,
			p.Parent and p.Parent.Name or "?",
			p.Name,
			zmax - CUT[k],
			p.Position.X
		)
	end
	if kill then
		for _, p in ipairs(parts) do
			killPart(p)
		end
		cur.deleted += n
		tally(k, "deleted", n)
		return
	end
	for _, p in ipairs(parts) do
		movePart(p, -SHIFT[k])
	end
	cur.moved += n
	tally(k, "moved", n)
end

local function clusters(parts)
	local cell = 6
	local grid, boxes = {}, {}
	for i, p in ipairs(parts) do
		local cf, sz = p.CFrame, p.Size
		local hx = math.abs(cf.RightVector.X) * sz.X / 2
			+ math.abs(cf.UpVector.X) * sz.Y / 2
			+ math.abs(cf.LookVector.X) * sz.Z / 2
		local hy = math.abs(cf.RightVector.Y) * sz.X / 2
			+ math.abs(cf.UpVector.Y) * sz.Y / 2
			+ math.abs(cf.LookVector.Y) * sz.Z / 2
		local hz = math.abs(cf.RightVector.Z) * sz.X / 2
			+ math.abs(cf.UpVector.Z) * sz.Y / 2
			+ math.abs(cf.LookVector.Z) * sz.Z / 2
		local c = cf.Position
		boxes[i] = { c.X - hx, c.X + hx, c.Y - hy, c.Y + hy, c.Z - hz, c.Z + hz }
		for gx = math.floor((c.X - hx) / cell), math.floor((c.X + hx) / cell) do
			for gy = math.floor((c.Y - hy) / cell), math.floor((c.Y + hy) / cell) do
				for gz = math.floor((c.Z - hz) / cell), math.floor((c.Z + hz) / cell) do
					local key = gx .. ":" .. gy .. ":" .. gz
					local b = grid[key]
					if not b then
						b = {}
						grid[key] = b
					end
					b[#b + 1] = i
				end
			end
		end
	end
	local parent = {}
	for i = 1, #parts do
		parent[i] = i
	end
	local function find(i)
		while parent[i] ~= i do
			parent[i] = parent[parent[i]]
			i = parent[i]
		end
		return i
	end
	local PAD = 0.35
	for _, bucket in pairs(grid) do
		for a = 1, #bucket do
			local i = bucket[a]
			local bi = boxes[i]
			for b = a + 1, #bucket do
				local j = bucket[b]
				if find(i) ~= find(j) then
					local bj = boxes[j]
					if
						bi[1] <= bj[2] + PAD
						and bj[1] <= bi[2] + PAD
						and bi[3] <= bj[4] + PAD
						and bj[3] <= bi[4] + PAD
						and bi[5] <= bj[6] + PAD
						and bj[5] <= bi[6] + PAD
					then
						parent[find(i)] = find(j)
					end
				end
			end
		end
	end
	local groups = {}
	for i = 1, #parts do
		local r = find(i)
		local g = groups[r]
		if not g then
			g = { parts = {}, zmin = math.huge, zmax = -math.huge }
			groups[r] = g
		end
		g.parts[#g.parts + 1] = parts[i]
		g.zmin = math.min(g.zmin, boxes[i][5])
		g.zmax = math.max(g.zmax, boxes[i][6])
	end
	return groups
end
local function partsOf(inst)
	local out = {}
	if inst:IsA("BasePart") then
		out[1] = inst
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			out[#out + 1] = d
		end
	end
	return out
end
local function inRange(parts)
	for _, p in ipairs(parts) do
		local z = p.Position.Z
		if z > OLD[1] - 1 and z < END then
			return true
		end
	end
	return false
end
local function boxZ(parts)
	local zmax = -math.huge
	for _, p in ipairs(parts) do
		local half = zInfo(p)
		zmax = math.max(zmax, p.Position.Z + half)
	end
	return zmax
end
-- модель убранства: целиком, кластерами или по деталям
local function sceneryModel(m)
	local parts = partsOf(m)
	if #parts == 0 or not inRange(parts) then
		cur.skipped += 1
		return
	end
	cur.models += 1
	if #parts <= RIGID_MODEL then
		cur.clustersRigid += 1
		groupRule(parts, boxZ(parts))
		return
	end
	for _, g in pairs(clusters(parts)) do
		if g.zmax - g.zmin >= LONG_CLUSTER then
			cur.clustersLong += 1
			for _, p in ipairs(g.parts) do
				if alongZ(p, LONG_PART) then
					longRule(p)
				else
					compactRule(p)
				end
			end
		else
			cur.clustersRigid += 1
			groupRule(g.parts, g.zmax)
		end
	end
end
-- модель без единой детали после среза — мусор (и вложенная тоже)
local function sweepEmpty(folder)
	if DRY then
		return
	end
	for _, m in ipairs(folder:GetDescendants()) do
		if (m:IsA("Model") or m:IsA("Folder")) and m.Parent and #partsOf(m) == 0 then
			m:Destroy()
		end
	end
end

local CHS = game:GetService("ChangeHistoryService")
if not DRY then
	pcall(function()
		CHS:SetWaypoint("before zone shrink")
	end)
end
local map = workspace.Map

-- земля, стены, изнанка: всё вдоль Z режется по коробке, компактное по центру
for _, name in ipairs({ "Ground", "Walls", "Underside" }) do
	local f = map:FindFirstChild(name)
	if f then
		for _, ch in ipairs(f:GetChildren()) do
			local parts = partsOf(ch)
			if inRange(parts) then
				for _, p in ipairs(parts) do
					if alongZ(p) then
						longRule(p)
					else
						compactRule(p)
					end
				end
			else
				cur.skipped += 1
			end
		end
	end
end

-- ШВЫ ЗАВАРИВАЮТСЯ. Старые стыки локаций несли волосяные щели (стена
-- 4731.5…4731.7, изнанка 1723.5…1723.8), а срез хвоста ровно по границе
-- их не закрывает: деталь, кончающаяся на новом шве, дорастает до
-- ближайшей начинающейся за ним в той же полосе (перекрытие по X и Y),
-- если щель от 0.02 до 1.5 студа — то же «дорощены до соседних плит»,
-- что делалось руками после ×1.8. После первого прогона: 13 швов,
-- щели 0.03…0.82.
local function extAxis(p, axisName)
	local cf, sz = p.CFrame, p.Size
	return math.abs(cf.RightVector[axisName]) * sz.X / 2
		+ math.abs(cf.UpVector[axisName]) * sz.Y / 2
		+ math.abs(cf.LookVector[axisName]) * sz.Z / 2
end
local function weldSeams()
	local welded = 0
	for i = 2, NZ + 1 do
		local s = NEW[i]
		for _, name in ipairs({ "Ground", "Walls", "Underside" }) do
			local enders, starters = {}, {}
			for _, p in ipairs(map[name]:GetChildren()) do
				if p:IsA("BasePart") then
					local half = zInfo(p)
					local z0, z1 = p.Position.Z - half, p.Position.Z + half
					if z1 <= s + 0.05 and z1 > s - 0.6 then
						enders[#enders + 1] = p
					end
					if z0 >= s - 0.05 and z0 < s + 1.5 then
						starters[#starters + 1] = p
					end
				end
			end
			for _, e in ipairs(enders) do
				local halfE, axis = zInfo(e)
				local ez1 = e.Position.Z + halfE
				local bestGap
				for _, st in ipairs(starters) do
					local gap = (st.Position.Z - zInfo(st)) - ez1
					local ox = math.min(
						e.Position.X + extAxis(e, "X"),
						st.Position.X + extAxis(st, "X")
					) - math.max(
						e.Position.X - extAxis(e, "X"),
						st.Position.X - extAxis(st, "X")
					)
					local oy = math.min(
						e.Position.Y + extAxis(e, "Y"),
						st.Position.Y + extAxis(st, "Y")
					) - math.max(
						e.Position.Y - extAxis(e, "Y"),
						st.Position.Y - extAxis(st, "Y")
					)
					if
						ox > 1
						and oy > 1
						and gap > 0.02
						and gap <= 1.5
						and (not bestGap or gap < bestGap)
					then
						bestGap = gap
					end
				end
				if bestGap and not DRY then
					local sz = e.Size
					if axis == "X" then
						sz = Vector3.new(sz.X + bestGap, sz.Y, sz.Z)
					elseif axis == "Y" then
						sz = Vector3.new(sz.X, sz.Y + bestGap, sz.Z)
					else
						sz = Vector3.new(sz.X, sz.Y, sz.Z + bestGap)
					end
					e.Size = sz
					e.CFrame = e.CFrame + Vector3.new(0, 0, bestGap / 2)
					welded += 1
				end
			end
		end
	end
	return welded
end
if not DRY then
	stats.welded = weldSeams()
end

-- тропа: камни по центру, мелочь тропы — кластерами. Кривая тропы —
-- гладкая функция z, и срез хвоста рвёт её на шве (до 17 студов по X
-- на сакуре/грибах). Поэтому камни последних PATH_BLEND студов перед
-- срезом ПОДВОДЯТСЯ по X к первым камням следующей локации плавной
-- ступенью — та же забота, что у extend-zones («клон куска тропы дал бы
-- скачок кривой на шве»), только наоборот.
local path = map:FindFirstChild("Path")
if path then
	local stones = {}
	for _, ch in ipairs(path:GetChildren()) do
		if ch:IsA("BasePart") then
			stones[#stones + 1] = ch
		end
	end
	local function meanX(z0, z1)
		local sx, n = 0, 0
		for _, s in ipairs(stones) do
			local z = s.Position.Z
			if z >= z0 and z < z1 then
				sx += s.Position.X
				n += 1
			end
		end
		return n > 0 and sx / n or nil
	end
	for k = 1, NZ do
		local xa, xb = meanX(CUT[k] - 24, CUT[k]), meanX(OLD[k + 1], OLD[k + 1] + 24)
		if xa and xb and math.abs(xb - xa) > 1 then
			local dx = xb - xa
			for _, s in ipairs(stones) do
				local z = s.Position.Z
				if z >= CUT[k] - PATH_BLEND and z < CUT[k] then
					local t = (z - (CUT[k] - PATH_BLEND)) / PATH_BLEND
					if not DRY then
						s.CFrame = s.CFrame + Vector3.new(dx * t * t * (3 - 2 * t), 0, 0)
					end
					pathStats.blended += 1
				end
			end
			pathStats.jumps[#pathStats.jumps + 1] = string.format("z%d %+.1f", k, dx)
		end
	end
	cur = pathStats
	for _, ch in ipairs(path:GetChildren()) do
		if ch:IsA("BasePart") then
			compactRule(ch)
		else
			sceneryModel(ch)
		end
	end
	cur = stats
	sweepEmpty(path)
end

-- море: кусок [A, B) перед дальней отмелью вырезается, отмель едет к новому концу
local function seaRule(p, A, B, k)
	local half = zInfo(p)
	local zc = p.Position.Z
	local zmin, zmax = zc - half, zc + half
	local dzBefore, dzAfter = -SHIFT[k], -SHIFT[k + 1]
	if alongZ(p) then
		if zmax <= A then
			movePart(p, dzBefore)
			stats.seaMoved += 1
		elseif zmin >= B then
			movePart(p, dzAfter)
			stats.seaMoved += 1
		elseif zmin < A and zmax <= B then
			trimPart(p, -math.huge, A)
			movePart(p, dzBefore)
			stats.seaCut += 1
		elseif zmin >= A and zmax > B then
			trimPart(p, B, math.huge)
			movePart(p, dzAfter)
			stats.seaCut += 1
		elseif zmin < A and zmax > B then
			-- полоса через весь вырез: укоротить на его длину от начала
			if not DRY then
				local _, axis = zInfo(p)
				local sz = p.Size
				local kf = (half * 2 - (B - A)) / (half * 2)
				if axis == "X" then
					sz = Vector3.new(sz.X * kf, sz.Y, sz.Z)
				elseif axis == "Y" then
					sz = Vector3.new(sz.X, sz.Y * kf, sz.Z)
				else
					sz = Vector3.new(sz.X, sz.Y, sz.Z * kf)
				end
				p.Size = sz
				p.CFrame = p.CFrame + Vector3.new(0, 0, -(B - A) / 2)
			end
			movePart(p, dzBefore)
			stats.seaCut += 1
		else
			killPart(p)
			stats.seaDeleted += 1
		end
	else
		if zc >= A and zc < B then
			killPart(p)
			stats.seaDeleted += 1
		elseif zc < A then
			movePart(p, dzBefore)
			stats.seaMoved += 1
		else
			movePart(p, dzAfter)
			stats.seaMoved += 1
		end
	end
end
local scenery = map:FindFirstChild("Scenery")
local sea = scenery and scenery:FindFirstChild("Sea")
if sea then
	local k = 4
	local A = CUT[k] - SEA_KEEP
	local B = A + (OLD[k + 1] - CUT[k])
	for _, ch in ipairs(sea:GetChildren()) do
		if ch.Name == "Bridge" then
			stats.bridge += #partsOf(ch)
			if not DRY then
				ch:Destroy()
			end
		else
			for _, p in ipairs(partsOf(ch)) do
				local kz = zoneOf(p.Position.Z)
				if kz == k then
					seaRule(p, A, B, k)
				else
					compactRule(p)
				end
			end
		end
	end
	sweepEmpty(sea)
end

-- убранство локаций 1…8: кладка и overhead сносятся, остальное — моделями и кластерами
if scenery then
	for _, zone in ipairs(scenery:GetChildren()) do
		local n = tonumber(zone.Name:match("^(%d+)_"))
		if n and n >= 1 and n <= NZ then
			for _, m in ipairs(zone:GetChildren()) do
				if m.Name:match("_masonry$") then
					stats.masonry += #partsOf(m)
					if not DRY then
						m:Destroy()
					end
				elseif m.Name == "overhead" then
					stats.overhead += #partsOf(m)
					if not DRY then
						m:Destroy()
					end
				else
					sceneryModel(m)
				end
			end
			sweepEmpty(zone)
		end
	end
end

-- задник: ремап центра, модель целиком
local function backdropModel(m)
	local parts = partsOf(m)
	if #parts == 0 then
		return
	end
	local cz = 0
	for _, p in ipairs(parts) do
		cz += p.Position.Z
	end
	cz /= #parts
	local dz = remapB(cz) - cz
	if dz ~= 0 and not DRY then
		m:PivotTo(m:GetPivot() + Vector3.new(0, 0, dz))
	end
	stats.backdropMoved += #parts
end
local backdrop = map:FindFirstChild("Backdrop")
if backdrop then
	for _, group in ipairs(backdrop:GetChildren()) do
		if group:IsA("BasePart") then
			movePart(group, remapB(group.Position.Z) - group.Position.Z)
			stats.backdropMoved += 1
		elseif group:IsA("Model") then
			backdropModel(group)
		else
			for _, ch in ipairs(group:GetChildren()) do
				if ch:IsA("BasePart") then
					movePart(ch, remapB(ch.Position.Z) - ch.Position.Z)
					stats.backdropMoved += 1
				else
					backdropModel(ch)
				end
			end
		end
	end
end

-- служебное: сервер кладёт своё
for _, name in ipairs({ "DigSpots", "ZoneBarriers", "Bounds", "LooseSeeds", "FX" }) do
	local f = map:FindFirstChild(name)
	if f then
		stats.runtime += #f:GetChildren()
		if not DRY then
			f:ClearAllChildren()
		end
	end
end
local layout = map:FindFirstChild("Layout")
if layout and not DRY then
	layout:SetAttribute("ZoneEnd", MAP_END)
	layout:SetAttribute("ZoneCount", 10)
end
if not DRY then
	pcall(function()
		CHS:SetWaypoint("after zone shrink")
	end)
end

local bounds = {}
for i = 1, NZ + 1 do
	bounds[i] = string.format("%.1f", NEW[i])
end
local zones = {}
for k = 1, NZ do
	zones[k] =
		string.format("z%d %d/%d/%d", k, perZone[k].moved, perZone[k].cut, perZone[k].deleted)
end
return string.format(
	"DRY=%s F=%.2f bounds %s delta %.1f | moved %d cut %d deleted %d slivers %d poke %d | models %d rigid %d long %d | masonry %d overhead %d bridge %d | sea moved %d cut %d deleted %d | path moved %d deleted %d blended %d (%s) | welded %d backdrop %d runtime %d skipped %d | per zone (moved/cut/deleted): %s",
	tostring(DRY),
	F,
	table.concat(bounds, " "),
	DELTA,
	stats.moved,
	stats.cut,
	stats.deleted,
	stats.slivers,
	stats.poke,
	stats.models,
	stats.clustersRigid,
	stats.clustersLong,
	stats.masonry,
	stats.overhead,
	stats.bridge,
	stats.seaMoved,
	stats.seaCut,
	stats.seaDeleted,
	pathStats.moved,
	pathStats.deleted,
	pathStats.blended,
	table.concat(pathStats.jumps, " "),
	stats.welded,
	stats.backdropMoved,
	stats.runtime,
	stats.skipped,
	table.concat(zones, " ")
) .. (DRY and #notes > 0 and ("\nPOKING (<POKE): " .. table.concat(notes, "; ")) or "")
