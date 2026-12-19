--!strict
-- 3 order slots per player + the shipping action. Rewards are keyed to a creatureId consumed once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local CreatureDefinitions = require(Shared:WaitForChild("CreatureDefinitions"))
local Types = require(Shared:WaitForChild("Types"))
local StateService = require(script.Parent.StateService)
local NotifyService = require(script.Parent.NotifyService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)
local PlotService = require(script.Parent.PlotService)
local ConveyorService = require(script.Parent.ConveyorService)
local TutorialService = require(script.Parent.TutorialService)
local ProductionService = require(script.Parent.ProductionService)
local RateLimiter = require(script.Parent.RateLimiter)
local Remotes = require(Shared:WaitForChild("Remotes"))
local RecipeDefinitions = require(Shared:WaitForChild("RecipeDefinitions"))

type Slot = { order: Types.OrderView?, refillAt: number }

local shipPad: BasePart? = nil
local lastToast: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

local slots: { [Player]: { Slot } } = {}
local nextId: { [Player]: number } = {}
local rng = Random.new()

local M = {}

local function shuffle(list: { string })
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
end

-- Mixed orders: when 2+ creatures are unlocked, an order asks for 2..OrderMaxKinds DIFFERENT creatures.
local function signature(order: Types.OrderView): string
	local parts: { string } = {}
	for _, it in order.items do
		table.insert(parts, it.species .. "x" .. it.qty)
	end
	table.sort(parts)
	return table.concat(parts, ",")
end

local function generateOnce(player: Player): Types.OrderView?
	local pool: { string } = {}
	for _, id in CreatureDefinitions.Order do
		if EconomyService.IsCreatureUnlocked(player, id) then
			table.insert(pool, id)
		end
	end
	if #pool == 0 then
		return nil
	end
	shuffle(pool)
	local kinds = if #pool >= 2 then rng:NextInteger(1, math.min(#pool, EconomyConfig.OrderMaxKinds)) else 1
	local items: { Types.OrderItem } = {}
	local value, count = 0, 0
	for i = 1, kinds do
		local def = CreatureDefinitions.Defs[pool[i]]
		local qty = rng:NextInteger(1, EconomyConfig.OrderMaxQty)
		table.insert(items, { species = pool[i], qty = qty, filled = 0 })
		value += qty * def.baseValue
		count += qty
	end
	nextId[player] += 1
	return {
		id = nextId[player], items = items,
		coins = math.floor(value * EconomyConfig.OrderCoinMultiplier * (1 + EconomyConfig.OrderVarietyBonusPerExtraKind * (kinds - 1))),
	}
end

-- Never offer two identical orders at once: retry a few times, otherwise leave the slot empty for now.
local function generate(player: Player): Types.OrderView?
	local taken: { [string]: boolean } = {}
	for _, sl in slots[player] or {} do
		if sl.order then
			taken[signature(sl.order)] = true
		end
	end
	for _ = 1, 12 do
		local o = generateOnce(player)
		if o == nil then
			return nil
		end
		if not taken[signature(o)] then
			return o
		end
	end
	return nil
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

local function onRecipePad(player: Player): boolean
	local pad = PlotService.GetPlot():FindFirstChild("RecipePad", true)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (pad and pad:IsA("BasePart") and root and root:IsA("BasePart")) then
		return false
	end
	local rel = pad.CFrame:PointToObjectSpace(root.Position)
	local half = pad.Size / 2
	return math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and math.abs(rel.Y) <= 8
end

-- One tap: queue everything this order still needs (minus what is already built or queued).
local function buildOrder(player: Player, orderId: any)
	local rl = EconomyConfig.RateLimits.BuildOrder
	if not RateLimiter.allow(player, "BuildOrder", rl.rate, rl.burst) then
		return
	end
	if type(orderId) ~= "number" or not PlotService.IsOwner(player) then
		return
	end
	if not onRecipePad(player) then
		return NotifyService.Send(player, "info", "Step on the recipe pad to build for an order.")
	end
	local order: Types.OrderView? = nil
	for _, s in slots[player] or {} do
		if s.order and s.order.id == orderId then
			order = s.order
		end
	end
	if not order then
		return
	end
	local queued, missing, already = {}, {}, 0
	for _, it in order.items do
		local need = it.qty - it.filled - ConveyorService.InFlightOfSpecies(player, it.species) - ProductionService.QueuedOfSpecies(player, it.species)
		local def = CreatureDefinitions.Defs[it.species]
		if need <= 0 then
			already += 1
			continue
		end
		local recipe: any = nil
		for _, r in RecipeDefinitions.Recipes do
			if r.creatureId == it.species then
				recipe = r
			end
		end
		if not recipe or not EconomyService.IsCreatureUnlocked(player, it.species)
			or not (EconomyService.IsMaterialUnlocked(player, recipe.a) and EconomyService.IsMaterialUnlocked(player, recipe.b)) then
			continue
		end
		local canMake = math.min(InventoryService.Count(player, recipe.a), InventoryService.Count(player, recipe.b))
		canMake = math.floor(canMake / recipe.cost)
		local n = math.min(need, canMake)
		if n < need then
			table.insert(missing, def.displayName)
		end
		if n >= 1 then
			InventoryService.RemoveMaterial(player, recipe.a, recipe.cost * n)
			InventoryService.RemoveMaterial(player, recipe.b, recipe.cost * n)
			ProductionService.QueueJob(player, it.species, recipe.a, recipe.b, recipe.cost, n)
			table.insert(queued, ("%dx %s"):format(n, def.displayName))
		end
	end
	if #queued > 0 then
		local msg = "Building for order: " .. table.concat(queued, ", ")
		if #missing > 0 then
			msg ..= ". Need more materials for " .. table.concat(missing, ", ")
		end
		NotifyService.Send(player, "success", msg)
	elseif #missing > 0 then
		NotifyService.Send(player, "error", "Not enough materials for " .. table.concat(missing, ", "))
	elseif already > 0 then
		NotifyService.Send(player, "info", "Everything for this order is already built or queued.")
	end
