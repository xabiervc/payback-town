# D:\Estudio Inventory

Inventory of `D:\Estudio` — a local read-only reference area inspected for reusable game assets and knowledge. Nothing from `D:\Estudio` is imported, adapted, or referenced in Payback Town. This document records what was inspected and the disposition of each item.

## Top-level areas

| Area | Content | Usable for Payback Town? | Disposition |
|------|---------|--------------------------|-------------|
| `GameKnowledge/` | Local technical & design library for game creation (canon knowledge, tools, study refs). Git is local only; no remote/push. | No — knowledge library, not game assets | SKIP — reference only |
| `_work/` | Mission docs, audit incidents (INC-009…INC-015), status files, plans, queue, dashboard. | No — operational notes | SKIP — not game content |
| `game-dev/` | Broad game-dev area: assets, docs, examples, knowledge, patterns, tools, tech-notes, postmortems, market-intel, mobile, urban_lab, etc. | No game assets found relevant | SKIP |
| `game-study/` | Analysis, binaries, docs, examples, knowledge, refs, repos, tools — study material. | No — study-only | SKIP |
| `world-map/` | OpenCities World Map v2 — 304 real-world city/park GLB tiles + data (ODbL 1.0 data, MIT code). | No — license + tone + scale mismatch | REFERENCE_ONLY — rejected |

## GameKnowledge (reference library)

- `knowledge/` — canon: index, project map, decisions, guides, fichas (technique cards), pattern cards, sources, context packages, decision log.
- `tools/` — validation/build/maintenance tools (`kb_build.py`, `kb_lint.py`, `kb_links.py`, `kb_view.py`).
- `study/` — research material referencing heavy material in `D:\GS_RE`; not canon, not redistributed.
- Rules: no copying of assets/music/text/code from referents; study-only for GPL code; no modification of game repos without explicit order.

Relevance to Payback Town: design guidance only (principles, never assets). Payback Town's woodland hollow tone and original-layout fallback stand on their own.

## _work (operational notes)

Contains `MISSION.md` + amendments 2–7, 9; `PLAN.md`, `QUEUE.md`, `STATUS.md`, `DASHBOARD.md`, and incident notes INC-009…INC-015 plus `INC-rc2-audit-loss.md`. These are operational/audit records for a separate effort, not game content for Payback Town. No assets.

## game-dev (broad area)

Directories inspected: `.claude`, `.codex`, `assets/`, `docs/`, `examples/`, `knowledge/`, `loops/`, `market-intel/`, `mobile/`, `patterns/`, `postmortems/`, `rc2-bundle-test/…`, `scripts/`, `study/`, `tech-notes/`, `tools/`, `urban_lab/`, plus `archive/` and temp audit dirs. No game assets relevant to Payback Town were found. `assets/blendswap` is empty (see asset_reuse_report.md).

## game-study (study-only)

`analysis/`, `binaries/`, `docs/`, `examples/`, `knowledge/`, `propuesta_gameknowledge/`, `refs/`, `repos/`, `tools/`, plus `estado.md`. Study material only — no assets to import.

## world-map (OpenCities World Map v2) — REJECTED

Inspected `D:\Estudio/world-map/`. Contains:
- `data/` — 304 places (290 cities, 14 parks, 56 countries): `places.json`, `cities.json`, `parks.json`, `world.geojson`, `game-places.json`, `godot-places.json`, `stats.json`.
- `dist/glb/` — 304 low-poly GLB tiles (~1.73 GB total), `world.glb`, `glb-manifest.json`, `roadgraph.json`.
- `src/` — JS, Godot 4, Unreal Engine 5 loaders; `tools/`, `viewer/`.
- `licenses/`, `ATTRIBUTION.md`, `NOTICE.md`, `LICENSE`.

Licensing:
- Data (`data/`, `dist/`): ODbL 1.0 (share-alike for data derivatives).
- Code (`src/`, tools): MIT.

Reasons rejected (full detail in `roblox/docs/asset_reuse_report.md`):
1. **License** — ODbL share-alike requires visible credit and sharing data derivatives under ODbL; conflicts with shipping a self-contained Roblox experience.
2. **Tone mismatch** — real-world geography contradicts the fictional woodland-hollow "pranks" kid-safe tone.
3. **Scale mismatch** — 1000 m radius tiles (1 unit = 1 metre) vs Payback Town's 5×4 grid of 80×80 stud cells.
4. **Not needed** — world geometry is separate from the economy grid; no geographic dataset is required to calculate moves, rewards, or saves.

Decision: ORIGINAL FALLBACK. Payback Town ships a compact original woodland layout built from Roblox-native primitives (Parts, MeshParts with default materials, ProceduralSky, PointLights).

## Provenance

- Source: `D:\Estudio` (read-only inspection, no modifications).
- No `D:\Estudio` code or data is used in Payback Town.
- If world-map is ever integrated in a future release, ODbL 1.0 attribution must be displayed and data derivatives shared under ODbL (see `roblox/docs/asset_reuse_report.md`, `roblox/docs/WORLD_MAP_DECISION.md`).
