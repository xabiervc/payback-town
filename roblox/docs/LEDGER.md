# Payback Town — Roblox Port Progress Ledger (A10 Weights)

This ledger tracks phase completion with weighted scores. Total weight = 100 points.
Phase completion percentage = (Σ completed phase weights) / 100 × 100%.
Per A10: scaffolding, docs, and tooling are prerequisites and earn no points.
A task counts only when its acceptance check was executed.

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

## Current Completion

| Block | Weight | Status | Points Earned |
|-------|--------|--------|---------------|
| spec | 5 | VERIFIED — all 11 spec files in spec/; validate_spec.ps1 passes | 5 |
| pure-logic | 20 | VERIFIED — 13 GameLogic modules + SaveSchema + 21 test suites all pass | 20 |
| server+persistence | 20 | PENDING — DataStoreManager/GameServer review, MockStore tests, hostile input tests | 0 |
| ui | 25 | PENDING — UIBuilder + GameClient exist but not Studio-verified | 0 |
| async-payback | 15 | PENDING — bots, rival matchmaking, inbox, retaliation notices not ported | 0 |
| tutorial-localization | 5 | PARTIAL — I18n key parity + format substitution verified; tutorial not built | 2 |
| testing-publish | 10 | PARTIAL — 21 Lune suites pass (exit 0); no CI workflow, no Studio verification | 4 |
| **Total** | **100** | | **31** |

**Current percentage: 31/100 = 31%**

## Stop Condition Tracking

Per owner instructions: may end only when every task through R7 is VERIFIED, OWNER-ACTION (with exact steps), or BLOCKED (with documented root cause).

- spec: ✅ VERIFIED
- pure-logic: ✅ VERIFIED
- server+persistence: ⬜ PENDING
- ui: ⬜ PENDING
- async-payback: ⬜ PENDING
- tutorial-localization: ⬜ PARTIAL (2/5)
- testing-publish: ⬜ PARTIAL (4/10)

## Owner-Action Items

| Item | Block | Detail |
|------|-------|--------|
| Sign in to Studio and verify MCP connection | testing-publish | Studio executable found at `C:\Users\Usuario\AppData\Local\Roblox\Versions\version-f5b76192db064e09\RobloxStudioBeta.exe`; MCP connection requires owner sign-in |
| Run end-to-end playtest on PC and mobile | testing-publish | Owner playtest per OWNER_PLAYTEST_GUIDE.md |
| Publish private experience and verify persistence | testing-publish | Owner publishes to Roblox |
| Review DataStoreManager for UpdateAsync correctness | server+persistence | Code exists; review needed |
| Run two-client Studio playtest | testing-publish | Two-client test not yet run |

## Evidence

- Test runner: `lune run tests/run_all.luau` — 21 suites PASS, exit code 0
- Rojo build: `rojo build rojo.project.json --output output/PaybackTown.rbxlx` — exits 0
- Traceability table: 40/59 Godot tests have Luau counterparts (~68%)
- Mutation proofs: 5 critical boundary rules verified
- SaveSchema: v2 schema with v1→v2 migration at `ReplicatedStorage/Payback/SaveSchema.luau`