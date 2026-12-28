# Payback Town — Roblox Port

A merge-2 village game with a daily asynchronous payback mechanic, ported from the Godot 4.7 prototype at github.com/xabiervc/payback-town (branch main) to Roblox Studio / Luau.

## Project structure

```
roblox/
├── default.project.json          # Rojo project manifest
├── .editorconfig                 # Editor style settings
├── .gitignore                    # Git ignore rules
├── stylua.toml                   # StyLua formatting config
├── docs/                         # Design docs, API notes, risks, toolchain
├── spec/                         # Machine-readable spec tables (economy, i18n, etc.)
├── ReplicatedStorage/            # Shared between client and server
│   └── Payback/
│       ├── Config/               # Economy data tables (from spec/)
│       ├── I18n/                 # EN + ES localization
│       ├── GameLogic/            # Pure Luau modules (merge, payback, rating, pets)
│       ├── Network/              # RemoteEvent/RemoteFunction definitions
│       └── SaveSchema/           # DataStore schema + migrations
├── ServerScriptService/          # Server-only code
│   └── Payback/
│       └── GameServer/           # Main server script, DataStoreManager
├── StarterPlayerScripts/         # Client scripts
│   └── GameClient/               # UI binding, input handling
├── StarterGui/                   # UI screens (code-built)
└── tests/
    └── run_all.luau              # Lune test entry script
```

## Setup

### Prerequisites

- **Rojo 7.x** — build `.rbmx` places from Luau source
- **StyLua** — Luau formatter
- **Lune** — Luau type checker and test runner
- **Roblox Studio** — `C:\Users\Usuario\AppData\Local\Roblox\Versions\version-*/RobloxStudioBeta.exe` (owner sign-in required)

### Build a place

From `roblox/`:

```powershell
# Build .rbmx place
rojo.exe build default.project.json -o output/PaybackTown.rbmx

# Serve (live sync to Studio)
rojo.exe serve default.project.json
```

### Format code

```powershell
stylua --config-path stylua.toml ReplicatedStorage/ ServerScriptService/ StarterPlayerScripts/ StarterGui/
```

### Run tests

```powershell
lune run tests/run_all.luau
```

### Open in Studio

1. Open Roblox Studio Beta.
2. File → Open Place → select `output/PaybackTown.rbmx`.
3. The Rojo `serve` command can keep the place synced live to Studio.

## Design constraints (iron rules)

- Kid-safe woodland tone — "pranks", never violence; steal capped 1–20 for everyone
- No pay-to-win, no real-money wagering, no predatory gacha
- Server authoritative for everything that changes value
- All player-facing strings via I18n module (EN + ES only)
- No hardcoded player-facing literals in any script (L3)
- `--!strict` at the top of every module (L4)

## Spec validation

Run `spec/validate_spec.ps1` to diff `roblox/spec/` tables against the Godot prototype source. Fails if any value differs.

---
*End of README.*