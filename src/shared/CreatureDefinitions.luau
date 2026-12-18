--!strict
-- Creature data (GAME_DESIGN §5). M1 only builds Toastopod and Gloopcake; the rest are data-only stubs.
local Types = require(script.Parent.Types)

local Defs: { [string]: Types.CreatureDef } = {
	toastopod = { id = "toastopod", displayName = "Toastopod", unlockLevel = 1, baseValue = 25, tier = 1 },
	gloopcake = { id = "gloopcake", displayName = "Gloopcake", unlockLevel = 2, baseValue = 35, tier = 1 },
}

local M = {}
M.Defs = Defs
M.Order = { "toastopod", "gloopcake" }

function M.get(id: any): Types.CreatureDef?
	if type(id) ~= "string" then
		return nil
	end
	return Defs[id]
end

return M
