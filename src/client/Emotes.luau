--!strict
-- ЭМОУТЫ: `/e <имя>` в чате — персонаж танцует, кланяется, медитирует.
-- Каталог и ID — `Shared.Anims`; здесь только чат и проигрывание.
--
-- Как играется. Анимация грузится в Animator СВОЕГО персонажа
-- с приоритетом Action: штатный Animate держит локомоцию на Core,
-- и глушить его не нужно — эмоут просто ложится сверху; хват ноши
-- и жесты (IKControl) не трогаются. Трек, запущенный клиентом-владельцем
-- персонажа, реплицируется соседям сам, сервер про эмоуты не знает
-- вовсе (ремоутов нет). Останавливается, как только игрок пошёл,
-- прыгнул, сел, умер, оплетён, оглушён, взял в руки вещь или начал
-- копать — танец на бегу читался бы поломкой, а оплетённого и без того
-- держит своя поза.
--
-- Чат. У TextChatService есть СВОЯ команда `/e` (RBXEmoteCommand:
-- wave, point, dance, laugh, cheer — штатные эмоуты Roblox, они играют
-- и у нас, потому что принадлежат Roblox). Вторая команда с тем же
-- алиасом перебила бы её (и команда, заведённая клиентом, не гасит
-- сообщение — «/e boogie» ушло бы в чат всем), поэтому мы не создаём
-- свою, а слушаем `Triggered` штатной — это и есть путь, который
-- Roblox называет рекомендуемым («extend RBXEmoteCommand by binding to
-- its Triggered event»). Имя из нашего каталога — играем своё, чужое —
-- пусть играет Roblox. Цена: на имя, которого Roblox не знает, её
-- обработчик печатает в чат красную ошибку (системное сообщение
-- с метаданными `Roblox.Emote…`); на НАШИ имена она гасится через
-- `OnChatWindowAdded` — три секунды после нашей команды такие
-- сообщения рисуются пустыми, чужие ошибки остаются как есть.
-- Если штатной команды нет (старый чат) — заводим свою `/e`.
-- `/e` без аргумента — список, `/e stop` — стоп.
--
-- ID == 0 — эмоут ещё не опубликован владельцем (см. Anims): тост
-- «Emote not published yet» вместо тишины, чтобы было ясно, что
-- команда работает, а анимации ещё нет.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Anims = require(ReplicatedStorage.Shared.Anims)

local Emotes = {}

local player = Players.LocalPlayer

local FADE = 0.2
-- сколько после нашей команды прятать красную ошибку штатного `/e`.
-- Порядок: сигналы Roblox зовут подписчиков в ОБРАТНОМ порядке
-- подключения, наш подключён позже ядра и срабатывает первым — флаг
-- стоит до того, как обработчик Roblox попробует сыграть и напечатает
-- ошибку; окно в секунды — запас на его ожидание при загрузке
local HIDE_ERROR_FOR = 3

-- текущий трек и его персонаж: смена персонажа — старый трек мёртв
local current: AnimationTrack? = nil
local currentKey: string? = nil
local tracks: { [Model]: { [string]: AnimationTrack } } = {}
-- до какого момента (os.clock) прятать ошибки штатного эмоута
local hideErrorsUntil = 0

local function toast(text: string, tone: string?)
	local gui = player:FindFirstChild("PlayerGui")
	local hud = gui and gui:FindFirstChild("Hud")
	local bus = hud and hud:FindFirstChild("LocalNotify")
	if bus and bus:IsA("BindableEvent") then
		bus:Fire(text, tone or "info")
	end
end

-- Длинный список — строкой в чат (тост на четыре секунды его не вместит);
-- без канала — тихо, как у объявлений в Hud.
local function chatLine(text: string)
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general and general:IsA("TextChannel") then
			general:DisplaySystemMessage(text)
		end
	end)
end

local function humanoidOf(character: Model?): Humanoid?
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return hum
	end
	return nil
end

function Emotes.stop()
	local track = current
	current = nil
	currentKey = nil
	if track and track.IsPlaying then
		track:Stop(FADE)
	end
end

