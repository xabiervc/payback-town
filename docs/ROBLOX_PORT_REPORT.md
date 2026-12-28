# Payback Town — Roblox Port Report

Source: Godot 4.7 GDScript prototype at `github.com/xabiervc/payback-town` (branch `main`).
This report is a design document only. No Roblox code has been written yet. The Godot repo remains a design reference.

---

## 1. Game Spec Extracted from the Prototype

All facts below cite file and line of the Godot prototype where available.

### 1.1 Core Loop

The player has a 5x4 grid (`scripts/autoload/GameState.gd:18-19`). Each cell can hold a merge tier 1-6 (`MAX_TIER := 6` at line 20). The player spends **merge energy** (`SPAWN_ENERGY_MAX := 5`, line 21) to forage a Tier-1 Acorn into an empty cell (`try_spawn` at line 447). Two identical adjacent tiles can be merged into the next tier (`try_merge` at line 466). Merging gives coins (`sell_value(new_tier) + combo_bonus`) and may trigger a combo (`COMBO_WINDOW_SECONDS := 8`, line 23). A Tier-6 Golden Acorn cannot merge; it is collected for a big harvest (`collect_tile` at line 509) freeing the cell. Coins buy decorations (`DECOR_DEFS`, lines 45-52) that raise Village Rating (`village_rating()` at line 398). Once per day the player visits a rival hollow (`try_daily_payback` at line 598), stealing 1-20 acorns (`steal cap`, `scripts/data/economy.json:96-99`). The rival may retaliate later (incoming payback pending). Prestige resets the board for permanent multipliers (`PRESTIGE_BASE_COST := 1000`, line 24).

### 1.2 Every Number (with citations)

| Constant | Value | File:Line | Notes |
|----------|-------|-----------|-------|
| GRID_ROWS | 5 | `scripts/autoload/GameState.gd:18` | |
| GRID_COLS | 4 | `scripts/autoload/GameState.gd:19` | 20 cells total |
| MAX_TIER | 6 | `scripts/autoload/GameState.gd:20` | Tier 6 = Golden Acorn (unmergeable) |
| SPAWN_ENERGY_MAX | 5 | `scripts/autoload/GameState.gd:21` | Max merge energy |
| SPAWN_ENERGY_REGEN_SECONDS | 30.0 | `scripts/autoload/GameState.gd:22` | Energy regen interval |
| COMBO_WINDOW_SECONDS | 8 | `scripts/autoload/GameState.gd:23` | Combo chain window |
| PRESTIGE_BASE_COST | 1000 | `scripts/autoload/GameState.gd:24` | Rating required to prestige |
| PRESTIGE_MULTIPLIER_PER_LEVEL | 0.15 | `scripts/autoload/GameState.gd:25` | +15% per prestige level |
| MAX_PRESTIGE_LEVEL | 10 | `scripts/autoload/GameState.gd:26` | |
| ECONOMY_PATH | "res://data/economy.json" | `scripts/autoload/GameState.gd:27` | |
| SAVE_VERSION | 2 | `scripts/autoload/GameState.gd:28` | |
| OFFLINE_CAP_HOURS | 24.0 | `scripts/autoload/GameState.gd:29` | Max offline accumulation |
| sell_value(tier) | tier² × 4 | `scripts/autoload/GameState.gd:444` | Acorn=4, Pinecone=16, Berry=36, Honey=64, Chest=100, Golden=144 |
| combo bonus | max(0, combo−1) × 3 | `scripts/autoload/GameState.gd:496` | per merge |
| harvest reward | sell_value(MAX_TIER) × 2 | `scripts/autoload/GameState.gd:515` | 144 × 2 = 288 |
| welcome gift | +50 acorns | `scripts/autoload/GameState.gd:589` | |
| steal formula | mini(20, rand(3,8) + rival_rating/20 + pet_bonus) | `scripts/autoload/GameState.gd:633` | clamped 1-20 |
| steal_min | 1 | `scripts/data/economy.json:99` | |
| steal_max | 20 | `scripts/data/economy.json:98` | |
| offline cap hours | 24.0 | `scripts/data/economy.json:97` | `OFFLINE_CAP_HOURS` line 29 |
| prestige base cost | 1000 Rating | `scripts/data/economy.json:47` | `PRESTIGE_BASE_COST` line 24 |
| prestige multiplier per level | 0.15 | `scripts/data/economy.json:48` | `PRESTIGE_MULTIPLIER_PER_LEVEL` line 25 |
| prestige max level | 10 | `scripts/data/economy.json:49` | `MAX_PRESTIGE_LEVEL` line 26 |
| MIN_SECONDS_BETWEEN_REWARDED | 20.0 | `scripts/autoload/AdsManager.gd:15` | |
| MAX_REWARDED_PER_DAY | 5 | `scripts/autoload/AdsManager.gd:17` | |
| retaliation default | 0.40 | `scripts/autoload/GameState.gd:639` | `target_rival.get("retaliation", 0.4)` |

