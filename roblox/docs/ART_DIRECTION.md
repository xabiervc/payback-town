# ART_DIRECTION.md — Payback Town Art Direction

This document defines the visual direction for Payback Town, a kid-safe woodland
merge-2 village game for Roblox.

## Core Concept

Payback Town is set in a compact woodland hollow — a village clearing surrounded by
forest. Players merge items on a 5×4 grid board, decorate their hollow with six
placement sockets, and engage in daily asynchronous "payback" visits against four
rivals (Hazel, Pip, Mossy, Juniper). The tone is whimsical, gentle, and kid-safe:
interactions are framed as friendly pranks, never theft or violence.

## Kid-Safe Design Constraints

- **No pay-to-win:** No real-money wagering, no predatory gacha, no loot boxes.
- **No realistic violence:** All interactions are stylized and abstract.
- **Steal mechanic:** Limited to 1–20 acorns per payback visit, always framed as
  a mischievous prank, not malicious theft.
- **Kid-safe UI:** Large touch targets (≥48px), high contrast, clear visual hierarchy.
- **EN/ES only:** Player-facing text uses I18n keys with English and Spanish localization.

## Visual Style

### Silhouettes & Proportions

All props use rounded, soft silhouettes with no sharp corners. Tile items sit on
a 5×4 grid at 80×80 stud cells. Props vary in height (1–4 studs) but share a
consistent visual language: rounded tops, gentle curves, cartoon proportions.
Decorations are slightly larger (120×120 stud footprint) to stand out as prized
placements.

### Color Palette

| Element | Hex | RGB | Use |
|---------|-----|-----|-----|
| Forest green | #228B22 | (34,139,34) | Ground plane, grass |
| Hollow bark | #8B4513 | (139,69,19) | Decoration frames, borders |
| Acorn brown | #A0522D | (160,82,45) | Tier-1 items, base elements |
| Moss | #8FBC8F | (143,188,143) | Accents, padding |
| Sky blue | #87CEEB | (135,206,235) | Skybox, UI backgrounds |
| Coins gold | #FFD700 | (255,215,0) | Currency indicators, highlights |
| Energy teal | #008080 | (0,128,128) | Energy bar, action limits |
| Rival red | #CD5C5C | (205,92,92) | Rival indicators, payback alerts |
| Warm white | #FFF8DC | (255,248,220) | UI backgrounds, text panels |

### Materials & Texture Language

- All materials are Roblox-native: `Plastic`, `SmoothPlastic`, `Neon` (for
  glow effects), and `Glass` (for window panes on decorations).
- No external textures, meshes, or audio are imported. All art is built from
  Roblox primitives (Parts, MeshParts with default materials).
- Colors are applied via `BrickColor` or `Color3` on parts; materials define
  surface properties (roughness, metalness).

### Architecture of the Hollow

The hollow is a single contiguous scene:
- Central 5×4 board sits in the middle, slightly elevated on a dirt platform.
- Six decoration sockets form a ring around the board perimeter.
- Rival approach archway at one board edge.
- ProceduralSky fills the background with soft woodland lighting.
- Ambient PointLights provide warm fill without harsh shadows.

### Lighting & Atmosphere

- Soft, diffuse woodland lighting (midday, overcast).
- No dynamic shadows to keep performance high on low-end phones.
- Ambient color: warm daylight (#F5F5DC), slightly golden for cozy feeling.
- Brightness: 1.5; Contrast: 1.0; ClockTime: 14 (2 PM).

### Stylization Level

Cartoon-ish but grounded. Props read clearly at phone scale — tier-1 items are
distinct from tier-6 items by silhouette alone. No photorealistic textures,
no particle-heavy effects, no screen-space post-processing.

### Scale & Readability

- Designed for phone-first portrait orientation (375×812 CSS px).
- Board fills ~60% of screen width; HUD occupies top 20%; decoration panel
  sits below board.
- Item silhouettes remain distinguishable at 40×40 CSS px (mobile scaling).
- Touch targets ≥ 48px equivalent; safe areas respected for notches/cutouts.

## Deliverables

See `roblox/docs/ART_PLAN.md` for the seven production batches with asset lists,
sources, and four-state tracking (GENERATED / INTEGRATED / TESTED /
PRODUCTION-READY).