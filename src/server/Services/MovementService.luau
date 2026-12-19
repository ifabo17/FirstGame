--!strict
-- Player walk speed. Base speed is set in EconomyConfig; a future "Movement Speed" upgrade (paid with coins)
-- raises it by a percentage per level. Call Refresh(player) after that upgrade is bought.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local PlayerDataService = require(script.Parent.PlayerDataService)

local M = {}

local function level(player: Player): number
	local d = PlayerDataService.Data(player)
	local ups: any = if d then d.upgrades else nil
	local v = if type(ups) == "table" then ups.moveSpeed else nil
	return if type(v) == "number" then v else 0
end

local function apply(player: Player, character: Model)
	local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum.WalkSpeed = EconomyConfig.walkSpeed(level(player))
	end
end

function M.Refresh(player: Player)
	if player.Character then
		apply(player, player.Character)
	end
end

local function track(player: Player)
	player.CharacterAdded:Connect(function(character)
		apply(player, character)
	end)
	if player.Character then
		task.spawn(apply, player, player.Character)
	end
end

function M.Init() end

function M.Start()
	Players.PlayerAdded:Connect(track)
	for _, p in Players:GetPlayers() do
		track(p)
	end
end

return M
