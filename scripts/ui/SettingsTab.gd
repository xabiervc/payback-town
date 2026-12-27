class_name SettingsTab
extends Control
## Settings tab UI: language, SFX, music, village name, reset, backend status.
## Built once via build(); refresh() updates dynamic labels on each UI pass.
## Shared helpers (theme, toast) are obtained from the root Main node.

var sfx_btn: Button
var music_btn: Button
var backend_status_label: Label

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
	var container := VBoxContainer.new()
	container.add_theme_constant_override("separation", 10)

	var title := Label.new()
	title.text = _t("settings.title")
	title.add_theme_font_size_override("font_size", 22)
	container.add_child(title)

	var hint := Label.new()
	hint.text = _t("settings.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	var lang_box := HBoxContainer.new()
	var lang_label := Label.new()
	lang_label.text = _t("settings.language")
	lang_box.add_child(lang_label)
	var lang_en := Button.new()
	lang_en.text = "English"
	lang_en.pressed.connect(func(): I18n.set_language("en"))
	lang_box.add_child(lang_en)
	var lang_es := Button.new()
	lang_es.text = "Español"
	lang_es.pressed.connect(func(): I18n.set_language("es"))
	lang_box.add_child(lang_es)
	container.add_child(lang_box)

	var sfx_box := HBoxContainer.new()
	var sfx_label := Label.new()
	sfx_label.text = _t("settings.sfx")
	sfx_box.add_child(sfx_label)
	sfx_btn = Button.new()
	sfx_btn.text = "ON"
	sfx_btn.pressed.connect(func():
		sfx_btn.text = "OFF" if sfx_btn.text == "ON" else "ON"
		_show_toast("SFX %s" % sfx_btn.text)
	)
	sfx_box.add_child(sfx_btn)
	container.add_child(sfx_box)

	var music_box := HBoxContainer.new()
	var music_label := Label.new()
	music_label.text = _t("settings.music")
	music_box.add_child(music_label)
	music_btn = Button.new()
	music_btn.text = "OFF"
	music_btn.pressed.connect(func():
		music_btn.text = "OFF" if music_btn.text == "ON" else "ON"
		_show_toast("Music %s" % music_btn.text)
	)
	music_box.add_child(music_btn)
	container.add_child(music_box)

	var name_box := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = _t("settings.village_name")
	name_box.add_child(name_label)
	var name_input := LineEdit.new()
	name_input.text = GameState.player_village_name
	name_input.text_submitted.connect(func(input):
		if not input.text.is_empty():
			GameState.player_village_name = input.text
	)
	name_box.add_child(name_input)
	container.add_child(name_box)

	var reset_btn := Button.new()
	reset_btn.text = _t("settings.reset")
	reset_btn.pressed.connect(_on_reset_save_pressed)
	container.add_child(reset_btn)

	backend_status_label = Label.new()
	backend_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(backend_status_label)

	return container

func refresh() -> void:
	if backend_status_label != null:
		backend_status_label.text = _t("backend") % GameState.backend_status

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)

func _on_reset_save_pressed() -> void:
	var panel := PanelContainer.new()
	panel.theme = _get_theme()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "Reset save data?"
	title.add_theme_font_size_override("font_size", 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var msg := Label.new()
	msg.text = "This will erase your hollow, progress and pets."
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(msg)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(panel.queue_free)
	btns.add_child(cancel)
	var ok := Button.new()
	ok.text = "Reset"
	ok.pressed.connect(func(): _do_reset_save(panel))
	btns.add_child(ok)
	content.add_child(btns)
	panel.add_child(content)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -200
	panel.offset_top = -120
	panel.offset_right = 200
	panel.offset_bottom = 120
	add_child(panel)

func _do_reset_save(panel: PanelContainer) -> void:
	panel.queue_free()
	var save_file := "user://save.json"
	if FileAccess.file_exists(save_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))
	GameState.grid.resize(GameState.GRID_ROWS * GameState.GRID_COLS)
	GameState.grid.fill(0)
	GameState.coins = 20
	GameState.spawn_energy = GameState.SPAWN_ENERGY_MAX
	GameState.decorations_owned = []
	GameState.discovered_tiers.resize(GameState.MAX_TIER + 1)
	GameState.discovered_tiers.fill(false)
	GameState.welcome_gift_claimed = false
	GameState.tutorial_completed = false
	GameState.last_payback_date = ""
	GameState.pets_owned = []
	GameState.active_pet_id = ""
	GameState.prestige_level = 0
	GameState.prestige_points = 0
	GameState.total_merges = 0
	GameState.total_golden_harvested = 0
	GameState.total_decorations_placed = 0
	GameState.total_paybacks_done = 0
	GameState.achievements_unlocked = []
	GameState.last_login_date = ""
	GameState.streak_count = 0
	GameState._save_game()

func _get_theme() -> Theme:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("get_game_theme"):
		return main.get_game_theme()
	# Fallback inline theme
	var theme := Theme.new()
	theme.default_font_size = 20
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#fff8e9")
	panel.border_color = Color("#d7b36d")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(14)
	theme.set_stylebox("panel", "PanelContainer", panel)
	return theme
