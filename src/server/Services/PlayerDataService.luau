--!strict
-- In-memory profile with schema v1. DataStore load/save is pcall-guarded: with API access off
-- (Studio default) or on repeated failure, the player plays a session-only (no-save) profile and
-- the real record is never overwritten.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))

local SCHEMA_VERSION = 1
local STORE_NAME = "BrainrotFactory_Profiles_v1"
local LOCK_STALE_SECONDS = 600

export type Profile = {
	data: { [string]: any },
	noSave: boolean,
	loaded: boolean,
	dirty: boolean,
}

local profiles: { [Player]: Profile } = {}
local store: DataStore? = nil

local M = {}

local function defaultData(): { [string]: any }
	return {
		schemaVersion = SCHEMA_VERSION,
		coins = EconomyConfig.StartingCoins,
		xp = 0,
		level = 1,
		materials = table.clone(EconomyConfig.StartingMaterials),
		creatures = {},
		discovered = {},
		upgrades = { dispenserSpeed = 0, storage = 0, assemblerSpeed = 0, orderBoard = 0, autoLoader = 0, moveSpeed = 0 },
		display = {},
		tutorialDone = false,
		machines = { assembler2 = false }, -- purchased machines (unlock recipes)
		rebirths = 0, -- rebirth system comes later; raises material caps
	}
end

-- Steps schemaVersion forward; never drops unknown fields.
local function migrate(data: { [string]: any }): { [string]: any }
	local v = data.schemaVersion
	if type(v) ~= "number" then
		v = 1
	end
	-- Future: if v < 2 then ... v = 2 end
	data.schemaVersion = v
	-- Fill any missing v1 fields so older/partial records are safe.
	local d = defaultData()
	for k, default in d do
		if data[k] == nil then
			data[k] = default
		end
	end
	for k, default in d.materials do
		if type(data.materials[k]) ~= "number" then
			data.materials[k] = default
		end
	end
	return data
end
M._migrate = migrate

function M.Init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result :: DataStore
	else
		warn("[PlayerData] DataStore unavailable; session-only profiles:", result)
	end
end

-- Returns true if the record was loaded (or is new), false if loading failed (session-only).
local function tryLoad(player: Player, profile: Profile): boolean
	local s = store
	if not s then
		return false
	end
	local key = "u_" .. player.UserId
	local locked = false
	local ok, err = pcall(function()
		s:UpdateAsync(key, function(old: any)
			local rec: { [string]: any } = if type(old) == "table" then old else {}
			local lock = rec.lock
			if type(lock) == "table" and lock.jobId ~= game.JobId and os.time() - (lock.time or 0) < LOCK_STALE_SECONDS then
				locked = true
				return nil -- cancel: another server holds the session
			end
			rec.lock = { jobId = game.JobId, time = os.time() }
			profile.data = migrate(if type(rec.data) == "table" then (rec.data :: any) else defaultData())
			return rec
		end)
	end)
	if not ok then
		warn("[PlayerData] load failed:", err)
		return false
	end
	if locked then
		warn("[PlayerData] session locked elsewhere for", player.Name)
		return false
	end
	return true
end

-- Yields. Returns the profile, or nil if the player left meanwhile.
function M.Load(player: Player): Profile?
	local profile: Profile = { data = defaultData(), noSave = true, loaded = false, dirty = false }
	local ok = false
	for attempt = 1, 3 do
		ok = tryLoad(player, profile)
		if ok or not store then
			break
		end
		task.wait(attempt * 0.75)
		if player.Parent ~= Players then
			return nil
		end
	end
	if not ok then
		profile.data = defaultData() -- never keep a half-written table from a failed attempt
	end
	profile.noSave = not ok
	profile.loaded = true
	if player.Parent ~= Players then
		return nil
	end
	profiles[player] = profile
	return profile
end

function M.Get(player: Player): Profile?
	return profiles[player]
end

function M.Data(player: Player): { [string]: any }?
	local p = profiles[player]
	return if p then p.data else nil
end

function M.MarkDirty(player: Player)
	local p = profiles[player]
	if p then
		p.dirty = true
	end
end

function M.Save(player: Player, release: boolean?)
	local p = profiles[player]
	local s = store
	if not p or p.noSave or not s then
		return
	end
	if not p.dirty and not release then
		return
	end
	local key = "u_" .. player.UserId
	local snapshot = table.clone(p.data)
	local ok, err = pcall(function()
		s:UpdateAsync(key, function(old: any)
			local rec: { [string]: any } = if type(old) == "table" then old else {}
			local lock = rec.lock
			if type(lock) == "table" and lock.jobId ~= game.JobId then
				return nil -- lost the lock; do not overwrite
			end
			rec.data = snapshot
			rec.lock = if release then nil else { jobId = game.JobId, time = os.time() }
			return rec
		end)
	end)
	if ok then
		p.dirty = false
	else
		warn("[PlayerData] save failed:", err)
	end
end

function M.Release(player: Player)
	M.Save(player, true)
	profiles[player] = nil
end

function M.SaveAll()
	for player in profiles do
		M.Save(player, true)
	end
end

function M.Start()
	task.spawn(function()
		while true do
			task.wait(EconomyConfig.AutosaveSeconds)
			for player in profiles do
				task.spawn(M.Save, player, false)
			end
		end
	end)
	game:BindToClose(function()
		M.SaveAll()
	end)
end

return M
