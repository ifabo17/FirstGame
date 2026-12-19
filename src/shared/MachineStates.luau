--!strict
-- Status lamp colors from ART_GUIDE §5.
local Types = require(script.Parent.Types)

local Colors: { [Types.LampState]: Color3 } = {
	idle = Color3.fromHex("#3274D9"),
	ready = Color3.fromHex("#FFD447"),
	processing = Color3.fromRGB(255, 255, 255),
	completed = Color3.fromHex("#72E56C"),
	blocked = Color3.fromHex("#FF6B5A"),
}

return { Colors = Colors }