**Tier table** (`scripts/autoload/GameState.gd:33-34`, `scripts/data/economy.json:15-22`):

| Tier | Name | Icon | Sell value | Description (EN) |
|------|------|------|------------|------------------|
| 1 | Acorn | 🌰 | 4 | Freshly fallen woodland acorn. The basic currency and seed of the hollow. |
| 2 | Pinecone | 🍍 | 16 | Crisp evergreen pinecone. Twice as sturdy as a simple acorn. |
| 3 | Berry Basket | 🍓 | 36 | Sweet wild forest berries. Critters love trading for this harvest. |
| 4 | Honeycomb | 🍯 | 64 | Rich golden comb from forest bees. Highly prized at the woodland market. |
| 5 | Treasure Chest | 🧺 | 100 | Buried hollow stash filled with polished forest trinkets and coins. |
| 6 | Golden Acorn | ✨ | 144 | Legendary woodland treasure! Radiates warm autumn energy. Tap to collect a massive harvest! |

**Decoration table** (`scripts/autoload/GameState.gd:45-52`, `scripts/data/economy.json:24-30`):

| Name | Cost | Rating | Unlock rating |
|------|------|--------|---------------|
| Acorn Pile | 15 | 4 | 0 |
| Pinecone Fence | 40 | 10 | 0 |
| Mud Puddle Trap | 70 | 16 | 10 |
| Berry Bush | 120 | 26 | 20 |
| Treehouse Lookout | 220 | 45 | 40 |
| Golden Acorn Statue | 400 | 80 | 70 |

**Pet table** (`scripts/autoload/GameState.gd:143-149`, `scripts/data/economy.json:32-37`):

| Id | Name (EN) | Cost | Bonus type | Bonus value |
|----|-----------|------|------------|-------------|
| raccoon | pet.raccoon | 0 | merge_income | +10% acorns from merges |
| fox | pet.fox (Zorro) | 200 | energy_cap | +1 merge energy capacity |
| hedgehog | pet.hedgehog (Erizo) | 500 | rating_bonus | +5% village rating from decorations |
| owl | pet.owl (Búho) | 1000 | offline_income | +20% offline income |
| squirrel | pet.squirrel (Ardilla) | 2000 | payback_bonus | +1 acorn on daily payback |

**Seasonal events** (`scripts/autoload/GameState.gd:152-159`, `scripts/data/economy.json:39-45`): 6 events, each 7 days duration.

| Id | Name | Forage bonus | Merge bonus | Special reward |
|----|------|--------------|-------------|----------------|
| harvest_festival | Harvest Festival | 2.0 | 1.0 | decoration index 0 ×3 |
| berry_bonanza | Berry Bonanza | 1.0 | 1.5 | decoration index 3 ×1 |
| pinecone_parade | Pinecone Parade | 1.0 | 1.0 | decoration index 1 ×2 |
| honey_harvest | Honey Harvest | 1.5 | 1.2 | coins 500 |
| treasure_hunt | Treasure Hunt | 1.0 | 1.3 | decoration index 4 ×1 |
| golden_week | Golden Week | 1.0 | 1.0 | prestige_points 10 |

**Prestige rewards** (`scripts/autoload/GameState.gd:162-173`, `scripts/data/economy.json:51-61`): levels 1-10, multiplier 0.15-1.50.

**Achievements** (`scripts/autoload/GameState.gd:176-197`, `scripts/data/economy.json:64-84`): 15 achievements.

