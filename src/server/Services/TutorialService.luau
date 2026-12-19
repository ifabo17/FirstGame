--!strict
-- Objective text following GAME_DESIGN §9. Progress is event-driven and server-side; skippable.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local PlayerDataService = require(script.Parent.PlayerDataService)
local StateService = require(script.Parent.StateService)
local PlotService = require(script.Parent.PlotService)
local RateLimiter = require(script.Parent.RateLimiter)

local STEP_TEXT = {
	"Grab materials! Step on the glowing Snack and Scrap pads.",
	"Step on the recipe pad, pick Snack + Scrap, press Build.",
	"Your Toastopod is being built...",
	"The scanner checks quality automatically. Just wait a moment!",
	"Step on the shipping pad to ship it. Filling orders earns coins and XP!",
	("Save %d coins, then stand on the golden Slime pad to buy Assembler Mk2!"):format(EconomyConfig.Machines.assembler2.cost),
}
local DONE_STEP = #STEP_TEXT + 1
local EVENT_STEP = { collected = 1, assembly = 2, spawned = 3, qc = 4, shipped = 5 }

local steps: { [Player]: number } = {}
local collected: { [Player]: { [string]: boolean } } = {}

local M = {}

function M.Init()
	StateService.RegisterProvider(function(player, snap)
		local d = PlayerDataService.Data(player)
		if not d then
			return
		end
		local step = steps[player] or DONE_STEP
		snap.tutorialDone = d.tutorialDone
		snap.tutorialStep = step
		if not PlotService.IsOwner(player) then
			snap.objective = "You are visiting a factory. Machines belong to its owner."
		elseif STEP_TEXT[step] and (not d.tutorialDone or step == #STEP_TEXT) then
			snap.objective = STEP_TEXT[step]
			-- The last tip disappears once it has been followed (Assembler Mk2 bought).
			local m: any = d.machines
			if step == #STEP_TEXT and type(m) == "table" and m.assembler2 == true then
				snap.objective = ""
			end
		else
			snap.objective = "" -- tutorial finished: no permanent message
		end
	end)
end

function M.Start()
	Remotes.get("SkipTutorial").OnServerEvent:Connect(function(player: Player)
		local rl = EconomyConfig.RateLimits.SkipTutorial
		if not RateLimiter.allow(player, "SkipTutorial", rl.rate, rl.burst) then
			return
		end
		local d = PlayerDataService.Data(player)
		if d and not d.tutorialDone then
			d.tutorialDone = true
			steps[player] = DONE_STEP
			PlayerDataService.MarkDirty(player)
			StateService.MarkDirty(player)
		end
	end)
end

function M.PlayerReady(player: Player)
	local d = PlayerDataService.Data(player)
	steps[player] = if d and d.tutorialDone then DONE_STEP else 1
	collected[player] = {}
end

function M.Leave(player: Player)
	steps[player] = nil
	collected[player] = nil
end

-- Events: "collected" (extra = material id), "assembly", "spawned", "qc", "shipped".
function M.Event(player: Player, name: string, extra: string?)
	local step = steps[player]
	local d = PlayerDataService.Data(player)
	if not step or not d or d.tutorialDone or EVENT_STEP[name] ~= step then
		return
	end
	if name == "collected" then
		local set = collected[player]
		if not set or not extra then
			return
		end
		set[extra] = true
		if not (set.snack and set.scrap) then
			return
		end
	end
	steps[player] = step + 1
	if steps[player] == #STEP_TEXT then
		d.tutorialDone = true -- final objective is shown this session, then the tutorial is complete
		PlayerDataService.MarkDirty(player)
	end
	StateService.MarkDirty(player)
end

return M
