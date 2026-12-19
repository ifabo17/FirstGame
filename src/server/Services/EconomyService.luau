--!strict
-- Coins and unlock checks (machines unlock recipes/materials; there are no levels or XP). Server-side only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local MaterialDefinitions = require(Shared:WaitForChild("MaterialDefinitions"))
local CreatureDefinitions = require(Shared:WaitForChild("CreatureDefinitions"))
local PlayerDataService = require(script.Parent.PlayerDataService)
local StateService = require(script.Parent.StateService)

-- Materials that have a station in M1. Foam and Spark stay locked (and hidden) until their stations exist (M3).
local M1_MATERIALS: { [string]: boolean } = { scrap = true, snack = true, slime = true }

local function ownsMachine(player: Player, machineId: string): boolean
	local d = PlayerDataService.Data(player)
	local m: any = if d then d.machines else nil
	return type(m) == "table" and m[machineId] == true
end

local M = {}

function M.Init()
	StateService.RegisterProvider(function(player, snap)
		local d = PlayerDataService.Data(player)
		if not d then
			return
		end
		snap.coins = d.coins
		snap.unlocked = M.UnlockedMaterials(player)
		snap.machines = if d.machines then table.clone(d.machines) else {}
		local uc: { [string]: boolean } = {}
		for id in CreatureDefinitions.Defs do
			if M.IsCreatureUnlocked(player, id) then
				uc[id] = true
			end
		end
		snap.unlockedCreatures = uc
	end)
end

function M.IsMaterialUnlocked(player: Player, id: string): boolean
	local def = (MaterialDefinitions.Defs :: any)[id]
	if not def then
		return false
	end
	local gate = EconomyConfig.MaterialMachine[id]
	if gate and not ownsMachine(player, gate) then
		return false
	end
	return M1_MATERIALS[id] == true
end

function M.UnlockedMaterials(player: Player): { string }
	local list = {}
	for _, id in MaterialDefinitions.Order do
		if M.IsMaterialUnlocked(player, id) then
			table.insert(list, id)
		end
	end
	return list
end

function M.IsCreatureUnlocked(player: Player, speciesId: string): boolean
	local def = CreatureDefinitions.get(speciesId)
	if not def then
		return false
	end
	local gate = EconomyConfig.CreatureMachine[speciesId]
	if gate and not ownsMachine(player, gate) then
		return false
	end
	return true
end

function M.AddCoins(player: Player, amount: number)
	local d = PlayerDataService.Data(player)
	if not d or amount ~= amount or amount <= 0 then
		return
	end
	d.coins += math.floor(amount)
	PlayerDataService.MarkDirty(player)
	StateService.MarkDirty(player)
end

function M.TrySpendCoins(player: Player, amount: number): boolean
	local d = PlayerDataService.Data(player)
	if not d or amount ~= amount or amount < 0 or d.coins < amount then
		return false
	end
	d.coins -= math.floor(amount)
	PlayerDataService.MarkDirty(player)
	StateService.MarkDirty(player)
	return true
end

return M
