--!strict
-- Порядок важен. Профиль первым: всё остальное спрашивает у него данные,
-- и обработчики ремоутов не должны отвечать раньше, чем DataStore ответил.
-- Огороды до сада: сад ищет, кому какая грядка принадлежит.

local Players = game:GetService("Players")

-- Пять секунд корней плюс стандартные пять секунд респавна — это десять
-- секунд простоя, за которые игрок успевает выйти из игры. 3 → 2
-- (15 сентября 2026, владелец: «чуть уменьшить время смерти»).
Players.RespawnTime = 2

-- Базовая скорость принадлежит коду, а не настройке места. В месте стоит 80,
-- удобное для облёта в режиме создателя, и персонаж рождался быстрым, пока
-- Carry.refresh не поправит его через полсекунды. Полсекунды на скорости 80
-- это сорок студов — половина огорода.
local StarterPlayer = game:GetService("StarterPlayer")
local Shops = require(game:GetService("ReplicatedStorage").Shared.Shops)
StarterPlayer.CharacterWalkSpeed = Shops.speedBase
StarterPlayer.CharacterJumpPower = 50
-- Shift Lock (16 сентября 2026, ночь; владелец: «добавь шифт лок»): с ним
-- персонаж смотрит туда же, куда камера, и конус гира читается как прицел.
StarterPlayer.EnableMouseLockOption = true

local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
Net.init()

-- Шину громкости строит сервер: клиент только крутит её у себя. Поднимать
-- надо до первого звука, иначе первые Sound родятся без группы и регулятор
-- их не достанет.
local Audio = require(game:GetService("ReplicatedStorage").Shared.Audio)
Audio.init()

local Profile = require(script.Profile)
local Plots = require(script.Plots)
local Defense = require(script.Defense)
local Items = require(script.Items)
local Carry = require(script.Carry)
local Garden = require(script.Garden)
local Digging = require(script.Digging)
local Bikes = require(script.Bikes)
local Trails = require(script.Trails)
local Gear = require(script.Gear)
local Pose = require(script.Pose)
local Shops = require(script.Shops)
local Daily = require(script.Daily)
local Codes = require(script.Codes)
local Options = require(script.Options)
local Zones = require(script.Zones)
local Events = require(script.Events)
local Masonry = require(script.Masonry)
local Bounds = require(script.Bounds)
local Board = require(script.Board)
local Chests = require(script.Chests)
local Debug = require(script.Debug)
local Leaderstats = require(script.Leaderstats)
local Robux = require(script.Robux)
local Badges = require(script.Badges)

Profile.start()
Plots.start()
Defense.start()
Items.start()
Carry.start()
Garden.start()
Bikes.start()
Trails.start()
Gear.start()
Pose.start()
Shops.start()
Daily.start()
Codes.start()
Options.start()
Masonry.start()
Bounds.start()
Events.start()
Zones.start()
Board.start()
Chests.start()
Leaderstats.start()
Robux.start()
Badges.start()
Digging.start()
Debug.start()

print("[Server] механики подняты")
