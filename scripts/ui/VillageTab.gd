class_name VillageTab
extends Control
## Village tab UI: merge grid, decorations, energy, rating, village preview.

const VILLAGE_PREVIEW := preload("res://scripts/VillagePreview.gd")
## Built once via build(); refresh() updates grid and labels on each UI pass.

const CELL_SIZE := 70

var grid_buttons: Array = []
var selected_cell: int = -1
var decor_buttons: Array = []
var energy_label: Label
var combo_label: Label
var goal_label: Label
var rating_label: Label
var rating_bar: ProgressBar
var village_preview: Control

var first_golden_harvest: bool = false
var last_combo_flash_unix: int = 0

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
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

func refresh() -> void:
	energy_label.text = _t("energy") % [GameState.spawn_energy, GameState.get_spawn_energy_max()]
	if combo_label != null:
		combo_label.text = _t("combo") % [GameState.best_combo, GameState.occupied_cells(), GameState.GRID_ROWS * GameState.GRID_COLS]
		if GameState.occupied_cells() >= GameState.GRID_ROWS * GameState.GRID_COLS - 3:
			combo_label.text += "  •  " + _t("board.full")
	if goal_label != null:
		if GameState.decorations_owned.size() > 0 and GameState.last_payback_date == GameState.today_string():
			goal_label.text = _t("goal.demo_complete")
		elif GameState.decorations_owned.size() > 0:
			goal_label.text = _t("goal.visit_rivals")
		elif GameState.coins > 20:
			goal_label.text = _t("goal.buy_decoration")
		else:
			goal_label.text = _t("goal.first_merge")

	var current_rating: int = GameState.village_rating()
	rating_label.text = _t("rating") % current_rating
	if rating_bar != null:
		rating_bar.max_value = maxf(float(GameState.max_possible_rating()), float(current_rating + 50))
		rating_bar.value = current_rating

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
		var owned_count := _decorations_owned_count(i)
		var unlocked: bool = GameState.village_rating() >= int(def["unlock_rating"])
		if not unlocked:
			btn.text = _t("locked") % [def["name"], int(def["unlock_rating"])]
		else:
			btn.text = _t("owned") % [def["name"], int(def["cost"]), owned_count]

	if village_preview != null:
		village_preview.set_decorations(GameState.decorations_owned)
		village_preview.set_prestige_level(GameState.prestige_level)

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)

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
			if GameState.combo_count >= 5:
				_screen_shake(8.0, 0.2)
			elif GameState.combo_count >= 10:
				_screen_shake(12.0, 0.3)
		selected_cell = -1
	if not GameState.last_action_message.is_empty():
		_show_toast(GameState.last_action_message)

func _show_golden_harvest_celebration(cell_index: int) -> void:
	## Moment of delight: First Golden Acorn harvest celebration
	var panel := PanelContainer.new()
	panel.theme = _get_theme()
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

	panel.modulate = Color(1, 1, 1, 0)
	panel.scale = Vector2(0.7, 0.7)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_screen_shake(15.0, 0.4)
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

func _decorations_owned_count(def_index: int) -> int:
	var count := 0
	for idx in GameState.decorations_owned:
		if idx == def_index:
			count += 1
	return count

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

func _get_theme() -> Theme:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("get_game_theme"):
		return main.get_game_theme()
	var theme := Theme.new()
	theme.default_font_size = 20
	return theme

func _screen_shake(intensity: float = 10.0, duration: float = 0.3) -> void:
	## Screen shake effect for impact moments
	# Delegated to Main.gd's screen shake via a simple visual shake on this tab
	var original_position = position
	var tween := create_tween()
	tween.set_loops(int(duration / 0.05))
	tween.tween_callback(func():
		position = original_position + Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
	).set_delay(0.05)
	tween.chain().tween_callback(func():
		position = original_position
	)
