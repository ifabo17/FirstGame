# Changelog

## 0.1.1-dev – 2026-12-19

- **XP and levels removed** (HUD pill, rewards, data fields, level-up). Unlocks are machine/coin based only. Order rewards and build rewards are coins only. Quality now pays a coin bonus on shipping (Fine +25%, Perfect +50% of the creature's value) so the scanner still matters.

- Each finished build shows a toast with its reward; the recipe menu shows build reward (per build and for the batch) and order value for discovered recipes.
- Fix: the 'storage full' announcement on collector pads now only appears the moment you step on a pad that cannot collect anything, never a moment after you collected.

- Walk speed raised from 16 to 20; MovementService has the hook for a future percentage Movement Speed upgrade.

- Building a creature now pays a base reward (20% of its value in coins, 5 XP per tier), no toast.

- Recipe book rows for discovered creatures are tappable: tap one to select its materials. Foam/Spark no longer appear in M1 (no stations for them yet); level-based unlocks return in M3.

- Removed the Skip-tutorial button (and its remote); the tutorial is just short instruction tips.

- Recipe terminal: quantity selector ([-] N [+] MAX, up to 20) queues a batch; materials are paid up front, builds run back to back, queue shown in the inventory bar.
- HUD re-laid out for phones: coins + level top-center, orders middle-right, inventory bottom-center. Recipe panel auto-shrinks to fit small screens.
- Discovery popup made more robust (preview failure no longer hides it).

- Shipping is a step-on pad too (ships the creature at the dock while you stand on it). Floor enlarged to 90x90 and everything re-laid out so all pads have room.

- Quality scan is automatic (no tapping): weighted roll after a 1.2 s scan; result toast only. QcTap remote removed.
- Recipe terminal opens from a step-on pad in front of it (no E prompt); closes when you walk off.

- Orders are now mixed (several different creatures per order). The permanent "Fill orders to earn coins and XP" message is gone: it is now part of the tutorial's ship step, and the final tip disappears once Assembler Mk2 is bought. Objective panel hides when empty.
- Rate signs (stations only): per second, no max, hidden on the Slime station until Assembler Mk2 is bought; the assembler has no sign. (Rule: never show an indicator on an unpurchased machine.)

- Economy: recipes cost 2+2 (Toastopod) / 3+3 (Gloopcake); start with 2+2; stations produce 1 per 4 s. Rate indicators float above each station and the assembler (current rate and best rate with upgrades).

- Start with ONE recipe (Toastopod). New purchasable **Assembler Mk2** (100 coins) unlocks the Gloopcake recipe + Slime station; the recipe screen lists only unlocked recipes. Mk2 unlocks recipes only in M1 (parallel assembling comes later).
- Assembler Mk2 is bought by standing on the locked Slime pad (same spot as the Slime collect pad); no separate machine. Floor deepened to 72x72 so the collector stations sit further from the conveyor.
- Longer conveyor: scanner and shipping dock moved further out; spawn moved.

- Recipe terminal redesign: material tiles, build card (A + B → result preview), recipe book. Undiscovered creatures show "???"; a reveal popup shows the creature the first time it is built.

- Fix: client boot race (client scripts now nested in StarterPlayerScripts/Client); boot diagnostics banner.
- Collecting: step-on pads replace the E prompt; bigger stations; material caps scale with `rebirths` (field added, rebirth system later).

## 0.1.0-dev – Milestone 1 (code-complete, NOT playtested) – 2026-12-18

- Rojo project (`default.project.json`, rokit pins rojo 7.4.4).
- Shared config: materials, creatures, recipes, economy, machine states, remotes, factory layout.
- Server: one central 5 Hz tick; data (DataStore with session-only fallback), inventory, plot, production, conveyor, quality, orders, tutorial, rate limiter.
- Placeholder factory, machines, Toastopod and Gloopcake built from parts in code. No asset IDs.
- Client HUD in code: coins, level/XP, objective, recipe picker, orders, QC tap, toasts.
- Static checks: `rojo build` OK; `luau-lsp analyze` (strict) 0 errors, 0 warnings.

## 0.0.1 – Milestone 0 (planning) – 2026-12-18

- Added studio rules (`CLAUDE.md`) and planning docs: game design, art guide, architecture, roadmap, tasks, asset registry, QA report, decisions.
- Added five specialist subagents in `.claude/agents/`.
- Verified ForgeGUI MCP capabilities (no generation). Roblox Studio MCP not yet set up.
- No game code, no Studio changes, no generated assets, nothing published.

- 0.1.2-dev: build reward raised to 50% of base value; identical orders are never shown together (v23).

- 0.1.3-dev: auto-ship from the belt (ship pad removed); full storage sells the creature; start with 0 materials, Mk2 gives 3 Slime; materials HUD on the left; discovery popup ZIndex fix (v24-v27).

- 0.1.4-dev (v28): variety bonus on mixed orders (+15%/extra kind), first-discovery reward (2x base value), first-Perfect reward per creature (4x base value) with a [Perfect] tag in the recipe book.

- v29: auto-ship reverted at CEO request; manual shipping on the ship pad is back (Auto-Shipper reserved for a future rebirth).

- v30: one-tap Build Order (tap an order in the Orders panel while standing on the recipe pad; queues every creature it still needs, mixed orders supported via an assembler job queue).

- v31 (simplified loop, CEO-approved): single-creature orders; quality, Perfect, discovery and variety coin bonuses off via config flags; quantity row and Queued HUD hidden. Code kept so features can return later.
