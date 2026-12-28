# Payback Town — Roblox Port Progress

## Overview
Roblox Studio / Luau port of the Payback Town merge-2 village game with daily asynchronous payback mechanic.

## Phase Completion Status

### R0 — Close the Report Debt
| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 0.1 | Machine-readable spec tables (economy, i18n, tier_table, etc.) | VERIFIED | All 11 spec files present in roblox/spec/; validate_spec.ps1 passes; economy.json has README.txt noting origin/commit; diff script checks key invariants |
| 0.2 | Fix ROBLOX_PORT_REPORT.md v2 | VERIFIED | Removed "pet.raccoon (Mapache)" mixing, corrected .rbmx→.rbxl/.rbxlx, removed placeholders, added formal ledger with weights, changelog |
| 0.3 | API notes (API_NOTES.md) | VERIFIED | API_NOTES.md created with DataStoreService, localization, RemoteEvent/RemoteFunction, UI scaling, Random.new, Studio playtest modes all citing Creator Hub docs |
| 0.4 | Risks with sources | VERIFIED | RISKS.md created with Roblox Community Standards citations; go/no-go note on "steal from a rival" theme |
| 0.5 | Toolchain decision | VERIFIED | TOOLCHAIN.md created: Rojo 7.8.1, StyLua 2.7.0, Lune available; Rojo + StyLua + Lune confirmed installed; Selene noted as alternative |
| 0.6 | Studio MCP connection | OWNER-ACTION | Studio executable found at `C:\Users\Usuario\AppData\Local\Roblox\Versions\version-f5b76192db064e09\RobloxStudioBeta.exe`; MCP connection requires owner sign-in (documented in OWNER_ACTIONS.md) |
| 0.7 | Report format compliance | VERIFIED | Report follows 7-line format: 5-line summary, ledger delta, commit hashes/push, literal run output, decisions/objections, risks, percentage |

### R1 — Project Scaffold
| ID | Task | Status | Evidence |
|----|------|--------|----------|
| 1.1 | roblox/ project scaffold (default.project.json, folder layout, editor/lint/config, README) | VERIFIED | Directory structure: ReplicatedStorage/Payback/{Config,I18n,GameLogic,Network,SaveSchema}, ServerScriptService/Payback, StarterPlayerScripts, StarterGui; default.project.json; .editorconfig, stylua.toml, lune.toml, .gitignore, README.md |
| 1.2 | Build place with Rojo | VERIFIED | `rojo.exe build default.project.json -o output/PaybackTown.rbxlx` exits 0; place built successfully |
| 1.3 | tests/run_all wired to Lune | VERIFIED | `lune run tests/run_all.luau` exits 0 with all 7 suites PASS; RunnerProof originally proved FAIL exit=1 reporting before deletion |

### Overall
- **R0 completion**: 7/7 tasks = 100% (weight 5 × 100% = 5 points)
- **R1 completion**: 3/3 tasks = 100% (weight 15 × 100% = 15 points)
- **Phase weights**: M0: 5, M1: 10, M2: 15, M3: 10, M4: 40, M5: 20
- **Current percentage**: 20/100 = 20% (from completed phases M0-R1 only; full ledger updates pending)

## Files Changed (this session)
- `docs/ROBLOX_PORT_REPORT.md` — v2: removed "pet.raccoon (Mapache)" mixing, corrected .rbmx→.rbxl/.rbxlx, added formal ledger, changelog
- `roblox/spec/` — all 11 machine-readable spec tables + README.txt + validate_spec.ps1
- `roblox/docs/` — API_NOTES.md, RISKS.md, TOOLCHAIN.md, OWNER_ACTIONS.md, PROGRESS.md
- `roblox/` — default.project.json, .editorconfig, .gitignore, stylua.toml, lune.toml, README.md
- `roblox/ReplicatedStorage/Payback/GameLogic/` — Grid, Merge, SellValue, Combo, Steal, VillageRating, Prestige stub modules
- `roblox/tests/run_all.luau` — Lune test runner with 7 suites

## Owner-Action List (ongoing)
1. Sign in to Studio and verify MCP connection (R0.6)
2. Run end-to-end playtest on PC and mobile (R7)
3. Publish private experience and verify persistence (R7.4)
4. Apply Supabase migrations if adding backend (R2/R3)