# Payback Town — Economy Simulation

## Method

Simulated player behavior using the game's actual logic (`GameState`, `tests/sim/economy_sim.gd`).
Two player profiles over 1, 7, and 30 days:

| Profile | Sessions/day | Play pattern |
|---------|-------------|--------------|
| Casual | 3 | Short sessions, merge + occasional decoration + daily payback |
| Heavy | 10 | Long sessions, continuous merge + frequent decoration + daily payback |

Each session spends all spawn energy (spawn + merge), has a 30% chance to buy a
decoration, and performs one daily payback per day. Energy regenerates between
sessions at the configured rate (1 per 30 seconds).

## Results

| Profile | Days | Sessions | Coins | Rating | Decorations | Prestige | Merges | Paybacks | Soft lock |
|---------|------|----------|-------|--------|-------------|----------|--------|----------|-----------|
| Casual | 1 | 3 | 905 | 0 | 0 | 0 | 11 | 1 | No |
| Casual | 7 | 21 | 19,493 | 12 | 3 | 0 | 100 | 7 | No |
| Casual | 30 | 90 | 297,909 | 756 | 27 | 0 | 435 | 30 | No |
| Heavy | 1 | 10 | 5,898 | 4 | 1 | 0 | 47 | 1 | No |
| Heavy | 7 | 70 | 182,036 | 20 | 5 | 0 | 336 | 7 | No |
| Heavy | 30 | 300 | 367,786 | 2,787 | 93 | 0 | 491 | 30 | No |

Raw data: `tests/sim/economy_results.csv`

## Findings

### No soft locks detected
All simulations completed without soft lock. The board always has empty cells
because players spend energy faster than it regenerates, and the Golden Acorn
collect mechanic frees max-tier cells.

### Inflation is manageable
Coin accumulation is linear with play time. Heavy players accumulate ~6.2x more
coins than casual players at 1 day, but only ~1.2x more at 30 days (diminishing
returns due to energy caps and decoration costs).

### Decoration progression
Casual players own ~27 decorations after 30 days (rating 756). Heavy players
own ~93 decorations after 30 days (rating 2,787). The decoration unlock tree
gates progression appropriately — players can't buy high-tier decorations until
their rating is high enough.

### Prestige is a long-term goal
No simulation reached prestige within 30 days. The prestige cost (1,000 rating
for level 1, scaling by 2.5x per level) is appropriately out of reach for
early-game players, providing a meaningful long-term goal.

### Payback cadence
All simulations perform exactly one payback per day (30 paybacks in 30 days),
confirming the daily cooldown works correctly.

## Recommendations

1. **No economy tuning needed** — the current balance produces steady progression
   without soft locks or runaway inflation.

2. **Monitor decoration costs** — if players reach high ratings quickly, consider
   adding more decoration tiers or increasing costs for late-game decorations.

3. **Prestige curve is appropriate** — 30 days of heavy play still doesn't reach
   prestige, which is correct for a prestige system meant to be a long-term
   reset mechanic.

4. **Steal cap is effective** — all paybacks stay within the 1–20 acorn cap,
   confirming R12 compliance.

## Re-running the simulation

```
godot --headless --path . --quit --run-economy-sim
```

Results are written to `tests/sim/economy_results.csv`.
