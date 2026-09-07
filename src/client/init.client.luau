--!strict
local Bugs = require(script.Ambience.Bugs)

local map = workspace:WaitForChild("Map", 30)
if map then
	Bugs.start(map)
end
