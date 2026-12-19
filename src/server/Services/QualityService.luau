--!strict
-- Automatic quality scan (no player input). Each creature spends Qc.ScanSeconds at the scanner, then the
-- server rolls its quality from Qc.Weights. The result is pushed to the owner as a toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local Types = require(Shared:WaitForChild("Types"))

type Active = { id: string, owner: Player, endsAt: number }

local active: { [string]: Active } = {}
local resolver: ((string, Types.Quality) -> ())? = nil
local startRemote: RemoteEvent
local resultRemote: RemoteEvent
local rng = Random.new()

local M = {}

function M.Init()
	startRemote = Remotes.get("QcStart")
	resultRemote = Remotes.get("QcResult")
end

-- Called by ConveyorService; fn(creatureId, quality) is invoked exactly once per scan.
function M.SetResolver(fn: (string, Types.Quality) -> ())
	resolver = fn
end

function M.Start() end

function M.IsActiveFor(player: Player): boolean
	for _, a in active do
		if a.owner == player then
			return true
		end
	end
	return false
end

local function roll(): Types.Quality
	local w = EconomyConfig.Qc.Weights
	local r = rng:NextNumber()
	if r < (w.Perfect or 0) then
		return "Perfect"
	elseif r < (w.Perfect or 0) + (w.Fine or 0) then
		return "Fine"
	end
	return "Standard"
end

function M.Begin(id: string, owner: Player)
	local now = workspace:GetServerTimeNow()
	active[id] = { id = id, owner = owner, endsAt = now + EconomyConfig.Qc.ScanSeconds }
	startRemote:FireClient(owner, id)
end

local function resolve(a: Active)
	if active[a.id] ~= a then
		return -- already consumed
	end
	active[a.id] = nil
	local quality = roll()
	if a.owner.Parent then
		resultRemote:FireClient(a.owner, a.id, quality, EconomyConfig.QualityMultiplier[quality])
	end
	if resolver then
		resolver(a.id, quality)
	end
end

-- Central tick: finish scans whose time is up.
function M.Tick(now: number)
	for _, a in active do
		if now >= a.endsAt then
			resolve(a)
		end
	end
end

function M.Cancel(id: string)
	active[id] = nil
end

return M
