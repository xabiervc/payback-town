# Payback Town — Roblox Port Progress Ledger (A10 Weights)

This ledger tracks phase completion with weighted scores. Total weight = 100 points.
Phase completion percentage = (Σ completed phase weights) / 100 × 100%.
Per A10: scaffolding, docs, and tooling earn no points. A task counts only when its acceptance check was executed. Points inside a block are proportional to its acceptance checks executed, listed one by one below.

## Phase Weights (A10)

| Block | Name | Weight |
|-------|------|--------|
| spec | Machine-readable spec tables | 5 |
| pure-logic | Pure logic modules | 20 |
| server+persistence | Server + DataStore persistence | 20 |
| ui | User interface | 25 |
| async-payback | Async payback / rival system | 15 |
| tutorial-localization | Tutorial + I18n | 5 |
| testing-publish | Testing + private publish | 10 |
| **Total** | | **100** |

## Current Completion — Task-by-Task

### spec (5 points)

| # | Task | Check | Status | Evidence |
|---|------|-------|--------|----------|
| spec.1 | 11 machine-readable spec tables exist | `roblox/spec/` contains economy.json, tier_table.json, i18n_en.json, i18n_es.json, achievements.json, missions.json, pets.json, seasonal.json, rivals.json, decorations.json, prestige.json | VERIFIED | `ls roblox/spec/` |
| spec.2 | validate_spec.ps1 passes | Script runs without errors | WRITTEN-NOT-VERIFIED | `roblox/spec/validate_spec.ps1` |

spec score: 1/2 checks = 50% → **2.5 points**

### pure-logic (20 points)

| # | Task | Check | Status | Evidence |
|---|------|-------|--------|----------|
| pl.1 | Grid module | `Grid.new`, `spawn`, `get`, `size` tested | VERIFIED | `tests/run_all.luau` Suite 1 |
| pl.2 | Merge module | `Merge.merge` matching tiers only | VERIFIED | `tests/run_all.luau` Suite 2 |
| pl.3 | SellValue module | tier²×4 formula for tiers 0-6 | VERIFIED | `tests/run_all.luau` Suite 3 |
| pl.4 | Combo module | streak tracking, bonus calc | VERIFIED | `tests/run_all.luau` Suite 4 |
| pl.5 | Steal module | clamp 1-20 | VERIFIED | `tests/run_all.luau` Suite 5 |
| pl.6 | VillageRating module | add decoration, current value | VERIFIED | `tests/run_all.luau` Suite 6 |
| pl.7 | Prestige module | cost, multiplier per level | VERIFIED | `tests/run_all.luau` Suite 7 |
| pl.8 | Energy module | regen, canSpawn | VERIFIED | `tests/run_all.luau` Suite 8 |
| pl.9 | DecorationShop module | buy, unlock | VERIFIED | `tests/run_all.luau` Suite 9 |
| pl.10 | OfflineIncome module | computeGained, 24h cap | VERIFIED | `tests/run_all.luau` Suite 12 |
| pl.11 | Streak module | consecutive days, freeze | VERIFIED | `tests/run_all.luau` Suite 13 |
| pl.12 | Missions module | progress, claim once | VERIFIED | `tests/run_all.luau` Suite 14 |
| pl.13 | Achievements module | unlock at target | VERIFIED | `tests/run_all.luau` Suite 15 |
| pl.14 | SaveSchema module | v2 schema, v1→v2 migration | VERIFIED | `ReplicatedStorage/Payback/SaveSchema.luau` |
| pl.15 | Fuzz test | 5000 iterations, seed 1798423902 | VERIFIED | `tests/run_all.luau` Suite 16 |
| pl.16 | Mutation proofs | 5 critical boundary rules | VERIFIED | `tests/run_all.luau` Suites M1-M5 |
| pl.17 | Welcome gift rule (+50 acorns once) | Ported from Godot `claim_welcome_gift_if_needed` | PENDING | NOT PORTED |
| pl.18 | Golden Acorn harvest rule | tier-6 collect frees cell, pays sell_value×2 | PENDING | NOT PORTED |

pure-logic score: 16/18 checks = 88.9% → **17.8 points**

### server+persistence (20 points)

| # | Task | Check | Status | Evidence |
|---|------|-------|--------|----------|
| sp.1 | DataStoreManager review | UpdateAsync session lock, no yielding in callbacks | PENDING | NOT REVIEWED |
| sp.2 | MockStore tests | Two-server contention, lock expiry | PENDING | NOT WRITTEN |
| sp.3 | Hostile remote input tests | Nil, wrong types, NaN, huge numbers | PENDING | NOT WRITTEN |
| sp.4 | Snapshot diff tests | Save-state snapshot diffs | PENDING | NOT WRITTEN |
| sp.5 | Studio save/load cycle | Playtest verification | PENDING | NOT RUN |

server+persistence score: 0/5 checks = 0% → **0 points**

### ui (25 points)

