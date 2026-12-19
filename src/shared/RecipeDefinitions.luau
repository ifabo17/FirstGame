--!strict
-- Recipes are data: add a row here and a creature definition, no service changes (ARCHITECTURE §6).
-- Pairs not listed (reserved or same-material) are rejected before any material is spent.
local Types = require(script.Parent.Types)

local Recipes: { Types.RecipeDef } = {
	{ creatureId = "toastopod", a = "snack", b = "scrap", cost = 2 },
	{ creatureId = "gloopcake", a = "snack", b = "slime", cost = 3 },
}

local function key(a: string, b: string): string
	if a > b then
		a, b = b, a
	end
	return a .. "+" .. b
end

local byPair: { [string]: Types.RecipeDef } = {}
for _, r in Recipes do
	byPair[key(r.a, r.b)] = r
end

local M = {}
M.Recipes = Recipes

-- Order-independent lookup. Returns nil for invalid / reserved / same-material pairs.
function M.lookup(a: string, b: string): Types.RecipeDef?
	if a == b then
		return nil
	end
	return byPair[key(a, b)]
end

return M
