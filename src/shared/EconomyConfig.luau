--!strict
-- All tunable economy numbers (GAME_DESIGN §8). This module is the truth for the build.
local M = {}

-- M1 OVERRIDE: slime is normally unlocked at level 2 and Gloopcake at level 2 (GAME_DESIGN §3/§5).
-- So that M1 can exercise two recipes at level 1, slime + Gloopcake are treated as unlocked from level 1.
-- Set to false in M3 when real level gating returns.
M.M1_UNLOCK_ALL_PROTOTYPE = true

M.StartingCoins = 50
M.StartingMaterials = { scrap = 2, snack = 2, slime = 0, foam = 0, spark = 0 } -- exactly one Toastopod (recipe costs 2 + 2)

-- Storage capacity per material, indexed by (upgrades.storage + 1).
M.StorageCapByLevel = { 10, 15, 20, 30, 40 }
M.CreatureStorageCap = 20
-- Rebirth (system comes later): each rebirth raises the max carried per material and the dispenser stock cap.
M.RebirthCapBonus = 10

M.DispenserIntervalSeconds = 4 -- 1 unit / 4 s per unlocked material (slower than the machine, so collecting matters)
M.DispenserCapacity = 10 -- base; + RebirthCapBonus per rebirth
M.DispenserPrefill = 2 -- "pre-filled" so the first collect is satisfying (GAME_DESIGN §9)

M.AssemblySeconds = 5
-- Every finished build pays a small guaranteed reward (CEO 2026-12-19), on top of order/ship rewards.
M.BuildReward = { coinsFractionOfValue = 0.2, xpPerTier = 5 }
-- Walk speed (Roblox default is 16). A future coin upgrade adds +MoveSpeedBonusPerLevel (a percentage) per level.
M.BaseWalkSpeed = 20
M.MoveSpeedBonusPerLevel = 0.08
M.MoveSpeedMaxLevel = 5
function M.walkSpeed(upgradeLevel: number): number
	return M.BaseWalkSpeed * (1 + M.MoveSpeedBonusPerLevel * math.clamp(upgradeLevel, 0, M.MoveSpeedMaxLevel))
end
-- Reward for one finished build of a creature with the given base value and tier (server and UI share this).
function M.buildReward(baseValue: number, tier: number): (number, number)
	return math.floor(baseValue * M.BuildReward.coinsFractionOfValue), M.BuildReward.xpPerTier * tier
end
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

-- Levels: L2 at 60 XP, then x1.6 per level.
M.XpForLevel2 = 60
M.XpGrowth = 1.6
M.MaxLevel = 10
M.XpPerShipBase = 10 -- Standard, tier 1. ASSUMPTION: scaled by tier and by quality multiplier.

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
M.FirstOrder = { species = "toastopod", qty = 1, coins = 30, xp = 20 }
M.OrderMaxQty = 2 -- per creature type inside one mixed order
M.OrderMaxKinds = 3 -- different creature types per order (when enough are unlocked)
M.OrderCoinMultiplier = 1.2 -- reward = qty * baseValue * this
M.OrderXpPerCreature = 20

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
	Prompt = { rate = 3, burst = 5 },
}

function M.xpForNextLevel(level: number): number
	-- XP total required to reach level+1.
	local need = M.XpForLevel2
	for _ = 2, level do
		need = math.floor(need * M.XpGrowth)
	end
	return need
end

function M.storageCap(storageUpgradeLevel: number, rebirths: number?): number
	local idx = math.clamp(storageUpgradeLevel + 1, 1, #M.StorageCapByLevel)
	return M.StorageCapByLevel[idx] + math.max(0, rebirths or 0) * M.RebirthCapBonus
end

return M
