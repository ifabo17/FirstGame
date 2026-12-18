# QA Report

Results are **PASS / FAIL / NOT RUN** with evidence (console output, screenshot path, or observed behavior). Never mark a test PASS without running it.

## Standard checklist

| # | Check | Applies from |
|---|---|---|
| Q01 | New player understands the tutorial without help | M2 |
| Q02 | Material collection works and respects capacity | M1 |
| Q03 | Invalid recipes rejected with no material loss | M1 |
| Q04 | Valid recipes make the correct creature | M1 |
| Q05 | Machine processing completes on time | M1 |
| Q06 | Orders award the correct coins and XP | M1 |
| Q07 | Upgrades deduct the correct amount and apply effect | M3 |
| Q08 | Players cannot act on another player's property | M3 |
| Q09 | Spammed/repeated remotes do not duplicate rewards | M1 |
| Q10 | Leave + rejoin preserves progress | M3 |
| Q11 | UI readable on small screens (phone emulator) | M2 |
| Q12 | No unresolved critical script errors | M1 |
| Q13 | Creatures display correctly on conveyors | M1 |
| Q14 | Multiple players manufacture simultaneously | M3 |

## Defect template

```
ID: BUG-###   Severity: Critical/Major/Minor   Status: Open/Fixed/Verified
Build: vX.Y.Z   Found by: qa-tester
Steps: 1. … 2. …
Expected: …   Actual: …
Evidence: console line / screenshot
```

## Runs

### Milestone 0 (2026-12-18)
No build exists. No gameplay tests run. All checks: **NOT RUN**.

### Milestone 1, static only (2026-12-18)
- `rojo build`: PASS. `luau-lsp analyze` v1.71.0 strict: PASS (0 errors, 0 warnings).
- Q02–Q06, Q09, Q12, Q13: **NOT RUN** (no Studio playtest yet).
- Known gaps: late joiners don't see creatures already on the belt; tutorial has objective text only (arrows/highlights are M2).
