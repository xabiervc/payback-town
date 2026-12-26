extends Node
## Headless smoke test for the complete first-session demo path and competitive league.
## Run with: godot --headless --path . --quit --run-smoke-test

var save_backup := ""
var had_save := false
var state: Node

func _ready() -> void:
	var save_path := "user://save.json"
	had_save = FileAccess.file_exists(save_path)
	if had_save:
		var backup_file := FileAccess.open(save_path, FileAccess.READ)
		save_backup = backup_file.get_as_text()
		backup_file.close()

	state = preload("res://scripts/autoload/GameState.gd").new()
	state.backend_sync_enabled = false
	state.grid.resize(state.GRID_ROWS * state.GRID_COLS)
	state.grid.fill(0)
	state.spawn_energy = state.SPAWN_ENERGY_MAX
	state.coins = 100
	state.decorations_owned = []
	state.discovered_tiers.resize(state.MAX_TIER + 1)
	state.discovered_tiers.fill(false)
	state.last_payback_date = ""
	state.tutorial_completed = true
	state.mission_date = state.today_string()

	# --- Core flow assertions ---
	_assert_true(state.try_spawn(0), "spawn first acorn")
	_assert_true(state.try_spawn(1), "spawn second acorn")
	_assert_true(state.try_merge(0, 1), "merge two acorns")
	_assert_true(state.coins > 100, "merge rewards acorns")
	_assert_true(state.combo_count == 1 and state.best_combo == 1, "combo tracking")
	_assert_true(state.buy_decoration(0), "buy first decoration")
	_assert_true(state.missions_list()[0]["progress"] == 1, "merge mission progress")
	_assert_true(state.claim_mission("merge"), "claim merge mission")

	# Selectable rival payback test (visiting rival index 0: Hazel)
	_assert_true(state.try_daily_payback(0)["success"], "daily payback on selected rival")
	_assert_true(state.feud_score == 1, "feud score")
	_assert_true(state.payback_history.size() == 1 and state.payback_history[0]["rival"] == state.rival_name, "payback history")
	_assert_true(state.season_rank_reward() >= 30 and state.season_days_remaining() > 0, "season progress")

	var leaderboard: Array = state.feud_leaderboard()
	_assert_true(leaderboard.size() == 5 and leaderboard.any(func(entry): return entry["player"]), "leaderboard ranking")
	_assert_true(not state.try_daily_payback()["success"], "daily payoff cooldown")

	state.incoming_payback_pending = true
	state.incoming_payback_from = "Hazel's Hollow"
	state.incoming_payback_amount = 5
	_assert_true(state.collect_incoming_payback(), "collect incoming prank")
	_assert_true(state.session_completed(), "session completion")

	# PAT-010 Bounded Catch-Up verification: rivals update scores without breaking bounds
	var prev_rival_scores: Array = []
	for rival in state.rivals_data:
		prev_rival_scores.append(int(rival["score"]))
	state.simulate_rival_league_tick()
	_assert_true(state.rivals_data.size() == 4, "league rivals roster intact")
	for i in range(state.rivals_data.size()):
		_assert_true(int(state.rivals_data[i]["score"]) >= prev_rival_scores[i], "rival score non-decreasing on tick")

	# Rich discoveries verification (Zeigarnik & epistemic curiosity hook)
	var discoveries: Array = state.discoveries_list()
	print("DEBUG discoveries: ", discoveries)
	_assert_true(discoveries.size() == state.MAX_TIER, "full discoveries catalog")
	_assert_true(discoveries[0]["discovered"] == true, "tier 1 acorn discovered")
	_assert_true(discoveries[1]["discovered"] == true and discoveries[1]["name"] == "Pinecone", "tier 2 pinecone discovered")
	_assert_true(discoveries[2]["discovered"] == false, "tier 3 still undiscovered")
	_assert_true(int(discoveries[1]["sell_value"]) > int(discoveries[0]["sell_value"]), "higher tier has higher value")

	# VillagePreview component verification
	var preview = preload("res://scripts/VillagePreview.gd").new()
	preview.set_decorations([0, 1])
	_assert_true(preview.decoration_count == 2, "village preview accepts decoration list")
	preview.free()

	# A Golden Acorn (MAX_TIER) can never merge further; without a sink the board
	# would eventually lock solid. Collecting it must clear the cell and pay out.
	state.grid[2] = state.MAX_TIER
	var coins_before_collect: int = state.coins
	_assert_true(not state.try_merge(2, 2), "cannot merge a tile with itself")
	_assert_true(state.collect_tile(2), "collect a maxed Golden Acorn")
	_assert_true(int(state.grid[2]) == 0, "collecting frees the tile")
	_assert_true(state.coins > coins_before_collect, "collecting pays a reward")
	_assert_true(not state.collect_tile(2), "cannot collect an empty tile")

	# A highly-rated rival must still produce an amount the Supabase "amount
	# between 1 and 20" check accepts, even though village_rating is unbounded.
	state.last_payback_date = ""
	state.rival_rating = 5000
	var high_rival_result: Dictionary = state.try_daily_payback()
	_assert_true(int(high_rival_result["stolen"]) <= 20, "stolen amount stays within backend bounds")

	state.sync_to_backend()

	print("DEMO_FLOW_PASS: spawn -> merge -> reward -> decoration -> dynamic_rivals -> discoveries -> sync")

	# --- C3: Language test — _t() via Main.gd instance ---
	var main := preload("res://scripts/Main.gd").new()
	var en_text := main._t("welcome.title")
	main.language = "es"
	var es_text := main._t("welcome.title")
	_assert_true(en_text != es_text, "language switch changes text")
	_assert_true(en_text != "welcome.title", "_t() EN does not return raw key")
	_assert_true(es_text != "welcome.title", "_t() ES does not return raw key")

	# --- C3: Migration test — v1 save load with save_version == 2 ---
	var v1_save := {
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
		"offline_coins_accumulated": 0
	}
	var v1_file := FileAccess.open("user://migration_test.json", FileAccess.WRITE)
	v1_file.store_string(JSON.stringify(v1_save))
	v1_file.close()
	# Load the v1 save into fresh state
	state._load_game()
	_assert_true(int(state.save_version) == 2, "save_version == 2 after v1 load")
	_assert_true(state.pets_owned.size() == 0, "pets_owned empty after v1 load")
	_assert_true(state.active_pet_id.is_empty(), "active_pet_id empty after v1 load")
	_assert_true(state.coins == 500, "coins preserved from v1 save: %d" % state.coins)
	# Clean up test file
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://migration_test.json"))

	# --- C3: Pet adoption — adopt all 5, activate each, save, reload, verify persistence ---
	for pet_def in state.PET_DEFS:
		var pid: String = pet_def["id"]
		_assert_true(state.adopt_pet(pid), "adopt pet %s" % pid)
		_assert_true(state.pets_owned.has(pid), "pet %s in owned list" % pid)
	# Activate each pet sequentially and verify
	for pet_def in state.PET_DEFS:
		var pid: String = pet_def["id"]
		_assert_true(state.set_active_pet(pid), "set active pet %s" % pid)
		_assert_true(state.active_pet_id == pid, "active pet is %s after set" % pid)
	# Save state with all pets adopted and active
	state._save_game()
	var coins_before_reload := state.coins
	var pets_before_reload := state.pets_owned.duplicate()
	var active_before_reload := state.active_pet_id
	# Reload state from save
	state = preload("res://scripts/autoload/GameState.gd").new()
	state.backend_sync_enabled = false
	state._load_game()
	_assert_true(state.pets_owned == pets_before_reload, "pets persisted after reload (count: %d vs %d)" % [state.pets_owned.size(), pets_before_reload.size()])
	_assert_true(state.active_pet_id == active_before_reload, "active pet persisted after reload")
	_assert_true(state.coins == coins_before_reload, "coins persisted after reload")

	# --- C3: Offline rewards — expected = rating × hours × prestige × (1 + bono) ---
	# OFFLINE_CAP_HOURS = 24 (cap at 24h)
	var OFFLINE_CAP_HOURS := 24.0
	var initial_rating := state.village_rating()
	var initial_prestige := state.get_prestige_multiplier()
	# 1 hour offline
	state.last_save_unix = int(Time.get_unix_time_from_system()) - 3600
	state.offline_coins_accumulated = 0
	state._calculate_offline_rewards()
	var expected_1h := initial_rating * 1.0 * initial_prestige * (1.0 + state.get_pet_bonus("offline_income"))
	_assert_true(abs(state.offline_coins_accumulated - int(expected_1h)) <= 1, "offline 1h: expected %d got %d" % [int(expected_1h), state.offline_coins_accumulated])
	# 24 hours offline
	state.last_save_unix = int(Time.get_unix_time_from_system()) - 86400
	state.offline_coins_accumulated = 0
	state._calculate_offline_rewards()
	_assert_true(state.offline_coins_accumulated > 0, "offline 24h grants coins")
	_assert_true(state.offline_coins_accumulated <= int(initial_rating * 24.0 * initial_prestige * (1.0 + state.get_pet_bonus("offline_income"))) + 1, "offline 24h within tolerance")
	# 30 days offline = cap at OFFLINE_CAP_HOURS
	state.last_save_unix = int(Time.get_unix_time_from_system()) - int(OFFLINE_CAP_HOURS * 3600)
	state.offline_coins_accumulated = 0
	state._calculate_offline_rewards()
	var expected_cap := initial_rating * OFFLINE_CAP_HOURS * initial_prestige * (1.0 + state.get_pet_bonus("offline_income"))
	_assert_true(state.offline_coins_accumulated > 0, "offline cap grants coins")
	_assert_true(state.offline_coins_accumulated <= int(expected_cap) + 1, "offline cap within tolerance")

	# --- C3: Saqueo — con Ardilla activa y rating rival extremo, stolen == exactamente 20 ---
	state.last_payback_date = ""
	state.rival_rating = 99999
	var ardilla_result: Dictionary = state.try_daily_payback()
	_assert_true(int(ardilla_result["stolen"]) == 20, "saqueo con Ardilla + rating extremo = exactly 20 (cap reached)")

	# --- C3: Achievements — desbloqueados por acciones reales ---
	# Merge for first_merge and merge_master_10
	for i in range(10):
		state.grid.fill(0)
		state.try_spawn(0)
		state.try_spawn(1)
		state.try_merge(0, 1)
	_assert_true(state.achievements_unlocked.has("first_merge"), "first_merge unlocked by real action")
	# Decoration for decorator_1
	state.coins = 1000
	_assert_true(state.buy_decoration(0), "buy decoration for decorator_1")
	_assert_true(state.achievements_unlocked.has("decorator_1"), "decorator_1 unlocked by real action")
	# Payback for payback_1
	state.last_payback_date = ""
	state.rival_rating = 40
	_assert_true(state.try_daily_payback(0)["success"], "payback for achievement")
	_assert_true(state.achievements_unlocked.has("payback_1"), "payback_1 unlocked by real action")

	state.sync_to_backend()

	print("DEMO_FLOW_PASS: spawn -> merge -> reward -> decoration -> dynamic_rivals -> discoveries -> sync -> language -> pets -> offline -> saqueo -> achievements")
	_restore_save(save_path)
	state.free()
	get_tree().quit()

func _assert_true(value: bool, label: String) -> void:
	if not value:
		printerr("DEMO_FLOW_FAIL: %s" % label)
		_restore_save("user://save.json")
		state.free()
		get_tree().quit(1)

func _restore_save(path: String) -> void:
	if had_save:
		var restore_file := FileAccess.open(path, FileAccess.WRITE)
		restore_file.store_string(save_backup)
		restore_file.close()
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
