--!strict
local Audio = require(game:GetService("ReplicatedStorage").Shared.Audio)
local Bugs = require(script.Ambience.Bugs)
local Dig = require(script.Dig)
local Options = require(script.Options)
local Held = require(script.Held)
local Vines = require(script.Vines)
local Harvest = require(script.Harvest)
local Pedals = require(script.Pedals)
local Gear = require(script.Gear)
local Fx = require(script.Fx)
local Gestures = require(script.Gestures)
local Placer = require(script.Placer)
local Hud = require(script.UI.Hud)

Options.start()
Hud.start()
Held.start()
Vines.start()
Dig.start()
Pedals.start()
Gear.start()
Fx.start()
Gestures.start()
Placer.start()
Harvest.start()

-- Предзагрузка звука после HUD, а не до: без неё первое выкапывание проходит
-- молча — Sound с незагруженным SoundId при первом Play не звучит.
task.spawn(function()
	Audio.preload()
	-- фон заводится после предзагрузки: петля с незагруженным SoundId молчит
	Audio.startMusic()
end)

local map = workspace:WaitForChild("Map", 30)
if map then
	Bugs.start(map)
end
