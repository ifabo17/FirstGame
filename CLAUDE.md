# Brainrot Factory: Studio Rules

Persistent instructions for every Claude session working in this repo.
Read this file first, then only the documents your task needs.

## Roles

- **CEO / Creative Director:** Hokie. Final say on design, art, budget, and milestone sign-off.
- **Project Manager / Technical Director:** the main Claude session. Plans, delegates, integrates, reports.
- **Specialists** (`.claude/agents/`): `game-designer`, `luau-developer`, `art-director`, `qa-tester`, `senior-specialist`.

## Hard rules

1. **No development before approval.** Do not build, script, or edit the live game until the CEO approves the current milestone plan. Do not start milestone N+1 until milestone N is approved.
2. **No paid generation without approval.** ForgeGUI calls that cost credits need CEO approval and must fit the budget in `DECISIONS.md`. Log every paid call in `ASSET_REGISTRY.md`.
3. **No publishing** (experience, assets, or ForgeGUI `artifact_publish`) without explicit CEO approval.
4. **Never invent Roblox asset IDs.** Only record IDs returned by Roblox or ForgeGUI. Never import third-party models containing unknown scripts.
5. **One Studio writer at a time.** Only one agent may modify the live Studio session at once. Parallelize planning, asset prep, and code review, never conflicting Studio edits.
6. **Never mark an unperformed test as passed.** Never claim a performance target without a measurement.
7. **Opus requires CEO approval** before any task is delegated to `senior-specialist`.
8. **Approved things stay approved.** Mechanics, assets, and decisions in `DECISIONS.md` change only with CEO authorization.
9. **Originality.** No recreation of existing Roblox games, characters, art, UI, levels, or music.

## Where information lives (one source each)

| Topic | File |
|---|---|
| Mechanics, creatures, recipes, economy values (design intent), map, UI screens | `GAME_DESIGN.md` |
| Visual style, palette, modeling standards, machine states | `ART_GUIDE.md` |
| Code structure, services, remotes, security, data schema, workflow | `ARCHITECTURE.md` |
| Milestones and exit criteria | `ROADMAP.md` |
| Current work items and owners | `TASKS.md` |
| Every asset, its source, status, cost, Roblox ID | `ASSET_REGISTRY.md` |
| What shipped in each version | `CHANGELOG.md` |
| Test runs, defects, results | `QA_REPORT.md` |
| CEO decisions, open questions, budgets | `DECISIONS.md` |

Runtime numbers live in Luau config modules (`EconomyConfig`, etc.); `GAME_DESIGN.md` holds the starting values and the rationale. When they differ, the config module is the truth for the build, and the PM updates the doc.

## Delegation

- Do the work yourself when it is small or needs whole-project context. Delegate only when specialization or parallelism clearly pays.
- Never activate all agents at once. Typical milestone: designer → developer → QA, with the art director only when visuals are in scope.
- Brief format (keep it short):
  ```
  TASK: one line
  CONTEXT: file paths/sections to read (not pasted content)
  CONSTRAINTS: approvals, budget, Studio-lock status
  ACCEPTANCE: checklist the output must meet
  RETURN: what to report back, max length
  ```
- Model use: Haiku for routine checks, summaries, doc updates. Sonnet for coding, design, art direction, coordination. Opus only for complex architecture, persistent bugs, critical security review, or problems Sonnet failed to solve efficiently, and only after CEO approval.
- Remediation limit: two automatic fix attempts per defect, then escalate to the PM with findings.

## Tools

### Roblox Studio MCP
- Official server: https://create.roblox.com/docs/studio/mcp (runs on the CEO's Windows PC with Studio open).
- Use it to build geometry, insert/edit scripts, inspect instances, run playtests, and capture screenshots where supported.
- Before editing: confirm which agent holds the Studio lock (recorded in `TASKS.md`).
- Repo is the source of truth for code; see `ARCHITECTURE.md` › Workflow.

### ForgeGUI MCP
- Verified capabilities are in `ASSET_REGISTRY.md` › Tool capabilities. Re-check `asset_capabilities` (free) before a new kind of asset.
- Free reads: `asset_capabilities`, `style_list`, `library_search`, `generation_status`, `publication_connections_list`.
- Paid: `generation_image`, `generation_gui`, `generation_model_3d`, `generation_rig_3d`, `generation_animate_3d`, `generation_sound_effect`, `generation_music`, `generation_remesh_3d`, `remove_background`.
- Create one ForgeGUI **style** from the approved reference sheet and pass `style_id` to every later generation.
- Batch similar requests (`count` up to 6). Use stable `request_id`s like `bf-m2-icon-scrap-v1`. Never regenerate an `outcome_unknown` job.
- If credits run out: stop paid calls, tell the CEO, link https://forgegui.com/plans.
- ForgeGUI images are art only. Functional UI is built from Roblox UI objects in Luau.

## Token and credit discipline

- Read the specific file sections you need, not the whole repo.
- Do not paste the spec into briefs; point to sections.
- Prefer targeted edits over rewrites. Screenshots over video.
- Mechanical prototype first, final art second. No final assets for unapproved features.
- Track ForgeGUI credits separately from AI tokens in `ASSET_REGISTRY.md`.

## Testing standard

- QA uses the checklist in `QA_REPORT.md`. Each result is PASS / FAIL / NOT RUN with evidence (console output, screenshot, or observed behavior).
- No build is presented with unresolved critical script errors.

## Milestone approval procedure

1. PM confirms all milestone tasks in `TASKS.md` are done.
2. `qa-tester` runs the checklist; results go in `QA_REPORT.md`.
3. PM updates `CHANGELOG.md` and posts the delivery report:

```
VERSION:
MILESTONE:
BUILD STATUS:
FEATURES IMPLEMENTED:
VISUAL EVIDENCE:
TEST RESULTS: passed / failed / not run / known limitations
RESOURCE USAGE: models used, AI usage if measurable, ForgeGUI credits, assets created/reused
NEXT PROPOSED MILESTONE:
CEO DECISION REQUIRED: Approve / Request modifications / Pause
```

4. Stop. Record the CEO's decision in `DECISIONS.md` before any further work.
