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

const GRID_ROWS := 5
const GRID_COLS := 4
const MAX_TIER := 6
const SPAWN_ENERGY_MAX := 5
const SPAWN_ENERGY_REGEN_SECONDS := 30.0
const COMBO_WINDOW_SECONDS := 8

## Index 0 is unused (tier 0 = empty cell).
const TIER_NAMES := ["", "Acorn", "Pinecone", "Berry Basket", "Honeycomb", "Treasure Chest", "Golden Acorn"]
const TIER_ICONS := ["", "🌰", "🌲", "🫐", "🍯", "🪙", "🌟"]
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

const SAVE_PATH := "user://save.json"


func _ready() -> void:
	_load_game()
	_check_daily_login()
	_check_season()
	if player_id.is_empty():
		player_id = _new_player_id()
		_save_game()
	var backend = _backend_client()
	if backend != null and backend.is_available():
		backend.profile_loaded.connect(_on_profile_loaded)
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
	return total


func max_possible_rating() -> int:
	var total := 0
	for def in DECOR_DEFS:
		total += int(def["rating"])
	return total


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
	var reward := sell_value(new_tier) + maxi(0, combo_count - 1) * 3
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
	grid[cell] = 0
	last_action_message = "Harvested a %s: +%d acorns! The tile is free again." % [TIER_NAMES[MAX_TIER], reward]
	_save_game()
	sync_to_backend()
	return true


func _mark_discovered(tier: int) -> void:
	if tier >= 0 and tier < discovered_tiers.size():
		discovered_tiers[tier] = true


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
	last_action_message = "Placed %s in your hollow." % def["name"]
	_save_game()
	sync_to_backend()
	return true


## A genuine, one-time welcome gift — no purchase required, no condition attached.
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
## Follows Idea 1 in D:\game-dev ("elegir a quién visitar/vengarte").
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

	# Decorations are repeatable, so rating can climb indefinitely — but Supabase
	# schema limits amount to 1-20. Clamped to 20 to protect database integrity.
	var stolen := mini(20, randi_range(3, 8) + int(rival_rating / 20.0))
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
		backend.create_payback(player_id, rival_id, stolen)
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
		spawn_energy = mini(SPAWN_ENERGY_MAX, spawn_energy + gained)
		last_energy_regen_unix += int(gained * SPAWN_ENERGY_REGEN_SECONDS)
		_save_game()


func _save_game() -> void:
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
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _load_game() -> void:
	grid.resize(GRID_ROWS * GRID_COLS)
	grid.fill(0)
	discovered_tiers.resize(MAX_TIER + 1)
	discovered_tiers.fill(false)

	if not FileAccess.file_exists(SAVE_PATH):
		_init_default_rivals()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		_init_default_rivals()
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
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


func complete_tutorial() -> void:
	tutorial_completed = true
	_save_game()
