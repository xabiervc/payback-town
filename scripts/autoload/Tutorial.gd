extends Node
## Interactive tutorial system for Payback Town.
## Guides new players through core mechanics step by step.

const STEP_ORDER := ["spawn_tile", "merge_tiles", "collect_max", "buy_decor", "village_rating"]

var current_step: String = ""
var steps_completed: int = 0
var is_active: bool = false

func start_tutorial() -> void:
	is_active = true
	steps_completed = 0
	current_step = "spawn_tile"

func complete_step(step_name: String) -> void:
	if current_step == step_name:
		steps_completed += 1
		current_step = _next_step(current_step)

func finish_tutorial() -> void:
	is_active = false
	steps_completed = 0
	current_step = ""

func _next_step(current: String) -> String:
	var idx := STEP_ORDER.find(current)
	if idx >= 0 and idx + 1 < STEP_ORDER.size():
		return STEP_ORDER[idx + 1]
	return ""
