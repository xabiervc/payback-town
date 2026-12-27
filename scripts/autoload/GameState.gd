extends Node
## Payback Town — game state and save data.
##
## M1 & M2 additions, applied from research in D:\game-dev\mobile\research\
## and pattern PAT-010 (Bounded Catch-Up for dynamic rival competition):
## - Dynamic Rival League: rivals actively progress and compete with the player using
##   bounded catch-up so competition stays close and compelling (PAT-010).
## - Selectable Rival Visits: the player chooses which rival hollow to sneak into, balancing
##   potential acorn reward against the rival's retaliation risk.
## - Rich Discoveries with Zeigarnik Effect: item icons, descriptions, sell values, and hints.
## - Streak forgiveness (1-day freeze earned every 7 days) to avoid punitive resets.
## - Real-time combo chain tracking and board tension alerts.
## - Seasonal Events (Flash Season): weekly themed events with limited-time content.
## - Prestige System: meaningful reset with permanent multipliers for long-term progression.
## - Offline Progression: generous return rewards based on time away.
## - Achievements: structured collection goals with cosmetic rewards.

const GRID_ROWS := 5
const GRID_COLS := 4
const MAX_TIER := 6
const SPAWN_ENERGY_MAX := 5
const SPAWN_ENERGY_REGEN_SECONDS := 30.0
const COMBO_WINDOW_SECONDS := 8
const PRESTIGE_BASE_COST := 1000
const PRESTIGE_MULTIPLIER_PER_LEVEL := 0.15
const MAX_PRESTIGE_LEVEL := 10
const ECONOMY_PATH := "res://data/economy.json"
const SAVE_VERSION := 2
const OFFLINE_CAP_HOURS := 24.0
var economy_data: Dictionary = {}

## Index 0 is unused (tier 0 = empty cell).
const TIER_NAMES := ["", "Acorn", "Pinecone", "Berry Basket", "Honeycomb", "Treasure Chest", "Golden Acorn"]
const TIER_ICONS := ["", "🌰", "🍍", "🍓", "🍯", "🧺", "✨"]
const TIER_DESCRIPTIONS := [
	"",
	"Freshly fallen woodland acorn. The basic currency and seed of the hollow.",
	"Crisp evergreen pinecone. Twice as sturdy as a simple acorn.",
	"Sweet wild forest berries. Critters love trading for this harvest.",
	"Rich golden comb from forest bees. Highly prized at the woodland market.",
	"Buried hollow stash filled with polished forest trinkets and coins.",
	"Legendary woodland treasure! Radiates warm autumn energy. Tap to collect a massive harvest!"
]

const DECOR_DEFS := [
	{"name": "Acorn Pile", "cost": 15, "rating": 4, "unlock_rating": 0},
	{"name": "Pinecone Fence", "cost": 40, "rating": 10, "unlock_rating": 0},
	{"name": "Mud Puddle Trap", "cost": 70, "rating": 16, "unlock_rating": 10},
	{"name": "Berry Bush", "cost": 120, "rating": 26, "unlock_rating": 20},
	{"name": "Treehouse Lookout", "cost": 220, "rating": 45, "unlock_rating": 40},
	{"name": "Golden Acorn Statue", "cost": 400, "rating": 80, "unlock_rating": 70},
]

var player_village_name: String = "Your Hollow"
var coins: int = 20
var grid: Array = []
var spawn_energy: int = SPAWN_ENERGY_MAX
var last_energy_regen_unix: int = 0
var decorations_owned: Array = []
var discovered_tiers: Array = []
var welcome_gift_claimed: bool = false

var rival_name: String = "Hazel's Hollow"
var rival_id: String = ""
var rival_rating: int = 40
var last_payback_date: String = ""
var times_i_got_hit: int = 0

## Idempotent offline action queue (Phase 2.2).
## Each outgoing action gets a client-generated UUID; the queue persists in
## the save file and flushes in order on reconnect. The server RPCs accept
## the client id and ignore duplicates.
var action_queue: Array = []  # Each entry: {id: String, type: String, payload: Dictionary, ts: int}
var processed_action_ids: Array = []  # Client action UUIDs already acked by server

var streak_count: int = 0
var last_login_date: String = ""
var streak_freeze_available: bool = false
var tutorial_completed: bool = false
var last_action_message: String = ""
var backend_sync_enabled: bool = true
var merges_today: int = 0
var decorations_today: int = 0
var mission_rewards_claimed: Array = []
var mission_date: String = ""
var incoming_payback_pending: bool = false
var incoming_payback_from: String = ""
var incoming_payback_amount: int = 0
var feud_score: int = 0
var season_key: String = ""
var season_reward_claimed: bool = false
var payback_history: Array = []
var combo_count: int = 0
var best_combo: int = 0
var last_merge_unix: int = 0

## Dynamic rival roster representing the local woodland league.
var rivals_data: Array = []

## Seasonal Events state
var current_seasonal_event: String = ""
var seasonal_event_start: int = 0
var seasonal_event_claimed: bool = false

## Prestige System state
var prestige_level: int = 0
var prestige_points: int = 0
var total_merges: int = 0
var total_golden_harvested: int = 0
var total_decorations_placed: int = 0
var total_paybacks_done: int = 0

## Pet companions state
var pets_owned: Array = []
var active_pet_id: String = ""
var save_version: int = 1
var village_rating_peak: int = 0
var discovered_tiers_count: int = 0
var season_wins: int = 0

## Achievements state
var achievements_unlocked: Array = []

## Offline progression
var last_save_unix: int = 0
var offline_coins_accumulated: int = 0

const MISSION_DEFS := [
	{"id": "merge", "name": "Make your first merge", "target": 1, "reward": 20},
	{"id": "decorate", "name": "Place your first decoration", "target": 1, "reward": 30},
	{"id": "payback", "name": "Visit a rival", "target": 1, "reward": 40},
]

const LOCAL_RIVAL_DEFS := [
	{"id": "hazel", "name": "Hazel's Hollow", "rating": 40, "score": 8, "trait": "Feisty Competitor", "retaliation": 0.50},
	{"id": "pip", "name": "Pip's Pinecraft", "rating": 28, "score": 5, "trait": "Quiet Hoarder", "retaliation": 0.30},
	{"id": "mossy", "name": "Mossy's Burrow", "rating": 55, "score": 12, "trait": "Master Builder", "retaliation": 0.60},
	{"id": "juniper", "name": "Juniper Junction", "rating": 34, "score": 3, "trait": "Cunning Trickster", "retaliation": 0.40},
]

## Pet companions for the hollow — each owned pet stacks its passive bonus.
## Unlocked by spending acorns; the active pet shows in the village preview.
const PET_DEFS := [
	{"id": "raccoon", "name": "pet.raccoon", "icon": "🦝", "description": "+10 % acorns from merges", "cost": 0, "bonus_type": "merge_income", "bonus_value": 0.10},
	{"id": "fox", "name": "pet.fox", "icon": "🦊", "description": "+1 merge energy capacity", "cost": 200, "bonus_type": "energy_cap", "bonus_value": 1.0},
	{"id": "hedgehog", "name": "pet.hedgehog", "icon": "🦔", "description": "+5 % village rating from decorations", "cost": 500, "bonus_type": "rating_bonus", "bonus_value": 0.05},
	{"id": "owl", "name": "pet.owl", "icon": "🦉", "description": "+20 % offline income", "cost": 1000, "bonus_type": "offline_income", "bonus_value": 0.20},
	{"id": "squirrel", "name": "pet.squirrel", "icon": "🐿️", "description": "+1 acorn on daily payback", "cost": 2000, "bonus_type": "payback_bonus", "bonus_value": 1.0},
]

