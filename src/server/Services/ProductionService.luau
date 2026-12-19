--!strict
-- Owns the ONE central production tick (Heartbeat throttled to ~5 Hz). Dispensers and assemblers
-- advance by timestamps; other services register tickers instead of running their own loops.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local MaterialDefinitions = require(Shared:WaitForChild("MaterialDefinitions"))
local CreatureDefinitions = require(Shared:WaitForChild("CreatureDefinitions"))
local RecipeDefinitions = require(Shared:WaitForChild("RecipeDefinitions"))
local Types = require(Shared:WaitForChild("Types"))
local FactoryBuilder = require(script.Parent.Parent.FactoryBuilder)
local RateLimiter = require(script.Parent.RateLimiter)
local StateService = require(script.Parent.StateService)
local NotifyService = require(script.Parent.NotifyService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)
local PlotService = require(script.Parent.PlotService)
local ConveyorService = require(script.Parent.ConveyorService)
local TutorialService = require(script.Parent.TutorialService)

local TICK_INTERVAL = 0.2
local COMPLETED_LAMP_SECONDS = 1.2
local ID_MAX_LEN = 16

type Job = { species: string, a: string, b: string, cost: number, count: number }
type Assembler = {
	state: string, -- idle | processing | blocked
	endsAt: number,
	species: string,
	a: string,
	b: string,
	cost: number,
	remaining: number, -- queued builds after the one in progress
	completedUntil: number,
	pending: { Job }, -- paid-for jobs that start when the current batch is done (e.g. a mixed order)
}
type PlayerProd = {
	stock: { [string]: number },
	nextAt: { [string]: number },
	asm: Assembler,
}

local state: { [Player]: PlayerProd } = {}
local tickers: { (number) -> () } = {}
local acc = 0
local assemblerModel: Model? = nil
local collect: (Player, string, boolean) -> ()
local pads: { { part: BasePart, material: string, inside: boolean } } = {}

local M = {}

-- Dispenser stock cap: base + rebirth bonus (rebirth system comes later; defaults to 0 rebirths).
local function dispenserCap(player: Player): number
	local d = PlayerDataService.Data(player)
	return EconomyConfig.DispenserCapacity + (if d then d.rebirths else 0) * EconomyConfig.RebirthCapBonus
end

function M.AddTicker(fn: (number) -> ())
	table.insert(tickers, fn)
end

local function newState(player: Player): PlayerProd
	local now = workspace:GetServerTimeNow()
	local st: PlayerProd = {
		stock = {}, nextAt = {},
		asm = { state = "idle", endsAt = 0, species = "", a = "", b = "", cost = 1, remaining = 0, completedUntil = 0, pending = {} },
	}
	for _, id in EconomyService.UnlockedMaterials(player) do
		st.stock[id] = EconomyConfig.DispenserPrefill
		st.nextAt[id] = now + EconomyConfig.DispenserIntervalSeconds
	end
	return st
end

local function setAssemblerState(s: string)
	if assemblerModel then
		assemblerModel:SetAttribute("State", s) -- client MachineFx reads this
	end
end

local function updateLamps(player: Player, st: PlayerProd, now: number)
	local plot = PlotService.GetPlot()
	local anyFull, anyStock = false, false
	for _, n in st.stock do
		if n >= dispenserCap(player) then
			anyFull = true
		end
		if n > 0 then
			anyStock = true
		end
	end
	local dl: Types.LampState = if anyFull then "blocked" elseif anyStock then "ready" else "idle"
	FactoryBuilder.SetLamp(plot, "Dispenser", dl)
	local a = st.asm
	local al: Types.LampState = "idle"
	if a.state == "processing" then
		al = "processing"
	elseif a.state == "blocked" then
		al = "blocked"
	elseif now < a.completedUntil then
		al = "completed"
	end
	FactoryBuilder.SetLamp(plot, "Assembler", al)
	setAssemblerState(if a.state == "idle" and now < a.completedUntil then "completed" else a.state)
end

