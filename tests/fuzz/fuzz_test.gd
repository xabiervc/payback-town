extends Node
## Seeded fuzz test for Payback Town game state invariants.
## Performs thousands of random actions with a seeded RNG and checks
## invariants after each action. Prints the seed on failure.
## Run with: godot --headless --path . --quit --run-fuzz-test [seed]

const ITERATIONS := 5000

var failures: Array = []

func _ready() -> void:
	if OS.get_cmdline_args().has("--run-fuzz-test"):
		var seed: int
		var args := OS.get_cmdline_args()
		var found_seed := false
		for i in range(args.size()):
			if args[i] == "--run-fuzz-test" and i + 1 < args.size():
				seed = int(args[i + 1])
				found_seed = true
				break
		if not found_seed:
			seed = int(Time.get_unix_time_from_system())
		if seed <= 0:
			seed = int(Time.get_unix_time_from_system())
		_run_fuzz(seed)

func _run_fuzz(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	print("Fuzz test seed: %d" % seed)
	print("Iterations: %d" % ITERATIONS)

	GameState.reset_for_tests()
	GameState.backend_sync_enabled = false

	var iteration: int = 0
	while iteration < ITERATIONS:
		iteration += 1
		_setup_random_state(rng)
		var action: int = rng.randi_range(0, 5)
		_take_action(action, rng)
		_check_invariants(iteration, seed)
		if failures.size() > 0:
			break

	_report(seed)

func _setup_random_state(rng: RandomNumberGenerator) -> void:
	GameState.grid.fill(0)
	var cells_to_fill: int = rng.randi_range(0, GameState.grid.size() - 1)
	var _i: int = 0
	while _i < cells_to_fill:
		_i += 1
		var cell: int = rng.randi_range(0, GameState.grid.size() - 1)
		GameState.grid[cell] = rng.randi_range(1, GameState.MAX_TIER)
	GameState.coins = rng.randi_range(0, 5000)
	GameState.decorations_owned = []
	var deco_count: int = rng.randi_range(0, GameState.DECOR_DEFS.size() - 1)
	var _d: int = 0
	while _d < deco_count:
		_d += 1
		GameState.decorations_owned.append(rng.randi_range(0, GameState.DECOR_DEFS.size() - 1))
	GameState.pets_owned = []
	var pet_count: int = rng.randi_range(0, GameState.PET_DEFS.size())
	var available_pets := GameState.PET_DEFS.duplicate()
	var _p: int = 0
	while _p < pet_count and available_pets.size() > 0:
		_p += 1
		var idx: int = rng.randi_range(0, available_pets.size() - 1)
		GameState.pets_owned.append(available_pets[idx]["id"])
		available_pets.remove_at(idx)
	GameState.active_pet_id = ""
	if GameState.pets_owned.size() > 0:
		GameState.active_pet_id = GameState.pets_owned[0]
	GameState.spawn_energy = rng.randi_range(0, GameState.get_spawn_energy_max())
	GameState.last_payback_date = ""
	GameState.rival_rating = rng.randi_range(0, 10000)
	GameState.merges_today = rng.randi_range(0, 100)
	GameState.total_merges = rng.randi_range(0, 1000)
	GameState.total_paybacks_done = rng.randi_range(0, 100)
	GameState.prestige_level = rng.randi_range(0, GameState.MAX_PRESTIGE_LEVEL)
	GameState.total_decorations_placed = rng.randi_range(0, 200)
	GameState.total_golden_harvested = rng.randi_range(0, 50)

func _take_action(action: int, rng: RandomNumberGenerator) -> void:
	if action == 0:
		# Spawn at random empty cell
		var empty_cells: Array = []
		for i in range(GameState.grid.size()):
			if GameState.grid[i] == 0:
				empty_cells.append(i)
		if not empty_cells.is_empty():
			var cell: int = empty_cells[rng.randi_range(0, empty_cells.size() - 1)]
			GameState.try_spawn(cell)
	elif action == 1:
		# Merge two random matching tiles
		var tiles_by_tier: Dictionary = {}
		for i in range(GameState.grid.size()):
			var tier: int = int(GameState.grid[i])
			if tier > 0:
				if not tiles_by_tier.has(tier):
					tiles_by_tier[tier] = []
				tiles_by_tier[tier].append(i)
		var tier_keys: Array = tiles_by_tier.keys()
		var _t: int = 0
		while _t < tier_keys.size():
			var tier: int = int(tier_keys[_t])
			_t += 1
			var cells: Array = tiles_by_tier[tier]
			if cells.size() >= 2:
				var c1: int = cells[rng.randi_range(0, cells.size() - 1)]
				var c2: int = cells[rng.randi_range(0, cells.size() - 1)]
				if c1 != c2:
					GameState.try_merge(c1, c2)
					break
	elif action == 2:
		# Buy random decoration
		var idx: int = rng.randi_range(0, GameState.DECOR_DEFS.size() - 1)
		GameState.buy_decoration(idx)
	elif action == 3:
		# Daily payback
		GameState.last_payback_date = ""
		GameState.rival_rating = rng.randi_range(0, 10000)
		GameState.try_daily_payback(0)
	elif action == 4:
		# Collect incoming payback
		GameState.collect_incoming_payback()
	elif action == 5:
		# Adopt random pet (if affordable)
		var pet_idx: int = rng.randi_range(0, GameState.PET_DEFS.size() - 1)
		GameState.adopt_pet(GameState.PET_DEFS[pet_idx]["id"])

func _check_invariants(iteration: int, seed: int) -> void:
	# Invariant 1: coins >= 0
	if GameState.coins < 0:
		_failures_add("coins < 0: %d" % GameState.coins, iteration, seed)

	# Invariant 2: spawn energy within range
	var max_energy: int = GameState.get_spawn_energy_max()
	if GameState.spawn_energy < 0 or GameState.spawn_energy > max_energy:
		_failures_add("spawn_energy out of range [0, %d]: %d" % [max_energy, GameState.spawn_energy], iteration, seed)

	# Invariant 3: all grid tiles are valid tiers (0 to MAX_TIER)
	for i in range(GameState.grid.size()):
		var tier: int = int(GameState.grid[i])
		if tier < 0 or tier > GameState.MAX_TIER:
			_failures_add("grid[%d] invalid tier: %d" % [i, tier], iteration, seed)

	# Invariant 4: village rating matches decorations
	var expected_rating: int = 0
	for idx in GameState.decorations_owned:
		expected_rating += int(GameState.DECOR_DEFS[idx]["rating"])
	var pet_rating_bonus: float = GameState.get_pet_bonus("rating_bonus")
	expected_rating = int(float(expected_rating) * (1.0 + pet_rating_bonus))
	if GameState.village_rating() != expected_rating:
		_failures_add("village_rating mismatch: expected %d, got %d" % [expected_rating, GameState.village_rating()], iteration, seed)

	# Invariant 5: pets_owned only contains valid pet IDs
	for pid in GameState.pets_owned:
		var found: bool = false
		for def in GameState.PET_DEFS:
			if def["id"] == pid:
				found = true
				break
		if not found:
			_failures_add("pets_owned contains invalid pet id: %s" % pid, iteration, seed)

	# Invariant 6: active_pet_id is either empty or in pets_owned
	if not GameState.active_pet_id.is_empty() and not GameState.pets_owned.has(GameState.active_pet_id):
		print("DEBUG: pets_owned = %s, active_pet_id = '%s'" % [GameState.pets_owned, GameState.active_pet_id])
		for pid in GameState.pets_owned:
			print("DEBUG:   pet '%s' (type: %s)" % [pid, typeof(pid)])
		print("DEBUG:   active_pet_id type: %s" % typeof(GameState.active_pet_id))
		_failures_add("active_pet_id not in pets_owned: %s" % GameState.active_pet_id, iteration, seed)

func _failures_add(message: String, iteration: int, seed: int) -> void:
	failures.append("Iteration %d (seed %d): %s" % [iteration, seed, message])

func _report(seed: int) -> void:
	if failures.is_empty():
		print("FUZZ_TEST_PASS: %d iterations, seed %d, no invariant violations" % [ITERATIONS, seed])
		get_tree().quit(0)
	else:
		print("FUZZ_TEST_FAIL: %d failure(s), seed %d" % [failures.size(), seed])
		for f in failures:
			print("  %s" % f)
		print("Reproduce with: godot --headless --path . --quit --run-fuzz-test %d" % seed)
		get_tree().quit(1)