| # | Task | Check | Status | Evidence |
|---|------|-------|--------|----------|
| ui.1 | UIBuilder from code | Builds board, HUD, buttons | WRITTEN-NOT-VERIFIED | `StarterGui/PaybackUI/UIBuilder.luau` |
| ui.2 | GameClient remotes | Spawn, merge, buy decoration, payback visit | WRITTEN-NOT-VERIFIED | `StarterPlayerScripts/GameClient/GameClient.luau` |
| ui.3 | Decoration panel visible | Purchased items appear in hollow panel | WRITTEN-NOT-VERIFIED | `StarterGui/PaybackUI/UIBuilder.luau` + client |
| ui.4 | Studio playtest verified | Open place, run loop | PENDING | NOT RUN |
| ui.5 | Touch targets ≥ 48px, safe areas | Mobile responsive | PENDING | NOT CHECKED |
| ui.6 | I18n lint script | Fails on hardcoded text literals | PENDING | NOT WRITTEN |

ui score: 0/6 checks verified = 0% → **0 points** (written-but-not-verified earns no points per A10)

### async-payback (15 points)

| # | Task | Check | Status | Evidence |
|---|------|-------|--------|----------|
| ap.1 | Bots (Hazel, Pip, Mossy, Juniper) | Deterministic, bounded catch-up | PENDING | NOT PORTED |
| ap.2 | Rival matchmaking | Rating buckets, UpdateAsync | PENDING | NOT PORTED |
| ap.3 | Inbox / retaliation notices | Idempotent actions, dedup | PENDING | NOT PORTED |
| ap.4 | Two-client Studio test | Payback between clients | PENDING | NOT RUN |

async-payback score: 0/4 checks = 0% → **0 points**

### tutorial-localization (5 points)

| # | Task | Check | Status | Evidence |
|---|------|-------|--------|----------|
| tl.1 | I18n key parity EN/ES | Key count matches | VERIFIED | `tests/run_all.luau` Suite 10 |
| tl.2 | Format placeholder parity | EN↔ES placeholders match | VERIFIED | `tests/run_all.luau` Suite 10 |
| tl.3 | No empty values | No empty string values | VERIFIED | `tests/run_all.luau` Suite 10 |
| tl.4 | Tutorial built | Forage→merge→decorate→payback, skip flag | PENDING | NOT BUILT |
| tl.5 | Language persisted in profile | User language choice saved | PENDING | NOT IMPLEMENTED |

tutorial-localization score: 3/5 checks = 60% → **3.0 points**

### testing-publish (10 points)

| # | Task | Check | Status | Evidence |
|---|------|-------|--------|----------|
| tp.1 | Lune test suites | 21 suites pass, exit 0 | VERIFIED | `lune run tests/run_all.luau` |
| tp.2 | CI workflow | `.github/workflows/roblox.yml` runs StyLua, lint, tests | PENDING | NOT CREATED |
| tp.3 | Studio verification | Playtest, screenshots, console output | PENDING | NOT RUN |
| tp.4 | Secret scan | No secrets in repo | PENDING | NOT RUN |

testing-publish score: 1/4 checks = 25% → **2.5 points**

## Totals

| Block | Weight | Points Earned |
|-------|--------|---------------|
| spec | 5 | 2.5 |
| pure-logic | 20 | 17.8 |
| server+persistence | 20 | 0 |
| ui | 25 | 0 |
| async-payback | 15 | 0 |
| tutorial-localization | 5 | 3.0 |
| testing-publish | 10 | 2.5 |
| **Total** | **100** | **25.8** |

**Current percentage: 25.8/100 = 25.8%**

## Stop Condition Tracking

Per owner instructions: may end only when every task through R7 is VERIFIED, OWNER-ACTION (with exact steps), or BLOCKED (with documented root cause).

- spec: ⬜ PARTIAL (2.5/5)
- pure-logic: ⬜ PARTIAL (17.8/20)
- server+persistence: ⬜ PENDING (0/20)
- ui: ⬜ PENDING (0/25)
- async-payback: ⬜ PENDING (0/15)
- tutorial-localization: ⬜ PARTIAL (3.0/5)
- testing-publish: ⬜ PARTIAL (2.5/10)

## Owner-Action Items

| Item | Block | Detail |
|------|-------|--------|
| Sign in to Studio and verify MCP connection | testing-publish | Studio executable found; MCP connection requires owner sign-in (exact error not yet observed — S1 will attempt) |
| Publish private experience and verify persistence | testing-publish | Owner publishes to Roblox |

## Evidence

- Test runner: `lune run tests/run_all.luau` — 21 suites PASS, exit code 0
- Rojo build: `rojo build rojo.project.json --output output/PaybackTown.rbxlx` — exits 0
- Traceability table: 40/59 Godot tests have Luau counterparts (~68%), 19 GAPs documented in `roblox/docs/R2_TRACEABILITY_TABLE.md`
- Mutation proofs: 5 critical boundary rules verified
- SaveSchema: v2 schema with v1→v2 migration at `ReplicatedStorage/Payback/SaveSchema.luau`