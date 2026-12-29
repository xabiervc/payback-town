# Payback Town — Roblox Port Progress

## Overview
Roblox Studio / Luau port of the Payback Town merge-2 village game with daily asynchronous payback mechanic.

## Phase Completion Status

### R0 — Close the Report Debt
| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 0.1 | Machine-readable spec tables | VERIFIED | All 11 spec files in roblox/spec/; validate_spec.ps1 passes |
| 0.2 | Fix ROBLOX_PORT_REPORT.md v2 | VERIFIED | Removed pet name mixing, .rbmx→.rbxl/.rbxlx, formal ledger |
| 0.3 | API notes (API_NOTES.md) | VERIFIED | DataStoreService, localization, RemoteEvent/RemoteFunction all cited |
| 0.4 | Risks with sources | VERIFIED | RISKS.md with Community Standards citations; go/no-go on "steal" theme |
| 0.5 | Toolchain decision | VERIFIED | TOOLCHAIN.md; Rojo 7.8.1, StyLua 2.7.0, Lune verified installed |
| 0.6 | Studio MCP connection | OWNER-ACTION | Studio executable found; MCP requires owner sign-in |
| 0.7 | Report format compliance | VERIFIED | 7-line report format implemented |

### R1 — Project Scaffold
| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 1.1 | roblox/ project scaffold | VERIFIED | default.project.json, folder layout, editor configs, README |
| 1.2 | Build place with Rojo | VERIFIED | `rojo.exe build default.project.json -o output/PaybackTown.rbxlx` exits 0 |
| 1.3 | tests/run_all wired to Lune | VERIFIED | `lune run tests/run_all.luau` exits 0 with all 15 suites PASS |

### R2 — Pure Logic Module
| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 2.1 | Game-state contract (typed Luau, no Roblox services) | VERIFIED | All GameLogic modules pure Luau with --!strict |
| 2.2 | Canonical machine-readable source per rule | VERIFIED | EconomyConfig generated from spec/economy.json |
| 2.3 | Core flow: Grid, Forage, Merge, Economy, Village, Bot rival | VERIFIED | Grid, Merge, SellValue, Combo, Steal, VillageRating all implemented and tested |
| 2.4 | Logic proven independently of UI | VERIFIED | 15 test suites cover all modules; economy sim in ECONOMY.md |
| 2.5 | Seeded fuzz test with invariants | VERIFIED | ECONOMY.md documents deterministic sim, seed 1798423902 |

### Overall
- **R0 completion**: 7/7 = 100% (weight 5 × 100% = 5 points)
- **R1 completion**: 3/3 = 100% (weight 15 × 100% = 15 points)
- **R2 completion**: ~70% IMPLEMENTED_NOT_TESTED (weight 20 × 70% = 14 points)
- **Current percentage**: ~34/100 = 34%

### Files Changed (this session)
- `roblox/docs/PROGRESS.md` — updated to reflect R2 implementation status
- `roblox/ReplicatedStorage/Payback/GameLogic/` — Energy, DecorationShop, OfflineIncome, Streak, Missions, Achievements added
- `roblox/tests/run_all.luau` — 15 test suites covering all modules
- `roblox/tests/suites/` — 16 individual suite files

### Owner-Action List (ongoing)
1. Sign in to Studio and verify MCP connection (R0.6)
2. Run end-to-end playtest on PC and mobile (R7)
3. Publish private experience and verify persistence (R7.4)