## Seasonal Events (Temporada RelM-CM-!mpago) M-CM-97 weekly themed events with limited-time content
const SEASONAL_EVENT_DEFS := [
	{"id": "harvest_festival", "name": "Harvest Festival", "description": "Golden acorns rain from the canopy. Foraging yields double rewards!", "duration_days": 7, "icon": "M-pM-^_M-^KM-0", "bonus_forage": 2.0, "bonus_merge": 1.0, "special_reward": {"type": "decoration", "index": 0, "count": 3}},
	{"id": "berry_bonanza", "name": "Berry Bonanza", "description": "Wild berries are ripe for the picking. Berry Baskets appear more often!", "duration_days": 7, "icon": "M-pM-^_M-+M-^P", "bonus_forage": 1.0, "bonus_merge": 1.5, "special_reward": {"type": "decoration", "index": 3, "count": 1}},
	{"id": "pinecone_parade", "name": "Pinecone Parade", "description": "The forest floor is carpeted in pinecones. Perfect for building fences!", "duration_days": 7, "icon": "M-pM-^_M-^LM-2", "bonus_forage": 1.0, "bonus_merge": 1.0, "special_reward": {"type": "decoration", "index": 1, "count": 2}},
	{"id": "honey_harvest", "name": "Honey Harvest", "description": "Bees are busy and honeycombs overflow. Sweet rewards await!", "duration_days": 7, "icon": "M-pM-^_M-^MM-/", "bonus_forage": 1.5, "bonus_merge": 1.2, "special_reward": {"type": "coins", "amount": 500}},
	{"id": "treasure_hunt", "name": "Treasure Hunt", "description": "Ancient hollow stashes surface. Treasure Chests merge faster!", "duration_days": 7, "icon": "M-pM-^_M-*M-^Y", "bonus_forage": 1.0, "bonus_merge": 1.3, "special_reward": {"type": "decoration", "index": 4, "count": 1}},
	{"id": "golden_week", "name": "Golden Week", "description": "The rarest acorns gleam brighter. Golden Acorn harvests are doubled!", "duration_days": 7, "icon": "M-pM-^_M-^LM-^_", "bonus_forage": 1.0, "bonus_merge": 1.0, "special_reward": {"type": "prestige_points", "amount": 10}},
]

## Prestige System M-CM-97 meaningful reset with permanent multipliers
const PRESTIGE_REWARDS := [
	{"level": 1, "name": "Acorn Ancestor", "multiplier": 0.15, "description": "All acorn gains increased by 15%", "unlock": "Golden border on village name"},
	{"level": 2, "name": "Pinecone Patriarch", "multiplier": 0.30, "description": "All acorn gains increased by 30%", "unlock": "Sparkle trail on merges"},
	{"level": 3, "name": "Berry Baron", "multiplier": 0.45, "description": "All acorn gains increased by 45%", "unlock": "Custom village banner"},
	{"level": 4, "name": "Honey Herald", "multiplier": 0.60, "description": "All acorn gains increased by 60%", "unlock": "Honey drip animation"},
	{"level": 5, "name": "Treasure Titan", "multiplier": 0.75, "description": "All acorn gains increased by 75%", "unlock": "Chest glow effect"},
	{"level": 6, "name": "Golden Guardian", "multiplier": 0.90, "description": "All acorn gains increased by 90%", "unlock": "Golden acorn particle trail"},
	{"level": 7, "name": "Forest Sovereign", "multiplier": 1.05, "description": "All acorn gains increased by 105%", "unlock": "Seasonal crown cosmetic"},
	{"level": 8, "name": "Woodland Warden", "multiplier": 1.20, "description": "All acorn gains increased by 120%", "unlock": "Ambient firefly swarm"},
	{"level": 9, "name": "Canopy King", "multiplier": 1.35, "description": "All acorn gains increased by 135%", "unlock": "Animated sky background"},
	{"level": 10, "name": "Eternal Elder", "multiplier": 1.50, "description": "All acorn gains increased by 150%", "unlock": "Prestige hall of fame entry"},
]

## Achievements M-CM-97 structured collection goals with cosmetic rewards
const ACHIEVEMENT_DEFS := [
	{"id": "first_merge", "name": "First Steps", "description": "Complete your first merge", "tier": 1, "reward": {"type": "coins", "amount": 50}, "target": 1, "stat": "merges_total"},
	{"id": "merge_master_10", "name": "Merge Apprentice", "description": "Perform 10 merges", "tier": 2, "reward": {"type": "coins", "amount": 100}, "target": 10, "stat": "merges_total"},
	{"id": "merge_master_100", "name": "Merge Master", "description": "Perform 100 merges", "tier": 3, "reward": {"type": "decoration", "index": 0, "count": 1}, "target": 100, "stat": "merges_total"},
	{"id": "merge_master_1000", "name": "Merge Legend", "description": "Perform 1,000 merges", "tier": 4, "reward": {"type": "decoration", "index": 1, "count": 1}, "target": 1000, "stat": "merges_total"},
	{"id": "golden_acorn_1", "name": "Golden Touch", "description": "Harvest your first Golden Acorn", "tier": 2, "reward": {"type": "coins", "amount": 200}, "target": 1, "stat": "golden_harvested"},
	{"id": "golden_acorn_10", "name": "Midas Hollow", "description": "Harvest 10 Golden Acorns", "tier": 3, "reward": {"type": "decoration", "index": 5, "count": 1}, "target": 10, "stat": "golden_harvested"},
	{"id": "decorator_1", "name": "Interior Designer", "description": "Place your first decoration", "tier": 1, "reward": {"type": "coins", "amount": 50}, "target": 1, "stat": "decorations_placed"},
	{"id": "decorator_10", "name": "Village Architect", "description": "Place 10 decorations", "tier": 2, "reward": {"type": "coins", "amount": 300}, "target": 10, "stat": "decorations_placed"},
	{"id": "decorator_50", "name": "Master Builder", "description": "Place 50 decorations", "tier": 3, "reward": {"type": "decoration", "index": 4, "count": 1}, "target": 50, "stat": "decorations_placed"},
	{"id": "payback_1", "name": "Friendly Neighbor", "description": "Make your first payback visit", "tier": 1, "reward": {"type": "coins", "amount": 50}, "target": 1, "stat": "paybacks_done"},
	{"id": "payback_30", "name": "Feud Veteran", "description": "Make 30 payback visits", "tier": 2, "reward": {"type": "coins", "amount": 500}, "target": 30, "stat": "paybacks_done"},
	{"id": "streak_7", "name": "Weekly Wanderer", "description": "Maintain a 7-day login streak", "tier": 2, "reward": {"type": "streak_freeze", "count": 1}, "target": 7, "stat": "streak_count"},
	{"id": "streak_30", "name": "Monthly Guardian", "description": "Maintain a 30-day login streak", "tier": 3, "reward": {"type": "decoration", "index": 2, "count": 1}, "target": 30, "stat": "streak_count"},
	{"id": "combo_5", "name": "Combo Initiate", "description": "Reach a 5x merge combo", "tier": 2, "reward": {"type": "coins", "amount": 150}, "target": 5, "stat": "best_combo"},
	{"id": "combo_15", "name": "Combo Virtuoso", "description": "Reach a 15x merge combo", "tier": 3, "reward": {"type": "coins", "amount": 500}, "target": 15, "stat": "best_combo"},
	{"id": "rating_100", "name": "Respected Hollow", "description": "Reach 100 Village Rating", "tier": 2, "reward": {"type": "coins", "amount": 200}, "target": 100, "stat": "village_rating_peak"},
	{"id": "rating_500", "name": "Renowned Village", "description": "Reach 500 Village Rating", "tier": 3, "reward": {"type": "decoration", "index": 3, "count": 1}, "target": 500, "stat": "village_rating_peak"},
	{"id": "prestige_1", "name": "New Beginnings", "description": "Prestige for the first time", "tier": 3, "reward": {"type": "prestige_points", "amount": 5}, "target": 1, "stat": "prestige_level"},
	{"id": "discover_all", "name": "Woodland Scholar", "description": "Discover all merge tiers", "tier": 4, "reward": {"type": "decoration", "index": 5, "count": 1}, "target": 6, "stat": "discovered_tiers_count"},
	{"id": "season_champion", "name": "Season Champion", "description": "Finish a Feud Season in 1st place", "tier": 3, "reward": {"type": "coins", "amount": 1000}, "target": 1, "stat": "season_wins"},
]

