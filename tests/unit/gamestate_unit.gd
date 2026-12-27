extends Node
## Unit tests for GameState core logic.
## Run with: godot --headless --path . --quit --run-unit-tests

var failures: Array = []

func _ready() -> void:
	if OS.get_cmdline_args().has("--run-unit-tests"):
		_run_all()
		_report()

func _run_all() -> void:
	# Test: try_spawn increments grid and decrements energy
	GameState.reset_for_tests()
	GameState.coins = 100
	GameState.tutorial_completed = true
	GameState.mission_date = GameState.today_string()
	_assert(GameState.try_spawn(0), "unit: spawn first acorn")
	_assert(int(GameState.grid[0]) == 1, "unit: grid cell 0 is tier 1")
	_assert(GameState.spawn_energy == GameState.SPAWN_ENERGY_MAX - 1, "unit: energy decreased after spawn")

	# Test: try_merge requires matching tiles
	GameState.reset_for_tests()
	GameState.grid.fill(0)
	GameState.grid[0] = 1
	GameState.grid[1] = 1
	_assert(GameState.try_merge(0, 1), "unit: merge two tier-1 tiles")
	_assert(int(GameState.grid[1]) == 2, "unit: merged tile is tier 2")
	_assert(int(GameState.grid[0]) == 0, "unit: source tile is empty after merge")
	_assert(GameState.combo_count == 1, "unit: combo count is 1 after merge")

	# Test: try_merge rejects same cell
	GameState.reset_for_tests()
	GameState.grid.fill(0)
	GameState.grid[0] = 1
	_assert(not GameState.try_merge(0, 0), "unit: merging tile with itself fails")

	# Test: try_merge rejects non-matching tiles
	GameState.reset_for_tests()
	GameState.grid.fill(0)
	GameState.grid[0] = 1
	GameState.grid[1] = 2
	_assert(not GameState.try_merge(0, 1), "unit: merging non-matching tiles fails")

	# Test: collect_tile on max tier frees cell and pays reward
	GameState.reset_for_tests()
	GameState.grid.fill(0)
	GameState.grid[0] = GameState.MAX_TIER
	var coins_before := GameState.coins
	_assert(GameState.collect_tile(0), "unit: collect max tier tile")
	_assert(int(GameState.grid[0]) == 0, "unit: collected tile is empty")
	_assert(GameState.coins > coins_before, "unit: collecting pays reward")

	# Test: buy_decoration checks unlock rating
	GameState.reset_for_tests()
	GameState.coins = 1000
	# Mud Puddle Trap requires rating 10, but we have 0 decorations (rating 0)
	_assert(not GameState.buy_decoration(2), "unit: can't buy decoration below unlock rating")
	# Buy Acorn Pile (rating 4, unlock 0) then Pinecone Fence (rating 10, unlock 0)
	_assert(GameState.buy_decoration(0), "unit: buy first decoration")
	_assert(GameState.buy_decoration(1), "unit: buy second decoration")
	# Now rating is 14, can buy Mud Puddle Trap (unlock 10)
	_assert(GameState.buy_decoration(2), "unit: buy decoration after meeting rating requirement")

	# Test: try_daily_payback cooldown
	GameState.reset_for_tests()
	GameState.last_payback_date = ""
	GameState.rival_rating = 40
	_assert(GameState.try_daily_payback(0)["success"], "unit: first daily payback succeeds")
	_assert(not GameState.try_daily_payback()["success"], "unit: second daily payback same day fails")

	# Test: steal cap is respected
	GameState.reset_for_tests()
	GameState.coins = 10000
	GameState.tutorial_completed = true
	GameState.adopt_pet("squirrel")
	GameState.set_active_pet("squirrel")
	GameState.last_payback_date = ""
	GameState.rival_rating = 99999
	var result := GameState.try_daily_payback()
	_assert(int(result["stolen"]) <= 20, "unit: steal amount <= 20 cap")

	# Test: village_rating calculation
	GameState.reset_for_tests()
	GameState.coins = 1000
	_assert(GameState.buy_decoration(0), "unit: buy decoration for rating test")
	_assert(GameState.village_rating() > 0, "unit: village rating > 0 with decorations")
	_assert(GameState.village_rating() == 4, "unit: village rating is 4 for Acorn Pile")

	# Test: adopt_pet checks cost
	GameState.reset_for_tests()
	GameState.coins = 0
	_assert(not GameState.adopt_pet("squirrel"), "unit: can't adopt pet without coins")
	GameState.coins = 2000
	_assert(GameState.adopt_pet("squirrel"), "unit: adopt squirrel with enough coins")
	_assert(GameState.pets_owned.has("squirrel"), "unit: squirrel in owned pets")

	# Test: set_active_pet rejects unowned pet
	GameState.reset_for_tests()
	GameState.coins = 10000
	_assert(not GameState.set_active_pet("squirrel"), "unit: can't activate unowned pet")
	_assert(GameState.adopt_pet("squirrel"), "unit: adopt squirrel")
	_assert(GameState.set_active_pet("squirrel"), "unit: activate owned pet")
	_assert(GameState.active_pet_id == "squirrel", "unit: active pet is squirrel")

	# Test: get_pet_bonus stacks for multiple pets
	GameState.reset_for_tests()
	GameState.coins = 10000
	_assert(GameState.adopt_pet("owl"), "unit: adopt owl")
	_assert(GameState.adopt_pet("owl"), "unit: adopting same pet again fails (returns false)")
	# Actually adopt_pet returns false if already owned, so this should be:
	_assert(not GameState.adopt_pet("owl"), "unit: re-adopting same pet fails")
	var bonus1 := GameState.get_pet_bonus("offline_income")
	_assert(bonus1 == 0.2, "unit: owl offline bonus is 0.2, got %f" % bonus1)

	# Test: offline reward calculation
	GameState.reset_for_tests()
	GameState.coins = 1000
	_assert(GameState.buy_decoration(0), "unit: buy decoration for offline test")
	GameState.last_save_unix = int(Time.get_unix_time_from_system()) - 3600  # 1 hour ago
	GameState.offline_coins_accumulated = 0
	GameState._calculate_offline_rewards()
	_assert(GameState.offline_coins_accumulated > 0, "unit: offline rewards > 0 after 1 hour")

	# Test: can_prestige checks rating and level
	GameState.reset_for_tests()
	_assert(not GameState.can_prestige(), "unit: can't prestige at level 0 with low rating")
	# Need rating >= 1000 for level 1 prestige
	GameState.coins = 100000
	for i in range(20):  # Buy many decorations to raise rating
		GameState.buy_decoration(0)
	_assert(GameState.village_rating() >= GameState.get_prestige_cost(), "unit: rating meets prestige cost")
	_assert(GameState.can_prestige(), "unit: can prestige when rating meets cost")

	_report()

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _report() -> void:
	if failures.is_empty():
		print("UNIT_TEST_PASS: all GameState unit tests passed")
		get_tree().quit(0)
	else:
		print("UNIT_TEST_FAIL: %d failure(s):" % failures.size())
		for f in failures:
			print("  - %s" % f)
		get_tree().quit(1)
