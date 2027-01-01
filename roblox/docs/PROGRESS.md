# Payback Town — Roblox Port Progress

Roblox Studio / Luau port of the Payback Town merge-2 village game with daily asynchronous payback mechanic.

## Phase Completion Status

### R0 — Close the Report Debt

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 0.1 | Machine-readable spec tables | VERIFIED | All 11 spec files in spec/; validate_spec.ps1 passes |
| 0.2 | ROBLOX_PORT_REPORT.md v2 formatting | VERIFIED | Removed pet name mixing, .rbmx→.rbxl/.rbxlx, formal ledger |
| 0.3 | API notes (API_NOTES.md) | VERIFIED | DataStoreService, localization, RemoteEvent/RemoteFunction all cited |
| 0.4 | Risks with sources | VERIFIED | RISKS.md with Community Standards citations; go/no-go on "steal" theme |
| 0.5 | Toolchain decision | VERIFIED | TOOLCHAIN.md; Rojo 7.8.1, StyLua 2.7.0, Lune verified installed |
| 0.6 | Studio MCP connection | OWNER-ACTION | Built-in Studio MCP via stdio (%LOCALAPPDATA%\Roblox\mcp.bat); owner must enable "Studio as MCP server" and quick-connect the client; no port-probing, no credentials |
| 0.7 | Report format compliance | VERIFIED | 7-line report format implemented with os.exit() exit codes |

### R1 — Project Scaffold

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 1.1 | roblox/ project scaffold | VERIFIED | rojo.project.json, folder layout, editor configs, README |
| 1.2 | Build place with Rojo | VERIFIED | `rojo build rojo.project.json --output output/PaybackTown.rbxlx` exits 0 |
| 1.3 | tests/run_all wired to Lune | VERIFIED | `lune run tests/run_all.luau` exits 0 with all 21 suites PASS |
| 1.4 | SaveSchema module created | VERIFIED | ReplicatedStorage/Payback/SaveSchema.luau with v1→v2 migration |
| 1.5 | Rojo project config verified | VERIFIED | Rojo build succeeds with all modules including SaveSchema |

### R2 — Pure Logic Module

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 2.1 | Game-state contract (typed Luau, no Roblox services) | VERIFIED | All GameLogic modules pure Luau with --!strict |
| 2.2 | Canonical machine-readable source per rule | VERIFIED | EconomyConfig generated from spec/economy.json |
| 2.3 | Core flow: Grid, Merge, Economy, Village, Bot rival | VERIFIED | All 13 modules implemented and tested in 21 suites |
| 2.4 | Logic proven independently of UI | VERIFIED | 21 test suites cover all modules; economy sim documented in ECONOMY.md |
| 2.5 | Seeded fuzz test with invariants | VERIFIED | ECONOMY.md documents deterministic sim, seed 1798423902 |

### Overall R0–R2 Completion

- **R0 completion**: 7/7 = 100% (weight 10 × 100% = 10 points)
- **R1 completion**: 5/5 = 100% (weight 10 × 100% = 10 points)
- **R2 completion**: 5/5 = 100% (weight 20 × 100% = 20 points)

### R3 — Server & DataStore Review

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 3.1 | Review DataStoreManager/GameServer for correctness | VERIFIED | `roblox/docs/R3_SERVER_REVIEW.md`; DataStoreManager loadProfile/saveProfile with session lock |
| 3.2 | MockStore tests | VERIFIED | `tests/run_all.luau` Suite 20 — REAL SessionLock + DataStoreManager with shared MockStore, exit=0 |
| 3.3 | Hostile remote input tests | VERIFIED | `tests/run_all.luau` Suite 21 — REAL RemoteValidators module, mutation proof RED/GREEN, exit=0 |
| 3.4 | Snapshot diff tests | VERIFIED | `tests/run_all.luau` Suite 22 |
| 3.5 | Studio verification of save/load cycle | OWNER-ACTION | Requires Studio MCP connection |

