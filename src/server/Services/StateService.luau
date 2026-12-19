--!strict
-- Collects per-player state from registered providers and pushes coalesced snapshots to the client.
-- Lowest-level service: other services call MarkDirty and never need to require each other for UI.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

type Provider = (Player, { [string]: any }) -> ()

local providers: { Provider } = {}
local dirty: { [Player]: boolean } = {}
local stateRemote: RemoteEvent

local M = {}

function M.Init()
	stateRemote = Remotes.get("StateUpdate")
end

function M.RegisterProvider(fn: Provider)
	table.insert(providers, fn)
end

function M.MarkDirty(player: Player)
	dirty[player] = true
end

function M.Build(player: Player): Types.StateSnapshot
	local snap: { [string]: any } = {}
	for _, p in providers do
		p(player, snap)
	end
	snap.serverTime = workspace:GetServerTimeNow()
	return snap :: any
end

-- Called from the central tick (~5 Hz).
function M.Flush()
	for player in dirty do
		dirty[player] = nil
		if player.Parent == Players then
			stateRemote:FireClient(player, M.Build(player))
		end
	end
end

function M.PushNow(player: Player)
	dirty[player] = nil
	stateRemote:FireClient(player, M.Build(player))
end

function M.Forget(player: Player)
	dirty[player] = nil
end

return M