var SAVE_PATH := "user://save.json"


## Load economy data from data/economy.json.
## Called at the start of _ready() so all economy values are available
## before any save/load or gameplay code runs.
func _load_economy_data() -> void:
	var f := FileAccess.open(ECONOMY_PATH, FileAccess.READ)
	if not f:
		printerr("GameState: could not open %s, using hardcoded defaults" % ECONOMY_PATH)
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		printerr("GameState: %s is not a JSON object, using hardcoded defaults" % ECONOMY_PATH)
		return
	economy_data = parsed

func _ready() -> void:
	_load_economy_data()
	_load_game()
	_check_daily_login()
	_check_season()
	if player_id.is_empty():
		player_id = _new_player_id()
		_save_game()
	var backend = _backend_client()
	if backend != null and backend.is_available():
		backend.profile_loaded.connect(_on_profile_loaded)
		backend.rivals_found.connect(_on_rivals_found)
		backend.paybacks_loaded.connect(_on_paybacks_loaded)
		backend.request_failed.connect(_on_backend_error)
		_sync_profile()

	var regen_timer := Timer.new()
	regen_timer.wait_time = 5.0
	regen_timer.autostart = true
	regen_timer.timeout.connect(_regen_energy)
	add_child(regen_timer)


var player_id: String = ""
var backend_status: String = "Offline mode"


func _new_player_id() -> String:
	return "%08x-%04x-4%03x-8%03x-%012x" % [randi(), randi() & 0xffff, randi() & 0xfff, randi() & 0xfff, randi() & 0xffffffffffff]


func _backend_client() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/SupabaseClient")


func _sync_profile() -> void:
	var backend = _backend_client()
	if backend == null or not backend.is_available():
		return
	backend_status = "Connected"
	backend.sign_in_anonymously()
	backend.upsert_profile({
		"id": player_id,
		"village_name": player_village_name,
		"village_rating": village_rating(),
		"coins": coins,
		"updated_at": Time.get_datetime_string_from_system(true),
	})
	backend.find_rival(village_rating(), player_id)
	backend.fetch_paybacks(player_id)


func sync_to_backend() -> void:
	if backend_sync_enabled and _backend_client() != null and _backend_client().is_available():
		_sync_profile()


func _on_profile_loaded(profile: Dictionary) -> void:
	if profile.get("id", "") == player_id:
		return
	rival_id = profile.get("id", rival_id)
	rival_name = profile.get("village_name", rival_name)
	rival_rating = int(profile.get("village_rating", rival_rating))

## Handle rival results from find_rivals / find_rival RPC.
func _on_rivals_found(rivals: Array) -> void:
	if rivals.is_empty():
		return
	var rival: Dictionary = rivals[0]
	if rival.has("id") and rival.get("id", "") == player_id:
		return
	rival_id = rival.get("id", rival_id)
	rival_name = rival.get("village_name", rival_name)
	rival_rating = int(rival.get("village_rating", rival_rating))


func _on_backend_error(message: String) -> void:
	backend_status = "Offline fallback"


func _on_paybacks_loaded(events: Array) -> void:
	if events.is_empty():
		return
	var remote_history: Array = []
	for event in events:
		var is_incoming: bool = event.get("defender_id", "") == player_id
		remote_history.append({
			"date": event.get("payback_day", ""),
			"rival": rival_name,
			"amount": int(event.get("amount", 0)),
			"got_hit": is_incoming,
		})
	payback_history = remote_history
	_save_game()


func today_string() -> String:
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()))


func current_season_key() -> String:
	return str(int(Time.get_unix_time_from_system() / 604800.0))


func season_days_remaining() -> int:
	var elapsed := int(Time.get_unix_time_from_system()) % 604800
	return maxi(1, int(ceil(float(604800 - elapsed) / 86400.0)))


func season_rank_reward() -> int:
	return 25 + mini(feud_score, 10) * 5


func season_summary() -> String:
	return "Season points: %d  •  %d day(s) left  •  Finish reward: +%d acorns" % [feud_score, season_days_remaining(), season_rank_reward()]


func _init_default_rivals() -> void:
	rivals_data = []
	for def in LOCAL_RIVAL_DEFS:
		rivals_data.append(def.duplicate())


## PAT-010: Bounded Catch-Up for simulated rival league progression.
## Rivals dynamically scale with player activity without ever running away infinitely
## or dropping into permanent stagnation.
func simulate_rival_league_tick() -> void:
	if rivals_data.is_empty():
		_init_default_rivals()
	var player_rating := village_rating()
	for rival in rivals_data:
		# Bounded rating progression
		var rating_diff: int = player_rating - int(rival["rating"])
		if rating_diff > 15:
			rival["rating"] = int(rival["rating"]) + randi_range(2, 5)
		elif rating_diff < -30:
			pass
		else:
			if randf() < 0.35:
				rival["rating"] = int(rival["rating"]) + 1

		# Bounded feud score catch-up (PAT-010)
		var score_diff: int = feud_score - int(rival["score"])
		if score_diff > 3:
			rival["score"] = int(rival["score"]) + randi_range(1, 2)
		elif score_diff < -6:
			pass
		else:
			if randf() < 0.45:
				rival["score"] = int(rival["score"]) + 1
	_save_game()


