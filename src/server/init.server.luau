--!strict
-- Порядок важен. Профиль первым: всё остальное спрашивает у него данные,
-- и обработчики ремоутов не должны отвечать раньше, чем DataStore ответил.
-- Огороды до сада: сад ищет, кому какая грядка принадлежит.

local Players = game:GetService("Players")

-- Пять секунд корней плюс стандартные пять секунд респавна — это десять
-- секунд простоя, за которые игрок успевает выйти из игры.
Players.RespawnTime = 3

-- Базовая скорость принадлежит коду, а не настройке места. В месте стоит 80,
-- удобное для облёта в режиме создателя, и персонаж рождался быстрым, пока
-- Carry.refresh не поправит его через полсекунды. Полсекунды на скорости 80
-- это сорок студов — половина огорода.
local StarterPlayer = game:GetService("StarterPlayer")
StarterPlayer.CharacterWalkSpeed = 16
StarterPlayer.CharacterJumpPower = 50

local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
Net.init()

local Profile = require(script.Profile)
local Plots = require(script.Plots)
local Items = require(script.Items)
local Carry = require(script.Carry)
local Garden = require(script.Garden)
local Digging = require(script.Digging)
local Bikes = require(script.Bikes)
local Trails = require(script.Trails)
local Pose = require(script.Pose)
local Shops = require(script.Shops)
local Zones = require(script.Zones)
local Board = require(script.Board)
local Debug = require(script.Debug)

Profile.start()
Plots.start()
Items.start()
Carry.start()
Garden.start()
Bikes.start()
Trails.start()
Pose.start()
Shops.start()
Zones.start()
Board.start()
Digging.start()
Debug.start()

print("[Server] механики подняты")
