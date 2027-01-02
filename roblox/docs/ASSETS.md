# ASSETS.md — Payback Town Asset Inventory

This document records license, source, version, and attribution for every external
asset used in Payback Town. Assets that are Roblox-native primitives are
documented here for audit completeness; they earn no A10 points but are tracked
for licensing compliance.

## Roblox-Native Primitives (no external license)

All art is built from Roblox Studio primitives only. No external imports are used.

| Asset | Source | Version | License | Notes |
|-------|--------|---------|---------|-------|
| Parts | Roblox Studio | R/BX format | Roblox ToS | Base parts: Wedge, CornerWedge, Part, MeshPart |
| Decoration sockets | Roblox Studio | R/BX format | Roblox ToS | Named attachment points around board |
| Ground plane | Roblox Studio | R/BX format | Roblox ToS | 5×4 grid of 80×80 stud cells |
| Sky | Roblox Studio | R/BX format | Roblox ToS | ProceduralSky service |
| PointLight | Roblox Studio | R/BX format | Roblox ToS | Ambient fill lighting |

## Asset Reuse (cross-project)

| Asset | Original Project | License | Status |
|-------|----------------|---------|--------|
| Rojo terrain assets | Postcard City | MIT | Reference only, not imported |
| Lune parser | Lune project | Apache-2.0 | Build tool, not shipped |
| StyLua formatter | JohnnyMorganz/StyLua | MIT | Code formatter, not shipped |

## Asset Decision Log

| Decision | Date | Reason | Owner |
|----------|------|--------|-------|
| No external art imports | 2026-12-28 | Kid-safe compliance; no asset licensing overhead | Owner |
| Procedural sky only | 2026-12-28 | Performance on low-end phones | Owner |
| Native Roblox parts only | 2026-12-28 | Guarantees compatibility, no import errors | Owner |

## Future Asset Considerations

These asset categories are identified for future addition (tracked in ART_PLAN.md):

| Category | Potential Source | License Check | Priority |
|----------|----------------|---------------|----------|
| Particle effects | Roblox Toolbox (free models) | Verify no TOS violation | Low |
| Audio cues | Roblox Library | Verify TOS compliance | Medium |
| Custom meshes | Blender MCP (D:\Estudio) | Verify license, attribution | Low (post-launch) |
| Animated poses | Roblox Animation Editor | Verify TOS compliance | Low (post-launch) |

## Verification

- All art assets are built from Studio primitives — no import validation needed.
- `roblox/docs/ART_DIRECTION.md` defines the visual constraints that
  automatically enforce no-external-asset usage.
- `roblox/docs/ART_BUDGETS.md` budgets are verified during Studio playtest
  (Phase S4).
- The `asset_reuse_report.md` documents any cross-project asset reuse with
  proper licensing attribution.