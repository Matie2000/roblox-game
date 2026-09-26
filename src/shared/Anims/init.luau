--!strict
-- ЭМОУТЫ: каталог анимаций, которые игрок играет командой чата `/e <имя>`
-- (клиент — `src/client/Emotes.luau`).
--
-- Откуда они. Владелец принёс «32+ Emote Animation Pack (R15+R6)» —
-- это KeyframeSequence, а не ID: копия лежит в `tools/EmotePack.rbxm`
-- (32 эмоута, у каждого папки R15 и R6). НЕ в `src/`: под Rojo он ехал
-- в ReplicatedStorage — 165 508 инстансов (147 тысяч Pose) каждому
-- игроку при входе, а коду пак не нужен вовсе, только строителю рига,
-- один раз. Чужие анимации по ID в нашей игре не играют
-- (с июля 2025 — только под владельцем места), а KeyframeSequence
-- можно ОПУБЛИКОВАТЬ ПОД ВЛАДЕЛЬЦЕМ через Animation Editor: риг
-- `workspace.EmoteRig` с папкой `AnimSaves` держит клоны отобранных
-- последовательностей с именами `emote_<ключ>` — Animation Editor
-- открывает их через Load и публикует через Publish to Roblox, по одной.
-- Риг собирает `tools/build-emote-rig.lua` (в шапке — что нажимать).
--
-- Что делать после публикации: вписать ID в поле `id` ниже. Ноль —
-- «ещё не опубликовано»: команда отвечает тостом, а не тишиной.
-- Как только ID стоит, `Emotes` на клиенте грузит `rbxassetid://<id>`
-- и играет с приоритетом Action на своём персонаже; трек, запущенный
-- клиентом-владельцем, реплицируется всем сам.
--
-- Отбор — десять из тридцати двух под детскую игру (танцы, поклон,
-- медитация, битбокс): по именам, числу ключей и длине из самих
-- последовательностей, потом глазами в Edit — риг R15 на каждый эмоут
-- в трёх фазах цикла (15 / 45 / 80 %), `RegisterKeyframeSequence` →
-- `LoadAnimation` → `TimePosition` + `Animator:StepAnimations(0)`:
-- в Edit трек сам не шагает. Отвергнуты: Thumbs Up (пять ключей,
-- попеременные выпады кулаками — «палец» не читается) и Candy Dance
-- (0.67 с, три фазы неразличимы) — стояли в первом отборе; Company
-- Dance (переминание), Head Juggle, Trick or Treat (без сумки — ходьба),
-- Threaten, Take the L, Shadow Emerge/Step, Reaper's Ride, Toilet Sit,
-- T-Pose (один ключ, поза без движения), Dap Up (на двоих), Ice Cream
-- Cart / Surfer / Coconut Launch / Sunbath / Couch Nap (три-одиннадцать
-- ключей или рассчитаны на реквизит — без него персонаж лежит в воздухе),
-- Neko Dance (пять ключей), Blossom Break (26 с, приоритет Idle),
-- The Honored One, Zombie Dance (мемы). Второй пак («20+ R6») — только
-- R6, у нас R15; «200 DANCE ANIMATION.rbxl» — место, Rojo его не берёт.
--
-- КЛЮЧИ НЕ СОВПАДАЮТ СО ШТАТНЫМИ ЭМОУТАМИ ROBLOX: wave, point, dance,
-- dance2, dance3, laugh, cheer играет сама Roblox по той же `/e`
-- (клиент слушает её `RBXEmoteCommand`, а не заводит вторую команду),
-- и одноимённый ключ сыграл бы ДВА эмоута разом. Волны и «ура» в паке
-- нет — `/e wave` и `/e cheer` штатные, публиковать их не надо.
--
-- `source` — имя папки в паке (по ней собран EmoteRig). `loop` —
-- крутить, пока игрок стоит (танцы), или сыграть один раз (поклон).
-- Длины — из самих последовательностей, секунды.

export type Emote = {
	id: number, -- ID опубликованной анимации; 0 — ещё не опубликована
	name: string, -- подпись в тосте и списке
	source: string, -- папка в паке, R15/<…>_KeyframeSequence
	loop: boolean,
	length: number,
}

local Anims = {}

-- порядок — тот, в котором `/e` перечисляет их игроку
Anims.order = { "bow", "boogie", "orange", "kazotsky", "breakdance", "wiggle", "star", "meditate", "gambler", "beatbox" }

-- Аннотация на поле таблицы (`Anims.emotes: T = …`) — не Luau: модуль
-- не парсился. Тип живёт на локальной, поле получает её.
local emotes: { [string]: Emote } = {
	bow = { id = 0, name = "Dramatic Bow", source = "Dramatic Bow", loop = false, length = 6.0 },
	boogie = { id = 0, name = "Boogie Down", source = "Boogie Down", loop = true, length = 4.37 },
	orange = { id = 0, name = "Orange Justice", source = "Orange Justice", loop = true, length = 6.35 },
	kazotsky = { id = 0, name = "Kazotsky Kick", source = "Kazotsky Kick", loop = true, length = 5.83 },
	breakdance = { id = 0, name = "Breakdance", source = "Breakdance", loop = true, length = 4.85 },
	wiggle = { id = 0, name = "Parrot Wiggle", source = "Parrot Wiggle", loop = true, length = 4.15 },
	star = { id = 0, name = "The Star Emote", source = "The Star Emote", loop = true, length = 7.18 },
	meditate = { id = 0, name = "Floating Meditation", source = "Floating Meditation", loop = true, length = 4.0 },
	gambler = { id = 0, name = "Gambler Dance", source = "Gambler Dance", loop = true, length = 9.03 },
	beatbox = { id = 0, name = "Beatbox", source = "Beatbox", loop = true, length = 2.1 },
}
Anims.emotes = emotes

-- Ключ по тому, что игрок написал после `/e`: регистр и пробелы
-- не важны, подходит и ключ («boogie»), и подпись («Boogie Down»).
function Anims.find(text: string): (string?, Emote?)
	local want = text:lower():gsub("[%s_%-]", "")
	if want == "" then return nil, nil end
	for key, e in pairs(Anims.emotes) do
		if key == want or e.name:lower():gsub("[%s_%-]", "") == want then
			return key, e
		end
	end
	return nil, nil
end

function Anims.assetId(e: Emote): string
	return "rbxassetid://" .. tostring(e.id)
end

-- Сколько уже опубликовано — для подсказки «/e» без аргумента.
function Anims.published(): number
	local n = 0
	for _, e in pairs(Anims.emotes) do
		if e.id ~= 0 then
			n += 1
		end
	end
	return n
end

return Anims
