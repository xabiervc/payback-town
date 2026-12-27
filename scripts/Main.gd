extends Control
## Payback Town — Main UI and Game Loop.
## Full code-driven interface built for mobile vertical slice (1080x1920 portrait).

const CELL_SIZE := 70
const CRITTER_AVATAR := preload("res://scripts/CritterAvatar.gd")
const VILLAGE_PREVIEW := preload("res://scripts/VillagePreview.gd")

var grid_buttons: Array = []
var selected_cell: int = -1
var decor_buttons: Array = []
var discovery_labels: Array = []
var discovery_cards: Array = []
var discovery_progress_label: Label
var rival_target_buttons: Array = []
var selected_rival_index: int = 0
var steal_btn: Button

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

var header_label: Label
var coins_label: Label
var streak_label: Label
var backend_label: Label
var goal_label: Label
var energy_label: Label
var combo_label: Label
var rating_label: Label
var rating_bar: ProgressBar
var rival_label: Label
var leaderboard_label: Label
var season_label: Label
var history_label: Label
var toast_label: Label
var village_preview: Control
var tutorial_panel: PanelContainer
var missions_box: VBoxContainer
var collection_label: Label
var incoming_label: Label

# Seasonal Events & Prestige & Achievements UI
var seasonal_event_box: VBoxContainer
var seasonal_event_label: Label
var seasonal_event_claim_btn: Button
var prestige_box: VBoxContainer
var prestige_label: Label
var prestige_btn: Button
var achievements_box: VBoxContainer
var achievements_progress_label: Label
var floating_text_pool: Array = []
var last_combo_flash_unix: int = 0

# Juice & Polish
var screen_shake_tween: Tween
var first_golden_harvest: bool = false
var streak_freeze_particles: Array = []
var daily_login_pending: bool = false


func _build_pets_tab() -> Control:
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
		set_script_variable("pet_action_%s" % def["id"], action)
		set_script_variable("pet_cost_%s" % def["id"], cost_label)

	return container


func _build_settings_tab() -> Control:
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
	lang_en.pressed.connect(_on_settings_language_en)
	lang_box.add_child(lang_en)
	var lang_es := Button.new()
	lang_es.text = "Español"
	lang_es.pressed.connect(_on_settings_language_es)
	lang_box.add_child(lang_es)
	container.add_child(lang_box)

	var sfx_box := HBoxContainer.new()
	var sfx_label := Label.new()
	sfx_label.text = _t("settings.sfx")
	sfx_box.add_child(sfx_label)
	var sfx_btn := Button.new()
	sfx_btn.text = "ON"
	sfx_btn.pressed.connect(_on_settings_sfx_toggle)
	sfx_box.add_child(sfx_btn)
	set_script_variable("settings_sfx_btn", sfx_btn)
	container.add_child(sfx_box)

	var music_box := HBoxContainer.new()
	var music_label := Label.new()
	music_label.text = _t("settings.music")
	music_box.add_child(music_label)
	var music_btn := Button.new()
	music_btn.text = "OFF"
	music_btn.pressed.connect(_on_settings_music_toggle)
	music_box.add_child(music_btn)
	set_script_variable("settings_music_btn", music_btn)
	container.add_child(music_box)

	var name_box := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = _t("settings.village_name")
	name_box.add_child(name_label)
	var name_input := LineEdit.new()
	name_input.text = GameState.player_village_name
	name_input.text_submitted.connect(_on_settings_village_name.bind(name_input))
	name_box.add_child(name_input)
	container.add_child(name_box)

	var reset_btn := Button.new()
	reset_btn.text = _t("settings.reset")
	reset_btn.pressed.connect(_on_reset_save_pressed)
	container.add_child(reset_btn)

	var backend_status_label := Label.new()
	backend_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(backend_status_label)
	set_script_variable("settings_backend_label", backend_status_label)

	return container


func _on_settings_language_en() -> void:
	I18n.set_language("en")
	_refresh_all()


func _on_settings_language_es() -> void:
	I18n.set_language("es")
	_refresh_all()


func _on_settings_sfx_toggle() -> void:
	var btn: Button = get_script_variable("settings_sfx_btn")
	if btn != null:
		btn.text = "OFF" if btn.text == "ON" else "ON"
	_show_toast("SFX %s" % btn.text)


func _on_settings_music_toggle() -> void:
	var btn: Button = get_script_variable("settings_music_btn")
	if btn != null:
		btn.text = "OFF" if btn.text == "ON" else "ON"
	_show_toast("Music %s" % btn.text)


func _on_settings_village_name(input: LineEdit) -> void:
	if not input.text.is_empty():
		GameState.player_village_name = input.text


func _on_pet_action(pet_id: String) -> void:
	if GameState.pets_owned.has(pet_id):
		if GameState.set_active_pet(pet_id):
			var pet: Dictionary = GameState.get_active_pet()
			_show_toast("%s is now your active companion!" % pet.get("name", pet_id))
			_refresh_all()
	else:
		if GameState.adopt_pet(pet_id):
			SfxManager.play_reward()
			_show_toast(GameState.last_action_message)
			_refresh_all()


func _on_reset_save_pressed() -> void:
	var panel := PanelContainer.new()
	panel.theme = _build_game_theme()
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
	_refresh_all()
	_show_toast("Save data reset.")