-- Почему нельзя прямо сейчас — текстом отказа, nil если можно.
local function refusal(character: Model, hum: Humanoid): string?
	if character:GetAttribute("Rooted") then return "You are rooted" end
	local stun = character:GetAttribute("StunUntil")
	if typeof(stun) == "number" and stun > workspace:GetServerTimeNow() then return "You are stunned" end
	if hum.Sit or hum.SeatPart then return "Not while sitting" end
	if character:GetAttribute("CarryKind") ~= nil then return "Hands are full — deliver it first" end
	if character:FindFirstChildOfClass("Tool") then return "Put the tool away first (G)" end
	if hum.MoveDirection.Magnitude > 0.05 then return "Stand still to emote" end
	return nil
end

local function trackFor(character: Model, hum: Humanoid, key: string, e: Anims.Emote): AnimationTrack?
	local byKey = tracks[character]
	if not byKey then
		byKey = {}
		tracks[character] = byKey
	end
	local cached = byKey[key]
	if cached then return cached end
	-- Animator создаёт сервер вместе с персонажем; свой, клиентский,
	-- не реплицируется, и трек на нём видел бы только сам игрок
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
	if not animator or not animator:IsA("Animator") then
		warn("[Emotes] no Animator on character")
		return nil
	end
	local anim = Instance.new("Animation")
	anim.Name = "Emote_" .. key
	anim.AnimationId = Anims.assetId(e)
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if not ok or not track then
		warn("[Emotes] load failed: " .. tostring(track))
		return nil
	end
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = e.loop
	byKey[key] = track
	return track
end

function Emotes.play(text: string): boolean
	local key, e = Anims.find(text)
	if not key or not e then
		toast("No such emote — type /e for the list", "bad")
		return false
	end
	local character = player.Character
	local hum = humanoidOf(character)
	if not character or not hum then return false end
	local why = refusal(character, hum)
	if why then
		toast(why, "bad")
		return false
	end
	if e.id == 0 then
		toast(("%s — emote not published yet"):format(e.name), "bad")
		return false
	end
	local track = trackFor(character, hum, key, e)
	if not track then
		toast("Emote failed to load", "bad")
		return false
	end
	if current == track and track.IsPlaying then return true end
	Emotes.stop()
	current = track
	currentKey = key
	track:Play(FADE)
	-- одноразовый (поклон) отпускает состояние сам, когда доиграл
	if not e.loop then
		local this = track
		task.delay(e.length + FADE, function()
			if current == this then
				current = nil
				currentKey = nil
			end
		end)
	end
	return true
end

function Emotes.playing(): string?
	if current and current.IsPlaying then return currentKey end
	return nil
end