local function finishAssembly(player: Player, st: PlayerProd, now: number)
	local a = st.asm
	if ConveyorService.InFlightCount(player) >= EconomyConfig.MaxCreaturesInFlight then
		a.state = "blocked" -- belt full; retry next tick
		return
	end
	local species = a.species
	a.state = "idle"
	a.completedUntil = now + COMPLETED_LAMP_SECONDS
	ConveyorService.Spawn(player, species)
	local d = PlayerDataService.Data(player)
	local def = CreatureDefinitions.get(species)
	if def then -- base reward for every finished build (builds are ~5 s apart, so one toast each is fine)
		local coins = EconomyConfig.buildReward(def.baseValue)
		EconomyService.AddCoins(player, coins)
		NotifyService.Send(player, "success", ("%s built! +%d coins"):format(def.displayName, coins))
	end
	if d and def and not d.discovered[species] then
		d.discovered[species] = { bestQuality = "Standard", firstAt = os.time() }
		PlayerDataService.MarkDirty(player)
		local bonus = def.baseValue * EconomyConfig.DiscoveryRewardMultiplier
		if bonus > 0 then
			EconomyService.AddCoins(player, bonus)
			NotifyService.Send(player, "success", ("New recipe discovered: %s! +%d coins"):format(def.displayName, bonus))
		else
			NotifyService.Send(player, "success", "New recipe discovered: " .. def.displayName .. "!")
		end
	end
	if a.remaining > 0 then -- batch: start the next one right away (materials were paid up front)
		a.remaining -= 1
		a.state = "processing"
		a.endsAt = now + EconomyConfig.AssemblySeconds
	end
	if a.state == "idle" and #a.pending > 0 then -- next paid-for job (mixed orders)
		local job = table.remove(a.pending, 1) :: Job
		a.state = "processing"
		a.endsAt = now + EconomyConfig.AssemblySeconds
		a.species, a.a, a.b, a.cost = job.species, job.a, job.b, job.cost
		a.remaining = job.count - 1
	end
	TutorialService.Event(player, "spawned")
	StateService.MarkDirty(player)
end

local function tick(now: number)
	local owner = PlotService.GetOwner()
	local st = owner and state[owner]
	if owner and st then
		local interval = EconomyConfig.DispenserIntervalSeconds
		local changed = false
		for _, id in EconomyService.UnlockedMaterials(owner) do -- a machine purchase can unlock a new material
			if st.stock[id] == nil then
				st.stock[id] = EconomyConfig.DispenserPrefill
				st.nextAt[id] = now + interval
				changed = true
			end
		end
		for id, nextAt in st.nextAt do
			local n = st.stock[id]
			if n >= dispenserCap(owner) then
				st.nextAt[id] = now + interval -- full: stop producing, restart timer on collect
			elseif now >= nextAt then
				local units = math.min(math.floor((now - nextAt) / interval) + 1, dispenserCap(owner) - n)
				st.stock[id] = n + units
				st.nextAt[id] = nextAt + units * interval
				changed = true
			end
		end
		local a = st.asm
		if (a.state == "processing" and now >= a.endsAt) or a.state == "blocked" then
			finishAssembly(owner, st, now)
			changed = true
		end
		if changed then
			StateService.MarkDirty(owner)
		end
		updateLamps(owner, st, now)
	end
	if owner and st then
		local char = owner.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			for _, pad in pads do
				local rel = pad.part.CFrame:PointToObjectSpace(root.Position)
				local half = pad.part.Size / 2
				local on = math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and math.abs(rel.Y) <= 8
				if on then
					collect(owner, pad.material, not pad.inside)
				end
				pad.inside = on
			end
		end
	end
	for _, fn in tickers do
		fn(now)
	end
	StateService.Flush()
end

local function toastNotOwner(player: Player)
	local o = PlotService.GetOwner()
	NotifyService.Send(player, "info", if o then ("This is %s's factory."):format(o.DisplayName) else "No factory available.")
end

-- Called by the server when the owner stands on a collect pad (no remote involved, so no client input to trust).
-- announce = true only on the moment the owner steps onto the pad (so 'full' is never a delayed surprise).
collect = function(player: Player, material: string, announce: boolean)
	if not PlotService.IsOwner(player) then
		return
	end
	local st = state[player]
	if not st or not MaterialDefinitions.isValid(material) or not EconomyService.IsMaterialUnlocked(player, material) then
		return
	end
	local stock = st.stock[material] or 0
	if stock <= 0 then
		return
	end
	local wasFull = stock >= dispenserCap(player)
	local moved = InventoryService.AddMaterial(player, material, stock)
	if moved <= 0 then
		if announce then
			NotifyService.Send(player, "error", "Storage full for " .. material .. "! Spend some first.")
		end
		return
	end
	st.stock[material] = stock - moved
	if wasFull then
		st.nextAt[material] = workspace:GetServerTimeNow() + EconomyConfig.DispenserIntervalSeconds
	end
	NotifyService.Send(player, "success", ("+%d %s"):format(moved, MaterialDefinitions.Defs[material :: Types.MaterialId].displayName))
	TutorialService.Event(player, "collected", material)
	StateService.MarkDirty(player)
end

