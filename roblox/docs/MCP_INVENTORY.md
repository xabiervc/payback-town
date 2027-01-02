# MCP / Tool Inventory

Inventory of MCP servers, local tooling, and CI infrastructure available to the Payback Town Roblox port.

## Local tooling (verified installed)

| Tool | Version | Source | Role |
|------|---------|--------|------|
| lune | 0.11.2 | WinGet (`Lune.Lune`) | Luau type checking + test runner |
| stylua | 2.7.0 | WinGet (`JohnnyMorganz.StyLua`) | Luau formatting |
| rojo | 7.8.1 | WinGet (`Rojo.Rojo`) | Roblox place builder (`rojo.project.json` → `.rbxlx`) |

Config files: `roblox/lune.toml`, `roblox/stylua.toml`, `roblox/rojo.project.json`.

## Roblox Studio MCP (official stdio method)

The built-in Studio MCP server uses the **stdio transport** (not HTTP ports). On Windows the command is:

```
cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat
```

`mcp.bat` launches `StudioMCP.exe` from the active Studio version folder:

`C:\Users\Usuario\AppData\Local\Roblox\Versions\version-f5b76192db064e09\StudioMCP.exe`

(older fallback: `version-0f7d2691d8c34f57`)

### MCP settings (verified)

`%LOCALAPPDATA%\Roblox\AssistantSettings\12132882427.json`:

```json
{
  "mcp-server": { "enabled": true },
  "mcp-prompt-sharing": { "enabled": true }
}
```

`"mcp-server": {"enabled": true}` confirms the Studio MCP server is enabled in settings. The owner is signed in to Studio.

### MCP tools available in this session

No Roblox Studio MCP tools (e.g. `execute_luau`, `get_studio_state`, `search_game_tree`, `start_stop_play`) are registered in this session. A tool listing search returned no Roblox_Studio server. Until a Studio MCP client is connected, Studio-dependent verification (playtest, hierarchy inspection, DataStore in Studio) cannot run autonomously.

### Connection steps (official, no port-probing, no credentials)

Per the official documentation (`create.roblox.com/docs/studio/mcp`):

1. Open Studio with the built place (`roblox/output/PaybackTown.rbxlx`).
2. In Studio: Assistant → Manage MCP Servers (or Settings → MCP Servers) → enable "Enable Studio as MCP server".
3. Turn on the quick-connect toggle for the client in use.
4. Restart the client or open a NEW session in this same folder.
5. Check the green indicator in the same panel confirming the client connected.

These steps are recorded in `roblox/docs/OWNER_ACTIONS.md` with exact detail. No ports are probed and no credentials are sought. Unrelated services (Postcard City, rush-floor Rojo live server) are never touched.

### Owner action required

Open Studio, enable "Studio as MCP server", quick-connect the client, restart the client/new session. Until connected:
- Data model hierarchy from Rojo build — cannot be verified autonomously
- Studio playtest on PC and mobile — cannot be verified autonomously
- DataStore access from Studio (also requires Studio API access enabled) — cannot be verified autonomously

## GitHub repository

- Remote: `origin/main` (clean working tree after push)
- Local branch: `main`, pushed to `origin/main`
- Remote branch `wip/r4-snapshot` also exists at `9e38f5e`
- Recent commits are on `main`; no open PRs

## CI workflow

Created at `.github/workflows/roblox.yml` (pushed to origin/main). Runs:
1. `stylua --check` on all `.luau` files
2. `pwsh ./tools/english_lint.ps1` (English-only lint)
3. `pwsh ./tools/guard_tests.ps1` (Guard tests: no forbidden local functions, no mirrors comments, require production module, ledger mutation proofs)
4. `lune run tests/run_all.luau` (35 suites + 5 mutation proofs)
5. `rojo build rojo.project.json --output ...` (Rojo deserialization check)

Local verification: all 35 suites pass exit=0, StyLua clean, English lint clean, guard tests pass (including -Proof RED/GREEN/RED cycle).

First GitHub run not yet confirmed green (tp.2 pending).

## What requires Studio (cannot be done autonomously)

Studio-dependent tasks are OWNER-ACTION:
- Studio playtest + screenshots (R4.4, R7.1)
- Two-client playtest (R7.2)
- Private experience publish (R7.2)
- Studio API access enable (R0.6)

Everything that does not need Studio (pure logic, CI, docs, spec comparison, traceability gaps, welcome gift, Golden Acorn) proceeds without Studio.
