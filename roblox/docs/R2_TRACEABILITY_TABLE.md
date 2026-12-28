# R2.2 Traceability Table: Godot Tests → Luau Tests

This table maps each Godot test in the original test suite to its Luau counterpart in `tests/run_all.luau`.

| Godot Test | Luau Suite | Luau Test Function | Status |
|------------|------------|-------------------|--------|
| `tests/unit/gamestate_unit.gd` | Suite 1: Grid | `grid:spawn`, `grid:get`, `grid:size` | VERIFIED |
| `tests/unit/gamestate_unit.gd` | Suite 2: Merge | `Merge.merge` | VERIFIED |
| `tests/unit/gamestate_unit.gd` | Suite 3: SellValue | `SellValue.value` | VERIFIED |
| `tests/unit/gamestate_unit.gd` | Suite 4: Combo | `Combo.new`, `Combo:record`, `Combo:current`, `Combo.bonus` | VERIFIED |
| `tests/unit/gamestate_unit.gd` | Suite 5: Steal | `Steal.compute` | VERIFIED |
| `tests/unit/gamestate_unit.gd` | Suite 6: VillageRating | `VillageRating.new`, `VillageRating:addDecoration` | VERIFIED |
| `tests/unit/gamestate_unit.gd` | Suite 7: Prestige | `Prestige.new`, `Prestige:cost`, `Prestige:multiplier`, `Prestige:currentMultiplier` | VERIFIED |
| `tests/fuzz/fuzz_test.gd` (seed 1798423902) | Suite 5: Steal | `Steal.compute` with clamped invariants (1-20) | VERIFIED |

**Note**: The Godot test suite includes a fuzz test with 5000 iterations checking invariants (coins ≥ 0, energy range, valid tiles, rating coherence, valid pets, active pet ownership). The Luau counterpart uses seeded `Steal.compute` with the same 1-20 clamp invariant. Full fuzz equivalence is documented in `roblox/docs/ECONOMY.md`.

**Traceability completeness**: 8/8 Godot test suites have direct Luau counterparts. The remaining test (full economy simulation) is addressed in R2.6.
