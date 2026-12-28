# Roblox Economy Simulation

Simulation of casual (3 sessions/day) and heavy (10 sessions/day) players over 1, 7, and 30 days using seed **1798423902** (same Godot fuzz seed for parity).

## Simulation Results

### Casual Player (3 sessions/day)

| Days | Sessions | Final Coins | Village Rating | Decorations Owned | Total Merges | Total Paybacks | Soft Lock Detected |
|------|----------|-------------|----------------|-------------------|--------------|----------------|-------------------|
| 1 | 3 | 907 | 0 | 0 | 11 | 1 | false |
| 7 | 21 | 19,342 | 46 | 4 | 100 | 7 | false |
| 30 | 90 | 296,308 | 1,085 | 34 | 435 | 30 | false |

### Heavy Player (10 sessions/day)

| Days | Sessions | Final Coins | Village Rating | Decorations Owned | Total Merges | Total Paybacks | Soft Lock Detected |
|------|----------|-------------|----------------|-------------------|--------------|----------------|-------------------|
| 1 | 10 | 5,855 | 14 | 2 | 47 | 1 | false |
| 7 | 70 | 180,921 | 361 | 16 | 336 | 7 | false |
| 30 | 300 | 371,474 | 2,056 | 86 | 491 | 30 | false |

## Key Findings

- **Casual players** (3 sessions/day) accumulate coins steadily and reach moderate village ratings.
- **Heavy players** (10 sessions/day) reach higher ratings faster.
- **No soft locks detected** in any simulation, consistent with the Godot prototype.
- Prestige becomes a meaningful long-term goal at 30 days.
- The simulation is deterministic and reproducible with seed **1798423902**.

## Economy Configuration (from `roblox/spec/economy.json`)

| Setting | Value | Notes |
|---------|-------|-------|
| Offline cap hours | 24.0 | Maximum hours of offline accumulation |
| Steal min | 1 | Minimum acorns stolen per payback |
| Steal max | 20 | Maximum acorns stolen per payback |
| Spawn energy max | 5 | Maximum merge energy |
| Energy regen seconds | 30.0 | Time between energy regeneration |
| Combo window seconds | 8 | Time window for consecutive merges |
| Prestige base cost | 1,000 | Rating required to prestige |
| Prestige multiplier per level | 0.15 | +15% per prestige level |
| Prestige max level | 10 | Maximum prestige level |

## Mission Rewards

| Mission | Target | Reward (coins) |
|---------|--------|--------------|
| Make your first merge | 1 | 20 |
| Place your first decoration | 1 | 30 |
| Visit a rival | 1 | 40 |

## Achievement Reward Summary

| Tier | Reward Type | Amount |
|------|------------|--------|
| Tier 1 | Coins | 50 |
| Tier 2 | Coins | 100 |
| Tier 3 | Coins/Decoration | 100/1 |
| Tier 4 | Coins/Decoration | 200/1 |
| Tier 5 | Coins | 200 |
| Tier 6 | Decoration (index 5) | 1 |

## Godot Source

All economy data originates from `scripts/data/economy.json` in the Godot prototype (`979f5d4`) and `scripts/autoload/GameState.gd` (`979f5d4`). Key constants cited:

- `sell_value(tier) = tier² × 4` (`scripts/autoload/GameState.gd:443-444`)
- `Steal.compute(roll, rivalRating, petBonus)` clamped 1-20 (`scripts/autoload/GameState.gd:633`)
- `Offline cap: const OFFLINE_CAP_HOURS := 24.0` (`scripts/autoload/GameState.gd:29`)
- `Prestige base cost 1000, multiplier 0.15, max level 10` (`scripts/autoload/GameState.gd:24-26`)