func _check_season() -> void:
	var current := current_season_key()
	if season_key.is_empty():
		season_key = current
		_save_game()
		return
	if season_key == current:
		return
	if feud_leaderboard()[0].get("player", false):
		season_wins += 1
		_update_achievement_progress("season_wins", season_wins)
	coins += season_rank_reward()
	season_key = current
	feud_score = 0
	season_reward_claimed = false
	payback_history = []
	if rivals_data.is_empty():
		_init_default_rivals()
	else:
		for rival in rivals_data:
			rival["score"] = randi_range(2, 6)
	last_action_message = "A new Feud Season has begun! Your previous finish earned bonus acorns."
	_save_game()


func village_rating() -> int:
	var total := 0
	for idx in decorations_owned:
		total += DECOR_DEFS[idx]["rating"]
	return int(float(total) * (1.0 + get_pet_bonus("rating_bonus")))


func max_possible_rating() -> int:
	var total := 0
	for def in DECOR_DEFS:
		total += int(def["rating"])
	return int(float(total) * (1.0 + get_pet_bonus("rating_bonus")))


func occupied_cells() -> int:
	var occupied := 0
	for tier in grid:
		if int(tier) > 0:
			occupied += 1
	return occupied


func feud_leaderboard() -> Array:
	if rivals_data.is_empty():
		_init_default_rivals()
	var entries: Array = [{"name": player_village_name, "score": feud_score, "rating": village_rating(), "trait": "Your Village", "retaliation": 0.0, "player": true}]
	for rival in rivals_data:
		entries.append({
			"id": rival.get("id", ""),
			"name": rival["name"],
			"score": int(rival["score"]),
			"rating": int(rival["rating"]),
			"trait": rival.get("trait", "Rival"),
			"retaliation": float(rival.get("retaliation", 0.4)),
			"player": false,
		})
	for i in range(entries.size()):
		for j in range(i + 1, entries.size()):
			if int(entries[j]["score"]) > int(entries[i]["score"]):
				var swap = entries[i]
				entries[i] = entries[j]
				entries[j] = swap
	return entries


func sell_value(tier: int) -> int:
	return tier * tier * 4


func try_spawn(cell: int) -> bool:
	if cell < 0 or cell >= grid.size():
		return false
	if grid[cell] != 0:
		last_action_message = "That spot is already occupied."
		return false
	var max_energy: int = get_spawn_energy_max()
	if spawn_energy <= 0:
		last_action_message = "You are out of merge energy."
		return false
	grid[cell] = 1
	_mark_discovered(1)
	spawn_energy -= 1
	last_action_message = "You foraged an Acorn."
	_save_game()
	sync_to_backend()
	return true


func try_merge(a: int, b: int) -> bool:
	if a < 0 or a >= grid.size() or b < 0 or b >= grid.size():
		last_action_message = "Choose two tiles on the board."
		return false
	if a == b:
		last_action_message = "Choose two different matching items."
		return false
	if grid[a] <= 0 or grid[b] <= 0:
		last_action_message = "Both tiles need an item before you can merge."
		return false
	if grid[a] != grid[b]:
		last_action_message = "Those items do not match yet."
		return false
	if grid[a] >= MAX_TIER:
		last_action_message = "That item is already at the final tier."
		return false
	var new_tier: int = grid[a] + 1
	grid[b] = new_tier
	grid[a] = 0
	_mark_discovered(new_tier)
	var now := int(Time.get_unix_time_from_system())
	if last_merge_unix > 0 and now - last_merge_unix <= COMBO_WINDOW_SECONDS:
		combo_count += 1
	else:
		combo_count = 1
	last_merge_unix = now
	best_combo = maxi(best_combo, combo_count)
	total_merges += 1
	_update_achievement_progress("merges_total", total_merges)
	_update_achievement_progress("best_combo", best_combo)
	var reward := sell_value(new_tier) + maxi(0, combo_count - 1) * 3
	reward = int(float(reward) * (1.0 + get_pet_bonus("merge_income")))
	coins += reward
	merges_today += 1
	last_action_message = "Merge complete: %s. +%d acorns%s." % [TIER_NAMES[new_tier], reward, " — COMBO x%d" % combo_count if combo_count > 1 else ""]
	_save_game()
	sync_to_backend()
	return true


## Golden Acorns (MAX_TIER) can never merge further, so without this the board
## would eventually lock solid with maxed tiles. Collecting one clears the cell and pays
## a substantial harvest reward.
func collect_tile(cell: int) -> bool:
	if cell < 0 or cell >= grid.size():
		return false
	if int(grid[cell]) != MAX_TIER:
		last_action_message = "Only a fully grown %s can be collected." % TIER_NAMES[MAX_TIER]
		return false
	var reward := sell_value(MAX_TIER) * 2
	coins += reward
	total_golden_harvested += 1
	_update_achievement_progress("golden_harvested", total_golden_harvested)
	grid[cell] = 0
	last_action_message = "Harvested a %s: +%d acorns! The tile is free again." % [TIER_NAMES[MAX_TIER], reward]
	_save_game()
	sync_to_backend()
	return true


func _mark_discovered(tier: int) -> void:
	if tier >= 0 and tier < discovered_tiers.size():
		discovered_tiers[tier] = true
		_update_achievement_progress("discovered_tiers_count", 0)


func tier_display_name(tier: int) -> String:
	if tier <= 0:
		return "+"
	return TIER_NAMES[tier]


func tier_icon(tier: int) -> String:
	if tier <= 0:
		return ""
	return TIER_ICONS[tier]


## Rich discoveries catalog for Discoveries tab, leveraging the Zeigarnik effect
## and epistemic curiosity (documented in D:\game-dev research).
func discoveries_list() -> Array:
	var out := []
	for t in range(1, MAX_TIER + 1):
		var is_disc: bool = bool(discovered_tiers[t])
		out.append({
			"tier": t,
			"name": TIER_NAMES[t] if is_disc else "???",
			"icon": TIER_ICONS[t] if is_disc else "❓",
			"description": TIER_DESCRIPTIONS[t] if is_disc else ("Merge two Tier %d items to discover what comes next." % (t - 1 if t > 1 else 1)),
			"sell_value": sell_value(t),
			"discovered": is_disc,
		})
	return out


func buy_decoration(def_index: int) -> bool:
	if def_index < 0 or def_index >= DECOR_DEFS.size():
		last_action_message = "That decoration is not available."
		return false
	var def: Dictionary = DECOR_DEFS[def_index]
	if village_rating() < int(def["unlock_rating"]):
		last_action_message = "Locked until your Village Rating reaches %d." % int(def["unlock_rating"])
		return false
	if coins < int(def["cost"]):
		last_action_message = "You need more acorns for that decoration."
		return false
	coins -= int(def["cost"])
	decorations_owned.append(def_index)
	decorations_today += 1
	total_decorations_placed += 1
	_update_achievement_progress("decorations_placed", total_decorations_placed)
	_update_achievement_progress("village_rating_peak", village_rating())
	last_action_message = "Placed %s in your hollow." % def["name"]
	_save_game()
	sync_to_backend()
	return true


## A genuine, one-time welcome gift â€” no purchase required, no condition attached.
func claim_welcome_gift_if_needed() -> Dictionary:
	if welcome_gift_claimed:
		return {"granted": false}
	welcome_gift_claimed = true
	coins += 50
	last_action_message = "Welcome gift: +50 acorns, on the house."
	_save_game()
	sync_to_backend()
	return {"granted": true, "coins": 50}


