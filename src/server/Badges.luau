--!strict
-- БЕЙДЖИ (15 сентября 2026; владелец: «при заходе — welcome; за вынесенное
-- секретное семечко; за колоссальное; за shadow-мутацию; за семечко
-- с самой последней локации»). Сами бейджи заводятся владельцем в Creator
-- Hub (Engagement → Badges), их ID вписываются в IDS ниже; ноль — бейдж
-- ещё не заведён, выдача молча пропускается.
--
-- Выдача — BadgeService:AwardBadge на сервере, в pcall и в отдельном
-- потоке: сервис ходит в сеть, а зовут его из доставки, где ждать нельзя.
-- Уже выданное за сессию не спрашивается второй раз (кеш по игроку);
-- повторный AwardBadge на имеющийся бейдж просто возвращает false.
-- Условия проверяются в Carry при ДОСТАВКЕ (не при выкапывании — правило
-- то же, что у deepest): секрет — слот ≥ 9, колоссальное — размер 5,
-- тень — мутация shadow, вулкан — биом 8.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")

local Badges = {}

-- ID сняты с badges.roblox.com/v1/universes/10765538740/badges (публичный
-- список бейджей вселенной) 15 сентября 2026, после того как владелец
-- завёл пять бейджей в Creator Hub.
Badges.IDS = {
	welcome = 1239650523696014,   -- Welcome to the Garden — первый вход
	secret = 1002313623725158,    -- Secret Keeper — донёс секретное семечко
	colossal = 2615930800601712,  -- Colossal Haul — донёс семечко из колоссальной норы
	shadow = 383155974101115,     -- Touched by Shadow — донёс семечко с мутацией Shadow
	volcano = 3633770318548663,   -- Heart of the Volcano — донёс семечко из Вулкана
}

local given: { [Player]: { [string]: boolean } } = {}

function Badges.award(player: Player, key: string)
	local id = Badges.IDS[key]
	if not id or id == 0 then return end
	local mine = given[player]
	if not mine then mine = {}; given[player] = mine end
	if mine[key] then return end
	mine[key] = true
	task.spawn(function()
		local ok, err = pcall(function()
			return BadgeService:AwardBadge(player.UserId, id)
		end)
		if not ok then
			warn(("[Badges] %s для %s: %s"):format(key, player.Name, tostring(err)))
			mine[key] = nil
		end
	end)
end

-- Что заслужила доставка: семечко из коридора с его слотом, размером,
-- мутацией и биомом. Одна доставка может дать несколько бейджей разом.
function Badges.onDelivered(player: Player, slot: { biome: number, slot: number, size: number?, mutation: string? })
	if slot.slot >= 9 then Badges.award(player, "secret") end
	if (slot.size or 1) >= 5 then Badges.award(player, "colossal") end
	if slot.mutation == "shadow" then Badges.award(player, "shadow") end
	if slot.biome >= 8 then Badges.award(player, "volcano") end
end

function Badges.start()
	local function joined(player: Player)
		Badges.award(player, "welcome")
	end
	Players.PlayerAdded:Connect(joined)
	for _, p in ipairs(Players:GetPlayers()) do joined(p) end
	Players.PlayerRemoving:Connect(function(p) given[p] = nil end)
end

return Badges
