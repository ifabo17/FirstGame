# Brainrot Factory: Roadmap

Each milestone ends with a QA pass, a delivery report (format in `CLAUDE.md`), and a CEO decision. No milestone starts before the previous one is approved.

| # | Milestone | Scope | Exit criteria | Lead agents |
|---|---|---|---|---|
| 0 | **Planning** | MCP checks, docs, agents, design + art direction | CEO approves design, art direction, and decisions D-01…D-07 | PM |
| 1 | **Functional prototype** | 1 plot, 1 dispenser (Snack+Scrap), assembler, conveyor, QC, shipping, 2 creatures (Toastopod, Gloopcake), recipe validation, coins, 1 order, placeholder parts | Full loop playable start to coins; invalid recipe rejected; no critical errors | luau-developer, qa-tester |
| 2 | **Visual vertical slice** | 1 polished factory, final models for 2–3 creatures, polished machines, HUD, conveyor anim, sound/VFX, onboarding | Concept sheet approved first; tutorial understandable cold; screenshots desktop + phone | art-director, luau-developer, qa-tester |
| 3 | **Full MVP** | 6 plots, hub, 6 creatures, 5 materials, recipe book, orders, upgrades, collection, multiplayer, persistence | All QA checklist items PASS or accepted; 2+ player test; rejoin keeps progress | all except senior (unless approved) |
| 4 | **Polish & expansion** | New creature designs, more upgrades, animation polish, customization, sound, mobile optimization, community orders | Measured performance on a low-end/mobile device | as needed |
| 5 | **Release prep** | Multiplayer, persistence and security testing, UI across screen sizes, thumbnails/promo, bug fixes | CEO release approval; publish only on CEO go | qa-tester, art-director, PM |

## Milestone 1 rough plan (after approval)

1. Rojo project + config modules + remotes skeleton (developer).
2. Server services: data (in-memory first), inventory, production, orders (developer).
3. Placeholder factory geometry in Studio via MCP (developer holds Studio lock).
4. Minimal functional HUD (coins, objective) (developer).
5. QA pass with Studio playtest + console evidence (qa-tester).

## Resource estimates (ESTIMATES, not measurements)

ForgeGUI does not expose per-call prices or balance to us, so credits are counted in **generations**; the CEO reads the actual balance on forgegui.com.

| Milestone | ForgeGUI generations (est.) | AI work (est.) |
|---|---|---|
| 0 | 0 so far; reference sheet 6–12 images when approved | planning only |
| 1 | 0 (placeholder parts) | 2–4 developer sessions + 1 QA pass |
| 2 | ~25–35 (5 material icons, 6 creature icons, ~10 UI pieces, revisions) + optional 1–2 3D creature tests | 3–5 sessions |
| 3 | ~10–20 (remaining icons/portraits) | 4–6 sessions |
| 4–5 | ~15–30 (thumbnails, promo, new creatures, audio) | depends on scope |