end

function M.Start()
	Remotes.get("BuildOrder").OnServerEvent:Connect(function(player: Player, orderId: any)
		buildOrder(player, orderId)
	end)
	shipPad = PlotService.GetPlot():FindFirstChild("ShipPad", true) :: BasePart?
end

function M.PlayerReady(player: Player)
	nextId[player] = 0
	local list: { Slot } = {}
	slots[player] = list
	for i = 1, EconomyConfig.OrderSlots do
		local order: Types.OrderView? = nil
		if i == 1 then
			local f = EconomyConfig.FirstOrder
			nextId[player] += 1
			order = { id = nextId[player], items = { { species = f.species, qty = f.qty, filled = 0 } }, coins = f.coins }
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

-- Central tick: ship while the owner stands on the pad, and refill completed slots after the delay.
function M.Tick(now: number)
	local owner = PlotService.GetOwner()
	local pad = shipPad
	local char = owner and owner.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if owner and pad and root and root:IsA("BasePart") then
		local rel = pad.CFrame:PointToObjectSpace(root.Position)
		local half = pad.Size / 2
		if math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and math.abs(rel.Y) <= 8 then
			M.Ship(owner)
		end
	end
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

local function findOrder(player: Player, species: string): (Slot?, Types.OrderItem?)
	for _, s in slots[player] or {} do
		local o = s.order
		if o then
			for _, item in o.items do
				if item.species == species and item.filled < item.qty then
					return s, item
				end
			end
		end
	end
	return nil, nil
end

-- Server-driven (the owner stands on the ship pad); no client request, so nothing to spoof.
function M.Ship(player: Player)
	if not PlotService.IsOwner(player) then
		return
	end
	local rec = ConveyorService.PeekDock(player)
	if not rec then
		return
	end
	local slot, item = findOrder(player, rec.species)
	if not slot and not InventoryService.CanStoreCreature(player) then
		if os.clock() - (lastToast[player] or 0) > 4 then
			lastToast[player] = os.clock()
			NotifyService.Send(player, "error", "Creature storage is full.")
		end
		return
	end
	if not ConveyorService.Consume(rec.id) then
		return -- already consumed (duplicate request): no reward
	end
	local def = CreatureDefinitions.Defs[rec.species]
	local mult = EconomyConfig.QualityMultiplier[rec.quality or "Standard"]
	-- Quality bonus (replaces the old XP effect): Fine +25%, Perfect +50% of the creature's base value, paid on shipping.
	local bonus = math.floor(def.baseValue * (mult - 1))
	if bonus > 0 and EconomyConfig.QualityBonusEnabled then
		EconomyService.AddCoins(player, bonus)
		NotifyService.Send(player, "success", ("%s quality bonus: +%d coins"):format(rec.quality or "Standard", bonus))
	end
	local order = slot and slot.order
	if slot and order and item then
		item.filled += 1
		local done = true
		local progress, total = 0, 0
		for _, it in order.items do
			progress += it.filled
			total += it.qty
			if it.filled < it.qty then
				done = false
			end
		end
		if done then
			EconomyService.AddCoins(player, order.coins)
			NotifyService.Send(player, "success", ("Order complete! +%d coins"):format(order.coins))
			slot.order = nil
			slot.refillAt = workspace:GetServerTimeNow() + EconomyConfig.OrderReplaceSeconds
		else
			NotifyService.Send(player, "success", ("Shipped %s (order %d/%d)"):format(def.displayName, progress, total))
		end
	else
		InventoryService.AddCreature(player, rec.species)
		NotifyService.Send(player, "info", def.displayName .. " moved to storage.")
	end
	TutorialService.Event(player, "shipped")
	StateService.MarkDirty(player)
end

return M
