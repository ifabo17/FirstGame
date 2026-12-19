--!strict
-- Boots services in order. Services are plain modules with Init() then Start().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))

Remotes.create()

-- Diagnostics: any boot failure is printed and shown on every client (red banner), so a broken build is never silent.
local bootErrors: { string } = {}
local function step(name: string, fn: () -> ())
	local ok, err = (xpcall :: any)(fn, function(e: any)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	if not ok then
		warn(("[BF] server step '%s' FAILED: %s"):format(name, tostring(err)))
		table.insert(bootErrors, ("%s: %s"):format(name, (tostring(err):split("\n"))[1]))
		ReplicatedStorage:SetAttribute("BootError", table.concat(bootErrors, " | "))
	end
end

local Services = script.Parent:WaitForChild("Services")
local StateService = require(Services.StateService)
local NotifyService = require(Services.NotifyService)
local PlayerDataService = require(Services.PlayerDataService)
local EconomyService = require(Services.EconomyService)
local InventoryService = require(Services.InventoryService)
local PlotService = require(Services.PlotService)
local QualityService = require(Services.QualityService)
local ConveyorService = require(Services.ConveyorService)
local ProductionService = require(Services.ProductionService)
local OrderService = require(Services.OrderService)
local MachineService = require(Services.MachineService)
local MovementService = require(Services.MovementService)
local TutorialService = require(Services.TutorialService)
local RateLimiter = require(Services.RateLimiter)

-- Init order matters for state providers (all are independent snapshot pieces).
step("StateService.Init", StateService.Init)
step("NotifyService.Init", NotifyService.Init)
step("PlayerDataService.Init", PlayerDataService.Init)
step("EconomyService.Init", EconomyService.Init)
step("InventoryService.Init", InventoryService.Init)
step("PlotService.Init", PlotService.Init)
step("QualityService.Init", QualityService.Init)
step("ConveyorService.Init", ConveyorService.Init)
step("ProductionService.Init", ProductionService.Init)
step("OrderService.Init", OrderService.Init)
step("MachineService.Init", MachineService.Init)
step("MovementService.Init", MovementService.Init)
step("TutorialService.Init", TutorialService.Init)

step("PlayerDataService.Start", PlayerDataService.Start)
step("QualityService.Start", QualityService.Start)
step("ConveyorService.Start", ConveyorService.Start)
step("ProductionService.Start", ProductionService.Start)
step("OrderService.Start", OrderService.Start)
step("MachineService.Start", MachineService.Start)
step("MovementService.Start", MovementService.Start)
step("TutorialService.Start", TutorialService.Start)

-- Tickers run inside the single central production tick.
ProductionService.AddTicker(ConveyorService.Tick)
ProductionService.AddTicker(QualityService.Tick)
ProductionService.AddTicker(OrderService.Tick)
ProductionService.AddTicker(MachineService.Tick)

local ready: { [Player]: boolean } = {}

Remotes.get("RequestState").OnServerEvent:Connect(function(player: Player)
	local rl = EconomyConfig.RateLimits.RequestState
	if ready[player] and RateLimiter.allow(player, "RequestState", rl.rate, rl.burst) then
		StateService.PushNow(player)
	end
end)

local function onJoin(player: Player)
	step("onJoin " .. player.Name, function()
		local profile = PlayerDataService.Load(player)
		if not profile then
			return
		end
		ready[player] = true
		PlotService.PlayerReady(player)
		OrderService.PlayerReady(player)
		TutorialService.PlayerReady(player)
		StateService.PushNow(player)
		if profile.noSave then
			NotifyService.Send(player, "info", "Progress will not be saved this session.")
		end
		print(("[BF] %s ready; owner = %s"):format(player.Name, tostring(PlotService.IsOwner(player))))
	end)
end

local function onLeave(player: Player)
	ready[player] = nil
	PlotService.PlayerLeaving(player, ready) -- refunds assembly, flushes belt to storage
	OrderService.Leave(player)
	TutorialService.Leave(player)
	StateService.Forget(player)
	RateLimiter.clear(player)
	task.spawn(PlayerDataService.Release, player)
end

Players.PlayerAdded:Connect(function(p)
	task.spawn(onJoin, p)
end)
Players.PlayerRemoving:Connect(onLeave)
for _, p in Players:GetPlayers() do
	task.spawn(onJoin, p)
end

print("[BF] server boot finished; errors:", #bootErrors)