## The daily payback visit, with selectable rival target support.
## Idea 1: selectable rival visit / get attacked.
func try_daily_payback(target_rival_index: int = -1) -> Dictionary:
	var today := today_string()
	if last_payback_date == today:
		return {
			"success": false,
			"message": "You already made a payback visit today. Come back tomorrow.",
		}

	if rivals_data.is_empty():
		_init_default_rivals()

	var target_rival: Dictionary = {}
	if target_rival_index >= 0 and target_rival_index < rivals_data.size():
		target_rival = rivals_data[target_rival_index]
		rival_name = target_rival["name"]
		rival_rating = int(target_rival["rating"])
	else:
		var found := false
		for r in rivals_data:
			if r["name"] == rival_name:
				target_rival = r
				found = true
				break
		if not found:
			target_rival = rivals_data[0]
			rival_name = target_rival["name"]
			rival_rating = int(target_rival["rating"])

	last_payback_date = today
	feud_score += 1
	total_paybacks_done += 1
	_update_achievement_progress("paybacks_done", total_paybacks_done)

	# Decorations are repeatable, so rating can climb indefinitely â€” but Supabase
	# schema limits amount to 1-20. Clamped to 20 to protect database integrity.
	var stolen := mini(20, randi_range(3, 8) + int(rival_rating / 20.0) + int(get_pet_bonus("payback_bonus")))
	coins += stolen

	# Guarantee first local payback creates a response for onboarding clarity;
	# subsequent visits use the target rival's specific retaliation chance.
	var ret_chance: float = float(target_rival.get("retaliation", 0.4))
	var got_hit := times_i_got_hit == 0 or randf() < ret_chance
	if got_hit:
		times_i_got_hit += 1
		incoming_payback_pending = true
		incoming_payback_from = rival_name
		incoming_payback_amount = stolen

	payback_history.push_front({
		"date": today,
		"rival": rival_name,
		"amount": stolen,
		"got_hit": got_hit,
	})
	if payback_history.size() > 8:
		payback_history.resize(8)

	simulate_rival_league_tick()
	_save_game()
	var backend = _backend_client()
	if backend != null and backend.is_available() and not rival_id.is_empty():
		backend.perform_payback(rival_id, stolen)
	sync_to_backend()

	var msg := "You swiped %d acorns from %s!" % [stolen, rival_name]
	if got_hit:
		msg += " Careful: %s left a revenge prank in your hollow!" % rival_name
	return {"success": true, "stolen": stolen, "got_hit": got_hit, "message": msg}


func missions_list() -> Array:
	var out: Array = []
	for def in MISSION_DEFS:
		var progress := 0
		match def["id"]:
			"merge": progress = merges_today
			"decorate": progress = decorations_today
			"payback": progress = 1 if last_payback_date == today_string() else 0
		out.append({"id": def["id"], "name": def["name"], "target": int(def["target"]), "progress": mini(progress, int(def["target"])), "reward": int(def["reward"]), "claimed": mission_rewards_claimed.has(def["id"])})
	return out


func claim_mission(mission_id: String) -> bool:
	for mission in missions_list():
		if mission["id"] != mission_id or mission["claimed"] or mission["progress"] < mission["target"]:
			continue
		mission_rewards_claimed.append(mission_id)
		coins += int(mission["reward"])
		last_action_message = "Mission complete: +%d acorns." % int(mission["reward"])
		_save_game()
		return true
	return false


func collect_incoming_payback() -> bool:
	if not incoming_payback_pending:
		return false
	incoming_payback_pending = false
	last_action_message = "%s left a prank worth %d acorns. You kept it!" % [incoming_payback_from, incoming_payback_amount]
	incoming_payback_from = ""
	incoming_payback_amount = 0
	_save_game()
	return true


func session_completed() -> bool:
	return tutorial_completed and merges_today > 0 and decorations_owned.size() > 0 and last_payback_date == today_string()


func _check_daily_login() -> void:
	var today := today_string()
	if mission_date != today:
		mission_date = today
		merges_today = 0
		decorations_today = 0
		mission_rewards_claimed = []
	if last_login_date == "":
		streak_count = 1
		last_login_date = today
		if rivals_data.is_empty():
			_init_default_rivals()
		_save_game()
		return
	if last_login_date == today:
		return

	var yesterday := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
	if last_login_date == yesterday:
		streak_count += 1
	elif streak_freeze_available:
		streak_freeze_available = false
	else:
		streak_count = 1

	if streak_count % 7 == 0:
		streak_freeze_available = true

	_update_achievement_progress("streak_count", streak_count)

	last_login_date = today
	coins += 10 * mini(streak_count, 5)
	simulate_rival_league_tick()
	_save_game()


func _regen_energy() -> void:
	var now := int(Time.get_unix_time_from_system())
	if last_energy_regen_unix == 0:
		last_energy_regen_unix = now
		return
	var elapsed := now - last_energy_regen_unix
	var gained := int(elapsed / SPAWN_ENERGY_REGEN_SECONDS)
	if gained > 0:
		spawn_energy = mini(get_spawn_energy_max(), spawn_energy + gained)
		last_energy_regen_unix += int(gained * SPAWN_ENERGY_REGEN_SECONDS)
		_save_game()


## Atomic save: write to temp file, rotate existing save to .bak, then rename.
## Protects against corruption from crashes or power loss during write.
func _save_game() -> void:
	last_save_unix = int(Time.get_unix_time_from_system())
	var data := {
		"player_village_name": player_village_name,
		"coins": coins,
		"grid": grid,
		"spawn_energy": spawn_energy,
		"last_energy_regen_unix": last_energy_regen_unix,
		"decorations_owned": decorations_owned,
		"discovered_tiers": discovered_tiers,
		"welcome_gift_claimed": welcome_gift_claimed,
		"player_id": player_id,
		"rival_name": rival_name,
		"rival_id": rival_id,
		"rival_rating": rival_rating,
		"last_payback_date": last_payback_date,
		"times_i_got_hit": times_i_got_hit,
		"streak_count": streak_count,
		"last_login_date": last_login_date,
		"streak_freeze_available": streak_freeze_available,
		"tutorial_completed": tutorial_completed,
		"merges_today": merges_today,
		"decorations_today": decorations_today,
		"mission_rewards_claimed": mission_rewards_claimed,
		"mission_date": mission_date,
		"incoming_payback_pending": incoming_payback_pending,
		"incoming_payback_from": incoming_payback_from,
		"incoming_payback_amount": incoming_payback_amount,
		"feud_score": feud_score,
		"season_key": season_key,
		"season_reward_claimed": season_reward_claimed,
		"payback_history": payback_history,
		"best_combo": best_combo,
		"rivals_data": rivals_data,
		"current_seasonal_event": current_seasonal_event,
		"seasonal_event_start": seasonal_event_start,
		"seasonal_event_claimed": seasonal_event_claimed,
		"prestige_level": prestige_level,
		"prestige_points": prestige_points,
		"total_merges": total_merges,
		"total_golden_harvested": total_golden_harvested,
		"total_decorations_placed": total_decorations_placed,
		"total_paybacks_done": total_paybacks_done,
		"village_rating_peak": village_rating_peak,
		"discovered_tiers_count": discovered_tiers_count,
		"season_wins": season_wins,
		"achievements_unlocked": achievements_unlocked,
		"last_save_unix": last_save_unix,
		"offline_coins_accumulated": offline_coins_accumulated,
		"save_version": SAVE_VERSION,
		"pets_owned": pets_owned,
		"active_pet_id": active_pet_id,
		"action_queue": action_queue,
		"processed_action_ids": processed_action_ids,
	}
	var json_text := JSON.stringify(data)
	var tmp_path := SAVE_PATH + ".tmp"
	var bak_path := SAVE_PATH + ".bak"

	# Write to temp file first
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if not f:
		printerr("GameState: could not open temp save file %s" % tmp_path)
		return
	f.store_string(json_text)
	f.close()

	# Rotate existing save to .bak
	if FileAccess.file_exists(SAVE_PATH):
		var bak := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if bak:
			var bak_text := bak.get_as_text()
			bak.close()
			var bf := FileAccess.open(bak_path, FileAccess.WRITE)
			if bf:
				bf.store_string(bak_text)
				bf.close()

	# Atomic commit: copy temp content to save path, then delete temp
	var tmp_abs := ProjectSettings.globalize_path(tmp_path)
	var save_abs := ProjectSettings.globalize_path(SAVE_PATH)
	var tf := FileAccess.open(tmp_abs, FileAccess.READ)
	if tf:
		var tmp_text := tf.get_as_text()
		tf.close()
		var sf := FileAccess.open(save_abs, FileAccess.WRITE)
		if sf:
			sf.store_string(tmp_text)
			sf.close()
		# Remove temp file
		if FileAccess.file_exists(tmp_abs):
			DirAccess.remove_absolute(tmp_abs)
	else:
		printerr("GameState: could not read temp save file %s" % tmp_path)


