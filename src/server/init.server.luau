--!strict
-- Порядок важен. Профиль первым: всё остальное спрашивает у него данные,
-- и обработчики ремоутов не должны отвечать раньше, чем DataStore ответил.
-- Огороды до сада: сад ищет, кому какая грядка принадлежит.

local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
Net.init()

local Profile = require(script.Profile)
local Plots = require(script.Plots)
local Items = require(script.Items)
local Carry = require(script.Carry)
local Garden = require(script.Garden)
local Digging = require(script.Digging)
local Bikes = require(script.Bikes)
local Shops = require(script.Shops)
local Zones = require(script.Zones)
local Debug = require(script.Debug)

Profile.start()
Plots.start()
Items.start()
Carry.start()
Garden.start()
Bikes.start()
Shops.start()
Zones.start()
Digging.start()
Debug.start()

print("[Server] механики подняты")