func _ready() -> void:
	# Headless smoke test mode: godot --headless --path . --quit --run-smoke-test
	if OS.get_cmdline_args().has("--run-smoke-test"):
		var test := preload("res://tests/DemoFlowTest.gd").new()
		add_child(test)
		return

	# Headless i18n audit mode: godot --headless --path . --quit --run-i18n-audit
	if OS.get_cmdline_args().has("--run-i18n-audit"):
		var audit := preload("res://tests/i18n_audit.gd").new()
		add_child(audit)
		return

	var backdrop := preload("res://scripts/TownBackdrop.gd").new()
	add_child(backdrop)
	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 18
	root_vbox.offset_top = 18
	root_vbox.offset_right = -18
	root_vbox.offset_bottom = -18
	root_vbox.add_theme_constant_override("separation", 8)
	root_vbox.theme = _build_game_theme()
	add_child(root_vbox)

	var title_bar := HBoxContainer.new()
	var avatar := CRITTER_AVATAR.new()
	title_bar.add_child(avatar)
	header_label = Label.new()
	header_label.add_theme_font_size_override("font_size", 28)
	title_bar.add_child(header_label)
	root_vbox.add_child(title_bar)

	var top_bar := HBoxContainer.new()
	coins_label = Label.new()
	streak_label = Label.new()
	backend_label = Label.new()
	top_bar.add_child(coins_label)
	top_bar.add_child(streak_label)
	top_bar.add_child(backend_label)
	root_vbox.add_child(top_bar)

	# Check for daily login bonus (first session of the day)
	_check_daily_login_bonus()

	tutorial_panel = _build_tutorial_panel()
	root_vbox.add_child(tutorial_panel)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(tabs)

	var village_tab := _scroll_tab(_build_village_tab(), _t("tab.my_hollow"))
	tabs.add_child(village_tab)

	var rivals_tab := _scroll_tab(_build_rivals_tab(), _t("tab.rivals"))
	tabs.add_child(rivals_tab)

	var discoveries_tab := _scroll_tab(_build_discoveries_tab(), _t("tab.discoveries"))
	tabs.add_child(discoveries_tab)

	var progress_tab := _scroll_tab(_build_progress_tab(), _t("tab.progress"))
	tabs.add_child(progress_tab)

	var seasonal_tab := _scroll_tab(_build_seasonal_tab(), _t("tab.seasonal"))
	tabs.add_child(seasonal_tab)

	var prestige_tab := _scroll_tab(_build_prestige_tab(), _t("tab.prestige"))
	tabs.add_child(prestige_tab)

	var achievements_tab := _scroll_tab(_build_achievements_tab(), _t("tab.achievements"))
	tabs.add_child(achievements_tab)

	var pets_tab := _scroll_tab(_build_pets_tab(), _t("pets.title"))
	tabs.add_child(pets_tab)

	var settings_tab := _scroll_tab(_build_settings_tab(), _t("settings.title"))
	tabs.add_child(settings_tab)

	toast_label = Label.new()
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	root_vbox.add_child(toast_label)

	var ui_timer := Timer.new()
	ui_timer.wait_time = 5.0
	ui_timer.autostart = true
	ui_timer.timeout.connect(_refresh_all)
	add_child(ui_timer)

	var gift: Dictionary = GameState.claim_welcome_gift_if_needed()
	if gift.get("granted", false):
		_show_toast(_t("toast.welcome_gift") % int(gift["coins"]))

	_refresh_all()


func _build_game_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 20
	var ink := Color("#3d342d")
	var muted_ink := Color("#6b5b4e")
	theme.set_color("font_color", "Label", ink)
	theme.set_color("font_color", "Button", ink)
	theme.set_color("font_hover_color", "Button", Color("#241d18"))
	theme.set_color("font_pressed_color", "Button", Color("#241d18"))
	theme.set_color("font_disabled_color", "Button", muted_ink)
	theme.set_color("font_unselected_color", "TabContainer", Color("#6b5b4e"))
	theme.set_color("font_selected_color", "TabContainer", ink)
	var button_normal := StyleBoxFlat.new()
	button_normal.bg_color = Color("#f2d28a")
	button_normal.corner_radius_top_left = 10
	button_normal.corner_radius_top_right = 10
	button_normal.corner_radius_bottom_left = 10
	button_normal.corner_radius_bottom_right = 10
	button_normal.content_margin_left = 12
	button_normal.content_margin_right = 12
	button_normal.content_margin_top = 8
	button_normal.content_margin_bottom = 8
	var button_hover := button_normal.duplicate()
	button_hover.bg_color = Color("#f7e1a9")
	var button_pressed := button_normal.duplicate()
	button_pressed.bg_color = Color("#d8a95a")
	theme.set_stylebox("normal", "Button", button_normal)
	theme.set_stylebox("hover", "Button", button_hover)
	theme.set_stylebox("pressed", "Button", button_pressed)
	theme.set_stylebox("disabled", "Button", button_normal)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#fff8e9")
	panel.border_color = Color("#d7b36d")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(14)
	panel.content_margin_left = 14
	panel.content_margin_right = 14
	panel.content_margin_top = 12
	panel.content_margin_bottom = 12
	theme.set_stylebox("panel", "PanelContainer", panel)
	var tab := StyleBoxFlat.new()
	tab.bg_color = Color("#e7d4ad")
	tab.set_corner_radius_all(8)
	tab.content_margin_left = 12
	tab.content_margin_right = 12
	tab.content_margin_top = 8
	tab.content_margin_bottom = 8
	theme.set_stylebox("tab_unselected", "TabContainer", tab)
	var selected_tab := tab.duplicate()
	selected_tab.bg_color = Color("#f2c76e")
	theme.set_stylebox("tab_selected", "TabContainer", selected_tab)
	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color("#edf4d7")
	tab_panel.bg_color.a = 0.92
	tab_panel.set_corner_radius_all(12)
	tab_panel.content_margin_left = 4
	tab_panel.content_margin_right = 4
	tab_panel.content_margin_top = 8
	tab_panel.content_margin_bottom = 8
	theme.set_stylebox("panel", "TabContainer", tab_panel)
	return theme


func _check_daily_login_bonus() -> void:
	## Check if this is a new day login and show daily bonus animation
	var today := GameState.today_string()
	if GameState.last_login_date != today and GameState.last_login_date != "":
		daily_login_pending = true
		# Show a nice daily login reward animation
		call_deferred("_show_daily_login_reward")


