# ART_BUDGETS.md — Payback Town Art Budgets

Realistic art budgets for low-end phone performance. Measured values are filled in
as each batch lands. Budgets are per-scene (one hollow instance).

## Performance Targets

| Metric | Target | Notes |
|--------|--------|-------|
| Target FPS | 30 FPS | Sustained on low-end phone |
| Frame budget | ~33 ms | Per frame at 30 FPS |
| Draw calls | ≤ 50 | Per hollow scene |
| Triangle count | ≤ 10,000 | Total for all props + board |
| Texture memory | ≤ 32 MB | All textures loaded |
| Instance count | ≤ 200 | Roblox instances in hollow |
| Memory overhead | ≤ 64 MB | Total scene memory |

## Per-Asset Budgets

| Asset Type | Triangles Max | Texture Memory Max | Instances Max |
|------------|---------------|---------------------|---------------|
| Tier-1 item (acorn) | 50 | 0 KB | 1 |
| Tier-6 item (golden acorn) | 200 | 512 KB | 1 |
| Decoration prop | 300 | 1 MB | 1 |
| Board cell (5×4) | 1000 | 0 KB | 20 |
| Rival critter | 400 | 1 MB | 1 |
| Pet companion | 300 | 512 KB | 1 |
| Ground plane | 100 | 0 KB | 1 |
| Skybox | 0 | 2 MB | 1 |

## Measured Values (filled as batches land)

| Batch | Triangles | Texture Memory | Instances | Draw Calls | FPS (low-end) |
|-------|-----------|----------------|-----------|------------|---------------|
| Batch 1: Hollow hero + 6 decorations | TBD | TBD | TBD | TBD | TBD |
| Batch 2: 6 tier items + merge effects | TBD | TBD | TBD | TBD | TBD |
| Batch 3: 5 pets + 4 rival critters | TBD | TBD | TBD | TBD | TBD |
| Batch 4: Vegetation & terrain | TBD | TBD | TBD | TBD | TBD |
| Batch 5: UI skin | TBD | TBD | TBD | TBD | TBD |
| Batch 6: Lighting & atmosphere | TBD | TBD | TBD | TBD | TBD |
| Batch 7: Optimization | TBD | TBD | TBD | TBD | TBD |

## Optimization Strategies

- **LOD:** No LOD needed for low triangle counts; all props are simple enough.
- **Instancing:** Board cells use identical geometry; instances reuse mesh.
- **Batching:** Same-material props batched together to reduce draw calls.
- **No dynamic shadows:** All lighting is baked/ambient only.
- **Texture atlasing:** No external textures; colors applied per-part.

## Measurement Method

Measurements are taken during Studio playtest (Phase S) using the Roblox
performance profiler. See `roblox/docs/OWNER_PLAYTEST_GUIDE.md` for
measurement procedure.