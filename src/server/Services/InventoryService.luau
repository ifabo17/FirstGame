--!strict
-- Materials and creature storage. Server owns all counts and caps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local MaterialDefinitions = require(Shared:WaitForChild("MaterialDefinitions"))
local PlayerDataService = require(script.Parent.PlayerDataService)
local StateService = require(script.Parent.StateService)

local M = {}

function M.Init()
	StateService.RegisterProvider(function(player, snap)
		local d = PlayerDataService.Data(player)
		if not d then
			return
		end
		snap.materials = table.clone(d.materials)
		local seen: { [string]: boolean } = {}
		for id in d.discovered do
			seen[id] = true
		end
		local perfect: { [string]: boolean } = {}
		for id, entry in d.discovered do
			if entry.bestQuality == "Perfect" then
				perfect[id] = true
			end
		end
		snap.perfect = perfect -- creatures you have scanned as Perfect at least once
		snap.discovered = seen -- creature ids already built; the client shows "???" for the rest
		snap.storageCap = M.MaterialCap(player)
		local n = 0
		for _, c in d.creatures do
			n += c
		end
		snap.creatureStorage = n
	end)
end

function M.MaterialCap(player: Player): number
	local d = PlayerDataService.Data(player)
	return EconomyConfig.storageCap(if d then d.upgrades.storage else 0, if d then d.rebirths else 0)
end

function M.Count(player: Player, id: string): number
	local d = PlayerDataService.Data(player)
	if not d or not MaterialDefinitions.isValid(id) then
		return 0
	end
	return d.materials[id] or 0
end

function M.Has(player: Player, id: string, n: number): boolean
	return M.Count(player, id) >= n
end

-- Adds up to n (respecting capacity). Returns how many were actually added.
function M.AddMaterial(player: Player, id: string, n: number): number
	local d = PlayerDataService.Data(player)
	if not d or not MaterialDefinitions.isValid(id) or n <= 0 then
		return 0
	end
	local room = math.max(0, M.MaterialCap(player) - (d.materials[id] or 0))
	local added = math.min(room, math.floor(n))
	if added > 0 then
		d.materials[id] = (d.materials[id] or 0) + added
		PlayerDataService.MarkDirty(player)
		StateService.MarkDirty(player)
	end
	return added
end

-- Removes exactly n or nothing. Returns success.
function M.RemoveMaterial(player: Player, id: string, n: number): boolean
	local d = PlayerDataService.Data(player)
	if not d or not MaterialDefinitions.isValid(id) or n <= 0 or (d.materials[id] or 0) < n then
		return false
	end
	d.materials[id] -= n
	PlayerDataService.MarkDirty(player)
	StateService.MarkDirty(player)
	return true
end

function M.CreatureCount(player: Player): number
	local d = PlayerDataService.Data(player)
	if not d then
		return 0
	end
	local n = 0
	for _, c in d.creatures do
		n += c
	end
	return n
end

function M.CanStoreCreature(player: Player): boolean
	return M.CreatureCount(player) < EconomyConfig.CreatureStorageCap
end

function M.AddCreature(player: Player, speciesId: string): boolean
	local d = PlayerDataService.Data(player)
	if not d or not M.CanStoreCreature(player) then
		return false
	end
	d.creatures[speciesId] = (d.creatures[speciesId] or 0) + 1
	PlayerDataService.MarkDirty(player)
	StateService.MarkDirty(player)
	return true
end

function M.RemoveCreature(player: Player, speciesId: string): boolean
	local d = PlayerDataService.Data(player)
	if not d or (d.creatures[speciesId] or 0) < 1 then
		return false
	end
	d.creatures[speciesId] -= 1
	PlayerDataService.MarkDirty(player)
	StateService.MarkDirty(player)
	return true
end

return M
