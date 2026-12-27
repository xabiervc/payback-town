extends Node
## Schema validation test for data/economy.json.
## Validates structure, required fields, and types.
## Run with: godot --headless --path . --quit --run-schema-test

const ECONOMY_PATH := "res://data/economy.json"
var failures: Array = []

## Check if a value is a whole number (int or float with no fractional part)
func _is_number(value: Variant) -> bool:
	return value is int or value is float

## Check if a value is an integer (int or whole-number float)
func _is_int_value(value: Variant) -> bool:
	if value is int:
		return true
	if value is float:
		return value == floor(value)
	return false

func _ready() -> void:
	if OS.get_cmdline_args().has("--run-schema-test"):
		var data: Variant = _load_json(ECONOMY_PATH)
		if data == null:
			_fail("Failed to load or parse " + ECONOMY_PATH)
			_report()
			return

		# Top-level keys
		_required_keys(data, ["version", "grid", "spawn", "tiers", "decorations", "pets", "seasonal_events", "prestige", "achievements", "missions", "rivals", "caps", "save"])

		# grid
		var grid = data.get("grid")
		_required_keys(grid, ["rows", "cols", "max_tier", "cell_size"])
		_assert(_is_int_value(grid.get("rows")), "grid.rows must be int")
		_assert(_is_int_value(grid.get("cols")), "grid.cols must be int")
		_assert(_is_int_value(grid.get("max_tier")), "grid.max_tier must be int")
		_assert(_is_int_value(grid.get("cell_size")), "grid.cell_size must be int")

		# spawn
		var spawn = data.get("spawn")
		_required_keys(spawn, ["energy_max", "regen_seconds", "combo_window_seconds"])
		_assert(_is_int_value(spawn.get("energy_max")), "spawn.energy_max must be int")
		_assert(_is_number(spawn.get("regen_seconds")), "spawn.regen_seconds must be number")
		_assert(_is_number(spawn.get("combo_window_seconds")), "spawn.combo_window_seconds must be number")

		# tiers
		var tiers = data.get("tiers")
		_assert(tiers is Array, "tiers must be array")
		_assert(tiers.size() > 0, "tiers must not be empty")
		for t in tiers:
			_required_keys(t, ["tier", "name", "icon", "description", "sell_value"])
			_assert(_is_int_value(t.get("tier")), "tier.tier must be int")
			_assert(t.get("name") is String, "tier.name must be String")
			_assert(t.get("icon") is String, "tier.icon must be String")
			_assert(t.get("description") is String, "tier.description must be String")
			_assert(_is_int_value(t.get("sell_value")), "tier.sell_value must be int")

		# Verify tiers are sequential starting from 0
		var expected_tier := 0
		for t in tiers:
			_assert(int(t.get("tier")) == expected_tier, "tiers must be sequential from 0")
			expected_tier += 1

		# Tier 0 must be empty cell
		_assert(tiers[0].get("name") == "", "tier 0 name must be empty string")
		_assert(int(tiers[0].get("sell_value")) == 0, "tier 0 sell_value must be 0")

		# decorations
		var decs = data.get("decorations")
		_assert(decs is Array, "decorations must be array")
		for d in decs:
			_required_keys(d, ["name", "cost", "rating", "unlock_rating"])
			_assert(d.get("name") is String, "decoration.name must be String")
			_assert(_is_int_value(d.get("cost")), "decoration.cost must be int")
			_assert(_is_int_value(d.get("rating")), "decoration.rating must be int")
			_assert(_is_int_value(d.get("unlock_rating")), "decoration.unlock_rating must be int")

		# pets
		var pets = data.get("pets")
		_assert(pets is Array, "pets must be array")
		for p in pets:
			_required_keys(p, ["id", "name", "icon", "description", "cost", "bonus_type", "bonus_value"])
			_assert(p.get("id") is String, "pet.id must be String")
			_assert(_is_int_value(p.get("cost")), "pet.cost must be int")
			_assert(_is_number(p.get("bonus_value")), "pet.bonus_value must be number")

		# seasonal_events
		var events = data.get("seasonal_events")
		_assert(events is Array, "seasonal_events must be array")
		for e in events:
			_required_keys(e, ["id", "name", "description", "duration_days", "icon", "bonus_forage", "bonus_merge", "special_reward"])
			_assert(_is_int_value(e.get("duration_days")), "event.duration_days must be int")
			_assert(_is_number(e.get("bonus_forage")), "event.bonus_forage must be number")
			_assert(_is_number(e.get("bonus_merge")), "event.bonus_merge must be number")

		# prestige
		var prestige = data.get("prestige")
		_required_keys(prestige, ["base_cost", "multiplier_per_level", "max_level", "rewards"])
		_assert(_is_int_value(prestige.get("base_cost")), "prestige.base_cost must be int")
		_assert(_is_number(prestige.get("multiplier_per_level")), "prestige.multiplier_per_level must be number")
		_assert(_is_int_value(prestige.get("max_level")), "prestige.max_level must be int")
		var rewards = prestige.get("rewards")
		_assert(rewards is Array, "prestige.rewards must be array")
		for r in rewards:
			_required_keys(r, ["level", "name", "multiplier", "description", "unlock"])
			_assert(_is_int_value(r.get("level")), "reward.level must be int")
			_assert(_is_number(r.get("multiplier")), "reward.multiplier must be number")

		# achievements
		var achs = data.get("achievements")
		_assert(achs is Array, "achievements must be array")
		for a in achs:
			_required_keys(a, ["id", "name", "description", "tier", "reward", "target", "stat"])
			_assert(a.get("id") is String, "achievement.id must be String")
			_assert(_is_int_value(a.get("target")), "achievement.target must be int")

		# missions
		var missions = data.get("missions")
		_assert(missions is Array, "missions must be array")
		for m in missions:
			_required_keys(m, ["id", "name", "target", "reward"])
			_assert(m.get("id") is String, "mission.id must be String")

		# rivals
		var rivals = data.get("rivals")
		_assert(rivals is Array, "rivals must be array")
		for r in rivals:
			_required_keys(r, ["id", "name", "rating", "score", "trait", "retaliation"])
			_assert(_is_int_value(r.get("rating")), "rival.rating must be int")
			_assert(_is_number(r.get("retaliation")), "rival.retaliation must be number")

		# caps
		var caps = data.get("caps")
		_required_keys(caps, ["offline_hours", "steal_max", "steal_min"])
		_assert(_is_number(caps.get("offline_hours")), "caps.offline_hours must be number")
		_assert(_is_int_value(caps.get("steal_max")), "caps.steal_max must be int")
		_assert(_is_int_value(caps.get("steal_min")), "caps.steal_min must be int")

		# save
		var save = data.get("save")
		_required_keys(save, ["version"])
		_assert(_is_int_value(save.get("version")), "save.version must be int")

		_report()

func _required_keys(obj: Dictionary, keys: Array) -> void:
	for k in keys:
		if not obj.has(k):
			_fail("Missing required key '%s'" % k)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)

func _fail(message: String) -> void:
	failures.append(message)

func _load_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return null
	var text := f.get_as_text()
	f.close()
	return JSON.parse_string(text)

func _report() -> void:
	if failures.is_empty():
		print("SCHEMA_TEST_PASS: " + ECONOMY_PATH + " is valid")
		get_tree().quit(0)
	else:
		print("SCHEMA_TEST_FAIL: %d error(s):" % failures.size())
		for f in failures:
			print("  - %s" % f)
		get_tree().quit(1)
