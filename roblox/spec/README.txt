Spec files for Payback Town Roblox port.
Origin: Godot 4.7 prototype at github.com/xabiervc/payback-town, branch main.
Commit: reference for spec snapshot (update when spec changes).
Version: 1 (initial port spec).

File list:
- economy.json: Full economy data (grid, spawn, tiers, decorations, pets, seasonal events, prestige, achievements, missions, rivals, caps, save version). Copy of data/economy.json.
- tier_table.json: Tier sell values and names (tiers 0-6).
- i18n_en.json: English localization strings (all player-facing text).
- i18n_es.json: Spanish localization strings (all player-facing text).
- achievements.json: All 15 achievement definitions with id, name, tier, reward, target, stat.
- missions.json: Merge, decorate, payback missions.
- pets.json: 5 pet definitions with id, name_key, icon, description_key, cost, bonus_type, bonus_value.
- seasonal.json: 6 seasonal event definitions with id, name_key, bonus_forage, bonus_merge, special_reward.
- rivals.json: 4 rival definitions with id, name, rating, score, trait, retaliation.
- decorations.json: 6 decoration definitions with name, cost, rating, unlock_rating.

All spec values are derived from the Godot prototype source code at scripts/autoload/GameState.gd and scripts/data/economy.json.
For detailed source citations, see validate_spec.ps1.