func _show_daily_login_reward() -> void:
	## Show a delightful daily login reward animation
	var panel := PanelContainer.new()
	panel.theme = _build_game_theme()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)

	var title := Label.new()
	title.text = _t("daily.title")
	title.add_theme_font_size_override("font_size", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)

	var streak_bonus := 10 * mini(GameState.streak_count, 5)
	var msg := Label.new()
	msg.text = _t("toast.daily_login") % [GameState.streak_count, streak_bonus]
	msg.add_theme_font_size_override("font_size", 18)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	content.add_child(msg)

	if GameState.streak_freeze_available:
		var freeze_msg := Label.new()
		freeze_msg.text = _t("toast.freeze")
		freeze_msg.add_theme_font_size_override("font_size", 14)
		freeze_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		freeze_msg.add_theme_color_override("font_color", Color("#2e5c1e"))
		content.add_child(freeze_msg)

	var ok_btn := Button.new()
	ok_btn.text = "Collect"
	ok_btn.pressed.connect(func(): panel.queue_free())
	content.add_child(ok_btn)

	panel.add_child(content)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -200
	panel.offset_top = -150
	panel.offset_right = 200
	panel.offset_bottom = 150
	add_child(panel)

	# Animate in
	panel.modulate = Color(1, 1, 1, 0)
	panel.scale = Vector2(0.8, 0.8)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Spawn celebration particles
	_spawn_burst_particles(get_viewport().get_visible_rect().size * 0.5, Color("#e4b84f"), 20)


func _screen_shake(intensity: float = 10.0, duration: float = 0.3) -> void:
	## Screen shake effect for impact moments (Juice it or Lose It technique)
	if screen_shake_tween != null and screen_shake_tween.is_running():
		screen_shake_tween.kill()
	var root := get_viewport().get_canvas_transform()
	var original_x := root.origin.x
	var original_y := root.origin.y
	screen_shake_tween = create_tween()
	screen_shake_tween.set_loops(int(duration / 0.05))
	screen_shake_tween.tween_callback(func():
		var shake_x := randf_range(-intensity, intensity)
		var shake_y := randf_range(-intensity, intensity)
		get_viewport().canvas_transform = Transform2D(0, Vector2(original_x + shake_x, original_y + shake_y))
	).set_delay(0.05)
	screen_shake_tween.chain().tween_callback(func():
		get_viewport().canvas_transform = Transform2D(0, Vector2(original_x, original_y))
	)


func _build_tutorial_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var content := VBoxContainer.new()
	var title := Label.new()
	title.text = _t("welcome.title")
	title.add_theme_font_size_override("font_size", 20)
	content.add_child(title)
	var instructions := Label.new()
	instructions.text = _t("welcome.body")
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD
	content.add_child(instructions)
	var dismiss := Button.new()
	dismiss.text = _t("welcome.dismiss")
	dismiss.pressed.connect(_on_tutorial_dismissed)
	content.add_child(dismiss)
	panel.add_child(content)
	return panel


func _scroll_tab(content: Control, tab_name: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return scroll


func _build_village_tab() -> Control:
	var container := VBoxContainer.new()
	village_preview = VILLAGE_PREVIEW.new()
	container.add_child(village_preview)

	energy_label = Label.new()
	container.add_child(energy_label)
	combo_label = Label.new()
	container.add_child(combo_label)

	var watch_ad_btn := Button.new()
	watch_ad_btn.text = _t("watch.ad")
	watch_ad_btn.pressed.connect(_on_watch_ad_energy)
	container.add_child(watch_ad_btn)

	var hint := Label.new()
	hint.text = _t("hint.forage")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)
	goal_label = Label.new()
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(goal_label)

	var grid_container := GridContainer.new()
	grid_container.columns = GameState.GRID_COLS
	for i in range(GameState.GRID_ROWS * GameState.GRID_COLS):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(CELL_SIZE + 18, CELL_SIZE + 18)
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(_on_cell_pressed.bind(i))
		grid_container.add_child(btn)
		grid_buttons.append(btn)
	container.add_child(grid_container)

	rating_label = Label.new()
	container.add_child(rating_label)

	rating_bar = ProgressBar.new()
	rating_bar.min_value = 0
	rating_bar.max_value = GameState.max_possible_rating()
	rating_bar.show_percentage = false
	container.add_child(rating_bar)

	var decor_box := VBoxContainer.new()
	for i in range(GameState.DECOR_DEFS.size()):
		var dbtn := Button.new()
		dbtn.pressed.connect(_on_buy_decoration.bind(i))
		decor_box.add_child(dbtn)
		decor_buttons.append(dbtn)
	container.add_child(decor_box)

	return container


func _build_rivals_tab() -> Control:
	var container := VBoxContainer.new()
	rival_label = Label.new()
	rival_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(rival_label)
	season_label = Label.new()
	season_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(season_label)

	var target_header := Label.new()
	target_header.text = _t("choose.rival")
	target_header.add_theme_font_size_override("font_size", 18)
	container.add_child(target_header)

	var target_grid := GridContainer.new()
	target_grid.columns = 2
	rival_target_buttons = []
	for r_idx in range(GameState.LOCAL_RIVAL_DEFS.size()):
		var r_btn := Button.new()
		r_btn.pressed.connect(_on_select_rival_target.bind(r_idx))
		target_grid.add_child(r_btn)
		rival_target_buttons.append(r_btn)
	container.add_child(target_grid)

	steal_btn = Button.new()
	steal_btn.text = "Sneak over to %s" % GameState.rival_name
	steal_btn.pressed.connect(_on_payback_pressed)
	container.add_child(steal_btn)

	leaderboard_label = Label.new()
	leaderboard_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(leaderboard_label)

	history_label = Label.new()
	history_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(history_label)

	incoming_label = Label.new()
	incoming_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(incoming_label)
	var collect_btn := Button.new()
	collect_btn.text = "Collect prank notice"
	collect_btn.pressed.connect(_on_collect_payback)
	container.add_child(collect_btn)

	var sync_btn := Button.new()
	sync_btn.text = "Sync village now"
	sync_btn.pressed.connect(_on_sync_pressed)
	container.add_child(sync_btn)

	return container


func _on_select_rival_target(idx: int) -> void:
	selected_rival_index = idx
	if idx >= 0 and idx < GameState.rivals_data.size():
		var rival: Dictionary = GameState.rivals_data[idx]
		GameState.rival_name = rival["name"]
		GameState.rival_rating = int(rival["rating"])
	_refresh_all()