local function startAssembly(player: Player, a: any, b: any, countArg: any)
	local rl = EconomyConfig.RateLimits.StartAssembly
	if not RateLimiter.allow(player, "StartAssembly", rl.rate, rl.burst) then
		return
	end
	if type(a) ~= "string" or type(b) ~= "string" or #a > ID_MAX_LEN or #b > ID_MAX_LEN then
		return
	end
	local count = 1
	if countArg ~= nil then
		if type(countArg) ~= "number" or countArg ~= countArg or countArg == math.huge or countArg == -math.huge then
			return
		end
		count = math.clamp(math.floor(countArg), 1, EconomyConfig.MaxBatch)
	end
	if not PlotService.IsOwner(player) then
		return toastNotOwner(player)
	end
	local st = state[player]
	if not st then
		return
	end
	if st.asm.state ~= "idle" then
		return NotifyService.Send(player, "info", "The assembler is busy.")
	end
	local recipe = RecipeDefinitions.lookup(a, b)
	if not MaterialDefinitions.isValid(a) or not MaterialDefinitions.isValid(b) or not recipe then
		return NotifyService.Send(player, "error", "Unstable mix! Needs future research.")
	end
	if not (EconomyService.IsMaterialUnlocked(player, a) and EconomyService.IsMaterialUnlocked(player, b))
		or not EconomyService.IsCreatureUnlocked(player, recipe.creatureId) then
		return NotifyService.Send(player, "error", "That recipe is not unlocked yet.")
	end
	if not (InventoryService.Has(player, a, recipe.cost * count) and InventoryService.Has(player, b, recipe.cost * count)) then
		return NotifyService.Send(player, "error", "Not enough materials.")
	end
	if ConveyorService.InFlightCount(player) >= EconomyConfig.MaxCreaturesInFlight then
		return NotifyService.Send(player, "info", "The conveyor is full. Ship something first.")
	end
	-- All checks passed: spend, then start (validated above, so removal cannot fail).
	InventoryService.RemoveMaterial(player, a, recipe.cost * count) -- the whole batch is paid up front
	InventoryService.RemoveMaterial(player, b, recipe.cost * count)
	local asm = st.asm
	asm.state = "processing"
	asm.endsAt = workspace:GetServerTimeNow() + EconomyConfig.AssemblySeconds
	asm.species = recipe.creatureId
	asm.a, asm.b = a, b
	asm.cost = recipe.cost
	asm.remaining = count - 1
	TutorialService.Event(player, "assembly")
	StateService.MarkDirty(player)
end

-- Materials for the job must already be paid. Starts right away when idle, otherwise waits in line.
function M.QueueJob(player: Player, species: string, a: string, b: string, cost: number, count: number)
	local st = state[player]
	if not st or count < 1 then
		return
	end
	local asm = st.asm
	if asm.state == "idle" and #asm.pending == 0 then
		asm.state = "processing"
		asm.endsAt = workspace:GetServerTimeNow() + EconomyConfig.AssemblySeconds
		asm.species, asm.a, asm.b, asm.cost = species, a, b, cost
		asm.remaining = count - 1
		TutorialService.Event(player, "assembly")
	else
		table.insert(asm.pending, { species = species, a = a, b = b, cost = cost, count = count })
	end
	StateService.MarkDirty(player)
end

-- Creatures of this species still to be built (in progress + queued).
function M.QueuedOfSpecies(player: Player, species: string): number
	local st = state[player]
	if not st then
		return 0
	end
	local n = 0
	if st.asm.state ~= "idle" and st.asm.species == species then
		n += 1 + st.asm.remaining
	end
	for _, job in st.asm.pending do
		if job.species == species then
			n += job.count
		end
	end
	return n
end

function M.Init()
	StateService.RegisterProvider(function(player, snap)
		local st = state[player]
		snap.dispenser = if st then table.clone(st.stock) else {}
		snap.assembler = if st then st.asm.state else "idle"
		local q = if st then st.asm.remaining else 0
		if st then
			for _, job in st.asm.pending do
				q += job.count
			end
		end
		snap.queue = q
	end)
	PlotService.OnAssigned(function(player)
		state[player] = newState(player)
	end)
	PlotService.OnReleased(function(player)
		local st = state[player]
		if st and st.asm.state ~= "idle" and st.asm.a ~= "" then
			-- Unfinished assembly: refund materials (ARCHITECTURE §5).
			local units = 1 + st.asm.remaining -- in-progress + queued builds
			InventoryService.AddMaterial(player, st.asm.a, st.asm.cost * units)
			InventoryService.AddMaterial(player, st.asm.b, st.asm.cost * units)
		end
		if st then
			for _, job in st.asm.pending do
				InventoryService.AddMaterial(player, job.a, job.cost * job.count)
				InventoryService.AddMaterial(player, job.b, job.cost * job.count)
			end
		end
		ConveyorService.FlushPlayer(player)
		state[player] = nil
		setAssemblerState("idle")
		FactoryBuilder.SetLamp(PlotService.GetPlot(), "Assembler", "idle")
	end)
end

function M.Start()
	assemblerModel = PlotService.GetPlot():FindFirstChild("Assembler") :: Model?
	for _, d in PlotService.GetPlot():GetDescendants() do
		if d:IsA("BasePart") and d.Name == "CollectPad" then
			local material = d:GetAttribute("Material")
			if type(material) == "string" then
				table.insert(pads, { part = d, material = material, inside = false })
			end
		end
	end
	Remotes.get("StartAssembly").OnServerEvent:Connect(function(player: Player, a: any, b: any, count: any)
		startAssembly(player, a, b, count)
	end)
	-- The single central tick.
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < TICK_INTERVAL then
			return
		end
		acc = 0
		tick(workspace:GetServerTimeNow())
	end)
end

return M
