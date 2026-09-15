--!strict
-- КИРПИЧИ СТЕН ТВЁРДЫЕ (владелец, 15 сентября 2026: «в блоки на стенах
-- не упираешься — проходишь сквозь них и упираешься уже в саму стенку»).
-- Кладка коридора и камень крепости базы клались проходимыми — «на выступе
-- в два студа гуманоид стоит и лез бы по рядам». Твёрдыми становятся
-- только детали, о которые надо упираться, и ни одна, на которую можно
-- встать: ряды кирпичей идут вплотную (щель между рядами 0.6–0.7 при
-- росте персонажа 5.5, на неё не встать), карниз и всё выше сорока студов
-- недосягаемо прыжком, а полки крепости на высоте — пояса, консоли,
-- ступени бартизан, парапет — остаются проходимыми: единственные
-- горизонтальные площадки ниже прыжка это откос-талус (3 студа, с него
-- некуда) и плинт башни (3.4, вокруг твёрдого тела башни).
--
-- Делается на сервере при старте, а не в месте: правило живёт в git
-- и переживёт любую пересборку кладки строителями из tools/.

local Masonry = {}

-- Крепость базы (Map.Scenery.0_base): что твёрдое, по имени детали.
local SOLID_BASE = {
	Block = true,   -- ряды камня стен и башен
	Talus = true,   -- откос у подножия
	Pier = true,    -- пилястры бартизан от земли
	PierCap = true,
	Quoin = true,   -- колонны квоинов у проёма и на рёбрах башен
	Plinth = true,  -- цоколь башни
	Door = true, Jamb = true, Arch = true,
}

local function bricksOf(model: Instance): number
	local n = 0
	for _, p in ipairs(model:GetDescendants()) do
		-- кирпич кладки: ряд 5.3–5.7 в высоту; подложка (36), карниз (1.4)
		-- и неоновая крошка (≤ 1) остаются проходимыми
		if p:IsA("BasePart") and p.Size.Y > 4 and p.Size.Y < 7 then
			p.CanCollide = true
			n += 1
		end
	end
	return n
end

function Masonry.start()
	local map = workspace:FindFirstChild("Map")
	local scenery = map and map:FindFirstChild("Scenery")
	if not scenery then return end
	local bricks, stones = 0, 0
	for _, zone in ipairs(scenery:GetChildren()) do
		if zone.Name == "0_base" then
			for _, p in ipairs(zone:GetDescendants()) do
				if p:IsA("BasePart") and SOLID_BASE[p.Name] then
					p.CanCollide = true
					stones += 1
				end
			end
		else
			for _, m in ipairs(zone:GetChildren()) do
				if m.Name:match("_masonry$") then bricks += bricksOf(m) end
			end
		end
	end
	print(("[Masonry] твёрдых кирпичей %d, камней крепости %d"):format(bricks, stones))
end

return Masonry