func _build_progress_tab() -> Control:
	var container := VBoxContainer.new()
	var title := Label.new()
	title.text = _t("checklist.title")
	title.add_theme_font_size_override("font_size", 22)
	container.add_child(title)
	var help := Label.new()
	help.text = _t("checklist.help")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(help)
	missions_box = VBoxContainer.new()
	container.add_child(missions_box)
	collection_label = Label.new()
	collection_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(collection_label)
	return container


func _build_seasonal_tab() -> Control:
	var container := VBoxContainer.new()
	var title := Label.new()
	title.text = _t("seasonal.title")
	title.add_theme_font_size_override("font_size", 22)
	container.add_child(title)

	var hint := Label.new()
	hint.text = _t("seasonal.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	seasonal_event_box = VBoxContainer.new()
	container.add_child(seasonal_event_box)

	seasonal_event_label = Label.new()
	seasonal_event_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	seasonal_event_box.add_child(seasonal_event_label)

	seasonal_event_claim_btn = Button.new()
	seasonal_event_claim_btn.text = _t("claim.seasonal")
	seasonal_event_claim_btn.pressed.connect(_on_claim_seasonal_reward)
	seasonal_event_box.add_child(seasonal_event_claim_btn)

	var offline_box := PanelContainer.new()
	var offline_vbox := VBoxContainer.new()
	offline_vbox.add_theme_constant_override("separation", 8)
	var offline_title := Label.new()
	offline_title.text = _t("seasonal.offline.title")
	offline_title.add_theme_font_size_override("font_size", 18)
	offline_vbox.add_child(offline_title)
	var offline_label := Label.new()
	offline_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	offline_vbox.add_child(offline_label)
	offline_box.add_child(offline_vbox)
	container.add_child(offline_box)

	# Store reference for refresh
	set_script_variable("offline_label", offline_label)

	return container


func _build_prestige_tab() -> Control:
	var container := VBoxContainer.new()
	var title := Label.new()
	title.text = _t("prestige.title")
	title.add_theme_font_size_override("font_size", 22)
	container.add_child(title)

	var hint := Label.new()
	hint.text = _t("prestige.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	prestige_box = VBoxContainer.new()
	container.add_child(prestige_box)

	prestige_label = Label.new()
	prestige_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	prestige_box.add_child(prestige_label)

	prestige_btn = Button.new()
	prestige_btn.text = "PRESTIGE!"
	prestige_btn.pressed.connect(_on_prestige_pressed)
	prestige_box.add_child(prestige_btn)

	# Prestige rewards preview
	var rewards_title := Label.new()
	rewards_title.text = "Prestige Rewards"
	rewards_title.add_theme_font_size_override("font_size", 18)
	container.add_child(rewards_title)

	var rewards_scroll := ScrollContainer.new()
	rewards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rewards_vbox := VBoxContainer.new()
	rewards_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rewards_vbox.add_theme_constant_override("separation", 6)
	for i in range(GameState.PRESTIGE_REWARDS.size()):
		var reward: Dictionary = GameState.PRESTIGE_REWARDS[i]
		var reward_panel := PanelContainer.new()
		var reward_hbox := HBoxContainer.new()
		reward_hbox.add_theme_constant_override("separation", 12)
		reward_panel.add_child(reward_hbox)

		var status_icon := Label.new()
		status_icon.add_theme_font_size_override("font_size", 24)
		status_icon.custom_minimum_size = Vector2(40, 40)
		reward_hbox.add_child(status_icon)

		var reward_info := VBoxContainer.new()
		reward_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r_title := Label.new()
		r_title.text = "Level %d: %s — %s" % [int(reward["level"]), reward["name"], reward["description"]]
		r_title.add_theme_font_size_override("font_size", 16)
		reward_info.add_child(r_title)
		var r_unlock := Label.new()
		r_unlock.text = "Unlocks: %s" % reward["unlock"]
		r_unlock.add_theme_font_size_override("font_size", 13)
		reward_info.add_child(r_unlock)
		reward_hbox.add_child(reward_info)

		rewards_vbox.add_child(reward_panel)
		set_script_variable("prestige_reward_%d_icon" % i, status_icon)

	rewards_scroll.add_child(rewards_vbox)
	container.add_child(rewards_scroll)

	return container


func _build_achievements_tab() -> Control:
	var container := VBoxContainer.new()
	var title := Label.new()
	title.text = _t("achievements.title")
	title.add_theme_font_size_override("font_size", 22)
	container.add_child(title)

	var hint := Label.new()
	hint.text = _t("achievements.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	achievements_progress_label = Label.new()
	container.add_child(achievements_progress_label)

	achievements_box = VBoxContainer.new()
	achievements_box.add_theme_constant_override("separation", 8)
	container.add_child(achievements_box)

	return container


func _build_discoveries_tab() -> Control:
	var container := VBoxContainer.new()
	var hint := Label.new()
	hint.text = "Merge your way up the chain to discover woodland secrets."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	discovery_progress_label = Label.new()
	container.add_child(discovery_progress_label)

	discovery_labels = []
	discovery_cards = []
	for i in range(GameState.MAX_TIER):
		var card := PanelContainer.new()
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(hbox)

		var icon_lbl := Label.new()
		icon_lbl.add_theme_font_size_override("font_size", 28)
		icon_lbl.custom_minimum_size = Vector2(40, 40)
		hbox.add_child(icon_lbl)

		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title_lbl := Label.new()
		title_lbl.add_theme_font_size_override("font_size", 18)
		vbox.add_child(title_lbl)
		var desc_lbl := Label.new()
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		desc_lbl.add_theme_font_size_override("font_size", 14)
		vbox.add_child(desc_lbl)
		hbox.add_child(vbox)

		container.add_child(card)
		discovery_labels.append(title_lbl)
		discovery_cards.append({
			"card": card,
			"icon": icon_lbl,
			"title": title_lbl,
			"desc": desc_lbl
		})

	return container


func _on_cell_pressed(i: int) -> void:
	if GameState.grid[i] == 0:
		var spawned: bool = GameState.try_spawn(i)
		if spawned:
			SfxManager.play_spawn()
			_animate_cell(i)
			_spawn_floating_text("+Acorn", grid_buttons[i].global_position + Vector2(25, 0), Color("#7a523a"))
			_spawn_burst_particles(grid_buttons[i].global_position + Vector2(35, 35), Color("#f2d28a"), 6)
		selected_cell = -1
	elif selected_cell == -1:
		if GameState.grid[i] == GameState.MAX_TIER:
			if GameState.collect_tile(i):
				SfxManager.play_collect()
				_animate_cell(i)
				_spawn_floating_text("HARVEST! 🌟", grid_buttons[i].global_position + Vector2(10, 0), Color("#d99f36"), 22)
				_spawn_burst_particles(grid_buttons[i].global_position + Vector2(35, 35), Color("#e4b84f"), 16)
				# Moment of delight: First Golden Acorn harvest
				if not first_golden_harvest:
					first_golden_harvest = true
					_show_golden_harvest_celebration(i)
		else:
			selected_cell = i
	elif selected_cell == i:
		selected_cell = -1
	else:
		var first_cell := selected_cell
		var merged: bool = GameState.try_merge(selected_cell, i)
		if merged:
			SfxManager.play_merge(GameState.combo_count)
			_animate_merge(first_cell, i)
			_flash_combo_indicator(GameState.combo_count)
			var txt := "+%d 🌰" % GameState.sell_value(GameState.grid[i])
			if GameState.combo_count > 1:
				txt += " COMBO x%d!" % GameState.combo_count
			_spawn_floating_text(txt, grid_buttons[i].global_position + Vector2(15, 0), Color("#2e5c1e"), 20 if GameState.combo_count > 1 else 18)
			_spawn_burst_particles(grid_buttons[i].global_position + Vector2(35, 35), Color("#2e5c1e") if GameState.combo_count <= 1 else Color("#e4b84f") if GameState.combo_count < 5 else Color("#d98c73") if GameState.combo_count < 10 else Color("#e63946"), 8 + GameState.combo_count * 2)
			# Screen shake for high combos
			if GameState.combo_count >= 5:
				_screen_shake(8.0, 0.2)
			elif GameState.combo_count >= 10:
				_screen_shake(12.0, 0.3)
		selected_cell = -1
	if not GameState.last_action_message.is_empty():
		_show_toast(GameState.last_action_message)
	_refresh_all()


func _show_golden_harvest_celebration(cell_index: int) -> void:
	## Moment of delight: First Golden Acorn harvest celebration
	var panel := PanelContainer.new()
	panel.theme = _build_game_theme()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)

	var title := Label.new()
	title.text = "🌟 LEGENDARY HARVEST! 🌟"
	title.add_theme_font_size_override("font_size", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)

	var msg := Label.new()
	msg.text = "You've discovered the Golden Acorn!\nThis legendary treasure pays a massive harvest and frees the tile for new growth."
	msg.add_theme_font_size_override("font_size", 16)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	content.add_child(msg)

	var ok_btn := Button.new()
	ok_btn.text = _t("golden.btn")
	ok_btn.pressed.connect(func(): panel.queue_free())
	content.add_child(ok_btn)

	panel.add_child(content)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -220
	panel.offset_top = -180
	panel.offset_right = 220
	panel.offset_bottom = 180
	add_child(panel)

	# Animate in with bounce
	panel.modulate = Color(1, 1, 1, 0)
	panel.scale = Vector2(0.7, 0.7)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Screen shake for impact
	_screen_shake(15.0, 0.4)

	# Celebration particles
	_spawn_burst_particles(get_viewport().get_visible_rect().size * 0.5, Color("#e4b84f"), 30)
	_spawn_burst_particles(get_viewport().get_visible_rect().size * 0.5, Color("#f2d28a"), 20)


func _spawn_floating_text(text: String, at_pos: Vector2, color: Color = Color("#2e5c1e"), font_size: int = 18, duration: float = 0.6) -> void:
	var label := Label.new()
	label.text = text
	label.top_level = true
	label.position = at_pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.z_index = 50
	add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", at_pos.y - 50.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_delay(duration * 0.33)
	tween.chain().tween_callback(label.queue_free)


func _spawn_burst_particles(at_pos: Vector2, color: Color, count: int = 8) -> void:
	for i in range(count):
		var particle := Label.new()
		particle.text = ["✨", "⭐", "💫", "✦"][randi() % 4]
		particle.top_level = true
		particle.position = at_pos + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		particle.add_theme_font_size_override("font_size", 16)
		particle.add_theme_color_override("font_color", color)
		particle.z_index = 51
		add_child(particle)
		var angle := randf() * TAU
		var distance := randf_range(30, 60)
		var target_pos := particle.position + Vector2(cos(angle) * distance, sin(angle) * distance - 20)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(particle, "position", target_pos, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(particle, "modulate:a", 0.0, 0.5)
		tween.tween_property(particle, "rotation", randf_range(-0.5, 0.5), 0.5)
		tween.chain().tween_callback(particle.queue_free)


func _flash_combo_indicator(combo: int) -> void:
	if combo_label == null:
		return
	var now := int(Time.get_unix_time_from_system())
	if now - last_combo_flash_unix < 1:
		return
	last_combo_flash_unix = now
	var original_color: Color = combo_label.get_theme_color_override("font_color") or Color("#3d342d")
	var flash_color: Color = Color("#e4b84f") if combo < 5 else Color("#d98c73") if combo < 10 else Color("#e63946")
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(combo_label, "modulate", flash_color, 0.15)
	tween.tween_property(combo_label, "scale", Vector2(1.15, 1.15), 0.15)
	tween.chain().tween_property(combo_label, "modulate", original_color, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(combo_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _on_tutorial_dismissed() -> void:
	GameState.complete_tutorial()
	tutorial_panel.visible = false
	_show_toast("Your hollow is ready. Start with the empty tiles.")


func _animate_cell(index: int) -> void:
	var button: Button = grid_buttons[index]
	button.scale = Vector2(0.82, 0.82)
	var tween := create_tween()
	tween.tween_property(button, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate_merge(first_cell: int, second_cell: int) -> void:
	var mid_pos: Vector2 = (grid_buttons[first_cell].global_position + grid_buttons[second_cell].global_position) * 0.5
	_spawn_burst_particles(mid_pos, Color("#e4b84f"), 12)
	for index in [first_cell, second_cell]:
		var button: Button = grid_buttons[index]
		button.scale = Vector2(1.25, 1.25)
		var tween := create_tween()
		tween.tween_property(button, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(button, "modulate:r", 1.2, 0.15).set_loops(2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_watch_ad_energy() -> void:
	AdsManager.show_rewarded(func(granted: bool):
		if granted:
			SfxManager.play_reward()
			GameState.spawn_energy = mini(GameState.get_spawn_energy_max(), GameState.spawn_energy + 1)
			GameState._save_game()
			_show_toast(_t("toast.energy_granted"))
		else:
			_show_toast(_t("toast.energy_denied"))
		_refresh_all()
	)


func _on_buy_decoration(i: int) -> void:
	if GameState.buy_decoration(i):
		SfxManager.play_reward()
		_show_toast(_t("toast.decoration_placed") % GameState.player_village_name)
	else:
		var def: Dictionary = GameState.DECOR_DEFS[i]
		if GameState.village_rating() < int(def["unlock_rating"]):
			_show_toast(_t("toast.decoration_locked") % int(def["unlock_rating"]))
		else:
			_show_toast(_t("toast.decoration_afford"))
	_refresh_all()


func _on_payback_pressed() -> void:
	var result: Dictionary = GameState.try_daily_payback(selected_rival_index)
	if result["success"]:
		SfxManager.play_payback()
		if result.get("got_hit", false):
			SfxManager.play_prank()
	_show_toast(result["message"])
	_refresh_all()


func _on_collect_payback() -> void:
	if GameState.collect_incoming_payback():
		SfxManager.play_reward()
		_show_toast(GameState.last_action_message)
	else:
		_show_toast("No new prank notices right now.")
	_refresh_all()


func _on_claim_mission(mission_id: String) -> void:
	if GameState.claim_mission(mission_id):
		SfxManager.play_fanfare()
		_show_toast(GameState.last_action_message)
	else:
		_show_toast(_t("mission.finish"))
	_refresh_all()


func _on_sync_pressed() -> void:
	GameState.sync_to_backend()
	_show_toast(_t("toast.sync"))
	_refresh_all()


func _on_claim_seasonal_reward() -> void:
	if GameState.claim_seasonal_event_reward():
		SfxManager.play_fanfare()
		_show_toast(GameState.last_action_message)
	else:
		_show_toast(_t("toast.seasonal_none"))
	_refresh_all()


func _on_prestige_pressed() -> void:
	if GameState.do_prestige():
		SfxManager.play_fanfare()
		_show_toast(_t("toast.prestige_success"))
		_show_prestige_celebration()
	else:
		var cost: int = GameState.get_prestige_cost()
		_show_toast("Need Village Rating %d to prestige (Level %d)." % [cost, GameState.prestige_level + 1])
	_refresh_all()


func _show_prestige_celebration() -> void:
	## Moment of delight: Prestige celebration
	var panel := PanelContainer.new()
	panel.theme = _build_game_theme()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)

	var title := Label.new()
	title.text = _t("prestige.reached.title")
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)

	var new_level := GameState.prestige_level
	var multiplier := GameState.get_prestige_multiplier()
	var msg := Label.new()
	msg.text = _t("prestige.reached.msg") % [new_level, (multiplier - 1.0) * 100]
	msg.add_theme_font_size_override("font_size", 18)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD
	content.add_child(msg)

	var ok_btn := Button.new()
	ok_btn.text = _t("prestige.reached.btn")
	ok_btn.pressed.connect(func(): panel.queue_free())
	content.add_child(ok_btn)

	panel.add_child(content)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_top = -200
	panel.offset_right = 250
	panel.offset_bottom = 200
	add_child(panel)

	# Animate in with bounce
	panel.modulate = Color(1, 1, 1, 0)
	panel.scale = Vector2(0.7, 0.7)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Screen shake for impact
	_screen_shake(20.0, 0.5)

	# Celebration particles - gold theme for prestige
	_spawn_burst_particles(get_viewport().get_visible_rect().size * 0.5, Color("#e4b84f"), 40)
	_spawn_burst_particles(get_viewport().get_visible_rect().size * 0.5, Color("#f2d28a"), 30)
	_spawn_burst_particles(get_viewport().get_visible_rect().size * 0.5, Color("#fff8e9"), 20)


func _show_toast(msg: String) -> void:
	toast_label.text = msg


func _refresh_all() -> void:
	header_label.text = GameState.player_village_name
	coins_label.text = _t("acorns") % GameState.coins
	backend_label.text = _t("backend") % GameState.backend_status
	if tutorial_panel != null:
		tutorial_panel.visible = not GameState.tutorial_completed
	if goal_label != null:
		if GameState.decorations_owned.size() > 0 and GameState.last_payback_date == GameState.today_string():
			goal_label.text = _t("goal.demo_complete")
		elif GameState.decorations_owned.size() > 0:
			goal_label.text = _t("goal.visit_rivals")
		elif GameState.coins > 20:
			goal_label.text = _t("goal.buy_decoration")
		else:
			goal_label.text = _t("goal.first_merge")

	var streak_text := "Streak: %d day(s)" % GameState.streak_count
	if GameState.streak_freeze_available:
		streak_text += " (1-day freeze ready, in case you miss a day)"
	streak_label.text = streak_text

	energy_label.text = _t("energy") % [GameState.spawn_energy, GameState.get_spawn_energy_max()]
	if combo_label != null:
		combo_label.text = _t("combo") % [GameState.best_combo, GameState.occupied_cells(), GameState.GRID_ROWS * GameState.GRID_COLS]
		if GameState.occupied_cells() >= GameState.GRID_ROWS * GameState.GRID_COLS - 3:
			combo_label.text += "  •  " + _t("board.full")
	var current_rating: int = GameState.village_rating()
	rating_label.text = _t("rating") % current_rating
	rating_bar.max_value = maxf(float(GameState.max_possible_rating()), float(current_rating + 50))
	rating_bar.value = current_rating

	rival_label.text = _t("rival.label") % [GameState.rival_name, GameState.rival_rating, GameState.feud_score, GameState.times_i_got_hit]
	
	# Update selectable rival buttons
	if GameState.rivals_data.is_empty():
		GameState._init_default_rivals()
	for r_idx in range(mini(rival_target_buttons.size(), GameState.rivals_data.size())):
		var r_data: Dictionary = GameState.rivals_data[r_idx]
		var btn: Button = rival_target_buttons[r_idx]
		var is_selected: bool = (r_idx == selected_rival_index)
		btn.text = "%s%s\nRating %d • %d pts\n[%s]" % [
			"🎯 " if is_selected else "",
			r_data["name"],
			int(r_data["rating"]),
			int(r_data["score"]),
			r_data.get("trait", "Rival")
		]
		btn.modulate = Color(1.0, 1.0, 0.4) if is_selected else Color(1, 1, 1)

	if steal_btn != null:
		steal_btn.text = _t("sneak.to") % GameState.rival_name

	if incoming_label != null:
		if GameState.incoming_payback_pending:
			incoming_label.text = _t("incoming.pending") % [GameState.incoming_payback_from, GameState.incoming_payback_amount]
		else:
			incoming_label.text = _t("incoming.none")

	if leaderboard_label != null:
		var lines := [_t("leaderboard.title")]
		var rank := 1
		for entry in GameState.feud_leaderboard():
			var marker := _t("marker.you") if entry.get("player", false) else ""
			lines.append("%d. %s%s  •  %d pts  •  Rating %d  [%s]" % [rank, entry["name"], marker, entry["score"], entry["rating"], entry.get("trait", "")])
			rank += 1
		leaderboard_label.text = "\n".join(lines)

	if season_label != null:
		season_label.text = GameState.season_summary()

	if history_label != null:
		var history_lines := [_t("history.title")]
		if GameState.payback_history.is_empty():
			history_lines.append(_t("history.empty"))
		else:
			for event in GameState.payback_history:
				var response := _t("response.hit") if bool(event.get("got_hit", false)) else _t("response.quiet")
				history_lines.append("%s  •  %s  •  +%d acorns  •  %s" % [event.get("date", ""), event.get("rival", "Rival"), int(event.get("amount", 0)), response])
		history_label.text = "\n".join(history_lines)

	for i in range(grid_buttons.size()):
		var tier: int = GameState.grid[i]
		var btn: Button = grid_buttons[i]
		if tier == 0:
			btn.text = _t("forage")
		elif tier == GameState.MAX_TIER:
			btn.text = _t("harvest") % [GameState.tier_icon(tier), GameState.tier_display_name(tier)]
		else:
			btn.text = "%s %s" % [GameState.tier_icon(tier), GameState.tier_display_name(tier)]
		btn.modulate = Color(1, 1, 0.4) if i == selected_cell else Color(1, 1, 1)
		_apply_cell_style(btn, tier)

	for i in range(decor_buttons.size()):
		var def: Dictionary = GameState.DECOR_DEFS[i]
		var btn: Button = decor_buttons[i]
		var owned_count := decorations_owned_count(i)
		var unlocked: bool = GameState.village_rating() >= int(def["unlock_rating"])
		if not unlocked:
			btn.text = _t("locked") % [def["name"], int(def["unlock_rating"])]
		else:
			btn.text = _t("owned") % [def["name"], int(def["cost"]), owned_count]

	var discoveries: Array = GameState.discoveries_list()
	var total_disc := 0
	for entry in discoveries:
		if entry["discovered"]:
			total_disc += 1
	if discovery_progress_label != null:
		discovery_progress_label.text = _t("album.progress") % [
			total_disc, GameState.MAX_TIER, int((float(total_disc) / float(GameState.MAX_TIER)) * 100.0)
		]

	for i in range(mini(discovery_cards.size(), discoveries.size())):
		var entry: Dictionary = discoveries[i]
		var card_ui: Dictionary = discovery_cards[i]
		var icon_lbl: Label = card_ui["icon"]
		var title_lbl: Label = card_ui["title"]
		var desc_lbl: Label = card_ui["desc"]
		icon_lbl.text = entry.get("icon", "❓")
		if entry["discovered"]:
			title_lbl.text = "Tier %d: %s (Value: %d acorns)" % [entry["tier"], entry["name"], int(entry["sell_value"])]
			desc_lbl.text = entry["description"]
			card_ui["card"].modulate = Color(1, 1, 1)
		else:
			title_lbl.text = "Tier %d: ???" % entry["tier"]
			desc_lbl.text = entry["description"]
			card_ui["card"].modulate = Color(0.7, 0.7, 0.7)

	if village_preview != null:
		village_preview.set_decorations(GameState.decorations_owned)
		village_preview.set_prestige_level(GameState.prestige_level)

	if missions_box != null:
		for child in missions_box.get_children():
			child.queue_free()
		for mission in GameState.missions_list():
			var row := HBoxContainer.new()
			var label := Label.new()
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.text = "%s  %d/%d  (+%d)" % [mission["name"], mission["progress"], mission["target"], mission["reward"]]
			row.add_child(label)
			var claim := Button.new()
			claim.text = _t("mission.claimed") if mission["claimed"] else _t("mission.claim")
			claim.disabled = mission["claimed"] or mission["progress"] < mission["target"]
			claim.pressed.connect(_on_claim_mission.bind(mission["id"]))
			row.add_child(claim)
			missions_box.add_child(row)

	if collection_label != null:
		collection_label.text = _t("collection") % [
			total_disc, GameState.MAX_TIER,
			"First session complete! Your hollow is ready for tomorrow." if GameState.session_completed() else "Keep merging to reveal the full chain."
		]

	# Seasonal Events tab refresh
	if seasonal_event_box != null:
		var event: Dictionary = GameState.get_current_seasonal_event()
		if event.is_empty():
			seasonal_event_label.text = _t("no.seasonal")
			seasonal_event_claim_btn.visible = false
			if village_preview != null:
				village_preview.set_seasonal_decor("")
		else:
			seasonal_event_label.text = _t("seasonal.info") % [
				event["name"], event["icon"], event["description"],
				event["days_left"], event["bonus_forage"], event["bonus_merge"]
			]
			seasonal_event_claim_btn.visible = not event["claimed"]
			seasonal_event_claim_btn.disabled = event["claimed"]
			seasonal_event_claim_btn.text = _t("claim.seasonal") if not event["claimed"] else _t("claimed")
			# Update village preview with seasonal decor
			if village_preview != null:
				village_preview.set_seasonal_decor(event["icon"])

	# Offline progression preview
	var offline_label = get_script_variable("offline_label")
	if offline_label != null:
		var preview: Dictionary = GameState.get_offline_reward_preview()
		if preview["hours"] > 0.1:
			offline_label.text = "You were away for %.1f hours. Estimated welcome-back bonus: %d acorns (based on Village Rating %d × prestige multiplier %.2fx)." % [
				preview["hours"], preview["coins"], GameState.village_rating(), GameState.get_prestige_multiplier()
			]
		else:
			offline_label.text = "Play daily to accumulate offline bonuses! Your hollow generates acorns while you're away."

	# Prestige tab refresh
	var can_prestige: bool = GameState.can_prestige()
	var cost: int = GameState.get_prestige_cost()
	var multiplier: float = GameState.get_prestige_multiplier()
	if prestige_box != null:
		prestige_label.text = _t("prestige.status") % [
			GameState.prestige_level, multiplier,
			GameState.village_rating(), cost,
			GameState.total_merges, GameState.total_golden_harvested, GameState.total_decorations_placed,
			GameState.prestige_points
		]
		prestige_btn.disabled = not can_prestige
		prestige_btn.text = _t("prestige.btn_cost") % cost if can_prestige else _t("prestige.btn_need") % cost

	# Update prestige reward icons
	for i in range(GameState.PRESTIGE_REWARDS.size()):
		var icon = get_script_variable("prestige_reward_%d_icon" % i)
		if icon != null:
			var reward: Dictionary = GameState.PRESTIGE_REWARDS[i]
			if int(reward["level"]) <= GameState.prestige_level:
				icon.text = "✨"
				icon.add_theme_color_override("font_color", Color("#e4b84f"))
			elif int(reward["level"]) == GameState.prestige_level + 1 and can_prestige:
				icon.text = "🎯"
				icon.add_theme_color_override("font_color", Color("#d98c73"))
			else:
				icon.text = "🔒"
				icon.add_theme_color_override("font_color", Color("#9b8b7a"))

	# Achievements tab refresh
	if achievements_box != null:
		for child in achievements_box.get_children():
			child.queue_free()
		var achievements: Array = GameState.get_achievements_list()
		var unlocked_count: int = 0
		for ach in achievements:
			if ach["unlocked"]:
				unlocked_count += 1
			var ach_panel := PanelContainer.new()
			var ach_hbox := HBoxContainer.new()
			ach_hbox.add_theme_constant_override("separation", 12)
			ach_panel.add_child(ach_hbox)

			var ach_icon := Label.new()
			ach_icon.add_theme_font_size_override("font_size", 28)
			ach_icon.custom_minimum_size = Vector2(48, 48)
			ach_hbox.add_child(ach_icon)

			var ach_info := VBoxContainer.new()
			ach_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var ach_title := Label.new()
			ach_title.text = "%s (Tier %d)" % [ach["name"], ach["tier"]]
			ach_title.add_theme_font_size_override("font_size", 16)
			ach_info.add_child(ach_title)
			var ach_desc := Label.new()
			ach_desc.text = ach["description"]
			ach_desc.add_theme_font_size_override("font_size", 13)
			ach_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
			ach_info.add_child(ach_desc)
			var ach_progress := Label.new()
			ach_progress.text = "Progress: %d / %d" % [ach["progress"], ach["target"]]
			ach_progress.add_theme_font_size_override("font_size", 12)
			ach_info.add_child(ach_progress)
			ach_hbox.add_child(ach_info)

			if ach["unlocked"]:
				ach_icon.text = "🏆"
				ach_panel.modulate = Color(1, 1, 1)
			else:
				ach_icon.text = "🔒"
				ach_panel.modulate = Color(0.7, 0.7, 0.7)

			achievements_box.add_child(ach_panel)

			if achievements_progress_label != null:
				# Pets tab refresh: adopt / owned / active states
				if GameState.pets_owned != null:
					for def in GameState.PET_DEFS:
						var action: Button = get_script_variable("pet_action_%s" % def["id"])
						var cost_label: Label = get_script_variable("pet_cost_%s" % def["id"])
						if action != null and cost_label != null:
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

				# Settings tab: backend status label
				var backend_label_s: Label = get_script_variable("settings_backend_label")
				if backend_label_s != null:
					backend_label_s.text = _t("backend") % GameState.backend_status

			achievements_progress_label.text = "Achievements: %d / %d unlocked (%d%%)" % [
				unlocked_count, achievements.size(), int((float(unlocked_count) / float(achievements.size())) * 100.0)
			]


func _apply_cell_style(btn: Button, tier: int) -> void:
	var palette := [Color("#dce8d5"), Color("#f2d28a"), Color("#d6b07a"), Color("#d98c73"), Color("#c67d8a"), Color("#9d86bd"), Color("#e4b84f")]
	var color: Color = palette[clampi(tier, 0, palette.size() - 1)]
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 14
	normal.corner_radius_top_right = 14
	normal.corner_radius_bottom_left = 14
	normal.corner_radius_bottom_right = 14
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color("#53645a")
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = color.lightened(0.08)
	btn.add_theme_stylebox_override("hover", hover)


func decorations_owned_count(def_index: int) -> int:
	var count := 0
	for idx in GameState.decorations_owned:
		if idx == def_index:
			count += 1
	return count


## Helper to store/retrieve arbitrary UI references during tab building
var _script_vars: Dictionary = {}

func set_script_variable(key: String, value: Variant) -> void:
	_script_vars[key] = value

func get_script_variable(key: String) -> Variant:
	return _script_vars.get(key)


