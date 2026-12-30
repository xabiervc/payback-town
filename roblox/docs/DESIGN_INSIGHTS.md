# Design Insights — Payback Town (Roblox / Luau port)

Port of the merge-2 woodland village game with daily asynchronous payback. All work lives in `roblox/`. The Godot code at `D:/Projects/github/payback-town/` is a frozen design reference — never modified.

## Architecture

**Pure Luau game logic** — 13 modules under `roblox/ReplicatedStorage/Payback/GameLogic/` (`--!strict`, tabs, StyLua, camelCase locals/functions, PascalCase modules). No Roblox services are imported by game logic, so every rule is deterministic and testable in Lune.

Modules: Grid, Merge, SellValue, Combo, Steal, VillageRating, Prestige, Energy, DecorationShop, OfflineIncome, Streak, Missions, Achievements.

**Server-authoritative** — The client sends requests via `RemoteFunction`; `roblox/ServerScriptService/Payback/GameServer/GameServer.luau` validates every request (ownership, cooldowns, caps, affordability) before applying state. `DataStoreManager.luau` handles session locking via atomic `UpdateAsync` and autosave.

## Economy (source of truth)

`roblox/spec/economy.json` (machine-readable, 11 spec tables) → `roblox/ReplicatedStorage/Payback/Config/EconomyConfig.luau` (generated). Key constants:
- Grid: 5 rows × 4 cols, 20 cells, max tier 6 (Golden Acorn).
- Sell value: tier² × 4 (tier 6 = 144 coins).
- Steal: clamped 1–20 (no pay-to-win, no real-money wagering, kid-safe "pranks" tone).
- Energy max 5, regen interval 30s, combo window.
- Offline income cap: 24h.
- 6 decorations, 5 pets, prestige base cost / multiplier / max level.

## Data model

`roblox/ReplicatedStorage/Payback/SaveSchema.luau` — v2 schema with v1→v2 migration, `validate()`, `defaultProfile()`. Persistence via `DataStoreService` (`GetAsync`/`SetAsync`/`UpdateAsync`/`RemoveAsync`). `UpdateAsync` callbacks never yield (session lock).

## Network

`roblox/ReplicatedStorage/Payback/Network/Remotes.luau` — `SpawnRequest`, `MergeRequest`, `CollectRequest`, `BuyDecorationRequest`, `PrestigeRequest`, `PaybackVisitRequest`, `DataUpdate`, `InboxSync`.

## Client UI

`roblox/StarterGui/PaybackUI/UIBuilder.luau` builds the board, HUD, buttons, and decorations panel from code. `roblox/StarterPlayerScripts/GameClient/GameClient.luau` drives remotes (fixed: forage uses `SpawnRequest`, not `MergeRequest`). I18n EN/ES only — every player-facing string from the I18n module, no hardcoded literals.

## Verification

- 21 Lune test suites pass (exit 0), including fuzz (5000 iterations, seed 1798423902) and 5 mutation proofs (steal clamp, merge tier rule, offline cap, prestige multiplier, grid boundary).
- Rojo build: `rojo build rojo.project.json --output output/PaybackTown.rbxlx` exits 0.
- Traceability: 40/59 Godot tests have Luau counterparts; 19 GAPs documented in `roblox/docs/R2_TRACEABILITY_TABLE.md`.

## Phase weights (A10)

| Block | Weight | Status |
|-------|--------|--------|
| spec | 5 | 2.5/5 |
| pure-logic | 20 | 17.8/20 |
| server+persistence | 20 | 0/20 |
| ui | 25 | 0/25 |
| async-payback | 15 | 0/15 |
| tutorial-localization | 5 | 3.0/5 |
| testing-publish | 10 | 2.5/10 |
| **Total** | **100** | **25.8%** |

Stop condition: every task through R7 must be VERIFIED, OWNER-ACTION (exact steps), or BLOCKED (documented root cause). Studio-dependent tasks (playtest, publish, DataStore API access) are OWNER-ACTION — see `roblox/docs/OWNER_ACTIONS.md`.

## What remains (Phases R3–R7)

- R3: DataStoreManager/GameServer review, MockStore tests, hostile remote input tests, snapshot diff tests.
- R4: UI Studio verification, I18n lint script, feel tweens.
- R5: Bots, rival matchmaking, inbox, retaliation notices.
- R6: Tutorial, I18n audit test.
- R7: Studio playtest (single + two-client), security review, final report, private publish.
