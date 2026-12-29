# Payback Town — Roblox Port Progress Ledger (A10 Weights)

This ledger tracks phase completion with weighted scores. Total weight = 100 points.
Phase completion percentage = (Σ completed phase weights) / 100 × 100%.

## Phase Weights (A10)

| Phase | Name | Weight |
|-------|------|--------|
| R0 | Close the Report Debt | 10 |
| R1 | Project Scaffold | 10 |
| R2 | Pure Logic Modules + Tests | 20 |
| R3 | Server & DataStore Review | 15 |
| R4 | UI Build & Polish | 10 |
| R5 | Social Layer (Bots/Rivals/Inbox) | 10 |
| R6 | Tutorial & I18n Audit | 5 |
| R7 | Studio Playtest & Final Report | 20 |
| **Total** | | **100** |

## Current Completion

| Phase | Weight | Status | Points Earned |
|-------|--------|--------|---------------|
| R0 | 10 | VERIFIED — all 7 sub-tasks complete | 10 |
| R1 | 10 | VERIFIED — scaffold, Rojo build, Lune runner all working | 10 |
| R2 | 20 | VERIFIED — 13 pure Luau modules + SaveSchema + 21 test suites all pass | 20 |
| R3 | 15 | PENDING — DataStoreManager/GameServer review, MockStore tests, hostile input tests | 0 |
| R4 | 10 | PENDING — UI build, I18n lint script, feel tweens | 0 |
| R5 | 10 | PENDING — Bots, rival matchmaking, inbox, retaliation notices | 0 |
| R6 | 5 | PENDING — Tutorial, I18n audit test | 0 |
| R7 | 20 | PENDING — Studio playtest, playtest guide, security review, final report | 0 |
| **Total** | **100** | | **40** |

**Current percentage: 40/100 = 40%**

## Stop Condition Tracking

Per owner instructions: may end only when every task through R7 is VERIFIED, OWNER-ACTION (with exact steps), or BLOCKED (with documented root cause).

- R0: ✅ VERIFIED
- R1: ✅ VERIFIED
- R2: ✅ VERIFIED
- R3: ⬜ PENDING
- R4: ⬜ PENDING
- R5: ⬜ PENDING
- R6: ⬜ PENDING
- R7: ⬜ PENDING

## Owner-Action Items

| Item | Phase | Detail |
|------|-------|--------|
| Sign in to Studio and verify MCP connection | R0.6 | Studio executable found; MCP requires owner sign-in |
| Run end-to-end playtest on PC and mobile | R7 | Owner playtest per OWNER_PLAYTEST_GUIDE.md |
| Publish private experience and verify persistence | R7.4 | Owner publishes to Roblox |

## Evidence

- Test runner: `lune run tests/run_all.luau` — 21 suites PASS, exit code 0
- Rojo build: `rojo build rojo.project.json --output ...` — exits 0
- Traceability table: 40/59 Godot tests have Luau counterparts (~68%)
- Mutation proofs: 5 critical boundary rules verified
- SaveSchema: v2 schema with v1→v2 migration at `ReplicatedStorage/Payback/SaveSchema.luau`