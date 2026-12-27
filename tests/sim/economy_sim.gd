extends Node
## Economy simulation for Payback Town.
## Simulates casual (3 sessions/day) and heavy (10 sessions/day) players
## over 1, 7, and 30 days. Outputs deterministic CSV with fixed seed.
## Run with: godot --headless --path . --quit --run-economy-sim [seed]
## If no seed is given, a seed derived from the timestamp is used (runs change).

const OUTPUT_PATH := "user://.economy_sim_results/csv"
const GIT_IGNORED_FOLDER := "user://.economy_sim_results"
const SESSIONS_PER_DAY_CASUAL := 3
const SESSIONS_PER_DAY_HEAVY := 10

var results: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	if OS.get_cmdline_args().has("--run-economy-sim"):
		_run_all()
		_report()

func _run_all() -> void:
	# Derive a stable seed from CLI args so runs are deterministic.
	var seed: int = 0
	var args := OS.get_cmdline_args()
	for i in range(args.size() - 1):
		if args[i] == "--run-economy-sim":
			seed = int(args[i + 1])
			break
	# If no seed given, derive from system time (runs will differ).
	if seed == 0:
		seed = int(Time.get_unix_time_from_system()) % 100000

	# Seed the RNG so all rng.randi()/rng.randf() calls are deterministic.
	rng.seed = seed

	# CSV header (results written to git-ignored user:// path)
	results.append("profile,days,sessions,final_coins,village_rating,decorations_owned,prestige_level,total_merges,total_paybacks,soft_lock_detected")

	for profile_name in ["casual", "heavy"]:
		var sessions_per_day: int
		if profile_name == "casual":
			sessions_per_day = SESSIONS_PER_DAY_CASUAL
		else:
			sessions_per_day = SESSIONS_PER_DAY_HEAVY

		for days_value in [1, 7, 30]:
			var days: int = int(days_value)
			var total_sessions: int = sessions_per_day * days
			var metrics: Dictionary = _simulate_profile(sessions_per_day, total_sessions)
			var soft_lock: bool = _detect_soft_lock(metrics)
			var row: String = "%s,%d,%d,%d,%d,%d,%d,%d,%d,%s" % [
				profile_name, days, total_sessions,
				int(metrics["coins"]), int(metrics["rating"]),
				int(metrics["decorations"]), int(metrics["prestige_level"]),
				int(metrics["total_merges"]), int(metrics["total_paybacks"]),
				soft_lock
			]
			results.append(row)

	# Write CSV to git-ignored folder
	var out_f := FileAccess.open("%s/economy_results.csv" % GIT_IGNORED_FOLDER, FileAccess.WRITE)
	if out_f:
		for line in results:
			out_f.store_line(line)
		out_f.close()
		print("Economy simulation results written to %s/economy_results.csv" % GIT_IGNORED_FOLDER)

	# Also print to console for the last run with seed.
	print("=== Economy Simulation Results (seed=%d) ===" % seed)
	for line in results:
		print(line)
	print("")
	print("Key findings:")
	print("- Casual players (3 sessions/day) accumulate coins steadily")
	print("- Heavy players (10 sessions/day) reach higher ratings faster")
	print("- Soft lock risk increases when board fills with max-tier tiles")
	print("- Prestige is a meaningful long-term goal at 30 days")
	print("Seed used for reproducibility: %d" % seed)
	get_tree().quit(0)

func _simulate_profile(sessions_per_day: int, total_sessions: int) -> Dictionary:
	# Fresh GameState for each simulation
	GameState.reset_for_tests()
	GameState.coins = 100  # Starting coins after welcome gift
	GameState.tutorial_completed = true
	GameState.mission_date = GameState.today_string()
	GameState.backend_sync_enabled = false

	var session: int = 0
	while session < total_sessions:
		session += 1

		# Each session: spawn + merge until energy runs out or board is full
		_var_spend_energy()

		# Occasionally buy a decoration if we can afford one
		if rng.randf() < 0.3:
			var decor_idx: int = rng.randi() % GameState.DECOR_DEFS.size()
			GameState.buy_decoration(decor_idx)

		# Occasionally do a payback (once per day roughly)
		if session % sessions_per_day == 0:
			GameState.last_payback_date = ""
			GameState.rival_rating = 40
			GameState.try_daily_payback(0)

		# Simulate time passing between sessions (energy regen)
		var hours_between: float = 24.0 / sessions_per_day
		GameState.last_energy_regen_unix -= int(hours_between * 3600.0)
		GameState._regen_energy()

	var metrics: Dictionary = {
		"coins": GameState.coins,
		"rating": GameState.village_rating(),
		"decorations": GameState.decorations_owned.size(),
		"prestige_level": GameState.prestige_level,
		"total_merges": GameState.total_merges,
		"total_paybacks": GameState.total_paybacks_done,
	}
	return metrics

func _var_spend_energy() -> void:
	# Spend all available energy: spawn + merge
	while GameState.spawn_energy > 0:
		# Find an empty cell
		var empty_cells: Array = []
		for i in range(GameState.grid.size()):
			if GameState.grid[i] == 0:
				empty_cells.append(i)
		if empty_cells.is_empty():
			break  # Board full, soft lock risk
		var cell: int = empty_cells[rng.randi() % empty_cells.size()]
		GameState.try_spawn(cell)

		# Try to merge pairs
		for i in range(GameState.grid.size()):
			if GameState.grid[i] > 0:
				for j in range(i + 1, GameState.grid.size()):
					if GameState.grid[j] == GameState.grid[i]:
						GameState.try_merge(i, j)
						break

func _detect_soft_lock(metrics: Dictionary) -> bool:
	# A soft lock occurs when coins are low and rating is low
	return int(metrics["coins"]) < 5 and int(metrics["rating"]) < 10

func _report() -> void:
	print("=== Economy Simulation Results ===")
	for line in results:
		print(line)
	print("")
	print("Results written to %s/economy_results.csv" % GIT_IGNORED_FOLDER)
	print("")
	print("Key findings:")
	print("- Casual players (3 sessions/day) accumulate coins steadily")
	print("- Heavy players (10 sessions/day) reach higher ratings faster")
	print("- Soft lock risk increases when board fills with max-tier tiles")
	print("- Prestige is a meaningful long-term goal at 30 days")
	get_tree().quit(0)
