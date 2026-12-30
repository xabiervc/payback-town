# World Map Decision — D:\Estudio/world-map

## Decision

**REFERENCE_ONLY — not imported, not shipped.**

Payback Town does not use any asset, data file, code, or attribution from `D:\Estudio/world-map` (OpenCities World Map v2). The game ships an original woodland layout built from Roblox-native primitives.

## Candidate evaluated

| Attribute | Observation |
|-----------|-------------|
| Content | 304 real-world cities/parks (290 cities, 14 parks, 56 countries), low-poly GLB tiles (~1.73 GB), Godot 4 / UE5 / JS loaders, globe view |
| License | Data (`data/`, `dist/`): ODbL 1.0 (share-alike for data derivatives). Code: MIT. |
| Required credit | Visible "Map: OpenCities (opencities.dev), © OpenStreetMap contributors, data under the ODbL" plus per-place attribution wherever players see map data |
| Scale | 1000 m radius tiles, 1 unit = 1 metre |
| Fit with Payback Town | **Poor** — real-world geography contradicts the fictional woodland hollow tone; ODbL share-alike restricts data redistribution; scale mismatch with the 20-cell merge board |
| Decision | REJECTED as an asset source |

## Why rejected

1. **License (ODbL 1.0)** — The map data is a database licensed under ODbL 1.0. Using the tiles or catalogue in a game requires visible player-facing credit and sharing any data derivative under ODbL. That conflicts with shipping a self-contained Roblox experience and is unnecessary for the design.
2. **Tone mismatch** — Payback Town is a fictional woodland hollow with a kid-safe "pranks" tone. Real-world city/park geography contradicts that setting.
3. **Scale mismatch** — Tiles are 1000 m radius (1 unit = 1 metre). Payback Town's board is a 5×4 grid of 80×80 stud cells. The map scale has no relationship to the merge-board geometry.
4. **Not needed** — World geometry is separate from the economy grid. Moves, rewards, and saves are calculated from the pure-logic modules (Grid, Merge, SellValue, etc.), not from any geographic dataset.

## Fallback design (shipped)

| Element | Description |
|-----------|-------------|
| Board | 5×4 grid of 80×80 stud cells, centered on screen |
| Hollow background | Forest green (RGB 34,139,34) ground plane with ProceduralSky |
| Decoration sockets | 6 named attachment points around board perimeter for visible decorations |
| Rival entrance | Archway/figure at board edge labeled "Rival Hollow" |
| Camera framing | Orthographic-ish view showing full board + HUD + rival approach |

No geographic dataset is needed to calculate moves, rewards, or saves. World geometry is separate from the economy grid.

## Provenance

- Source: `D:\Estudio/world-map` (read-only inspection, no modifications).
- Related: `roblox/docs/asset_reuse_report.md` (full candidate evaluation incl. `game-dev/assets/blendswap` empty dir and knowledge areas).
- Effect on playable: none — original woodland layout from Roblox primitives.

## If integrated in a future release

ODbL 1.0 attribution must be displayed where players can see it (map corner, HUD, or credits screen), per-place attribution shown for any displayed place, and data derivatives shared under ODbL. The generic credit:

```
Map: OpenCities (opencities.dev), © OpenStreetMap contributors, data under the ODbL
```
