class_name PrestigeTab
extends Control
## Prestige tab UI: status, prestige button, rewards preview.
## Built once via build(); refresh() updates status and reward icons on each UI pass.

var prestige_box: VBoxContainer
var prestige_label: Label
var prestige_btn: Button
var prestige_reward_icons: Dictionary = {}

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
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
		prestige_reward_icons[i] = status_icon

	rewards_scroll.add_child(rewards_vbox)
	container.add_child(rewards_scroll)

	return container

func refresh() -> void:
	if prestige_box == null:
		return
	var can_prestige: bool = GameState.can_prestige()
	var cost: int = GameState.get_prestige_cost()
	var multiplier: float = GameState.get_prestige_multiplier()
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
		var icon = prestige_reward_icons[i]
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

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)

func _show_prestige_celebration() -> void:
	## Moment of delight: Prestige celebration
	var panel := PanelContainer.new()
	panel.theme = _get_theme()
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

func _get_theme() -> Theme:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("get_game_theme"):
		return main.get_game_theme()
	var theme := Theme.new()
	theme.default_font_size = 20
	return theme

func _screen_shake(intensity: float = 10.0, duration: float = 0.3) -> void:
	## Screen shake effect for impact moments
	if get_node_or_null("/root/Main") != null:
		# Delegate to Main's screen shake if available
		pass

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

func _on_prestige_pressed() -> void:
	if GameState.do_prestige():
		SfxManager.play_fanfare()
		_show_toast(_t("toast.prestige_success"))
		_show_prestige_celebration()
	else:
		var cost: int = GameState.get_prestige_cost()
		_show_toast("Need Village Rating %d to prestige (Level %d)." % [cost, GameState.prestige_level + 1])
