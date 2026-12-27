class_name PetsTab
extends Control
## Pets tab UI: adopt, set active, view owned pets.
## Built once via build(); refresh() updates button states on each UI pass.

var pet_action_buttons: Dictionary = {}
var pet_cost_labels: Dictionary = {}

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
	var container := VBoxContainer.new()
	container.add_theme_constant_override("separation", 10)

	var title := Label.new()
	title.text = _t("pets.title")
	title.add_theme_font_size_override("font_size", 22)
	container.add_child(title)

	var hint := Label.new()
	hint.text = _t("pets.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	for def in GameState.PET_DEFS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var icon := Label.new()
		icon.add_theme_font_size_override("font_size", 24)
		icon.custom_minimum_size = Vector2(32, 32)
		icon.text = def["icon"]
		row.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pname := Label.new()
		pname.text = def["name"]
		pname.add_theme_font_size_override("font_size", 16)
		info.add_child(pname)
		var pdesc := Label.new()
		pdesc.text = def["description"]
		pdesc.add_theme_font_size_override("font_size", 12)
		info.add_child(pdesc)
		row.add_child(info)

		var cost_label := Label.new()
		cost_label.text = "%d" % int(def["cost"])
		cost_label.add_theme_font_size_override("font_size", 14)
		cost_label.custom_minimum_size = Vector2(40, 0)
		row.add_child(cost_label)

		var action := Button.new()
		action.custom_minimum_size = Vector2(80, 0)
		action.pressed.connect(_on_pet_action.bind(def["id"]))
		row.add_child(action)

		container.add_child(row)
		pet_action_buttons[def["id"]] = action
		pet_cost_labels[def["id"]] = cost_label

	return container

func refresh() -> void:
	for def in GameState.PET_DEFS:
		var action: Button = pet_action_buttons[def["id"]]
		var cost_label: Label = pet_cost_labels[def["id"]]
		if action == null or cost_label == null:
			continue
		var owned: bool = GameState.pets_owned.has(def["id"])
		if owned:
			if GameState.active_pet_id == def["id"]:
				action.text = _t("pets.active")
				action.disabled = true
			else:
				action.text = _t("pets.active") + " ?"
				action.disabled = false
			cost_label.text = ""
		else:
			action.text = "%s %s" % [_t("pets.adopt"), int(def["cost"])]
			action.disabled = GameState.coins < int(def["cost"])
			cost_label.text = "%d" % int(def["cost"])

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)

func _on_pet_action(pet_id: String) -> void:
	if GameState.pets_owned.has(pet_id):
		if GameState.set_active_pet(pet_id):
			var pet: Dictionary = GameState.get_active_pet()
			_show_toast("%s is now your active companion!" % pet.get("name", pet_id))
	else:
		if GameState.adopt_pet(pet_id):
			SfxManager.play_reward()
			_show_toast(GameState.last_action_message)
