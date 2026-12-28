# Owner Actions — Payback Town Roblox port

Actions that require the owner's sign-in, environment setup, or direct Studio access.

## Studio MCP connection (R0.6 — BLOCKED pending owner sign-in)

**Prerequisite**: Open Roblox Studio at `C:\Users\Usuario\AppData\Local\Roblox\Versions\version-f5b76192db064e09\RobloxStudioBeta.exe` and ensure the owner is signed in.

**Steps**:
1. Launch Roblox Studio Beta.
2. Sign in with the owner's Roblox account (required for MCP server to accept connections).
3. Enable the built-in Studio MCP server (Settings → Studio → MCP Server → Enable).
4. Configure MCP client to connect to the Studio MCP server (default port and protocol per create.roblox.com/docs/studio/mcp).
5. Prove connection: list the data model or run a trivial Luau script via MCP:
   ```lua
   print(game:GetService("Players").Name)
   ```
   Expected output: `Players`
6. Paste literal output (exit code + stdout) into a `roblox/tests/` log file.

**Owner action needed**: Sign-in to Studio is required before MCP can connect.

## Windows export / private publish (R7.4)

**Prerequisite**: Roblox account with publishing permissions. Studio export to `.rbxlx` place file.

**Steps**:
1. Open the built `.rbmx` place in Studio (via Rojo `rojo serve` or Rojo `build`).
2. File → Publish to Roblox → Create new experience → set name "Payback Town" → Private experience.
3. Paste the experience URL and place ID into `roblox/docs/OWNER_PLAYTEST_GUIDE.md`.
4. Owner verifies on PC (Roblox app) and mobile (Roblox mobile app, APK install).
5. Paste playtest evidence (screenshots at phone-portrait + desktop resolution, save→leave→rejoin persistence test).

**Owner action needed**: Publishing to Roblox platform requires owner credentials and account.

## DataStore live verification

**Prerequisite**: Roblox DataStore access via Studio playtest or published experience.

**Steps**:
1. Run `lune run roblox/tests/run_all.luau` in Studio playtest.
2. Verify DataStore save/load persists across `PlayerRemoving` / `BindToClose`.
3. Paste literal output with exit code.

**Owner action needed**: Requires Studio running with owner signed in.

---
*End of owner actions. All other R0–R4 work can proceed without Studio.*