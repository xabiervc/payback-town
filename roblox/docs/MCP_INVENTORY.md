# MCP / Tool Inventory

Inventory of MCP servers, local tooling, and CI infrastructure available to the Payback Town Roblox port.

## Local tooling (verified installed)

| Tool | Version | Source | Role |
|------|---------|--------|------|
| lune | 0.11.2 | WinGet (`Lune.Lune`) | Luau type checking + test runner |
| stylua | 2.7.0 | WinGet (`JohnnyMorganz.StyLua`) | Luau formatting |
| rojo | 7.8.1 | WinGet (`Rojo.Rojo`) | Roblox place builder (`rojo.project.json` → `.rbxlx`) |

Config files: `roblox/lune.toml`, `roblox/stylua.toml`, `roblox/rojo.project.json`.

## Roblox Studio MCP

The official Roblox Studio MCP server (`create.roblox.com/docs/studio/mcp`) is **not connectable** from this session. It requires the repository owner to sign in to Roblox Studio Beta and grant MCP permission.

### Studio executable (found)

`C:\Users\Usuario\AppData\Local\Roblox\Versions\version-0f7d2691d8c34f57\RobloxStudioBeta.exe`
- Process observed running (PID 24496, started ~13:03:47).

### Connection attempts (all failed)

| Port | Result | Notes |
|------|--------|-------|
| 13469 | 401 Unauthorized | StudioMCP endpoint requires owner sign-in / grant |
| 53005 | 403 Invalid Origin | WebSocket++ server, not Studio MCP |
| 8766 | Web app | Postcard City web app (not MCP) |
| 34872 | Rojo Live Server | rush-floor project (not MCP) |

### StudioMCP settings file

`C:\Users\Usuario\AppData\Local\Roblox\AssistantSettings/12132882427.json` contains `"mcp-server": {"enabled": true}` — MCP is enabled in settings but the server still requires owner sign-in before accepting connections.

### Owner action required (documented in roblox/docs/OWNER_ACTIONS.md)

1. Sign in to Roblox Studio Beta (`RobloxStudioBeta.exe`).
2. Enable MCP server access in Studio settings.
3. Grant permission for this client to connect.

Until connected, the following cannot be verified autonomously:
- Data model hierarchy arrived from Rojo build
- Studio playtest on PC and mobile
- DataStore access from Studio (requires API access enabled too)

## GitHub repository

- Remote: `origin/main` (clean working tree)
- Local branch: `main`
- Recent commits are on `main`; no open PRs at the time of this inventory.

## CI workflow

Not yet created. Planned at `.github/workflows/roblox.yml` (Phase M, tp.2 in LEDGER). Will run:
1. `stylua --check` on all `.luau` files
2. `lune run tests/run_all.luau` (21 suites)
3. `rojo build rojo.project.json --output ...` (Rojo deserialization check)

## What requires Studio (cannot be done autonomously)

Per owner instructions, work may end only when every task through R7 is VERIFIED, OWNER-ACTION (with exact steps), or BLOCKED (with documented root cause). Studio-dependent tasks are all owner-action:
- Studio playtest + screenshots (R4.4, R7.1)
- Two-client playtest (R7.2)
- Private experience publish (R7.2)
- Studio API access enable (R0.6)
