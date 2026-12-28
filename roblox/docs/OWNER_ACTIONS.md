# Owner Actions Required

This document lists all actions that require the repository owner's involvement
(cannot be performed autonomously by this session).

## Studio MCP Connection (R0.6)

The official Roblox Studio MCP server at `create.roblox.com/docs/studio/mcp`
requires the owner to:
1. Sign in to Roblox Studio Beta at
   `C:\Users\Usuario\AppData\Local\Roblox\Versions\version-*/RobloxStudioBeta.exe`
2. Enable MCP server access in Studio settings
3. Grant permission for this client to connect

Once connected, the following can be verified:
- Data model hierarchy arrived from Rojo build
- Playtest on PC and mobile devices
- DataStore access from Studio (requires API access enabled)

## Studio Playtest (R7.1, R4.4)

The owner needs to:
1. Open `output/PaybackTown.rbxlx` in Roblox Studio
2. Run multi-client playtest (2 clients) for payback inbox testing
3. Take screenshots at phone-portrait (1080x1920) and desktop resolutions
4. Verify save → leave → rejoin persistence

## Private Experience Publishing (R7.2)

The owner needs to:
1. Upload the place to Roblox as a private experience
2. Configure experience settings (age guidance, permissions)
3. Test on mobile via Roblox mobile app
4. Publish updates as needed

## DataStore API Access (Studio)

DataStore operations in Studio require API access to be enabled:
- Studio → Game Settings → Security → Enable Studio Access to API Services
- Without this, DataStoreManager will fail in Studio playtest

## Godot Repository

The Godot repository at `github.com/xabiervc/payback-town` (branch `main`) is
frozen as a design reference. No Godot files should be modified, tested, or
extended. All new work is in `roblox/`.

## Supabase Migrations

The original design referenced Supabase migrations (002, 003, 004) for the
Godot version. In the Roblox port, these are replaced by DataStore persistence.
No Supabase setup is needed.

## Summary

| Action | Section | Status |
|--------|---------|--------|
| Studio sign-in + MCP enable | R0.6 | OWNER-ACTION |
| Studio playtest + screenshots | R4.4, R7.1 | OWNER-ACTION |
| Private experience publish | R7.2 | OWNER-ACTION |
| Studio API access enable | Studio setup | OWNER-ACTION |