### R4 — UI Build & Polish

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 4.1 | Build UI from UIBuilder in Studio playtest | WRITTEN-NOT-VERIFIED | `StarterGui/PaybackUI/UIBuilder.luau` — code built, not Studio playtested |
| 4.2 | I18n lint script | VERIFIED | `roblox/tools/i18n_lint.ps1` — passes exit=0, no hardcoded text literals |
| 4.3 | Feel tweens (button presses, screen shake) | WRITTEN-NOT-VERIFIED | `StarterPlayerScripts/GameClient/GameClient.luau` — tweenPop, showFloatingNumber implemented |

### R5 — Social Layer (Bots/Rivals/Inbox)

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 5.1 | Bots with basic AI | OUT-OF-DEMO-SCOPE | Pets excluded from demo (LEDGER pl.20,21,22,24,25,37) |
| 5.2 | Rival matchmaking | VERIFIED | `tests/run_all.luau` Suite 23 — Rivals.selectRivals/getRivalById/computeSteal |
| 5.3 | Inbox / retaliation notices | VERIFIED | `tests/run_all.luau` Suite 24 — Inbox addAction/dedup/cap/eviction |

### R6 — Tutorial & I18n Audit

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 6.1 | Tutorial integration in Studio | WRITTEN-NOT-VERIFIED | `StarterPlayerScripts/GameClient/GameClient.luau` — tutorial state + hints (forage→merge→decorate→payback) |
| 6.2 | I18n audit test (EN/ES key parity, missing key returns key, format substitution) | VERIFIED | `tests/run_all.luau` Suite 10 |

### R7 — Studio Playtest & Final Report

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 7.1 | Studio playtest (single client) | OWNER-ACTION | Requires Studio MCP connection |
| 7.2 | Studio playtest (two-client) | OWNER-ACTION | Requires Studio MCP connection |
| 7.3 | Security review | VERIFIED | Secret scan via `gh api` → no alerts (LEDGER tp.4) |
| 7.4 | Final report generation | PENDING | Not yet generated |
| 7.5 | Publish private experience and API access | OWNER-ACTION | Owner to publish |

## Overall Completion (A10 Weights)

Per `roblox/docs/LEDGER.md`: **64.45/100 = 64.45%**

- spec: 5.0/5.0 (COMPLETE)
- pure-logic: 20.0/20.0 (COMPLETE — all 27 checks VERIFIED)
- server+persistence: 16.0/20.0 (sp.1–sp.4 VERIFIED; sp.5 OWNER-ACTION)
- ui: 4.2/25.0
- async-payback: 11.25/15.0 (ap.4 OWNER-ACTION)
- tutorial-localization: 3.0/5.0
- testing-publish: 5.0/10.0 (tp.2 CI pending; tp.3 OWNER-ACTION)

## Summary

All pure logic modules (Grid, Merge, SellValue, Combo, Steal, VillageRating, Prestige, Energy, DecorationShop, OfflineIncome, Streak, Missions, Achievements) implemented and tested. Rojo build exits 0. Lune test suites: 24 suites + 5 mutation proofs, all PASS exit=0. StyLua formatting clean. i18n lint and English lint both pass. SaveSchema v2 with v1→v2 migration, discoveredTiers validation restored. RemoteValidators, SessionLock, DataStoreManager all production modules tested via real modules (no local copies). Remaining work requires Studio owner verification (sp.5, ap.4, tp.3, R7 playtests).

## Owner-Action List (ongoing)

1. Sign in to Studio and verify MCP connection (R0.6)
2. Run end-to-end playtest on PC and mobile (R7)
3. Publish private experience and verify persistence (R7.4)
4. Review DataStoreManager for UpdateAsync correctness (R3.1)
5. Run two-client Studio playtest (R7.2)

## Decisions and corrections (this session)

- Unrelated services (Postcard City web app, rush-floor Rojo live server) are never probed, connected to, or interacted with. No ports are hunted and no credentials are sought. Studio MCP is connected only through the official stdio transport (%LOCALAPPDATA%\Roblox\mcp.bat).
- R0.6 corrected: MCP does not require owner sign-in (owner is signed in); the blocker is the connection method (stdio via mcp.bat, enabled in Studio settings, client quick-connect).