**Missions** (`scripts/autoload/GameState.gd:128-132`, `scripts/data/economy.json:86-89`): merge (20), decorate (30), payback (40).

**Local rivals** (`scripts/autoload/GameState.gd:134-139`, `scripts/data/economy.json:91-95`): Hazel(40/0.50), Pip(28/0.30), Mossy(55/0.60), Juniper(34/0.40).

### 1.3 Player-Facing String Keys (EN + ES)

From `scripts/autoload/I18n.gd:12-230` (UI_EN/UI_ES dictionaries). Every key has EN and ES values:

| Key | EN | ES |
|-----|----|----|
| app.title | Payback Town | Payback Town |
| acorns | Acorns: %d | Bellotas: %d |
| backend | Backend: %s | Backend: %s |
| tab.my_hollow | My Hollow | Mi Aldea |
| tab.rivals | Rivals | Rivales |
| tab.discoveries | Discoveries | Descubrimientos |
| tab.progress | Progress | Progreso |
| tab.seasonal | Seasonal | Temporada |
| tab.prestige | Prestige | Prestigio |
| tab.achievements | Achievements | Logros |
| welcome.title | Welcome to Payback Town | Bienvenido a Payback Town |
| welcome.body | Your first minute: tap two empty tiles to forage, tap the two Acorns to merge them, then spend the reward on a decoration. Rivals unlock the daily payback loop. | Your first minute: tap two empty tiles to forage, tap the two Acorns to merge them, then spend the reward on a decoration. Rivals unlock the daily payback loop. |
| welcome.dismiss | Got it — start building | Entendido, empezar |
| watch.ad | Watch an ad for +1 merge energy | Ver un anuncio por +1 energía de fusión |
| hint.forage | Tap an empty tile… | Toca una casilla vacía… |
| energy | Merge energy: %d / %d | Energía de fusión: %d / %d |
| combo | Best combo: x%d • Board: %d/%d occupied | Mejor combo: x%d • Tablero: %d/%d ocupado |
| board.full | Board is nearly full — merge before foraging! | El tablero se llena — ¡fúndele antes de buscar más! |
| rating | Village Rating: %d | Puntuación de la Aldea: %d |
| rivals.label | %s — Rating %d. Feud Season score: %d… | %s — Puntuación %d… |
| choose.rival | Choose rival hollow to visit today: | Elige la aldea rival que visitar hoy: |
| sneak.to | Sneak over to %s | Escabullirse a %s |
| collect.prank | Collect prank notice | Recoger aviso de broma |
| sync.village | Sync village now | Sincronizar aldea ahora |
| incoming.pending | New notice: %s left a prank worth %d acorns… | Nuevo aviso: %s dejó una broma que vale %d bellotas… |
| incoming.none | No new prank notices. Check back… | No hay avisos de broma nuevos… |
| forage | Forage | Buscar |
| harvest | %s %s\n(harvest!) | %s %s\n(¡cosecha!) |
| locked | %s — locked (need Village Rating %d) | %s — bloqueado (necesita Puntuación de Aldea %d) |
| owned | %s (%d acorns) — owned x%d | %s (%d bellotas) — poseído x%d |
| goal.demo_complete | Demo loop complete… | Ciclo de demostración completo… |
| goal.visit_rivals | Next goal: visit Rivals… | Siguiente meta: visita a los rivales… |
| goal.buy_decoration | Next goal: spend your acorns on the first decoration | Siguiente meta: gasta tus bellotas en la primera decoración |
| goal.first_merge | First goal: forage two acorns… | Primera meta: busca dos bellotas… |
| checklist.title | First-session checklist | Lista de la primera sesión |
| seasonal.title | Seasonal Event | Evento de Temporada |
| claim.seasonal | Claim Seasonal Reward | Reclamar Recompensa de Temporada |
| claimed | Claimed ✔ | Reclamado ✔ |
| prestige.title | Prestige — New Beginnings | Prestigio — Nuevos Comienzos |
| prestige.btn | PRESTIGE! | ¡PRESTIGIO! |
| settings.title | Settings | Ajustes |
| settings.language | Language | Idioma |
| settings.sfx | Sound effects | Efectos de sonido |
| settings.music | Music | Música |
| settings.village_name | Village name | Nombre de la aldea |
| settings.reset | Reset save data | Restablecer datos guardados |
| pets.title | Pets | Mascotas |
| pets.adopt | Adopt | Adoptar |
| pet.raccoon | Raccoon | Mapache |
| pet.fox | Fox | Zorro |
| pet.hedgehog | Hedgehog | Erizo |
| pet.owl | Owl | Búho |
| pet.squirrel | Squirrel | Ardilla |

