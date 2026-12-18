--!strict
-- Server-timed QC needle. Client only sends "tapped"; the zone is computed from the server clock.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local FactoryLayout = require(Shared:WaitForChild("FactoryLayout"))
local Types = require(Shared:WaitForChild("Types"))
local RateLimiter = require(script.Parent.RateLimiter)

type Active = { id: string, owner: Player, startedAt: number, endsAt: number }

local active: { [string]: Active } = {}
local resolver: ((string, Types.Quality) -> ())? = nil
local startRemote: RemoteEvent
local resultRemote: RemoteEvent

local M = {}

function M.Init()
	startRemote = Remotes.get("QcStart")
	resultRemote = Remotes.get("QcResult")
end

-- Called by ConveyorService; fn(creatureId, quality) is invoked exactly once per scan.
function M.SetResolver(fn: (string, Types.Quality) -> ())
	resolver = fn
end

function M.Start()
	Remotes.get("QcTap").OnServerEvent:Connect(function(player: Player, creatureId: any, clientTime: any)
		local rl = EconomyConfig.RateLimits.QcTap
		if not RateLimiter.allow(player, "QcTap", rl.rate, rl.burst) then
			return
		end
		if type(creatureId) ~= "string" or #creatureId > 40 then
			return
		end
		if type(clientTime) ~= "number" or clientTime ~= clientTime or math.abs(clientTime) == math.huge then
			return
		end
		M.Tap(player, creatureId)
	end)
end

function M.IsActiveFor(player: Player): boolean
	for _, a in active do
		if a.owner == player then
			return true
		end
	end
	return false
end

function M.Begin(id: string, owner: Player)
	local now = workspace:GetServerTimeNow()
	local qc = EconomyConfig.Qc
	active[id] = { id = id, owner = owner, startedAt = now, endsAt = now + qc.TimeoutSeconds }
	startRemote:FireClient(owner, id, now, qc.TimeoutSeconds)
end

local function resolve(a: Active, quality: Types.Quality)
	if active[a.id] ~= a then
		return -- already consumed
	end
	active[a.id] = nil
	if a.owner.Parent then
		resultRemote:FireClient(a.owner, a.id, quality, EconomyConfig.QualityMultiplier[quality])
	end
	if resolver then
		resolver(a.id, quality)
	end
end

function M.Tap(player: Player, id: string)
	local a = active[id]
	if not a or a.owner ~= player then
		return
	end
	local qc = EconomyConfig.Qc
	local now = workspace:GetServerTimeNow()
	if now >= a.endsAt then
		resolve(a, "Standard")
		return
	end
	local elapsed = math.max(0, now - a.startedAt - qc.LatencyAllowance)
	local dist = math.abs(FactoryLayout.needlePosition(elapsed) - qc.GreenCenter)
	local quality: Types.Quality = "Standard"
	if dist <= qc.GreenHalfWidth then
		quality = "Perfect"
	elseif dist <= qc.YellowHalfWidth then
		quality = "Fine"
	end
	resolve(a, quality)
end

-- Central tick: time out unattended scans (Standard).
function M.Tick(now: number)
	for _, a in active do
		if now >= a.endsAt then
			resolve(a, "Standard")
		end
	end
end

function M.Cancel(id: string)
	active[id] = nil
end

return M
