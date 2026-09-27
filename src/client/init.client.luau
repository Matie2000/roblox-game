--!strict
local Audio = require(game:GetService("ReplicatedStorage").Shared.Audio)
local Bugs = require(script.Ambience.Bugs)
local Dig = require(script.Dig)
local Options = require(script.Options)
local Held = require(script.Held)
local Vines = require(script.Vines)
local Harvest = require(script.Harvest)
local Lifting = require(script.Lifting)
local Gear = require(script.Gear)
local Fx = require(script.Fx)
local Gestures = require(script.Gestures)
local Placer = require(script.Placer)
local Footing = require(script.Footing)
local Weather = require(script.Weather)
local ZoneWeather = require(script.Ambience.Zone)
local Life = require(script.Life)
local Props = require(script.Ambience.Props)
local Sway = require(script.Sway)
local Glow = require(script.Glow)
local Emotes = require(script.Emotes)
local GateArrow = require(script.GateArrow)
local Hud = require(script.UI.Hud)

Options.start()
Hud.start()
Held.start()
Vines.start()
Dig.start()
Lifting.start()
Gear.start()
Fx.start()
Gestures.start()
Placer.start()
Harvest.start()
Footing.start()
Weather.start()
ZoneWeather.start() -- своя погода у каждой локации: дождь в океане, лепестки в сакуре
Life.start() -- декор карты качается, крутится и дышит у себя на клиенте
Props.start() -- живые предметы: перекати-поле, светляки, вихри лепестков, рыбки
Sway.start()
Glow.start() -- светящиеся части растений дышат, как кристаллы у зверей в видео
Emotes.start()
GateArrow.start() -- красная стрелка над кнопкой замка, пока своя калитка открыта
require(script.Overhead).start() -- декорации над локациями: кольца крутятся, медузы всплывают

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
