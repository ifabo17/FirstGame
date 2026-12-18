--!strict
-- 3 order slots per player + the shipping action. Rewards are keyed to a creatureId consumed once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local CreatureDefinitions = require(Shared:WaitForChild("CreatureDefinitions"))
local Types = require(Shared:WaitForChild("Types"))
local RateLimiter = require(script.Parent.RateLimiter)
local StateService = require(script.Parent.StateService)
local NotifyService = require(script.Parent.NotifyService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)
local PlotService = require(script.Parent.PlotService)
local ConveyorService = require(script.Parent.ConveyorService)
local TutorialService = require(script.Parent.TutorialService)

type Slot = { order: Types.OrderView?, refillAt: number }

local slots: { [Player]: { Slot } } = {}
local nextId: { [Player]: number } = {}
local rng = Random.new()

local M = {}

local function generate(player: Player): Types.OrderView?
	local pool: { string } = {}
	for _, id in CreatureDefinitions.Order do
		if EconomyService.IsCreatureUnlocked(player, id) then
			table.insert(pool, id)
		end
	end
	if #pool == 0 then
		return nil
	end
	local species = pool[rng:NextInteger(1, #pool)]
	local def = CreatureDefinitions.Defs[species]
	local qty = rng:NextInteger(1, EconomyConfig.OrderMaxQty)
	nextId[player] += 1
	return {
		id = nextId[player], species = species, qty = qty, filled = 0,
		coins = math.floor(qty * def.baseValue * EconomyConfig.OrderCoinMultiplier),
		xp = qty * EconomyConfig.OrderXpPerCreature,
	}
end

function M.Init()
	StateService.RegisterProvider(function(player, snap)
		local list = {}
		for _, s in slots[player] or {} do
			if s.order then
				table.insert(list, table.clone(s.order))
			end
		end
		snap.orders = list
	end)
end

function M.Start()
	local plot = PlotService.GetPlot()
	local prompt = plot:FindFirstChild("ShipPrompt", true) :: ProximityPrompt?
	if prompt then
		prompt.Triggered:Connect(function(player: Player)
			M.Ship(player)
		end)
	end
end

function M.PlayerReady(player: Player)
	nextId[player] = 0
	local list: { Slot } = {}
	for i = 1, EconomyConfig.OrderSlots do
		local order: Types.OrderView? = nil
		if i == 1 then
			local f = EconomyConfig.FirstOrder
			nextId[player] += 1
			order = { id = nextId[player], species = f.species, qty = f.qty, filled = 0, coins = f.coins, xp = f.xp }
		else
			order = generate(player)
		end
		list[i] = { order = order, refillAt = 0 }
	end
	slots[player] = list
end

function M.Leave(player: Player)
	slots[player] = nil
	nextId[player] = nil
end

-- Central tick: refill completed slots after the delay.
function M.Tick(now: number)
	for player, list in slots do
		for _, s in list do
			if s.order == nil and now >= s.refillAt then
				s.order = generate(player)
				s.refillAt = now + 1 -- if generation returned nil, retry later
				StateService.MarkDirty(player)
			end
		end
	end
end

local function findOrder(player: Player, species: string): Slot?
	for _, s in slots[player] or {} do
		local o = s.order
		if o and o.species == species and o.filled < o.qty then
			return s
		end
	end
	return nil
end

function M.Ship(player: Player)
	local rl = EconomyConfig.RateLimits.Prompt
	if not RateLimiter.allow(player, "Prompt", rl.rate, rl.burst) then
		return
	end
	if not PlotService.IsOwner(player) then
		NotifyService.Send(player, "info", "Only the factory owner can ship from here.")
		return
	end
	local rec = ConveyorService.PeekDock(player)
	if not rec then
		NotifyService.Send(player, "info", "Nothing to ship yet.")
		return
	end
	local slot = findOrder(player, rec.species)
	if not slot and not InventoryService.CanStoreCreature(player) then
		NotifyService.Send(player, "error", "Creature storage is full.")
		return
	end
	if not ConveyorService.Consume(rec.id) then
		return -- already consumed (duplicate request): no reward
	end
	local def = CreatureDefinitions.Defs[rec.species]
	local mult = EconomyConfig.QualityMultiplier[rec.quality or "Standard"]
	-- ASSUMPTION (flagged): per-ship XP = base * tier * quality multiplier.
	EconomyService.AddXP(player, math.floor(EconomyConfig.XpPerShipBase * def.tier * mult))
	local order = slot and slot.order
	if slot and order then
		order.filled += 1
		if order.filled >= order.qty then
			EconomyService.AddCoins(player, order.coins)
			EconomyService.AddXP(player, order.xp)
			NotifyService.Send(player, "success", ("Order complete! +%d coins, +%d XP"):format(order.coins, order.xp))
			slot.order = nil
			slot.refillAt = workspace:GetServerTimeNow() + EconomyConfig.OrderReplaceSeconds
		else
			NotifyService.Send(player, "success", ("Shipped %s (%d/%d)"):format(def.displayName, order.filled, order.qty))
		end
	else
		InventoryService.AddCreature(player, rec.species)
		NotifyService.Send(player, "info", def.displayName .. " moved to storage.")
	end
	TutorialService.Event(player, "shipped")
	StateService.MarkDirty(player)
end

return M