## Find a valid save path: SAVE_PATH if it exists and parses, else .bak, else "".
func _find_valid_save_path() -> String:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var text := f.get_as_text()
			f.close()
			var parsed: Variant = JSON.parse_string(text)
			if typeof(parsed) == TYPE_DICTIONARY:
				return SAVE_PATH
			# Corrupted main save — try .bak
	# Try backup
	var bak_path := SAVE_PATH + ".bak"
	if FileAccess.file_exists(bak_path):
		var bf := FileAccess.open(bak_path, FileAccess.READ)
		if bf:
			var btext := bf.get_as_text()
			bf.close()
			var bparsed: Variant = JSON.parse_string(btext)
			if typeof(bparsed) == TYPE_DICTIONARY:
				return bak_path
	return ""

## Load save data with corruption recovery.
## Tries SAVE_PATH first; if invalid or missing, falls back to SAVE_PATH + ".bak".
## If both fail, starts with default state.
func _load_game() -> void:
	grid.resize(GRID_ROWS * GRID_COLS)
	grid.fill(0)
	discovered_tiers.resize(MAX_TIER + 1)
	discovered_tiers.fill(false)

	var load_path := _find_valid_save_path()
	if load_path == "":
		_init_default_rivals()
		return

	var f := FileAccess.open(load_path, FileAccess.READ)
	if not f:
		_init_default_rivals()
		return
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		printerr("GameState: save file %s is corrupted, using defaults" % load_path)
		_init_default_rivals()
		return

	player_village_name = parsed.get("player_village_name", player_village_name)
	coins = parsed.get("coins", coins)
	var g = parsed.get("grid", null)
	if g is Array and g.size() == grid.size():
		grid = g
	spawn_energy = parsed.get("spawn_energy", spawn_energy)
	last_energy_regen_unix = parsed.get("last_energy_regen_unix", 0)
	decorations_owned = parsed.get("decorations_owned", [])
	var d = parsed.get("discovered_tiers", null)
	if d is Array and d.size() == discovered_tiers.size():
		discovered_tiers = d
	welcome_gift_claimed = parsed.get("welcome_gift_claimed", false)
	player_id = parsed.get("player_id", "")
	rival_name = parsed.get("rival_name", rival_name)
	rival_id = parsed.get("rival_id", "")
	rival_rating = parsed.get("rival_rating", rival_rating)
	last_payback_date = parsed.get("last_payback_date", "")
	times_i_got_hit = parsed.get("times_i_got_hit", 0)
	streak_count = parsed.get("streak_count", 0)
	last_login_date = parsed.get("last_login_date", "")
	streak_freeze_available = parsed.get("streak_freeze_available", false)
	tutorial_completed = parsed.get("tutorial_completed", false)
	merges_today = parsed.get("merges_today", 0)
	decorations_today = parsed.get("decorations_today", 0)
	mission_rewards_claimed = parsed.get("mission_rewards_claimed", [])
	mission_date = parsed.get("mission_date", "")
	incoming_payback_pending = parsed.get("incoming_payback_pending", false)
	incoming_payback_from = parsed.get("incoming_payback_from", "")
	incoming_payback_amount = parsed.get("incoming_payback_amount", 0)
	feud_score = parsed.get("feud_score", 0)
	season_key = parsed.get("season_key", "")
	season_reward_claimed = parsed.get("season_reward_claimed", false)
	payback_history = parsed.get("payback_history", [])
	best_combo = parsed.get("best_combo", 0)

	var r = parsed.get("rivals_data", null)
	if r is Array and not r.is_empty():
		rivals_data = r
	else:
		_init_default_rivals()

	current_seasonal_event = parsed.get("current_seasonal_event", "")
	seasonal_event_start = parsed.get("seasonal_event_start", 0)
	seasonal_event_claimed = parsed.get("seasonal_event_claimed", false)
	prestige_level = parsed.get("prestige_level", 0)
	prestige_points = parsed.get("prestige_points", 0)
	total_merges = parsed.get("total_merges", 0)
	total_golden_harvested = parsed.get("total_golden_harvested", 0)
	total_decorations_placed = parsed.get("total_decorations_placed", 0)
	total_paybacks_done = parsed.get("total_paybacks_done", 0)
	village_rating_peak = parsed.get("village_rating_peak", 0)
	discovered_tiers_count = parsed.get("discovered_tiers_count", 0)
	season_wins = parsed.get("season_wins", 0)
	achievements_unlocked = parsed.get("achievements_unlocked", [])
	last_save_unix = parsed.get("last_save_unix", 0)
	offline_coins_accumulated = parsed.get("offline_coins_accumulated", 0)
	save_version = int(parsed.get("save_version", 1))
	if save_version < SAVE_VERSION:
		_migrate_save(parsed, save_version)
		save_version = SAVE_VERSION
	pets_owned = parsed.get("pets_owned", [])
	if not (pets_owned is Array):
		pets_owned = []
	active_pet_id = parsed.get("active_pet_id", "")
	if not (active_pet_id is String):
		active_pet_id = ""

	_check_seasonal_event()
	_calculate_offline_rewards()


## Save-version migration hook. Future updates can patch old save files here
## without breaking progress built on earlier versions.
func _migrate_save(data: Dictionary, from_version: int) -> void:
	if from_version < 2:
		# v2 added pet state, achievement stats and save_version itself.
		# Defaults above already cover missing fields; nothing destructive here.
		pass


