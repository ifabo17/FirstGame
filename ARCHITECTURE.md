# Brainrot Factory: Architecture

Status: **PROPOSED** (Milestone 0). Authoritative source for code structure, networking, security, data, and workflow.

## 1. Workflow (proposed, see DECISIONS D-03)

- **Repo is the source of truth for code.** Luau lives in `src/` and is synced into Studio with **Rojo** (`default.project.json`).
- **Roblox Studio MCP** (on the CEO's PC) is used for: building geometry and machine models, inspecting instances, running playtests, reading console output, and screenshots.
- Geometry built in Studio is saved in the place file (`.rbxl`, kept out of git or via Git LFS) and the models that code clones are kept in `ServerStorage` templates.
- Claude in the cloud edits code and docs and opens pull requests; Studio work runs in a Claude Code session on the CEO's PC (Remote Control) where the Studio MCP is available.

## 2. Instance layout

```
ReplicatedStorage
  Shared/            CreatureDefinitions, RecipeDefinitions, MaterialDefinitions,
                     EconomyConfig, UpgradeDefinitions, LevelConfig, Types
  Remotes/           (created by server at boot from RemoteRegistry)
  Assets/            icons, client-visible creature preview models
ServerScriptService
  Main.server.luau   boots services in order
  Services/          PlayerDataService, PlotService (FactoryService), InventoryService,
                     ProductionService, ConveyorService, OrderService, UpgradeService,
                     EconomyService, TutorialService, RateLimiter
StarterPlayer/StarterPlayerScripts
  Main.client.luau
  Controllers/       HudController, InventoryController, RecipeController, OrderController,
                     UpgradeController, CollectionController, NotificationController,
                     TutorialController, MachineFxController (client-only visuals)
StarterGui           MainHUD, InventoryUI, RecipeUI, OrderUI, UpgradeUI, CollectionUI
ServerStorage        CreatureTemplates, FactoryTemplates, MachineTemplates
Workspace            FactoryPlots (6 slots), CentralHub, Environment
```

Services are plain ModuleScripts with `Init()` then `Start()`; no frameworks.

## 3. Server authority

The server owns: coins, XP, levels, inventory, storage caps, recipe validation, machine timers, creature creation, conveyor progress, QC result, orders and rewards, upgrades, plot ownership.

The client only **requests** (`CollectMaterials`, `StartAssembly(materialA, materialB)`, `QcTap(creatureId, clientTime)`, `Ship(creatureId)`, `BuyUpgrade(id)`, `SetDisplay(slot, species)`, `SkipTutorial`) and renders state it receives.

Every request handler:
1. Rate-limit per player per remote (token bucket; e.g. 5/s).
2. Type-check every argument (`typeof`, enum membership, finite numbers).
3. Verify ownership: the player owns the plot/machine/creature referenced.
4. Verify state: machine idle, materials present, coins sufficient, creature exists and not yet shipped.
5. Mutate state atomically, then push the result.

QC timing: server records when the needle started; the client sends only "tapped". Server computes the zone from its own clock with a small latency allowance. Rewards are keyed to a server-generated `creatureId` that is consumed once, so repeated remotes can't duplicate payouts.

## 4. Simulation and performance

- **One central tick** (`ProductionService`, Heartbeat-throttled to ~5 Hz) advances all dispensers and assemblers on the server by timestamps, not per-machine loops.
- **Conveyors:** server stores `(creatureId, pathT)`. Clients tween anchored models along path waypoints. No physics, no unanchored parts.
- Visual effects (arms, steam, lights) are client-side, triggered by state attributes, and disabled beyond ~120 studs.
- Creature models are cloned from templates and pooled; ≤ 25 parts each.
- Particle emitters capped (rates ≤ 20, short lifetimes). Textures ≤ 1024 px.
- Measure with Studio MicroProfiler and `Stats` before claiming any target.

## 5. Player data (DataStoreService)

```lua
{
  schemaVersion = 1,
  coins = 50, xp = 0, level = 1,
  materials = { scrap = 4, snack = 4, slime = 0, foam = 0, spark = 0 },
  creatures = { [speciesId] = count },        -- storage, cap 20 total
  discovered = { [speciesId] = { bestQuality = "Perfect", firstAt = os.time() } },
  upgrades = { dispenserSpeed = 0, storage = 0, assemblerSpeed = 0, orderBoard = 0, autoLoader = 0 },
  display = { [slot] = speciesId },
  tutorialDone = false,
  rebirths = 0,                                -- raises material caps; system added later
}
```

- Load with retries + backoff; on failure the player plays in a no-save session with a warning, never a wiped profile.
- Session lock stored in the record (`UpdateAsync`) to prevent dupes across servers.
- Autosave every 120 s, on leave, and in `BindToClose`.
- `migrate(data)` steps `schemaVersion` forward; never drop unknown fields.
- In-flight work on leave: materials in an unfinished assembly are refunded; creatures on the conveyor go to storage.

## 6. Data-driven content

Adding a creature = one entry in `CreatureDefinitions`, one in `RecipeDefinitions`, one template in `ServerStorage/CreatureTemplates`, one icon. No service code changes.

## 7. Not in MVP

Trading, monetization, cross-server features, freeform placement.