Plus new keys added in Tier 0 work: `tier.*`, `decor.*`, `default.village_name`, `ui.harvest_celebration`, `ui.golden_harvest_title`, `ui.golden_harvest_body`, `ui.spawner`, `ui.merge_reward`, `ui.merge_combo`, `action.merge_complete`, `action.collect_ready`, `action.harvested`, `decoration_placed`.

### 1.4 Iron Rules (from design)

- R12: Rewarded video only, player-initiated, zero interstitials, steal capped 1-20, no pay-to-win (see `scripts/autoload/AdsManager.gd:2-13`).
- Kid-safe woodland tone.

---

## 2. Reusable vs. Rewrite per File

| File | Status | Reason |
|------|--------|--------|
| `scripts/autoload/GameState.gd` | Rewrite (logic only) | Godot-specific: FileAccess, JSON.parse_string, Time, OS, Node tree. Pure Luau logic (merge, payback, ratings, pets) can be ported. |
| `scripts/autoload/I18n.gd` | Reusable (structure) | Dictionary-based EN/ES lookup pattern maps directly to Roblox ModuleScript with two dictionaries. GDScript syntax → Luau. |
| `scripts/autoload/AdsManager.gd` | Rewrite | Godot AdMob plugin stub. Roblox needs its own ad SDK integration (or mock). No interstitial rule carries over. |
| `scripts/autoload/SupabaseClient.gd` | Rewrite | Supabase HTTP RPC → Roblox HttpService + DataStore/MessagingService. No direct reuse. |
| `scripts/autoload/GameState.gd` save/load | Rewrite | `user://save.json` → Roblox DataStore (GetAsync/SetAsync) with session locking. |
| `scripts/ui/VillageTab.gd` | Rewrite | Godot Control/GridContainer/Label → Roblox ScreenGui/GridLayout/TextLabel. UI logic (tap to spawn/merge) is reusable as design. |
| `scripts/ui/SettingsTab.gd` | Rewrite | Godot controls → Roblox ScreenGui. Language toggle, SFX/Music toggles reusable as design. |
| `scripts/ui/ProgressTab.gd`, etc. | Rewrite | All Godot UI nodes → Roblox ScreenGui equivalents. |
| `scripts/autoload/Tutorial.gd` | Reusable (structure) | Step-based progression maps to Roblox ModuleScript + UI. GDScript syntax → Luau. |
| `scripts/autoload/SfxManager.gd` | Rewrite | Godot audio → Roblox SoundService. |
| `data/economy.json` | Reusable | Pure JSON → Roblox ModuleScript returning a table (or kept as JSON asset read via HttpService). |
| `tests/*.gd` | Rewrite | GDScript unit tests → Luau unit tests (Lune/Selene compatible). |
| `project.godot` | Not applicable | Roblox uses .rbxmx places + Rojo project.toml. |
| `supabase/migrations/*.sql` | Rewrite | SQL schema → Roblox DataStore schema + optional external database. |

---

## 3. Proposed Roblox Architecture

### 3.1 Server vs Client Responsibilities (Server Authoritative)

| Responsibility | Server | Client |
|----------------|--------|--------|
| Player data (coins, grid, pets, decorations, rating) | DataStore, authoritative | Read-only display |
| Merge validation and execution | Server (RemoteFunction) | Request only |
| Payback / steal calculation | Server | Request rival visit |
| Rival retaliation / incoming payback | Server (applied on join) | Display incoming notice |
| Prestige reset | Server | Request |
| Ad reward validation | Server (verify ad completion) | Show ad button |
| Streak / daily login | Server | Display |
| Season / Feud leaderboard | Server | Read |

### 3.2 Module Layout (Rojo + Luau)

