# Brainrot Factory: Game Design

Status: **PROPOSED, awaiting CEO approval** (Milestone 0).
Authoritative source for mechanics, creatures, recipes, economy intent, map, and UI screens.
Visual rules are in `ART_GUIDE.md`; code structure in `ARCHITECTURE.md`.

## 1. Pitch

A colorful multiplayer toy-factory sim. You load silly raw materials into a big glass assembler, watch a weird little creature get built by robot arms, ride it down a conveyor, give it a quick quality check, and ship it to a customer for coins. Upgrade your machines, discover new recipes, fill your collection book.

- **Understand in 30 seconds:** one glowing arrow, one machine, one button.
- **First reward in ~60 seconds:** the first Toastopod ships and pays out (see §9 timing).
- **Audience:** collectors, recipe experimenters, optimizers, upgraders.

## 2. Core loop

```
Collect materials → Pick recipe at terminal → Assembler builds creature (5 s)
→ Conveyor carries it → Quality check (optional mini-game) → Ship to order / display / storage
→ Coins → Buy upgrades and machines → New materials & recipes
```

Design guardrails: no step needs more than one interaction; every wait is short and animated; nothing requires precise timing.

## 3. Materials

| ID | Name | Colors | Look | Unlocked by |
|---|---|---|---|---|
| `scrap` | Scrap | gray + orange | springs, bolts, gears | start |
| `snack` | Snack | golden orange | biscuit cubes | start |
| `slime` | Slime | translucent green | gel blobs in jars | Assembler Mk2 (coins) |
| `foam` | Foam | white + cyan | fluffy clusters | M3: Foam station |
| `spark` | Spark | purple + yellow | glowing crystals | M3: Spark station |

Each has: 3D model, icon, color, silhouette, ID, configurable production rate and storage capacity (values in §8).

**Dispensers** produce passively up to capacity. The player **steps onto a glowing pad** in front of the station and collects automatically (no button, no repeated clicking); standing there keeps collecting as it refills. Max carried per material and the dispenser stock cap both rise with **rebirths** (+10 each; rebirth system itself comes later, CEO request 2026-12-19). Stations are large (9×8×7 studs) so they read from across the factory. A full dispenser shows the "Blocked/Full" state and stops producing.

## 4. Recipes and discovery

MVP recipes are two different materials. Five materials give 10 pairs; 6 are creatures in the MVP, 4 are reserved.

|  | Scrap | Snack | Slime | Foam | Spark |
|---|---|---|---|---|---|
| **Scrap** | – | Toastopod | *reserved* | *reserved* | Plugapod |
| **Snack** | | – | Gloopcake | Crumbwhisk | *reserved* |
| **Slime** | | | – | Bubblebog | *reserved* |
| **Foam** | | | | – | Cloudini |

- The recipe terminal lets you pick any two unlocked materials ("experiment").
- A valid pair you have never made is **discovered** the first time it completes: big reveal + notification + recipe-book entry.
- Undiscovered recipes appear in the book as `???` with a silhouette and a hint ("Something crunchy + something electric").
- Reserved or same-material pairs are **rejected at the terminal before any materials are used** ("Unstable mix! Needs future research"). No material loss.
- **Machine-gated recipes (CEO 2026-12-19):** the start has one recipe (Toastopod, Snack + Scrap). Buying **Assembler Mk2** (100 coins, first upgrade; bought by standing ~1 s on the locked golden Slime pad, no separate machine) unlocks recipe 2 (Gloopcake) and the Slime station. The recipe screen lists only recipes you have unlocked. Future machines unlock further recipes.
- Recipes are data (`RecipeDefinitions`), so adding creatures later needs no code changes.

## 5. Creatures (MVP six)

Visual briefs (appearance, motion, colors) live in `ART_GUIDE.md` §4. Gameplay summary:

| Creature | Recipe | Role | Unlock | Base value | Signature motion |
|---|---|---|---|---|---|
| Toastopod | Snack + Scrap | Starter | L1 | 25 | bouncy walk, toast-pop |
| Gloopcake | Snack + Slime | Dessert | L2 | 35 | wobbling frosting |
| Bubblebog | Slime + Foam | Uncommon | L3 | 45 | squash and stretch, bubbles |
| Crumbwhisk | Snack + Foam | Companion | L3 | 45 | tail sway, sit |
| Plugapod | Scrap + Spark | Electrical | L4 | 60 | hop, small sparks |
| Cloudini | Foam + Spark | Advanced | L4 | 75 | hover, mini lightning |

