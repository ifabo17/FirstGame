--!strict
-- All five materials (GAME_DESIGN §3). Only snack + scrap (+ slime via the M1 override) are used in M1.
local Types = require(script.Parent.Types)

local Defs: { [Types.MaterialId]: Types.MaterialDef } = {
	scrap = { id = "scrap", displayName = "Scrap", color = Color3.fromRGB(150, 150, 155), unlockLevel = 1 },
	snack = { id = "snack", displayName = "Snack", color = Color3.fromRGB(240, 170, 60), unlockLevel = 1 },
	slime = { id = "slime", displayName = "Slime", color = Color3.fromRGB(110, 220, 120), unlockLevel = 2 },
	foam = { id = "foam", displayName = "Foam", color = Color3.fromRGB(190, 240, 245), unlockLevel = 3 },
	spark = { id = "spark", displayName = "Spark", color = Color3.fromRGB(170, 90, 220), unlockLevel = 4 },
}

local Order: { Types.MaterialId } = { "scrap", "snack", "slime", "foam", "spark" }

local M = {}
M.Defs = Defs
M.Order = Order

function M.isValid(id: any): boolean
	return type(id) == "string" and (Defs :: any)[id] ~= nil
end

return M