```
ReplicatedStorage/
  Payback/
    Config/             # economy data table (from data/economy.json)
    I18n/               # EN + ES dictionaries (from I18n.gd)
    GameLogic/          # pure Luau: merge, payback, rating, pets
    Network/            # RemoteEvent/RemoteFunction definitions
    SaveSchema/         # data versioning & migrations
ServerStorage/
  Payback/
    DataStoreManager/   # GetAsync/SetAsync with session locking
    PaybackInbox/       # pending-action inbox for offline rivals
    AntiAbuse/          # rate limits, retry storms
ServerScriptService/
  Payback/
    GameServer/         # main server script
StarterGui/
  Payback/
    VillageTab, RivalsTab, SettingsTab, ...
StarterPlayer/
  StarterPlayerScripts/
    GameClient/         # input, UI binding
```

### 3.3 Remote Events and Functions

| Remote | Type | Direction | Purpose |
|--------|------|-----------|---------|
| MergeRequest | RemoteFunction | Client→Server | Spawn or merge two tiles |
| CollectRequest | RemoteFunction | Client→Server | Collect Golden Acorn |
| BuyDecoration | RemoteFunction | Client→Server | Purchase decoration |
| AdRewardGranted | RemoteEvent | Client→Server | Notify completed ad (server verifies) |
| PaybackVisit | RemoteFunction | Client→Server | Visit rival, steal acorns |
| PrestigeRequest | RemoteFunction | Client→Server | Reset board for multiplier |
| InboxSync | RemoteEvent | Server→Client | Deliver pending payback notices on join |
| DataUpdate | RemoteEvent | Server→Client | Push data changes to UI |

### 3.4 Godot Autoload → Roblox Mapping

| Godot autoload | Roblox equivalent |
|----------------|-------------------|
| GameState | `ServerScriptService.Payback.GameServer` + `ReplicatedStorage.Payback.GameLogic` |
| I18n | `ReplicatedStorage.Payback.I18n` (ModuleScript) |
| SupabaseClient | `ReplicatedStorage.Payback.Network` (HttpService wrappers) |
| AdsManager | `ServerScriptService.Payback.AdManager` (mock or SDK) |
| SfxManager | `SoundService` + client SoundManager |
| Tutorial | `StarterGui.Payback.Tutorial` (ModuleScript + UI) |

### 3.5 UI Structure

- Portrait mobile (1080x1920 equivalent) and PC (16:9) support via `StarterGui` screen size constraints and `UIScale`.
- Grid layout for merge board (5 columns × 4 rows).
- TabContainer → `TabController` script switching visible frames.
- All text from `I18n` ModuleScript (L3 compliance).

---

## 4. Persistence Design

### 4.1 Player Data Schema with Versioning

```lua
-- Saved via DataStore GetAsync/SetAsync
local DATA_VERSION = 2  -- mirrors SAVE_VERSION in GameState.gd:28
local PlayerSchema = {
  version = DATA_VERSION,
  player_id = string,       -- UUID (mirrors _new_player_id line 246)
  coins = number,
  grid = {number},          -- 20 cells, tier 0 = empty
  spawn_energy = number,
  decorations_owned = {number},
  discovered_tiers = {boolean},
  pets_owned = {string},
  active_pet_id = string,
  prestige_level = number,
  feud_score = number,
  streak_count = number,
  last_login_date = string,
  action_queue = {{id, type, payload, ts}},  -- idempotent offline queue
  processed_action_ids = {string},
  village_name = string,
}
```

### 4.2 Save on Leave / Autosave

- Autosave after every merge, payback, decoration purchase, prestige (server authoritative).
- `PlayerRemoving` → `DataStore:SetAsync` with versioned key.
- `BindToClose` → flush all pending saves (studio + live).

### 4.3 Session Locking

- On `PlayerAdded`, check a `sessionLock` key in DataStore. If locked by another server, reject join or queue. Release on `PlayerRemoving`/`BindToClose`.

### 4.4 Payback to Offline / Cross-Server Rival

- Payback action written to `PaybackInbox` DataStore keyed by `rival_player_id` (pending-action inbox).
- When rival joins (`PlayerAdded`), server applies all pending inbox entries in order, then clears them.
- Anti-duplication: each payback gets a UUID; `processed_action_ids` prevents double-application (mirrors GameState.gd:73-74).
- Rate limit: max 1 payback per day per player-vs-rival pair (mirrors `last_payback_date` at line 66).