local function listText(): string
	local names = {}
	for _, key in ipairs(Anims.order) do
		local e = Anims.emotes[key]
		if e then
			table.insert(names, e.id ~= 0 and key or (key .. "*"))
		end
	end
	return ("Emotes: /e %s  (* = not published yet, %d/%d ready). /e stop to stop."):format(
		table.concat(names, ", /e "), Anims.published(), #Anims.order)
end

-- Разбор того, что игрок написал после `/e`.
local function onCommand(arg: string)
	local word = arg:gsub("^%s+", ""):gsub("%s+$", "")
	if word == "" or word:lower() == "list" or word:lower() == "help" then
		hideErrorsUntil = os.clock() + HIDE_ERROR_FOR
		toast(("%d/%d emotes published — list is in chat"):format(Anims.published(), #Anims.order))
		chatLine(listText())
		return
	end
	local low = word:lower()
	if low == "stop" or low == "off" or low == "none" then
		hideErrorsUntil = os.clock() + HIDE_ERROR_FOR
		Emotes.stop()
		return
	end
	-- чужое имя (wave, dance, laugh…) — оставляем штатной команде Roblox
	if not Anims.find(word) then
		local builtin = TextChatService:FindFirstChild("TextChatCommands")
		if builtin and builtin:FindFirstChild("RBXEmoteCommand") then return end
		toast("No such emote — type /e for the list", "bad")
		return
	end
	-- наше имя: что бы ни вышло у нас, красную ошибку Roblox на него прячем
	hideErrorsUntil = os.clock() + HIDE_ERROR_FOR
	Emotes.play(word)
end

-- Всё, что должно ронять эмоут: шаг, прыжок, сиденье, смерть, оплетение,
-- оглушение, вещь в руках, копание. Вешается на каждого нового персонажа.
local function watch(character: Model)
	tracks[character] = nil
	local hum = character:WaitForChild("Humanoid", 10)
	if not hum or not hum:IsA("Humanoid") then return end
	hum:GetPropertyChangedSignal("MoveDirection"):Connect(function()
		if current and hum.MoveDirection.Magnitude > 0.05 then
			Emotes.stop()
		end
	end)
	hum.StateChanged:Connect(function(_, new)
		if not current then return end
		if new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Freefall
			or new == Enum.HumanoidStateType.Seated or new == Enum.HumanoidStateType.Dead then
			Emotes.stop()
		end
	end)
	hum.Died:Connect(Emotes.stop)
	character:GetAttributeChangedSignal("Rooted"):Connect(function()
		if character:GetAttribute("Rooted") then
			Emotes.stop()
		end
	end)
	character:GetAttributeChangedSignal("StunUntil"):Connect(function()
		local until_ = character:GetAttribute("StunUntil")
		if typeof(until_) == "number" and until_ > workspace:GetServerTimeNow() then
			Emotes.stop()
		end
	end)
	-- копание (Gestures: «dig|t|x,y,z») ведёт руки своим IK — танец под ним
	-- читался бы дёрганьем
	character:GetAttributeChangedSignal("Gesture"):Connect(function()
		local g = character:GetAttribute("Gesture")
		if current and typeof(g) == "string" and g:sub(1, 3) == "dig" then
			Emotes.stop()
		end
	end)
	-- бита или гир в руках: штатная поза «в руке» и замах поверх танца
	character.ChildAdded:Connect(function(child)
		if current and child:IsA("Tool") then
			Emotes.stop()
		end
	end)
	character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(game) then
			tracks[character] = nil
			if current and current.Animation and current.Animation:IsDescendantOf(character) then
				current = nil
				currentKey = nil
			end
		end
	end)
end

-- Красная ошибка штатного `/e` на наше имя — прячется: окно чата
-- спрашивает нас о каждом новом сообщении, и системное с метаданными
-- `Roblox.Emote…` в окне после нашей команды рисуется пустым (пустая
-- строка — шрифт нулевого кегля; сообщение с пустым Text всё равно
-- занимает строку). Ошибки на чужие имена — как были.
local function hookErrors()
	local config = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if not config then return end
	TextChatService.OnChatWindowAdded = function(message: TextChatMessage)
		local meta = message.Metadata
		if typeof(meta) ~= "string" or meta:sub(1, 12) ~= "Roblox.Emote" then return nil end
		if os.clock() > hideErrorsUntil then return nil end
		local props = config:DeriveNewMessageProperties()
		props.Text = "<font size=\"0\">.</font>"
		return props
	end
end

local function hookChat()
	local commands = TextChatService:FindFirstChild("TextChatCommands") or TextChatService:WaitForChild("TextChatCommands", 10)
	if not commands then
		warn("[Emotes] TextChatCommands missing — chat emotes disabled")
		return
	end
	-- штатная `/e` создаётся ядром чуть позже нашего старта
	local builtin = commands:FindFirstChild("RBXEmoteCommand") or commands:WaitForChild("RBXEmoteCommand", 5)
	local command: TextChatCommand
	if builtin and builtin:IsA("TextChatCommand") then
		command = builtin
		hookErrors()
	else
		command = Instance.new("TextChatCommand")
		command.Name = "EmoteCommand"
		command.PrimaryAlias = "/e"
		command.SecondaryAlias = "/emote"
		command.Parent = commands
	end
	command.Triggered:Connect(function(source: TextSource, text: string)
		-- на клиенте событие приходит только за себя, но перестрахуемся
		if source.UserId ~= player.UserId then return end
		-- текст приходит целиком: «/e boogie» или «/emote boogie»
		local arg = text:gsub("^%s*/%a+%s*", "")
		onCommand(arg)
	end)
end

function Emotes.start()
	if player.Character then
		task.spawn(watch, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		Emotes.stop()
		task.spawn(watch, character)
	end)
	task.spawn(hookChat)
end

return Emotes
