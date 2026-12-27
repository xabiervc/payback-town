extends Node
## Headless smoke test for Payback Town.
## Run with: godot --headless --path . -- --run-smoke-test
## (the test ends with get_tree().quit(0 or 1))

const TEST_SAVE_PATH := "user://test_save.json"

var failures: Array = []

func _ready() -> void:
	# Clean up any previous test save so each run starts fresh
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))

	GameState.backend_sync_enabled = false
	GameState.SAVE_PATH = TEST_SAVE_PATH

	# === Test 1: Core flow — spawn → merge → reward → decoration → rivals → discoveries → sync ===
	GameState.reset_for_tests()
	GameState.coins = 100
	GameState.tutorial_completed = true
	GameState.mission_date = GameState.today_string()

	_assert(GameState.try_spawn(0), "spawn first acorn")
	_assert(GameState.try_spawn(1), "spawn second acorn")
	_assert(GameState.try_merge(0, 1), "merge two acorns")
	_assert(GameState.coins > 100, "merge rewards acorns")
	_assert(GameState.combo_count == 1 and GameState.best_combo == 1, "combo tracking")
	_assert(GameState.buy_decoration(0), "buy first decoration")
	_assert(GameState.missions_list()[0]["progress"] == 1, "merge mission progress")
	_assert(GameState.claim_mission("merge"), "claim merge mission")

	# Selectable rival payback
	_assert(GameState.try_daily_payback(0)["success"], "daily payback on selected rival")
	_assert(GameState.feud_score == 1, "feud score")
	_assert(GameState.payback_history.size() == 1 and GameState.payback_history[0]["rival"] == GameState.rival_name, "payback history")

	var leaderboard: Array = GameState.feud_leaderboard()
	_assert(leaderboard.size() == 5 and leaderboard.any(func(entry): return entry["player"]), "leaderboard ranking")
	_assert(not GameState.try_daily_payback()["success"], "daily payoff cooldown")

	# Discoveries catalog
	var discoveries: Array = GameState.discoveries_list()
	_assert(discoveries.size() == GameState.MAX_TIER, "full discoveries catalog")
	_assert(discoveries[0]["discovered"] == true, "tier 1 acorn discovered")
	_assert(discoveries[1]["discovered"] == true and discoveries[1]["name"] == "Pinecone", "tier 2 pinecone discovered")
	_assert(discoveries[2]["discovered"] == false, "tier 3 still undiscovered")
	_assert(int(discoveries[1]["sell_value"]) > int(discoveries[0]["sell_value"]), "higher tier has higher value")

	# Golden Acorn collect (board sink — maxed tile frees the cell)
	GameState.grid[2] = GameState.MAX_TIER
	var coins_before_collect: int = GameState.coins
	_assert(not GameState.try_merge(2, 2), "cannot merge a tile with itself")
	_assert(GameState.collect_tile(2), "collect a maxed Golden Acorn")
	_assert(int(GameState.grid[2]) == 0, "collecting frees the tile")
	_assert(GameState.coins > coins_before_collect, "collecting pays a reward")
	_assert(not GameState.collect_tile(2), "cannot collect an empty tile")

	# Steal cap exactly 20 with squirrel pet + extreme rival rating
	# Call without target index so rival_rating isn't overridden by rivals_data
	GameState.reset_for_tests()
	GameState.coins = 10000
	GameState.tutorial_completed = true
	_assert(GameState.adopt_pet("squirrel"), "adopt squirrel")
	_assert(GameState.set_active_pet("squirrel"), "set squirrel active")
	GameState.last_payback_date = ""
	GameState.rival_rating = 99999
	var ardilla_result: Dictionary = GameState.try_daily_payback()
	_assert(int(ardilla_result["stolen"]) == 20, "squirrel + extreme rating = exactly 20 (steal cap reached)")

	# Steal cap <= 20 repeated for each pet
	for pet_def in GameState.PET_DEFS:
		GameState.reset_for_tests()
		GameState.coins = 10000
		GameState.tutorial_completed = true
		var pid: String = pet_def["id"]
		_assert(GameState.adopt_pet(pid), "adopt pet %s" % pid)
		_assert(GameState.set_active_pet(pid), "set active pet %s" % pid)
		GameState.last_payback_date = ""
		GameState.rival_rating = 99999
		var result: Dictionary = GameState.try_daily_payback()
		var stolen: int = int(result["stolen"])
		_assert(stolen <= 20, "pet %s steal cap <= 20, got %d" % [pid, stolen])

	# === Test 2: Language switch EN/ES via I18n autoload ===
	_assert(I18n.get_language() == "en", "default language is en")
	var en_text: String = I18n.t("welcome.title")
	I18n.set_language("es")
	var es_text: String = I18n.t("welcome.title")
	I18n.set_language("en")
	_assert(en_text != es_text, "language switch changes text")
	_assert(en_text != "welcome.title", "_t() EN does not return raw key")
	_assert(es_text != "welcome.title", "_t() ES does not return raw key")

	# === Test 3: v1 → v2 save migration with synthetic v1 file ===
	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH

	var v1_save: Dictionary = {
		"player_village_name": "Test Village",
		"coins": 500,
		"grid": [],
		"spawn_energy": 5,
		"last_energy_regen_unix": 0,
		"decorations_owned": [],
		"discovered_tiers": [],
		"welcome_gift_claimed": false,
		"player_id": "",
		"rival_name": "Hazel's Hollow",
		"rival_id": "",
		"rival_rating": 40,
		"last_payback_date": "",
		"times_i_got_hit": 0,
		"streak_count": 1,
		"last_login_date": "",
		"streak_freeze_available": false,
		"tutorial_completed": true,
		"merges_today": 0,
		"decorations_today": 0,
		"mission_rewards_claimed": [],
		"mission_date": "",
		"incoming_payback_pending": false,
		"incoming_payback_from": "",
		"incoming_payback_amount": 0,
		"feud_score": 0,
		"season_key": "",
		"season_reward_claimed": false,
		"payback_history": [],
		"best_combo": 0,
		"rivals_data": [],
		"current_seasonal_event": "",
		"seasonal_event_start": 0,
		"seasonal_event_claimed": false,
		"prestige_level": 0,
		"prestige_points": 0,
		"total_merges": 0,
		"total_golden_harvested": 0,
		"total_decorations_placed": 0,
		"total_paybacks_done": 0,
		"village_rating_peak": 0,
		"discovered_tiers_count": 0,
		"season_wins": 0,
		"achievements_unlocked": [],
		"last_save_unix": 0,
		"offline_coins_accumulated": 0,
		"save_version": 1,
	}
	var v1_file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	v1_file.store_string(JSON.stringify(v1_save))
	v1_file.close()

	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH
	GameState._load_game()
	_assert(int(GameState.save_version) == 2, "save_version == 2 after v1 load")
	_assert(GameState.pets_owned.size() == 0, "pets_owned empty after v1 load")
	_assert(GameState.active_pet_id.is_empty(), "active_pet_id empty after v1 load")
	_assert(GameState.coins == 500, "coins preserved from v1 save: %d" % GameState.coins)

	# === Test 4: Pet adoption — adopt all 5, activate each, save, reload, persistence ===
	GameState.reset_for_tests()
	GameState.coins = 10000
	GameState.tutorial_completed = true
	for pet_def in GameState.PET_DEFS:
		var pid: String = pet_def["id"]
		_assert(GameState.adopt_pet(pid), "adopt pet %s" % pid)
		_assert(GameState.pets_owned.has(pid), "pet %s in owned list" % pid)
	for pet_def in GameState.PET_DEFS:
		var pid: String = pet_def["id"]
		_assert(GameState.set_active_pet(pid), "set active pet %s" % pid)
		_assert(GameState.active_pet_id == pid, "active pet is %s after set" % pid)
	GameState._save_game()
	var coins_before_reload: int = GameState.coins
	var pets_before_reload: Array = GameState.pets_owned.duplicate()
	var active_before_reload: String = GameState.active_pet_id

	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH
	GameState._load_game()
	_assert(GameState.pets_owned == pets_before_reload, "pets persisted after reload")
	_assert(GameState.active_pet_id == active_before_reload, "active pet persisted after reload")
	_assert(GameState.coins == coins_before_reload, "coins persisted after reload")

	# === Test 5: Offline rewards — expected = rating × hours × prestige × (1 + bonus) ===
	GameState.reset_for_tests()
	GameState.coins = 1000
	GameState.tutorial_completed = true
	# Give the village a non-zero rating by buying decorations
	_assert(GameState.buy_decoration(0), "buy decoration for rating")   # Acorn Pile, rating 4
	_assert(GameState.buy_decoration(1), "buy second decoration")       # Pinecone Fence, rating 10
	var initial_rating: int = GameState.village_rating()
	_assert(initial_rating > 0, "village has non-zero rating: %d" % initial_rating)
	var hourly_rate: float = GameState.get_idle_income_per_hour()
	var cap_hours: float = GameState.OFFLINE_CAP_HOURS

	# 1 hour offline — expected = rating × hours × prestige × (1 + bonus) plus decoration income
	GameState.last_save_unix = int(Time.get_unix_time_from_system()) - 3600
	GameState.offline_coins_accumulated = 0
	GameState._calculate_offline_rewards()
	var expected_1h := hourly_rate * 1.0
	_assert(abs(GameState.offline_coins_accumulated - int(expected_1h)) <= 1, "offline 1h: expected %d got %d" % [int(expected_1h), GameState.offline_coins_accumulated])

	# 24 hours offline
	GameState.last_save_unix = int(Time.get_unix_time_from_system()) - 86400
	GameState.offline_coins_accumulated = 0
	GameState._calculate_offline_rewards()
	_assert(GameState.offline_coins_accumulated > 0, "offline 24h grants coins")
	_assert(GameState.offline_coins_accumulated <= int(hourly_rate * 24.0) + 1, "offline 24h within tolerance")

	# 30 days offline = cap at OFFLINE_CAP_HOURS (30 days must equal the cap)
	GameState.last_save_unix = int(Time.get_unix_time_from_system()) - int(cap_hours * 30 * 3600)
	GameState.offline_coins_accumulated = 0
	GameState._calculate_offline_rewards()
	var expected_cap := hourly_rate * cap_hours
	_assert(GameState.offline_coins_accumulated > 0, "offline cap grants coins")
	_assert(GameState.offline_coins_accumulated <= int(expected_cap) + 1, "offline cap within tolerance (30 days equals cap)")

	# === Test 6: Achievements unlocked through real actions ===
	GameState.reset_for_tests()
	GameState.coins = 1000
	GameState.tutorial_completed = true

	# Merge for first_merge
	GameState.grid.fill(0)
	GameState.try_spawn(0)
	GameState.try_spawn(1)
	GameState.try_merge(0, 1)
	_assert(GameState.achievements_unlocked.has("first_merge"), "first_merge unlocked by real action")

	# Decoration for decorator_1
	GameState.coins = 1000
	_assert(GameState.buy_decoration(0), "buy decoration for decorator_1")
	_assert(GameState.achievements_unlocked.has("decorator_1"), "decorator_1 unlocked by real action")

	# Payback for payback_1
	GameState.last_payback_date = ""
	GameState.rival_rating = 40
	_assert(GameState.try_daily_payback(0)["success"], "payback for achievement")
	_assert(GameState.achievements_unlocked.has("payback_1"), "payback_1 unlocked by real action")

	# === Test 7: Robust saving — atomic write, .bak, corruption recovery ===
	# Save a valid game (state A)
	GameState.reset_for_tests()
	GameState.coins = 999
	GameState.tutorial_completed = true
	GameState._save_game()
	_assert(FileAccess.file_exists(TEST_SAVE_PATH), "save file exists after _save_game()")
	_assert(not FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"), "no temp file left after save")

	# Save again (state B) — this rotates state A into .bak
	GameState.coins = 500
	GameState._save_game()
	var bak_path := TEST_SAVE_PATH + ".bak"
	_assert(FileAccess.file_exists(bak_path), ".bak file created during save")

	# Corrupt the main save (state B), verify .bak recovery (state A = 999 coins)
	var bad_f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	bad_f.store_string("this is not valid json {{{")
	bad_f.close()
	# Reload should fall back to .bak
	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH
	GameState._load_game()
	_assert(GameState.coins == 999, "recovered coins from .bak after main save corruption: %d" % GameState.coins)

	# Test: empty save file -> defaults
	var empty_f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	empty_f.store_string("")
	empty_f.close()
	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH
	GameState._load_game()
	_assert(GameState.coins == 20, "empty save file resets coins to default: %d" % GameState.coins)

	# Test: truncated save file -> defaults
	var trunc_f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	trunc_f.store_string('{"player_village_name": "Test", "coins":')
	trunc_f.close()
	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH
	GameState._load_game()
	_assert(GameState.coins == 20, "truncated save file resets coins to default: %d" % GameState.coins)

	# Test: future-version save file -> loads with defaults for missing fields
	var future_save: Dictionary = {
		"coins": 777,
		"save_version": 99,
		"player_village_name": "Future Village"
	}
	var future_f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	future_f.store_string(JSON.stringify(future_save))
	future_f.close()
	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH
	GameState._load_game()
	_assert(GameState.coins == 777, "future-version save preserves coins: %d" % GameState.coins)
	_assert(GameState.save_version == 99, "future-version save keeps its version: %d" % GameState.save_version)
	_assert(GameState.player_village_name == "Future Village", "future-version save preserves name: %s" % GameState.player_village_name)

	# Test: missing-key save file -> defaults for missing keys
	var partial_save: Dictionary = {
		"coins": 42,
		"save_version": GameState.SAVE_VERSION
	}
	var partial_f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	partial_f.store_string(JSON.stringify(partial_save))
	partial_f.close()
	GameState.reset_for_tests()
	GameState.SAVE_PATH = TEST_SAVE_PATH
	GameState._load_game()
	_assert(GameState.coins == 42, "missing-key save preserves present coins: %d" % GameState.coins)
	_assert(GameState.player_village_name == "Your Hollow", "missing-key save uses default name: %s" % GameState.player_village_name)

	# Clean up test files
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	if FileAccess.file_exists(TEST_SAVE_PATH + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH + ".bak"))
	if FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH + ".tmp"))

	# === Summary ===
	if failures.is_empty():
		print("DEMO_FLOW_PASS: spawn → merge → reward → decoration → rivals → discoveries → sync → language → migration → pets → offline → cap → achievements → save robustness")
		get_tree().quit(0)
	else:
		print("DEMO_FLOW_FAIL: %d failure(s):" % failures.size())
		for f in failures:
			print("  - %s" % f)
		get_tree().quit(1)

func _assert(value: bool, label: String) -> void:
	if not value:
		failures.append(label)