Future designs (documentation only, no assets until approved): **Gearslug** (Scrap + Slime), **Puffbolt** (Scrap + Foam), **Zapjelly** (Slime + Spark), **Popcrackle** (Snack + Spark).

## 6. Quality control

**Automatic (CEO 2026-12-19: the tap mini-game was too click-heavy).** Each creature pauses ~1.2 s at the scanner, then quality is rolled by weight: **Standard** ×1.0 (60%), **Fine** ×1.25 (30%), **Perfect** ×1.5 (10%). No input needed. Scanner upgrades / rebirths later shift the odds toward Fine/Perfect. Never a penalty below Standard.

## 7. Orders, shipping, display

- **Order board** (in each factory, at the shipping terminal): 3 active orders. Orders are **mixed** (CEO 2026-12-19): when 2+ creatures are unlocked, one order asks for 2–3 different creatures (1–2 of each) with one combined coin + XP reward; with only Toastopod unlocked it is Toastopod only. Orders only request creatures whose recipes you have unlocked. A completed order is replaced after 10 s.
- **First order is fixed:** 1 × Toastopod → 30 coins.
- A shipped creature fills the matching order. If none matches it goes to **creature storage** (cap 20), where it can later fill an order, be placed on display, or be bulk-sold at 60% value.
- **Display platform:** 6 pedestals per factory; choose any owned creature. Display is cosmetic.
- **Collection** tracks species discovered (and best quality), independent of selling.
- **Community order terminal** (hub): a shared server-wide goal ("Server ships 50 Gloopcakes") with a bonus for every contributor. MVP stretch; can slip to M4.

## 8. Economy and progression (starting values, all configurable)

**Build reward (CEO 2026-12-19):** every finished build pays a small base reward: coins = 20% of the creature's base value (Toastopod 5). Shipping to orders still pays the larger reward. **Quality bonus (PM proposal, needs OK):** since XP is gone, a Fine/Perfect scan adds +25%/+50% of the creature's value in coins on shipping.

| Value | Start |
|---|---|
| Starting coins | 50 |
| Starting materials | 2 Snack, 2 Scrap (exactly one Toastopod) |
| Storage capacity per material | 10 |
| Dispenser rate | 1 unit / 4 s per unlocked material (slower than the machine so collecting matters) |
| Recipe cost | Toastopod 2+2; Gloopcake 3+3 (units of each material; later recipes cost more) |
| Assembly time | 5 s |
| Conveyor travel | ~4 s |
| First upgrade cost | 100 coins |

**No XP or levels (CEO 2026-12-19).** Progress comes only from coin purchases (machines unlock recipes and materials; upgrades raise speed and storage) and, later, rebirth. Roblox-level progression numbers (XP, level-ups) were removed.

**Upgrades** (each shows level, price, and exact effect):

| Upgrade | Effect per level | Levels | Cost curve |
|---|---|---|---|
| Dispenser Speed | −15% production interval | 5 | 100, 180, 320, 560, 1000 |
| Storage Capacity | 10 → 15 → 20 → 30 → 40 | 4 | 120, 220, 400, 720 |
| Assembler Speed | −12% assembly time | 5 | 150, 270, 480, 860, 1500 |
| Order Board | +1 order slot (max 5), better rewards | 2 | 300, 900 |
| Auto-Loader (L5) | assembler pulls its selected recipe from storage automatically | 1 | 1200 |

Rough pacing target (to verify in playtests): first upgrade within ~4 minutes; all six creatures discovered within ~45–60 minutes.

## 9. First minute (onboarding)

| Time | Step | Guidance |
|---|---|---|
| 0–5 s | Spawn in own factory, camera faces dispensers | Arrow + "Grab materials!" |
| 5–12 s | Collect Snack and Scrap (pre-filled) | Highlight, prompt |
| 12–20 s | Recipe terminal: Toastopod pre-selected | Highlight "Build" |
| 20–25 s | Assembler animates 5 s | Arms, lights, steam |
| 25–30 s | Toastopod pops out, rides conveyor | Camera nudge |
| 30–36 s | Quality scanner mini-game | "Tap in the green!" |
| 36–45 s | Ship to first order → +30 coins | Coin burst, sound |
| 45–60 s | Upgrade terminal glows: "Save 100 coins for your first upgrade" | Objective set |

