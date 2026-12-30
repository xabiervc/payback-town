# Art Guide — Payback Town

Visual direction for the Roblox port. Payback Town uses original Roblox-native assets only — no external art imports (see `roblox/docs/asset_reuse_report.md`, `roblox/docs/WORLD_MAP_DECISION.md`).

## Setting & tone

- **Setting:** Fictional woodland hollow — a compact merge-2 village board surrounded by forest.
- **Tone:** Kid-safe, gentle, whimsical. Interactions are framed as "pranks," not theft or conflict. No pay-to-win, no real-money wagering, no realistic violence.
- **Palette anchor:** Forest green (RGB 34,139,34) ground plane; warm accent colors for decorations and UI.

## Layout contract (versioned)

| Element | Specification |
|-----------|---------------|
| Board | 5×4 grid of 80×80 stud cells, centered on screen |
| Hollow background | Forest green (RGB 34,139,34) ground plane with ProceduralSky |
| Decoration sockets | 6 named attachment points around board perimeter for visible decorations |
| Rival entrance | Archway / figure at board edge labeled "Rival Hollow" |
| Camera framing | Orthographic-ish view showing full board + HUD + rival approach |

## Asset source

- Roblox-native primitives only: Parts, MeshParts with default materials, ProceduralSky, PointLights.
- No textures, meshes, or audio imported from `D:\Estudio` or any external source.
- A licensed map may be added later under the versioned layout contract (see `roblox/docs/asset_reuse_report.md`).

## UI style

- Built from code by `roblox/StarterGui/PaybackUI/UIBuilder.luau` (no prebuilt `.rbxm` UI assets).
- HUD shows coins, energy, rating, day streak.
- Decoration panel shows purchased items in the hollow panel around the board.
- All player-facing strings come from `roblox/ReplicatedStorage/Payback/I18n/EN.luau` and `ES.luau` (EN/ES only). No hardcoded text literals.

## Verification pending

- Studio playtest to confirm the layout contract renders as specified (R4.4 / R7.1 — OWNER-ACTION, see `roblox/docs/OWNER_ACTIONS.md`).
- Touch targets ≥ 48px, safe areas, mobile responsive (ui.5 — not yet checked).
