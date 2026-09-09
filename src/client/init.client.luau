--!strict
local Bugs = require(script.Ambience.Bugs)
local Held = require(script.Held)
local Hud = require(script.UI.Hud)

Hud.start()
Held.start()

local map = workspace:WaitForChild("Map", 30)
if map then
	Bugs.start(map)
end
