--!strict
local Hello = {}

function Hello.greet(name: string): string
	return string.format("Hello, %s!", name)
end

return Hello
