# ART_PLAN.md — Payback Town Art Production Batches

Seven production batches with concrete asset lists, four-state tracking, and
decision points. Only PLAYTESTED items count in the art-integration block.

## Version

This plan corresponds to `roblox/docs/ART_DIRECTION.md` v1.0 and
`roblox/docs/ART_BUDGETS.md` v1.0.

## Four-State Tracking Table

| State | Meaning | When Earned |
|-------|---------|-------------|
| GENERATED | Asset source files created (3D model, texture, audio) | Artist creates source asset in Blender/Maya/DirectX |
| INTEGRATED | Asset imported into Roblox Studio, placed in scene, anchored | Builder places asset in `roblox/StarterPack` or `Workspace` |
| TESTED | Studio playtest confirms asset functions as specified | Playtester confirms: placement, function, visual fidelity |
| PRODUCTION-READY | All four states complete; asset ready for live publish | Owner signs off; no open defects |

## Seven Batches

### Batch 1: Hollow hero scene and six decoration props

**Assets:**
- Hollow hero scene: board, ground plane, lighting setup (GENERATED / INTEGRATED)
- Six decoration props: acorn pile, mushroom, rock, birdhouse, bench, tree sapling
  (GENERATED / INTEGRATED / TESTED)

**Decision (with written reason):** Hollow preview is a world diorama with a fixed
camera, not a ViewportFrame, not layered UI art. Reason: fixed camera gives
consistent framing, predictable touch targets, and matches the versioned layout
contract in `ART_GUIDE.md`. A ViewportFrame would add draw-call overhead; layered
UI art would break the 5×4 grid contract.

**Screeshot path:** `roblox/docs/qa/batch1/`

### Batch 2: Six tier items and merge effects readable on a phone

**Assets:**
- Six tier items (tier 1–6): acorn, sapling, bush, stone, treasure chest, golden
  acorn (GENERATED)
- Merge effect visual: particles that play when two matching tiles merge (GENERATED)

**Decision:** Merge effect is particle-based but uses only 2–3 particles with a
short lifespan (≤1s) to keep draw calls low. Effect reads clearly on a 375×812
phone screen.

**Screeshot path:** `roblox/docs/qa/batch2/`

### Batch 3: Five pets and four rival critters with idle and reaction animations

**Assets:**
- Five pets: squirrel, rabbit, raccoon, hedgehog, turtle (GENERATED)
- Four rival critters: Hazel (fox), Pip (mouse), Mossy (hedgehog), Juniper (deer)
  (GENERATED)
- Idle animations: 30-second loop, no walking, just head/ear/body subtle movement
  (GENERATED)
- Reaction animations: perk-up when player approaches, then settle back (GENERATED)

**Decision:** Pets and rivals use the same skeleton rig (simple: root, head, torso),
differentiated only by texture and silhouette. Reaction animations are 2-second
loops, minimal performance impact.

**Screeshot path:** `roblox/docs/qa/batch3/`

### Batch 4: Vegetation and terrain

**Assets:**
- Ground cover: grass patches, fallen leaves, small flowers (GENERATED)
- Decoration placement sockets: visual indicators (circles on board perimeter)
  (GENERATED)

**Decision:** No terrain height variation beyond the flat board; all vegetation is
flat billboards facing the camera to minimize draw calls.

**Screeshot path:** `roblox/docs/qa/batch4/`

### Batch 5: UI skin matching the art direction

**Assets:**
- Coin counter HUD: digital font, gold accent (GENERATED)
- Energy bar: teal gradient, fill animation (GENERATED)
- Rating star display: golden stars, level number (GENERATED)
- Decoration panel: horizontal list with socket icons (GENERATED)

**Decision:** All UI built from code by `UIBuilder.luau` (no `.rbxm` UI assets). UI
color palette matches `ART_DIRECTION.md` palette exactly. Text uses I18n EN/ES
keys only.

**Screeshot path:** `roblox/docs/qa/batch5/`

### Batch 6: Lighting, atmosphere and ambient audio

**Assets:**
- ProceduralSky: no-external-integrated sky (GENERATED)
- Ambient sound: faint wind chimes, looped at low volume (GENERATED)

**Decision:** Ambient audio is optional; if included, must be ≤ 3 seconds loop with
≤ 256 KB file size and no DRM. Must not play during payback visit animations.

**Screeshot path:** `roblox/docs/qa/batch6/`

### Batch 7: Optimization with measured numbers on a low-end profile

**Assets:** All previously generated assets optimized:
- Triangle counts verified ≤ budget
- Texture memory verified ≤ 32 MB
- Draw calls verified ≤ 50
- FPS verified ≥ 30 on low-end phone profile

**Decision:** Batch 7 is the final integration checkpoint. If any metric fails, the
batch cycles back to the relevant earlier batch for optimization.

**Screeshot path:** `roblox/docs/qa/batch7/`

## Batch Workflow

Each batch follows this sequence:

1. **Generate** source assets (GENERATED)
2. **Integrate** into Roblox Studio scene (INTEGRATED)
3. **Playtest** to confirm function and fidelity (TESTED)
4. **Decision point** — if playtest fails, iterate or scope down; if pass, mark
   PRODUCTION-READY
5. **Report** screenshot paths and metrics in `roblox/docs/qa/`

The overall art-integration percentage is computed from the four-state table:
only items in state PRODUCTION-READY count toward the integration block.