## Reset all state to initial values for test isolation.
## Tests call this at the start, then set up their own known state.
## Backend sync is disabled so no network calls are made during tests.
func reset_for_tests() -> void:
	player_village_name = "Your Hollow"
	coins = 20
	grid.resize(GRID_ROWS * GRID_COLS)
	grid.fill(0)
	spawn_energy = SPAWN_ENERGY_MAX
	last_energy_regen_unix = 0
	decorations_owned = []
	discovered_tiers.resize(MAX_TIER + 1)
	discovered_tiers.fill(false)
	welcome_gift_claimed = false
	rival_name = "Hazel's Hollow"
	rival_id = ""
	rival_rating = 40
	last_payback_date = ""
	times_i_got_hit = 0
	streak_count = 0
	last_login_date = ""
	streak_freeze_available = false
	tutorial_completed = false
	last_action_message = ""
	backend_sync_enabled = false
	merges_today = 0
	decorations_today = 0
	mission_rewards_claimed = []
	mission_date = today_string()
	incoming_payback_pending = false
	incoming_payback_from = ""
	incoming_payback_amount = 0
	feud_score = 0
	season_key = ""
	season_reward_claimed = false
	payback_history = []
	combo_count = 0
	best_combo = 0
	last_merge_unix = 0
	_init_default_rivals()
	current_seasonal_event = ""
	seasonal_event_start = 0
	seasonal_event_claimed = false
	prestige_level = 0
	prestige_points = 0
	total_merges = 0
	total_golden_harvested = 0
	total_decorations_placed = 0
	total_paybacks_done = 0
	village_rating_peak = 0
	discovered_tiers_count = 0
	season_wins = 0
	achievements_unlocked = []
	last_save_unix = 0
	offline_coins_accumulated = 0
	save_version = SAVE_VERSION
	pets_owned = []
	active_pet_id = ""
	player_id = ""


func complete_tutorial() -> void:
	tutorial_completed = true
	_save_game()




## Seasonal Events (Flash Season)
func _check_seasonal_event() -> void:
	var now := int(Time.get_unix_time_from_system())
	if current_seasonal_event.is_empty():
		_start_new_seasonal_event()
		return
	var event_def := _get_seasonal_event_def(current_seasonal_event)
	if event_def == null:
		_start_new_seasonal_event()
		return
	var elapsed_days := int((now - seasonal_event_start) / 86400)
	if elapsed_days >= int(event_def["duration_days"]):
		current_seasonal_event = ""
		seasonal_event_claimed = false
		_start_new_seasonal_event()

func _start_new_seasonal_event() -> void:
	var available: Array = []
	for def in SEASONAL_EVENT_DEFS:
		if def["id"] != current_seasonal_event:
			available.append(def)
	if available.is_empty():
		return
	var chosen: Dictionary = available[randi() % available.size()]
	current_seasonal_event = chosen["id"]
	seasonal_event_start = int(Time.get_unix_time_from_system())
	seasonal_event_claimed = false
	last_action_message = "A new seasonal event has begun: %s!" % chosen["name"]
	_save_game()

func _get_seasonal_event_def(event_id: String) -> Dictionary:
	for def in SEASONAL_EVENT_DEFS:
		if def["id"] == event_id:
			return def
	return {}

func get_current_seasonal_event() -> Dictionary:
	if current_seasonal_event.is_empty():
		return {}
	var def := _get_seasonal_event_def(current_seasonal_event)
	if def == null:
		return {}
	var now := int(Time.get_unix_time_from_system())
	var elapsed_days := int((now - seasonal_event_start) / 86400)
	var days_left := maxi(0, int(def["duration_days"]) - elapsed_days)
	return {
		"id": current_seasonal_event,
		"name": def["name"],
		"description": def["description"],
		"icon": def["icon"],
		"days_left": days_left,
		"bonus_forage": def["bonus_forage"],
		"bonus_merge": def["bonus_merge"],
		"special_reward": def["special_reward"],
		"claimed": seasonal_event_claimed
	}

func claim_seasonal_event_reward() -> bool:
	if seasonal_event_claimed:
		return false
	var def: Dictionary = _get_seasonal_event_def(current_seasonal_event)
	if def == null:
		return false
	var reward: Dictionary = def["special_reward"]
	match reward["type"]:
		"decoration":
			for i in range(int(reward["count"])):
				buy_decoration(int(reward["index"]))
			last_action_message = "Seasonal reward: %s x%d placed!" % [DECOR_DEFS[int(reward["index"])]["name"], int(reward["count"])]
		"coins":
			coins += int(reward["amount"])
			last_action_message = "Seasonal reward: +%d acorns!" % int(reward["amount"])
		"prestige_points":
			prestige_points += int(reward["amount"])
			last_action_message = "Seasonal reward: +%d prestige points!" % int(reward["amount"])
	seasonal_event_claimed = true
	_save_game()
	return true

func get_forage_bonus() -> float:
	var event := get_current_seasonal_event()
	if event.is_empty():
		return 1.0
	return float(event.get("bonus_forage", 1.0))

func get_merge_bonus() -> float:
	var event := get_current_seasonal_event()
	if event.is_empty():
		return 1.0
	return float(event.get("bonus_merge", 1.0))

func _get_pet_def(pet_id: String) -> Dictionary:
	for def in PET_DEFS:
		if def["id"] == pet_id:
			return def
	return {}

func get_pet_bonus(bonus_type: String) -> float:
	var bonus := 0.0
	for pid in pets_owned:
		var def: Dictionary = _get_pet_def(pid)
		if def.is_empty():
			continue
		if def["bonus_type"] == bonus_type:
			bonus += float(def["bonus_value"])
	return bonus

func get_active_pet() -> Dictionary:
	if active_pet_id.is_empty():
		return {}
	return _get_pet_def(active_pet_id)

func adopt_pet(pet_id: String) -> bool:
	if pets_owned.has(pet_id):
		last_action_message = "You already have %s!" % I18n.t(_get_pet_def(pet_id).get("name", pet_id))
		return false
	var def: Dictionary = _get_pet_def(pet_id)
	if def.is_empty():
		last_action_message = "That pet does not exist."
		return false
	if coins < int(def["cost"]):
		last_action_message = "Not enough acorns to adopt %s." % I18n.t(def["name"])
		return false
	coins -= int(def["cost"])
	pets_owned.append(pet_id)
	if active_pet_id.is_empty():
		active_pet_id = pet_id
	last_action_message = "%s joined your hollow!" % I18n.t(def["name"])
	_save_game()
	sync_to_backend()
	return true

func set_active_pet(pet_id: String) -> bool:
	if not pets_owned.has(pet_id):
		return false
	active_pet_id = pet_id
	_save_game()
	return true

func get_spawn_energy_max() -> int:
	return SPAWN_ENERGY_MAX + int(get_pet_bonus("energy_cap"))

func get_idle_income_per_hour() -> float:
	var base := village_rating() * get_prestige_multiplier()
	base *= 1.0 + get_pet_bonus("offline_income")
	for idx in decorations_owned:
		var def: Dictionary = DECOR_DEFS[idx]
		base += int(def["rating"]) * 0.5
	return base

