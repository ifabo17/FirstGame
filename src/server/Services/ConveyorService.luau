--!strict
-- Server tracks creatureId + stage + timestamps (progress = elapsed / duration). Clients only render.
-- Stages: belt1 -> scanner (waiting) -> qc -> belt2 -> dock. Each id is consumed once at shipping.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local FactoryLayout = require(Shared:WaitForChild("FactoryLayout"))
local Types = require(Shared:WaitForChild("Types"))
local FactoryBuilder = require(script.Parent.Parent.FactoryBuilder)
local PlayerDataService = require(script.Parent.PlayerDataService)
local InventoryService = require(script.Parent.InventoryService)
local PlotService = require(script.Parent.PlotService)
local QualityService = require(script.Parent.QualityService)
local StateService = require(script.Parent.StateService)
local TutorialService = require(script.Parent.TutorialService)
local EconomyService = require(script.Parent.EconomyService)
local NotifyService = require(script.Parent.NotifyService)
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local CreatureDefinitions = require(Shared:WaitForChild("CreatureDefinitions"))

export type Record = {
	id: string,
	seq: number,
	owner: Player,
	species: string,
	stage: string,
	startedAt: number,
	duration: number,
	quality: Types.Quality?,
}

local QUALITY_RANK: { [string]: number } = { Standard = 1, Fine = 2, Perfect = 3 }

local creatures: { [string]: Record } = {}
local seq = 0
local moveRemote: RemoteEvent
local removeRemote: RemoteEvent

local M = {}

function M.Init()
	moveRemote = Remotes.get("ConveyorMove")
	removeRemote = Remotes.get("ConveyorRemove")
end

local function beginSegment(rec: Record, segment: number, stage: string)
	rec.stage = stage
	rec.startedAt = workspace:GetServerTimeNow()
	rec.duration = FactoryLayout.segmentDuration(segment)
	moveRemote:FireClient(rec.owner, rec.id, rec.species, segment, rec.startedAt, rec.duration)
end

function M.Start()
	QualityService.SetResolver(function(id, quality)
		local rec = creatures[id]
		if not rec or rec.stage ~= "qc" then
			return
		end
		rec.quality = quality
		local d = PlayerDataService.Data(rec.owner)
		local entry = d and d.discovered[rec.species]
		if entry and (QUALITY_RANK[entry.bestQuality] or 0) < QUALITY_RANK[quality] then
			if quality == "Perfect" and EconomyConfig.PerfectFirstBonusMultiplier > 0 then -- first Perfect of this creature: collection reward
				local def = CreatureDefinitions.get(rec.species)
				if def then
					local bonus = def.baseValue * EconomyConfig.PerfectFirstBonusMultiplier
					EconomyService.AddCoins(rec.owner, bonus)
					NotifyService.Send(rec.owner, "success", ("First Perfect %s! +%d coins"):format(def.displayName, bonus))
				end
			end
			entry.bestQuality = quality
			PlayerDataService.MarkDirty(rec.owner)
		end
		beginSegment(rec, 2, "belt2")
		TutorialService.Event(rec.owner, "qc")
	end)
end

function M.InFlightCount(player: Player): number
	local n = 0
	for _, rec in creatures do
		if rec.owner == player then
			n += 1
		end
	end
	return n
end

function M.InFlightOfSpecies(player: Player, species: string): number
	local n = 0
	for _, rec in creatures do
		if rec.owner == player and rec.species == species then
			n += 1
		end
	end
	return n
end

-- Returns the new server-generated creatureId.
function M.Spawn(player: Player, species: string): string
	seq += 1
	local id = ("c%d_%s"):format(seq, string.sub(HttpService:GenerateGUID(false), 1, 8))
	local rec: Record = {
		id = id, seq = seq, owner = player, species = species,
		stage = "belt1", startedAt = 0, duration = 0, quality = nil,
	}
	creatures[id] = rec
	beginSegment(rec, 1, "belt1")
	return id
end

-- Normalized progress along the current segment (server-authoritative).
function M.GetProgress(id: string): number?
	local rec = creatures[id]
	if not rec then
		return nil
	end
	return math.clamp((workspace:GetServerTimeNow() - rec.startedAt) / rec.duration, 0, 1)
end

-- Oldest creature waiting at the shipping dock for this player (does not consume).
function M.PeekDock(player: Player): Record?
	local best: Record? = nil
	for _, rec in creatures do
		if rec.owner == player and rec.stage == "dock" and (not best or rec.seq < best.seq) then
			best = rec
		end
	end
	return best
end

-- Consumes the record exactly once. Returns false if it was already consumed/gone.
function M.Consume(id: string): boolean
	local rec = creatures[id]
	if not rec then
		return false
	end
	creatures[id] = nil
	if rec.owner.Parent then
		removeRemote:FireClient(rec.owner, id)
	end
	return true
end

-- Leaving player: creatures on the belt go to storage (ARCHITECTURE §5).
function M.FlushPlayer(player: Player)
	for id, rec in creatures do
		if rec.owner == player then
			creatures[id] = nil
			QualityService.Cancel(id)
			InventoryService.AddCreature(player, rec.species)
		end
	end
end

-- Central tick.
function M.Tick(now: number)
	local scannerBusy: { [Player]: boolean } = {}
	for _, rec in creatures do
		if rec.stage == "qc" then
			scannerBusy[rec.owner] = true
		end
	end
	local waiting: { Record } = {}
	local docked = 0
	for _, rec in creatures do
		if rec.stage == "belt1" and now >= rec.startedAt + rec.duration then
			rec.stage = "scanner"
		elseif rec.stage == "belt2" and now >= rec.startedAt + rec.duration then
			rec.stage = "dock"
			StateService.MarkDirty(rec.owner)
		end
		if rec.stage == "scanner" then
			table.insert(waiting, rec)
		elseif rec.stage == "dock" then
			docked += 1
		end
	end
	table.sort(waiting, function(a: Record, b: Record)
		return a.seq < b.seq
	end)
	for _, rec in waiting do
		if not scannerBusy[rec.owner] then
			scannerBusy[rec.owner] = true
			rec.stage = "qc"
			QualityService.Begin(rec.id, rec.owner)
		end
	end
	local owner = PlotService.GetOwner()
	local plot = PlotService.GetPlot()
	FactoryBuilder.SetLamp(plot, "QcScanner", if owner and QualityService.IsActiveFor(owner) then "ready" else "idle")
	FactoryBuilder.SetLamp(plot, "ShippingTerminal", if docked > 0 then "ready" else "idle")
end

return M