Tutorial is skippable (button + auto-skip for returning players). Text is one short line per step.

## 10. Multiplayer world (6 players)

```
                 N
   ┌────────┐ ┌────────┐ ┌────────┐
   │ PLOT 1 │ │ PLOT 2 │ │ PLOT 3 │
   └───┬────┘ └───┬────┘ └───┬────┘
 ══════╪══════════╪══════════╪══════  road loop (marked lanes + crosswalks)
   ┌───┴──────────┴──────────┴───┐
   │ RESEARCH │  SPAWN   │ UPGRADE &│
   │   LAB    │  PLAZA   │ CUSTOMIZE│
   │──────────┼──────────┼──────────│
   │ COMMUNITY│ CREATURE │  (future)│
   │  ORDERS  │ EXHIBIT  │          │
   └───┬──────────┬──────────┬───┘
 ══════╪══════════╪══════════╪══════
   ┌───┴────┐ ┌───┴────┐ ┌───┴────┐
   │ PLOT 4 │ │ PLOT 5 │ │ PLOT 6 │
   └────────┘ └────────┘ └────────┘
```

- Plot lot 80 × 68 studs (64 × 52 factory + yard). Walk from plaza to any plot ≤ 15 s.
- Players are assigned a free plot on join and spawn inside it; plaza is the respawn/teleport hub.
- Visitors can walk in and look; every machine prompt is owner-only. Server rejects any non-owner action.
- Empty plots run an idle "demo" animation so the map feels alive with one player.
- **Research Lab (MVP):** shows locked recipes and hints, and where the next material unlocks. **Upgrade & Customize area (MVP):** same upgrades as the in-factory terminal plus future cosmetics.

## 11. Factory interior (initial plot floor 90 × 90 studs; fixed machine positions)

All interactions are step-on pads (collect, recipes, shipping, Mk2 purchase); no E prompts. Layout (back row = three 12×12 collector pads, middle = assembler/recipe terminal/belt, front = scanner and ship pad) is defined in `FactoryLayout`. The ASCII sketch below is the original 64×52 concept and is outdated.

```
 ┌──────────────────────── 64 ────────────────────────┐
 │ [A] STORAGE BINS ×5     [B] DISPENSERS ×5           │
 │  ▢ ▢ ▢ ▢ ▢              ◫ ◫ ◫ ◫ ◫                  │
 │                                                      │ 52
 │ [C] RECIPE      [D] ASSEMBLER ═► conveyor ═╗         │
 │     TERMINAL        (glass dome)           ║         │
 │                                            ▼         │
 │ [I] UPGRADE     [H] DISPLAY      [F] QC SCANNER      │
 │     TERMINAL        ○○○○○○          ║                │
 │                              [G] SHIPPING ◄╝ + ORDER │
 │ ─────────── front door / yard / sign ───────────    │
 └──────────────────────────────────────────────────────┘
```

Flow runs clockwise so the player always walks forward. Exact positions tuned in M1 after testing avatar movement and camera.

## 12. UI screens

Functional Roblox UI built in Luau; ForgeGUI art for frames, icons, and buttons only.

- **HUD (CEO 2026-12-19, phone-first):** top-center: coins pill with the tutorial tip below; middle-right: orders; bottom-center: inventory. Nothing in the top-left (Roblox's own menu/chat live there; also keeps the thumbstick area clear). Recipe terminal has a quantity selector ([-] N [+] MAX) to queue batches; the batch is paid up front and built back to back.
- **Inventory:** tabs Materials / Creatures, icon + quantity.
- **Recipe Book:** discovered recipes (ingredients, preview, time), `???` slots.
- **Order Board:** creature, quantity, reward, progress.
- **Upgrades:** current level, next price, exact improvement, Buy.
- **Collection Book:** species, description, recipe, icon or viewport preview, completion %.
- **Notifications:** recipe discovered, order completed, upgrade purchased, storage full.
- Mobile: touch targets ≥ 44 px, text ≥ 14 px at 720p-equivalent, scale with `UIScale`/`UIAspectRatioConstraint`.

## 13. Retention (MVP essentials only)

Collection completion, recipe discovery, rotating orders, upgrade goals, machine unlocks. Later: community challenges, cosmetics, seasonal recipes, co-op.

## 14. Out of scope for MVP

Trading, monetization, freeform machine placement, co-op permissions, 3-ingredient recipes.