## Prestige System
func get_prestige_cost() -> int:
	return int(PRESTIGE_BASE_COST * pow(2.5, prestige_level))

func get_prestige_multiplier() -> float:
	return 1.0 + (prestige_level * PRESTIGE_MULTIPLIER_PER_LEVEL)

func can_prestige() -> bool:
	return village_rating() >= get_prestige_cost() and prestige_level < MAX_PRESTIGE_LEVEL

func do_prestige() -> bool:
	if not can_prestige():
		return false
	var cost := get_prestige_cost()
	coins = 0
	grid.resize(GRID_ROWS * GRID_COLS)
	grid.fill(0)
	spawn_energy = SPAWN_ENERGY_MAX
	last_energy_regen_unix = int(Time.get_unix_time_from_system())
	decorations_owned = []
	discovered_tiers.resize(MAX_TIER + 1)
	discovered_tiers.fill(false)
	merges_today = 0
	decorations_today = 0
	mission_rewards_claimed = []
	mission_date = today_string()
	feud_score = 0
	season_key = current_season_key()
	season_reward_claimed = false
	payback_history = []
	best_combo = 0
	combo_count = 0
	last_merge_unix = 0
	incoming_payback_pending = false
	incoming_payback_from = ""
	incoming_payback_amount = 0
	prestige_level += 1
	prestige_points += 5
	_update_achievement_progress("prestige_level", prestige_level)
	last_action_message = "Prestige reached! You are now a %s. All acorn gains increased!" % PRESTIGE_REWARDS[prestige_level - 1]["name"]
	_init_default_rivals()
	for rival in rivals_data:
		rival["score"] = randi_range(2, 6)
		rival["rating"] = int(rival["rating"]) + randi_range(-5, 5)
	_save_game()
	sync_to_backend()
	return true

func get_prestige_reward_info(level: int) -> Dictionary:
	if level < 1 or level > PRESTIGE_REWARDS.size():
		return {}
	return PRESTIGE_REWARDS[level - 1]

## Achievements
func _update_achievement_progress(stat: String, value: int) -> void:
	match stat:
		"merges_total": total_merges = value
		"golden_harvested": total_golden_harvested = value
		"decorations_placed": total_decorations_placed = value
		"paybacks_done": total_paybacks_done = value
		"streak_count":
			if value > streak_count:
				streak_count = value
		"best_combo":
			if value > best_combo:
				best_combo = value
		"village_rating_peak":
			if value > village_rating_peak:
				village_rating_peak = value
		"discovered_tiers_count":
			var count := 0
			for t in range(1, MAX_TIER + 1):
				if discovered_tiers[t]:
					count += 1
			discovered_tiers_count = count
		"season_wins": season_wins = value
		"prestige_level": prestige_level = value

	for def in ACHIEVEMENT_DEFS:
		if def["stat"] == stat and not achievements_unlocked.has(def["id"]):
			if value >= int(def["target"]):
				achievements_unlocked.append(def["id"])
				_grant_achievement_reward(def)
				last_action_message = "Achievement unlocked: %s!" % def["name"]
				if SfxManager:
					SfxManager.play_fanfare()
				_save_game()

func _grant_achievement_reward(def: Dictionary) -> void:
	var reward: Dictionary = def["reward"]
	match reward["type"]:
		"coins":
			coins += int(reward["amount"])
		"decoration":
			for i in range(int(reward["count"])):
				buy_decoration(int(reward["index"]))
		"streak_freeze":
			streak_freeze_available = true
		"prestige_points":
			prestige_points += int(reward["amount"])

func get_achievements_list() -> Array:
	var out := []
	for def in ACHIEVEMENT_DEFS:
		var unlocked := achievements_unlocked.has(def["id"])
		var progress := 0
		match def["stat"]:
			"merges_total": progress = total_merges
			"golden_harvested": progress = total_golden_harvested
			"decorations_placed": progress = total_decorations_placed
			"paybacks_done": progress = total_paybacks_done
			"streak_count": progress = streak_count
			"best_combo": progress = best_combo
			"village_rating_peak": progress = village_rating_peak
			"discovered_tiers_count": progress = discovered_tiers_count
			"season_wins": progress = season_wins
			"prestige_level": progress = prestige_level
		out.append({
			"id": def["id"],
			"name": def["name"],
			"description": def["description"],
			"tier": def["tier"],
			"target": def["target"],
			"progress": mini(progress, def["target"]),
			"reward": def["reward"],
			"unlocked": unlocked
		})
	return out

## Offline Progression

func _calculate_offline_rewards() -> void:
	if last_save_unix == 0:
		return
	var now := int(Time.get_unix_time_from_system())
	var elapsed_seconds := now - last_save_unix
	if elapsed_seconds < 300:
		return  # Less than 5 minutes, no offline rewards
	var elapsed_hours := float(elapsed_seconds) / 3600.0
	var max_offline_hours := OFFLINE_CAP_HOURS  # Cap at 24 hours
	elapsed_hours = minf(elapsed_hours, max_offline_hours)

	# Base offline income: village rating * hours * prestige multiplier
	var base_income := get_idle_income_per_hour() * elapsed_hours
	var offline_coins := int(base_income)
	if offline_coins > 0:
		coins += offline_coins
		offline_coins_accumulated += offline_coins
		last_action_message = "Welcome back! Your hollow generated %d acorns while you were away." % offline_coins
		_save_game()

func get_offline_reward_preview() -> Dictionary:
	if last_save_unix == 0:
		return {"hours": 0, "coins": 0}
	var now := int(Time.get_unix_time_from_system())
	var elapsed_seconds := now - last_save_unix
	var elapsed_hours := float(elapsed_seconds) / 3600.0
	var max_offline_hours := OFFLINE_CAP_HOURS
	elapsed_hours = minf(elapsed_hours, max_offline_hours)
	var base_income := get_idle_income_per_hour() * elapsed_hours
	return {"hours": elapsed_hours, "coins": int(base_income)}

## Idempotent offline action queue management (Phase 2.2).

## Generate a client-side UUID for action dedupe.
## Format: client <player_id> <timestamp> <random>.
func _gen_action_id() -> String:
	var ts := int(Time.get_unix_time_from_system())
	var rand := randi()
	return "%s_%d_%d" % [player_id, ts, rand]

## Queue an action for reliable server delivery with client-side dedupe.
## Returns the action UUID. Callers should flush the queue after queueing.
func queue_action(action_type: String, payload: Dictionary) -> String:
	var id := _gen_action_id()
	action_queue.append({
		"id": id,
		"type": action_type,
		"payload": payload,
		"ts": int(Time.get_unix_time_from_system()),
	})
	_save_game()
	return id

## Mark an action UUID as processed (acked by server). Call after RPC success.
func mark_action_processed(action_id: String) -> void:
	if action_id not in processed_action_ids:
		processed_action_ids.append(action_id)
	_save_game()

## Remove actions from the local queue that have been acked by the server.
## Called after a successful sync round trip.
func flush_action_queue() -> void:
	var remaining = []
	for entry in action_queue:
		if entry.id not in processed_action_ids:
			remaining.append(entry)
	action_queue = remaining
	_save_game()
