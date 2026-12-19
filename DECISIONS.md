# Brainrot Factory: Decisions

Every CEO decision is recorded here with a date. Approved items change only with CEO authorization.

## Open decisions (Milestone 0)

| ID | Question | PM recommendation | Status |
|---|---|---|---|
| D-01 | Approve the game design (`GAME_DESIGN.md`) and art direction (`ART_GUIDE.md`)? | Approve, with changes as you see fit | **Approved 2026-12-18** (as recommended) |
| D-02 | How are 3D creatures and machines made? | Build from Roblox Studio parts with the modular kit (cheap, consistent, easy to tween). Test **one** ForgeGUI 3D creature in M2 as a quality comparison before committing. | **Approved 2026-12-18** (as recommended) |
| D-03 | Code workflow | Repo + Rojo as code source of truth; Studio MCP on your PC for building, playtests, and screenshots via a Claude Code session there | **Approved 2026-12-18** (as recommended) |
| D-04 | ForgeGUI credit budget | Approve the 6 concept images (one batch, max one revision round ≈ 12 generations) before M2. Set a ceiling for M2 UI/icon work later. | **Approved 2026-12-18** (as recommended) |
| D-05 | Roblox Studio MCP setup on your PC | You enable it once (guide in PR); PM verifies tools in the first M1 session | **Approved 2026-12-18** (as recommended) |
| D-06 | Confirm the Roblox account connected to ForgeGUI publishing is yours | Confirm | **Approved 2026-12-18** (as recommended) |
| D-07 | Project Manager model | You asked for Sonnet; this planning session ran on Opus. Switch the PM session to Sonnet from M1 on. | **Approved 2026-12-18** (as recommended) |
| D-08 | **Expandable factory (proposed 2026-12-19, CEO asked).** Start with the current floor (72×60); buy "Factory Expansion" levels that unlock new floor sections, extra machine slots (more assemblers, dispensers, display pedestals), and later cosmetic upgrades. Placed in M3/M4; M1 is fixed-size. | Approve in principle; details in M3 planning | **Open** |
| D-09 | Rebirth (later): permanent coin multiplier (+25% per rebirth, additive), bigger starting cash (50 + 100 per rebirth), +10 carry cap per material (cap already in code). | Approve in principle | **Proposed** |
| D-10 | Belt capacity is an upgrade (start 8). **Auto-Shipper is unlocked by a future rebirth tier (CEO 2026-12-19), not bought in the early game**; no auto-ship by default so shipping stays a choice (orders vs storage). | Approve in principle | **Proposed** (belt start value 8 approved by CEO 2026-12-19) |
| D-12 | **Movement Speed upgrade (CEO 2026-12-19):** coin upgrade, +8% walk speed per level, 5 levels (hook exists; base speed raised 16 to 20 now). | Build with the upgrade terminal (M3) | **Proposed** |
| D-11 | Three-material recipes as rarer creatures (M4), possibly machine-gated. | Revisit at M4 planning | **Proposed** |

## Spec review: contradictions and gaps (resolved by proposal, needing D-01 approval)

1. **"Invalid recipes are rejected" vs "discover recipes".** Proposal: any two unlocked materials can be tried; valid pairs are discovered on first build; reserved/same-material pairs are rejected *before* materials are spent.
2. **Five materials but "begin with limited starter materials" and "unlock as you progress".** Proposal: Snack + Scrap at L1, Slime L2, Foam L3, Spark L4.
3. **Conveyor is part of the base loop, but "automated transportation" is listed as progression.** Proposal: conveyor from assembler → QC → shipping exists from the start; the upgrade is the **Auto-Loader** (storage → assembler).
4. **Dispensers "supply materials" + "avoid repetitive clicking".** Proposal: passive production up to capacity, one prompt collects all.
5. **Creature "roles" (Uncommon, Advanced) vs deterministic recipes.** Proposal: roles mean unlock tier and value, not random rarity (no randomness that resembles paid loot).
6. **Order terminal location.** Spec has both a per-factory shipping terminal with orders and a hub community order terminal. Proposal: personal orders in each factory; hub terminal for shared server goals (stretch for M3, may slip to M4).
7. **Milestone 1 "one dispenser" vs 5 dispensers in the factory spec.** Proposal: M1 uses one dual dispenser (Snack + Scrap) for the 2 creatures; full 5 in M3.
8. **Creature persistence.** Unspecified what happens to creatures mid-production when leaving. Proposal in `ARCHITECTURE.md` §5 (refund / move to storage).
9. **QA Engineer on Haiku vs "critical security testing" in M5.** Proposal: Haiku for routine runs; security review escalates to `senior-specialist` (Opus) with your approval.
10. **Model availability.** Claude Code subagent aliases `sonnet`, `haiku`, `opus` are valid; the exact version they resolve to depends on your plan and is reported in each milestone report.

## Decision log

| Date | ID | Decision | By |
|---|---|---|---|
| 2026-12-18 | – | Project working title "Brainrot Factory"; CEO spec received | Hokie |
| 2026-12-18 | D-01…D-07 | Milestone 0 plan approved with all PM recommendations, incl. spec-review proposals 1–10. Concept-sheet budget: max 12 image generations. Start Milestone 1. | Hokie |

## D-13 (PROPOSED 2026-12-19): Hybrid core loop (automate repeat clicks, keep decisions)
CEO chose "Hybrid: automate, keep decisions" (direction only; details below need approval).
- Automate the repeat clicks through coin upgrades: Auto-Collector per station (materials go straight to storage; first level cheap), Auto-Repeat on the assembler (repeats the last recipe while materials last), belt + scanning + shipping already automatic (v27).
- Player keeps the decisions: which recipe to build, order filling priorities, what to buy, collection goals (discovery, Perfect, variety bonus).
- Active play still pays more (e.g. orders and Perfect/variety bonuses need choices; idle income is lower).
- Conflict to resolve: auto-ship was reserved for a rebirth reward (CEO, earlier); v27 ships automatically. Awaiting CEO answer.

## D-13 update 2026-12-19
CEO approved "simplify, then test with friends": v31 cuts mixed orders and the bonus systems (config flags, reversible). Manual shipping stays; Auto-Shipper reserved for a rebirth.
