--!strict
-- One plot in M1. First player to be ready owns it; others visit (and can't operate machines).
-- Notes on the 6-plot world: replace the single owner with a slot table in M3.
local Players = game:GetService("Players")

local FactoryBuilder = require(script.Parent.Parent.FactoryBuilder)
local StateService = require(script.Parent.StateService)

local plot: Model? = nil
local owner: Player? = nil
local assignedListeners: { (Player) -> () } = {}
local releasedListeners: { (Player) -> () } = {}

local M = {}

function M.Init()
	plot = FactoryBuilder.Build()
	StateService.RegisterProvider(function(player, snap)
		snap.isOwner = (owner == player)
	end)
end

function M.GetPlot(): Model
	return plot :: Model
end

function M.GetOwner(): Player?
	return owner
end

function M.IsOwner(player: Player): boolean
	return owner == player and player.Parent == Players
end

function M.OnAssigned(fn: (Player) -> ())
	table.insert(assignedListeners, fn)
end

function M.OnReleased(fn: (Player) -> ())
	table.insert(releasedListeners, fn)
end

local function assign(player: Player)
	owner = player
	if plot then
		plot:SetAttribute("OwnerUserId", player.UserId)
	end
	for _, fn in assignedListeners do
		fn(player)
	end
end

-- Called when the player's profile is ready.
function M.PlayerReady(player: Player)
	if owner == nil then
		assign(player)
	end
end

-- Called while the leaving player's profile is still available.
function M.PlayerLeaving(player: Player, ready: { [Player]: boolean })
	if owner ~= player then
		return
	end
	for _, fn in releasedListeners do
		fn(player)
	end
	owner = nil
	if plot then
		plot:SetAttribute("OwnerUserId", nil)
	end
	StateService.MarkDirty(player)
	for p in ready do
		if p ~= player and p.Parent == Players then
			assign(p)
			StateService.MarkDirty(p)
			break
		end
	end
end

return M
