--!strict
-- All tunable economy numbers (GAME_DESIGN §8). This module is the truth for the build.
local M = {}

M.StartingCoins = 50
M.StartingMaterials = { scrap = 0, snack = 0, slime = 0, foam = 0, spark = 0 } -- collect everything from the pads
M.Mk2SlimeBonus = 3 -- free Slime when Assembler Mk2 is bought, so Gloopcake can be built right away

-- Storage capacity per material, indexed by (upgrades.storage + 1).
M.StorageCapByLevel = { 10, 15, 20, 30, 40 }
M.CreatureStorageCap = 20
-- Rebirth (system comes later): each rebirth raises the max carried per material and the dispenser stock cap.
M.RebirthCapBonus = 10

M.DispenserIntervalSeconds = 4 -- 1 unit / 4 s per unlocked material (slower than the machine, so collecting matters)
M.DispenserCapacity = 10 -- base; + RebirthCapBonus per rebirth
M.DispenserPrefill = 2 -- "pre-filled" so the first collect is satisfying (GAME_DESIGN §9)

M.AssemblySeconds = 5
-- Every finished build pays a small guaranteed coin reward (CEO 2026-12-19), on top of order/ship rewards.
M.BuildReward = { coinsFractionOfValue = 0.5 }
-- Walk speed (Roblox default is 16). A future coin upgrade adds +MoveSpeedBonusPerLevel (a percentage) per level.
M.BaseWalkSpeed = 20
M.MoveSpeedBonusPerLevel = 0.08
M.MoveSpeedMaxLevel = 5
function M.walkSpeed(upgradeLevel: number): number
	return M.BaseWalkSpeed * (1 + M.MoveSpeedBonusPerLevel * math.clamp(upgradeLevel, 0, M.MoveSpeedMaxLevel))
end
-- Reward for one finished build of a creature with the given base value and tier (server and UI share this).
function M.buildReward(baseValue: number): number
	return math.floor(baseValue * M.BuildReward.coinsFractionOfValue)
end
M.DiscoveryRewardMultiplier = 0 -- simplified in v31 (was 2) -- coins = this x baseValue, paid once when a creature is built for the first time
M.PerfectFirstBonusMultiplier = 0 -- simplified in v31 (was 4) -- coins = this x baseValue, paid once per creature the first time a Perfect one is scanned
M.OrderVarietyBonusPerExtraKind = 0 -- simplified in v31 (was 0.15) -- mixed orders pay +15% per extra creature type
M.MaxBatch = 20 -- most creatures one Build press can queue

-- Upgrade scaling (upgrades are bought later; used now for the 'potential' rate shown above the machines).
M.DispenserSpeedFactor = 0.85 -- interval multiplier per Dispenser Speed level
M.DispenserSpeedMaxLevel = 5
M.AssemblerSpeedFactor = 0.88 -- assembly time multiplier per Assembler Speed level
M.AssemblerSpeedMaxLevel = 5
function M.dispenserInterval(level: number): number
	return M.DispenserIntervalSeconds * M.DispenserSpeedFactor ^ level
end
function M.assemblySeconds(level: number): number
	return M.AssemblySeconds * M.AssemblerSpeedFactor ^ level
end
M.MaxCreaturesInFlight = 8 -- belt capacity (scanner + dock included); later an upgrade raises it. Assembler blocks beyond this

-- Conveyor
M.ConveyorSpeed = 15 -- studs per second (original value; the CEO did not ask for a speed change)


M.QualityBonusEnabled = false -- simplified in v31: scanner is visual only
M.QualityMultiplier = { Standard = 1.0, Fine = 1.25, Perfect = 1.5 } :: { [string]: number }

-- Quality control: automatic, no clicking (CEO 2026-12-19). The scanner takes ScanSeconds, then the
-- server rolls a quality by weight. Later upgrades/rebirths shift the weights toward Fine/Perfect.
M.Qc = {
	ScanSeconds = 1.2,
	Weights = { Standard = 0.6, Fine = 0.3, Perfect = 0.1 } :: { [string]: number },
}

-- Orders (GAME_DESIGN §7)
M.OrderSlots = 3
M.OrderReplaceSeconds = 10
M.FirstOrder = { species = "toastopod", qty = 1, coins = 30 }
M.OrderMaxQty = 2 -- per creature type inside one mixed order
M.OrderMaxKinds = 1 -- different creature types per order (when enough are unlocked)
M.OrderCoinMultiplier = 1.2 -- reward = qty * baseValue * this

M.FirstUpgradeCost = 100

-- Purchasable machines (CEO 2026-12-19): the start has ONE recipe (Toastopod). Buying Assembler Mk2
-- unlocks the next recipe and its extra material. In M1 the Mk2 unlocks recipes only; running two
-- assemblers in parallel is a later step.
M.Machines = {
	assembler2 = { name = "Assembler Mk2", cost = 100 },
} :: { [string]: { name: string, cost: number } }
M.MaterialMachine = { slime = "assembler2" } :: { [string]: string } -- material id -> machine required
M.CreatureMachine = { gloopcake = "assembler2" } :: { [string]: string } -- creature id -> machine required

-- Autosave
M.AutosaveSeconds = 120

-- Rate limits (token bucket): rate per second, burst
M.RateLimits = {
	StartAssembly = { rate = 2, burst = 4 },
	RequestState = { rate = 1, burst = 3 },
	BuildOrder = { rate = 2, burst = 3 },
	Prompt = { rate = 3, burst = 5 },
}


function M.storageCap(storageUpgradeLevel: number, rebirths: number?): number
	local idx = math.clamp(storageUpgradeLevel + 1, 1, #M.StorageCapByLevel)
	return M.StorageCapByLevel[idx] + math.max(0, rebirths or 0) * M.RebirthCapBonus
end

return M