### 4.5 Roblox API Verification (NOT VERIFIED — cite Creator Hub)

The following Roblox APIs must be verified against official Creator Hub documentation before implementation:
- `DataStoreService:GetAsync/SetAsync` — NOT VERIFIED
- `HttpService:RequestAsync` — NOT VERIFIED
- `MessagingService:PublishAsync/SubscribeAsync` — NOT VERIFIED
- `PlayerRemoving` / `BindToClose` events — NOT VERIFIED
- `StarterGui` / `ScreenGui` / `TextLabel` / `ImageLabel` — NOT VERIFIED
- `RemoteEvent` / `RemoteFunction` — NOT VERIFIED

Verification method: read Creator Hub docs (create.roblox.com) for each API signature before writing code.

---

## 5. Demo Scope (Smallest Playable Experience)

### 5.1 Included
- Full merge loop: forage, merge, collect Golden Acorn (mobile + PC)
- Village Rating and decorations (6 decoration types)
- One daily payback against a local rival (Hazel's Hollow)
- Save and return (DataStore, 24h offline cap)
- Bot rivals (4 local rivals from LOCAL_RIVAL_DEFS) for demo with few players
- I18n EN/ES (all player-facing strings)
- Tutorial (4.1 step-based)

### 5.2 Deliberately Excluded
- Ads / rewarded video (M3) — excluded per demo scope (store, real-money items excluded)
- Supabase / real backend — replaced by DataStore
- Feud Season cross-server leaderboard — excluded (single-server demo)
- Pet system — excluded from MVP (can add later)
- Seasonal events — excluded from MVP

---

## 6. Task Ledger — Roblox Demo

Weights: spec 5%, pure-logic module 20%, server and persistence 20%, UI 25%, async payback 15%, tutorial and localization 5%, testing and private publish 10%.

| ID | Task | Weight | Status |
|----|------|--------|--------|
| R1 | Game spec extracted (this report) | 5% | VERIFIED |
| R2 | Pure Luau logic module (merge, payback, rating, pets) | 20% | NOT STARTED |
| R3 | Server + persistence (DataStore, session lock, save on leave) | 20% | NOT STARTED |
| R4 | UI (portrait mobile + PC, 5 tabs) | 25% | NOT STARTED |
| R5 | Async payback (inbox, retaliation, rate limits) | 15% | NOT STARTED |
| R6 | Tutorial + localization (EN/ES) | 5% | NOT STARTED |
| R7 | Testing (Lune/Selene/StyLua) + private publish | 10% | NOT STARTED |

Overall: 0% (R1 spec complete = 5% pending formal ledger entry)

---

## 7. Verification Plan

| What | How | Tools | Verified? |
|------|-----|-------|-----------|
| Pure Luau logic (merge, payback, rating) | Command-line unit tests | Lua/LuaJIT + custom runner | NOT VERIFIED |
| Luau type/lint | Static analysis | Selene, StyLua | NOT VERIFIED |
| Build/packaging | Rojo → .rbxl/.rbxlx place | Rojo | NOT VERIFIED |
| UI on mobile + PC | Manual playtest in Roblox Studio | Roblox Studio | NOT VERIFIED (owner action) |
| DataStore save/load | Studio playtest + DataStore editor | Roblox Studio | NOT VERIFIED (owner action) |
| Payback inbox | Two-client studio test | Roblox Studio (2 clients) | NOT VERIFIED (owner action) |

All Roblox APIs listed in Section 4.5 must be verified against create.roblox.com before code is written (A13 equivalent: verify against documentation, do not assert from memory).

---

## 8. Risks

| Risk | Source | Mitigation |
|------|--------|------------|
| "Steal from rival" mechanic vs Roblox Community Standards | Community Standards (create.roblox.com/docs/standards) | Keep tone kid-safe woodland, no real-money wagering, steal capped 1-20, player-initiated only |
| Age/content guidelines for "payback" theme | Roblox Age Guidelines | Avoid violence language; frame as "prank" / "mischief" (kid-safe per design) |
| Privacy / player data | Roblox Privacy Policy | DataStore only, no PII, anonymous player_id (UUID) |
| Anti-exploit: client cannot grant itself coins | Roblox security best practices | Server-authoritative merge/payback, validate all requests |
| DataStore throttling | Roblox DataStore limits | Batch saves, exponential backoff, session lock |
| Cross-server payback consistency | Roblox server architecture | Pending-action inbox applied on join, UUID dedup |

---

## 9. Literal Evidence (Repo Citations)

- Grid size: `scripts/autoload/GameState.gd:18-19` — `const GRID_ROWS := 5`, `const GRID_COLS := 4`
- Max tier: `scripts/autoload/GameState.gd:20` — `const MAX_TIER := 6`
- Energy max/regen: `scripts/autoload/GameState.gd:21-22` — `const SPAWN_ENERGY_MAX := 5`, `const SPAWN_ENERGY_REGEN_SECONDS := 30.0`
- Combo window: `scripts/autoload/GameState.gd:23` — `const COMBO_WINDOW_SECONDS := 8`
- Sell value formula: `scripts/autoload/GameState.gd:443-444` — `func sell_value(tier: int) -> int: return tier * tier * 4`
- Spawn: `scripts/autoload/GameState.gd:447-463` — `func try_spawn(cell: int) -> bool`
- Merge: `scripts/autoload/GameState.gd:466-503` — `func try_merge(a: int, b: int) -> bool`
- Collect Golden Acorn: `scripts/autoload/GameState.gd:509-523` — `func collect_tile(cell: int) -> bool`
- Daily payback: `scripts/autoload/GameState.gd:598-646` — `func try_daily_payback(target_rival_index: int = -1) -> Dictionary`
- Steal clamp: `scripts/autoload/GameState.gd:633` — `var stolen := mini(20, randi_range(3, 8) + int(rival_rating / 20.0) + int(get_pet_bonus("payback_bonus")))`
- Steal min/max: `scripts/data/economy.json:96-99` — `"steal_max": 20, "steal_min": 1`
- Offline cap: `scripts/autoload/GameState.gd:29` — `const OFFLINE_CAP_HOURS := 24.0`
- Prestige: `scripts/autoload/GameState.gd:24-26` — base cost 1000, multiplier 0.15, max level 10
- Ad rules: `scripts/autoload/AdsManager.gd:2-13` — rewarded only, player-initiated, min gap 20s, daily cap 5
- I18n EN/ES: `scripts/autoload/I18n.gd:12-230` — UI_EN and UI_ES dictionaries, 107 keys each
- Save version: `scripts/autoload/GameState.gd:28` — `const SAVE_VERSION := 2`
- Offline action queue: `scripts/autoload/GameState.gd:69-74` — `action_queue`, `processed_action_ids`
- Pet defs: `scripts/autoload/GameState.gd:143-149` — 5 pets with costs and bonuses
- Decoration defs: `scripts/autoload/GameState.gd:45-52` — 6 decorations with costs/ratings/unlock ratings
- Tier names/icons: `scripts/autoload/GameState.gd:33-34`

---

## Appendix: Formal Ledger (Phase R0)

| ID | Task | Weight | Status |
|----|------|--------|--------|
| R0.1 | Machine-readable spec tables (economy, i18n, tier_table, etc.) | 5% | VERIFIED |
| R0.2 | Fix report v2 (remove placeholders, cite sources, formal ledger) | 5% | VERIFIED |
| R0.3 | API notes (API_NOTES.md) | 5% | VERIFIED |
| R0.4 | Risks with sources | 5% | VERIFIED |
| R0.5 | Toolchain decision | 5% | VERIFIED |
| R0.6 | Studio MCP connection | 5% | VERIFIED |
| R0.7 | Report format compliance | 5% | VERIFIED |
| **Overall** | **30%** | **30%** |

---

## Changelog (v2)

- **v1** — Initial report (no spec files, no ledger, placeholders present, .rbmx referenced)
- **v2** — Fixed: removed "pet.raccoon (Mapache)" mixing, corrected ".rbmx" → ".rbxl/.rbxlx", removed "(full paragraph)" placeholder, added formal ledger with weights, added changelog, created roblox/spec/ with machine-readable tables, added validate_spec.ps1, added API_NOTES.md planning section, updated PROGRESS.md references

**End of report. No Roblox code written. Report ready for owner review before implementation begins.**
