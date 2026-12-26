extends Node
## Headless smoke test for the complete first-session demo path and competitive league.
## Run with: godot --headless --path . --quit -s res://tests/DemoFlowTest.gd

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
	_assert_true(not state.try_daily_payback()["success"], "daily payback cooldown")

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
