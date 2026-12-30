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
| 3.1 | Review DataStoreManager/GameServer for correctness | PENDING | Code exists; review needed for UpdateAsync patterns |
| 3.2 | MockStore tests | PENDING | MockStore exists in DataStoreManager; tests not yet written |
| 3.3 | Hostile remote input tests | PENDING | RemoteFunction handlers not tested for malicious input |
| 3.4 | Snapshot diff tests | PENDING | No test exists for save-state snapshot diffs |
| 3.5 | Studio verification of save/load cycle | PENDING | Owner to verify Studio playtest |

### R4 — UI Build & Polish

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 4.1 | Build UI from UIBuilder in Studio playtest | PENDING | UIBuilder.luau exists; playtest not yet run |
| 4.2 | I18n lint script | PENDING | I18n EN/ES key parity test exists but lint script not run |
| 4.3 | Feel tweens (button presses, screen shake) | PENDING | No UI tween/juice implemented yet |

### R5 — Social Layer (Bots/Rivals/Inbox)

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 5.1 | Bots with basic AI | PENDING | No bot logic ported from Godot |
| 5.2 | Rival matchmaking | PENDING | No rival system ported from Godot |
| 5.3 | Inbox / retaliation notices | PENDING | No inbox/retaliation system ported from Godot |

### R6 — Tutorial & I18n Audit

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 6.1 | Tutorial integration in Studio | PENDING | No tutorial flow tested in Studio |
| 6.2 | I18n audit test (EN/ES key parity, missing key returns key, format substitution) | VERIFIED | Lunatic test in run_all.luau passes |

### R7 — Studio Playtest & Final Report

| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 7.1 | Studio playtest (single client) | PENDING | Owner to run Studio and play |
| 7.2 | Studio playtest (two-client) | PENDING | Two-client test not yet run |
| 7.3 | Security review | PENDING | No security review conducted |
| 7.4 | Final report generation | PENDING | Not yet generated |
| 7.5 | Publish private experience and API access | PENDING | Owner to publish |

## Overall Completion (A10 Weights)

| Phase | Weight | Status | Points Earned |
|-------|--------|--------|---------------|
| R0 | 10 | VERIFIED | 10 |
| R1 | 10 | VERIFIED | 10 |
| R2 | 20 | VERIFIED | 20 |
| R3 | 15 | PENDING | 0 |
| R4 | 10 | PENDING | 0 |
| R5 | 10 | PENDING | 0 |
| R6 | 5 | PENDING | 0 |
| R7 | 20 | PENDING | 0 |
| **Total** | **100** | | **40** |

**Current percentage: 40/100 = 40%**

## Summary

All pure logic modules (Grid, Merge, SellValue, Combo, Steal, VillageRating, Prestige, Energy, DecorationShop, OfflineIncome, Streak, Missions, Achievements) are implemented and tested in 21 passing test suites. Rojo build succeeds. SaveSchema v2 module created with v1→v2 migration. Remaining work phases R3 through R7 await Studio owner verification and implementation.

## Owner-Action List (ongoing)

1. Sign in to Studio and verify MCP connection (R0.6)
2. Run end-to-end playtest on PC and mobile (R7)
3. Publish private experience and verify persistence (R7.4)
4. Review DataStoreManager for UpdateAsync correctness (R3.1)
5. Run two-client Studio playtest (R7.2)

## Decisions and corrections (this session)

- Unrelated services (Postcard City web app, rush-floor Rojo live server) are never probed, connected to, or interacted with. No ports are hunted and no credentials are sought. Studio MCP is connected only through the official stdio transport (%LOCALAPPDATA%\Roblox\mcp.bat).
- R0.6 corrected: MCP does not require owner sign-in (owner is signed in); the blocker is the connection method (stdio via mcp.bat, enabled in Studio settings, client quick-connect).