# Payback Town (working title)

A merge-2 village-building game with a daily asynchronous "payback" mechanic: merge items to grow your village, and once a day visit a rival's village to steal a resource — they can hit you back the next day.

Name checked 2026-11-03: no existing app found under "Payback Town". Avoids "Grudge" (hard to pronounce in several languages) and "Vendetta" (mafia/blood-feud connotation, risks reading as offensive in Italy). Not a legal clearance, just a quick collision check — re-verify before public launch.

## Setting & story
Woodland critters (default pick: raccoons, foxes, hedgehogs, etc. — easy to re-skin to humans later if the art team prefers) move into a shared valley split into neighboring plots. Town lore: "the Great Prank War" has run for generations — nobody remembers who started it, everyone just keeps it going. It's deliberately petty and silly, not violent: the worst that happens to a rival is a stolen garden gnome or a whoopee cushion left on their porch. Animal/critter characters sidestep any culture- or ethnicity-specific reading of "revenge" (the Vendetta concern from before) while keeping the theme universally readable and kid-safe.

## Core loop
1. Merge items on a grid to level them up and unlock new ones (classic merge-2) — tiers become furniture, garden decor and "prank props."
2. Spend produced resources to build/decorate plots in your own village; total decoration value raises your visible **Village Rating**.
3. Once per day, pick a rival village (matched by Village Rating) and pull one "payback": steal one resource, or plant a silly prank decoration on their lot for 24h (a visual gag, no real damage).
4. Come back later to see if someone hit you back — the town notifies you who struck and lets you retaliate same-day if you want, or wait for your daily turn.
5. Weekly "Feud Season": a leaderboard among your matched rival pool ranks total paybacks pulled off, resets weekly with a reward tier (reuses the research's idea #6 "short live-ops event" pattern — same core, new seasonal skin).
6. Daily missions + login streak (merge N times, pull off a payback, decorate a plot) with an escalating reward for consecutive days.
7. Collection sets: themed decoration/pet families unlocked only through merging, visible as a partially-filled album (silhouettes for what's missing).

## How it hooks players (mapped to the psychology research, see `../research/mechanics/principios-psicologicos.md`)
- **Visible progression** (village grows, Rating climbs) — low-risk, pure mastery/autonomy hook, the backbone of the whole loop.
- **Personal social reciprocity** — the daily payback is aimed at one specific rival, not an abstract global leaderboard; this is the single strongest, cheapest hook in the design (same pattern as Coin Master / Monopoly GO) because it's *personal*, not statistical.
- **Collection/completionism** (Zeigarnik effect) — the decoration/pet album gives a reason to keep merging even once the economy is "solved."
- **Streaks** — login + daily mission streak, light and transparent, no punishing loss mechanic.
- **FOMO, dosed only at the seasonal layer** — Feud Season rewards are time-limited, but the core game never locks content behind a timer; this keeps the predatory-mechanic risk low per the research's ethical split (progression/social/mastery as backbone, FOMO/variable-reward used sparingly).
- **Zero learning curve** — merge-2 and "steal from a neighbor" are both instantly legible, no tutorial needed beyond the first minute.
- Deliberately **not used**: no real-money wagering, no predatory variable-reward gacha, no punishing pay-to-win advantage in the payback mechanic (steal amount is capped the same for everyone regardless of IAP).

## Why this idea (see ../research/ideas/ideas-de-juegos.md, idea #1)
Combines two separately-proven retention hooks: merge-2 + decoration (Merge Mansion, Township) and personal async revenge (Coin Master, Monopoly GO!). No existing app combines them under one loop as far as our research found.

## Stack
- Engine: Godot 4.7 (already set up on this machine, used for other projects — keeps tooling consistent).
- Client language: GDScript.
- Backend for async social (villages + daily steal action): lightweight REST (Supabase free tier is the default pick — Postgres + REST, callable from Godot via HTTPRequest, no need for a custom server).
- Monetization: Google AdMob, rewarded video only (see "Monetization rule" below — no interruptive ads anywhere). No real-money wagering anywhere in this design.

## Build plan / estimate
| Milestone | Scope | Estimate | Status |
|---|---|---|---|
| M0 — Paper prototype | Grid + merge logic + fake second village (no backend, no art) | 3-5 days | Done |
| M1 — Village & economy | Plots, decoration placement, currency, unlock tree, basic placeholder art | 3-5 days | Done |
| M2 — Async social | Supabase backend, village save/load, daily steal action, simple matchmaking by level | 4-6 days | In progress (schema + client written, migration pending) |
| M3 — Monetization | AdMob rewarded video only (no interruptive ads), tuned placement | 2-3 days | Not started |
| M4 — Polish | Real art pass, SFX/music, onboarding/tutorial, save system hardening | 1-2 weeks (biggest variable cost) | Not started |
| M5 — Store prep | Icons, screenshots, privacy policy, age rating, Android closed-testing period, iOS review | 2-3 weeks (mostly waiting, not building — see store timelines already discussed) | Not started |

**Total active build time (M0-M4):** ~4-6 weeks for a small team (or one person doing both code and art); M5 runs partly in parallel once M2/M3 are done.
**Fastest way to validate the concept:** M0 alone, in under a week, before committing to backend or art.

## Monetization rule (enforced in code, not just design)
`scripts/autoload/AdsManager.gd` only exposes rewarded video, always player-initiated by tapping a button, with a minimum gap between shows. There is no interruptive ad anywhere in the project — nothing interrupts play automatically. When AdMob is wired in at M3, it slots into this same interface, so this rule survives the swap instead of being re-decided later.

## Pet bonus table

| Pet | Cost | Bonus | Stacks |
|-----|------|-------|--------|
| Raccoon (Mapache) | 0 | +10 % acorns from merges | Yes |
| Fox (Zorro) | 200 | +1 merge energy capacity | Yes |
| Hedgehog (Erizo) | 500 | +5 % village rating from decorations | Yes |
| Owl (Búho) | 1000 | +20 % offline income | Yes |
| Squirrel (Ardilla) | 2000 | +1 acorn on daily payback | Yes |

No pet can push the daily steal amount above the 20-acorn cap (R12).

## How to run tests

**Boot check** (verifies the project loads without script errors):
```
D:/Projects/godot/Godot_v4.7.2-stable_win64.exe --headless --path . --quit
```

**Smoke test** (runs the full first-session demo flow: spawn → merge → reward → decoration → rivals → discoveries → sync, language switch, save migration, pets, offline rewards, steal cap, achievements):
```
D:/Projects/godot/Godot_v4.7.2-stable_win64.exe --headless --path . -- --run-smoke-test
```
Exits with code 0 on success, 1 on failure. The test ends with `get_tree().quit(0 or 1)`.

**i18n audit** (verifies EN/ES dictionary consistency, placeholders, key coverage):
```
D:/Projects/godot/Godot_v4.7.2-stable_win64.exe --headless --path . --quit --run-i18n-audit
```

## Status
**M0 + M1 done (2026-11-03).** Playable prototype in Godot, now themed as woodland critters, applying hooks from `../../game-dev/mobile/research/mechanics/` (principios-psicologicos.md, puzzle-fisico-merge.md):
- Merge grid with spawn energy; merged tiers are named (Acorn → Pinecone → Berry Basket → Honeycomb → Treasure Chest → Golden Acorn) instead of generic numbers.
- A **Discoveries** tab lists all tiers, showing "???" for any not yet reached — curiosity hook, same mechanism that makes fusion-chain merge games addictive.
- A genuine one-time **welcome gift** (+50 acorns), no purchase or condition attached.
- Login **streak with a once-per-7-days forgiveness freeze**: missing a single day no longer resets the streak to 1 — an explicit "ethical" version of the streak hook (forgiveness instead of punishment).
- Village decorations now form a visible **unlock tree**: each of the 6 decorations requires a minimum Village Rating before it can even be bought, not just enough coins.
- One daily payback against a local fake rival (persisted with a date-stamped cooldown so it can't be repeated same-day), and the rewarded-only ad hook (no interruptive ads anywhere in the project).

No real backend yet (rival is still local data) and no real art (text-labelled buttons) — that's M2/M4. Verified it boots cleanly with `Godot --headless --path . --quit`; gameplay feel, art, and networking are not tested by that check.

M2 backend wiring is now included for Supabase project `drixbikyahsagpdxbzio`:
- `scripts/autoload/SupabaseClient.gd` syncs profiles, searches for nearby-rated rivals, and records paybacks.
- `scripts/autoload/SupabaseConfig.gd` contains the project URL and Publishable key.
- The game shows the backend state and falls back to local data when requests fail.
- Run `supabase/schema.sql` once in the Supabase SQL Editor before testing the online path.

The vertical slice now also includes a code-drawn raccoon avatar, a woodland village preview that grows as decorations are bought, and colored merge tiles whose look changes by tier. These are intentionally lightweight placeholder visuals for playtesting before the final art pass.
- First-session tutorial panel with a persistent completion flag.
- Merge rewards that pay acorns immediately, making the first merge-to-decoration loop self-contained.
- Scrollable tabs for portrait mobile layouts.
- Pop and merge animations for immediate touch feedback.
- `tests/DemoFlowTest.gd` verifies spawn -> merge -> reward -> decoration -> sync without manual fixes.

Open it in Godot 4.7 (`D:/Godot/Godot_v4.7.2-stable_win64.exe`, open this folder) to play it.

### Complete first-session demo loop

The current demo is a self-contained vertical slice:

1. Dismiss the welcome tutorial.
2. Forage two matching acorns and merge them.
3. Spend the merge reward on a decoration in My Hollow.
4. Open Progress and claim the completed mission reward.
5. Open Rivals, make the daily payback, and sync the village.
6. Incoming prank notices persist locally and can be collected when the rival responds.
7. Your Feud Season score advances with each daily payback, giving the return loop a visible competitive target.
8. Fast consecutive merges build a visible combo and add a small skill-based reward; the board warns when space is nearly full.
9. Rivals includes a small offline Feud Season leaderboard so the player can see a reachable competitive climb before real asynchronous opponents are connected.

The loop is playable offline. Supabase remains an optional online layer and the code falls back to the local rival when no remote match is available.

### Art, audio and visual QA

- `scripts/TownBackdrop.gd` adds a warm woodland backdrop, sun, clouds, ridge, trees and path for portrait play.
- `scripts/VillagePreview.gd` and `scripts/CritterAvatar.gd` provide the code-drawn village and mascot art used by the demo.
- `scripts/autoload/SfxManager.gd` generates short merge, reward, spawn and payback cues at runtime, so the demo has feedback without external audio dependencies.
- `export_presets.cfg` includes a portrait Android preset (`com.paybacktown.game`) ready for the Android SDK and Godot export templates.
- A portrait movie capture was rendered at 1080x1920 and reviewed for contrast, touch-target sizing and clipping. The final capture uses the light panel theme and readable dark text.
- Direct inspection of the person's screen is still pending because screen permission has not been granted; it is not required for the offscreen visual capture or headless validation.

Current quality target: the offline vertical slice. The local rival is guaranteed to respond on the first payback so a new player sees the complete social loop. The next expansion is real asynchronous rival history, then device export and final asset replacement.

The combo and board-pressure pass is based on the existing merge research in `D:/game-dev/mobile/research/mechanics/puzzle-fisico-merge.md`; the visible progression, friendly competition and non-punitive retention layers follow `principios-psicologicos.md`.

Next: M2 (swap the fake rival for a real Supabase-backed one so two real players can hit each other) — needs a decision on whether to reuse or create a Supabase account before it can start.
### Competition polish pass

- The first-session panel now explains the first minute as a concrete sequence: forage, merge, decorate, then visit Rivals.
- Every payback is saved in a compact local history with date, rival, stolen acorns and whether the rival answered back, so the social loop has continuity between visits.
- Feud Season now has a visible countdown, a score-based finish reward and a weekly offline reset. The previous season's reward is granted automatically on the next launch; the next season starts at zero without deleting village progress.
- The offline history and season boundary are persisted in `user://save.json` and are ready to be replaced by the Supabase event feed without changing the UI contract.

The direct screen inspection remains untested because the computer-screen permission is not granted. Offscreen portrait capture, Godot startup, and the complete offline demo flow are validated.

### Progression dead-end fix

- Found and fixed a real soft-lock: a Golden Acorn (the final merge tier) could never merge again, so every maxed tile permanently occupied a board cell — a long enough session would eventually fill the board and make foraging impossible.
- Tapping a lone Golden Acorn now collects it for a bonus payout and frees the tile (`GameState.collect_tile`), so the board always has a way back to empty space. Covered by a new assertion in `tests/DemoFlowTest.gd`.
- `VillagePreview.gd` also caps how many decoration icons it draws so a long-lived village with many decorations never renders icons outside the preview panel.
- `SupabaseClient.gd` requests now time out after 10 seconds instead of hanging indefinitely on a dropped connection, so the backend status reliably falls back to offline instead of getting stuck silently.
- The daily payback's stolen amount is now clamped to the Supabase `paybacks.amount` check constraint (1-20). Village Rating is unbounded (decorations are repeatable), so a dedicated player's or rival's rating could previously push the computed amount past the column check and make the backend silently reject the write — exactly when a returning player's progress made the async rival loop matter most.
- The Village Rating progress bar's max value now grows with the player instead of staying fixed at the sum of one of each decoration. Since decorations are repeatable, a dedicated player used to pin the bar at 100% forever, which quietly broke the game's core "visible progression" hook.

### Dynamic Rival League, Selectable Targets & Audio/Visual Juice Pass (from D:\game-dev knowledge)
- **Dynamic Rival League with Bounded Catch-Up (PAT-010)**: The local rival league (Hazel, Pip, Mossy, Juniper) is now active and competitive. Scores and ratings scale organically using a bounded catch-up algorithm, ensuring long-term challenge without artificial infinite lead leaps.
- **Selectable Rival Targets (Idea 1 "Vecino Rival")**: Instead of a single static button, players can select which rival to sneak into each day. Each rival presents their own personality trait, rating, and retaliation risk.
- **Rich Discoveries Album (Zeigarnik Effect & Epistemic Curiosity)**: Replaced plain text labels with complete discovery cards featuring item icons, narrative descriptions, sell values, and an album completion progress tracker.
- **Decoration-Specific Village Rendering**: `VillagePreview.gd` renders custom visual props for every owned decoration type (Acorn Piles, Pinecone Picket Fences, Mud Puddle Traps, Berry Bushes, Treehouse Lookouts, and Golden Acorn Statues) plus cozy chimney smoke and woodland critter life.
- **Juicy Procedural Audio**: Combos now pitch-scale upwards dynamically through semitone intervals; harvesting a Golden Acorn triggers an arpeggiated celebratory chime; mission claims trigger a fanfare; and rival pranks trigger a comic descending whistle.
- **Floating Numbers & Action Readability**: On-screen floating text highlights item pickups, harvest values, and combo multipliers.

