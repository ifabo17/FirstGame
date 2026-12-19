--!strict
-- Shared type definitions.

export type MaterialId = "scrap" | "snack" | "slime" | "foam" | "spark"
export type Quality = "Standard" | "Fine" | "Perfect"
export type LampState = "idle" | "ready" | "processing" | "completed" | "blocked"

export type MaterialDef = {
	id: MaterialId,
	displayName: string,
	color: Color3,
	unlockLevel: number,
}

export type CreatureDef = {
	id: string,
	displayName: string,
	unlockLevel: number,
	baseValue: number,
	tier: number,
}

export type RecipeDef = {
	creatureId: string,
	a: MaterialId,
	b: MaterialId,
	cost: number, -- units of EACH material consumed
}

export type OrderItem = {
	species: string,
	qty: number,
	filled: number,
}

-- A mixed order: several different creatures, one combined reward.
export type OrderView = {
	id: number,
	items: { OrderItem },
	coins: number,
	xp: number,
}

export type StateSnapshot = {
	coins: number,
	xp: number,
	level: number,
	xpForNext: number,
	materials: { [string]: number },
	storageCap: number,
	unlocked: { string },
	dispenser: { [string]: number },
	assembler: string,
	orders: { OrderView },
	objective: string,
	tutorialStep: number,
	tutorialDone: boolean,
	creatureStorage: number,
	isOwner: boolean,
}

return {}
