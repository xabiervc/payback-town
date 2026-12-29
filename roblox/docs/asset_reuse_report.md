# Asset Reuse Decision — D:\Estudio

## Decision: ORIGINAL FALLBACK (no D:\Estudio assets used)

Payback Town ships a compact original woodland layout built from Roblox-native primitives (Parts, MeshParts with default materials, ProceduralSky, PointLights). No D:\Estudio assets are imported, adapted, or referenced.

## Candidates Evaluated

### 1. D:\Estudio/world-map (OpenCities World Map)

| Attribute | Observation |
|-----------|-------------|
| Content | 304 real-world cities/parks, low-poly GLB tiles, Godot 4 / UE5 / JS integrations |
| License | Code: MIT; Data (data/, dist/): ODbL 1.0 (share-alike for data derivatives) |
| Required credit | Visible "Map: OpenCities (opencities.dev), © OpenStreetMap contributors, data under the ODbL" plus per-place attribution |
| Scale | 1000 m radius tiles, 1 unit = 1 metre — far too large for a 20-cell merge board |
| Fit | **Poor** — real-world geography contradicts the fictional woodland hollow tone; ODbL share-alike restricts data redistribution; scale mismatch with merge board |
| Decision | REFERENCE_ONLY — not imported, not shipped |

### 2. D:\Estudio/game-dev/assets/blendswap

| Attribute | Observation |
|-----------|-------------|
| Content | Empty directory |
| Decision | SKIP — no assets present |

### 3. D:\Estudio/game-dev/knowledge, game-study, GameKnowledge, _work

| Attribute | Observation |
|-----------|-------------|
| Content | Knowledge bases, study materials, incident/audit notes — no game assets |
| Decision | SKIP — not game content |

## Fallback Design

**Layout contract** (versioned, so a licensed map can be added later):

| Element | Description |
|---------|-------------|
| Board | 5×4 grid of 80×80 stud cells, centered on screen |
| Hollow background | Forest green (RGB 34,139,34) ground plane with ProceduralSky |
| Decoration sockets | 6 named attachment points around board perimeter for visible decorations |
| Rival entrance | Archway/figure at board edge labeled "Rival Hollow" |
| Camera framing | Orthographic-ish view showing full board + HUD + rival approach |

**No geographic dataset is needed** to calculate moves, rewards, or saves. World geometry is separate from the economy grid.

## Provenance

- Source: D:\Estudio (read-only inspection, no modifications)
- Best alternative: world-map — rejected due to license (ODbL share-alike), tone mismatch (real cities vs fictional woodland), scale mismatch
- Effect on playable: None — original woodland layout from Roblox primitives

## License Notice

No D:\Estudio code or data is used in Payback Town. If world-map is ever integrated in a future release, ODbL 1.0 attribution must be displayed and data derivatives shared under ODbL.