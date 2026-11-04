extends Control
## Payback Town — UI. Everything is built in code (no hand-authored complex
## scenes yet) so the loop is playable before any art pass.

const CELL_SIZE := 70
const CRITTER_AVATAR := preload("res://scripts/CritterAvatar.gd")
const VILLAGE_PREVIEW := preload("res://scripts/VillagePreview.gd")

var grid_buttons: Array = []
var selected_cell: int = -1
var decor_buttons: Array = []
var discovery_labels: Array = []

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


func _ready() -> void:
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

	tutorial_panel = _build_tutorial_panel()
	root_vbox.add_child(tutorial_panel)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(tabs)

	var village_tab := _scroll_tab(_build_village_tab(), "My Hollow")
	tabs.add_child(village_tab)

	var rivals_tab := _scroll_tab(_build_rivals_tab(), "Rivals")
	tabs.add_child(rivals_tab)

	var discoveries_tab := _scroll_tab(_build_discoveries_tab(), "Discoveries")
	tabs.add_child(discoveries_tab)

	var progress_tab := _scroll_tab(_build_progress_tab(), "Progress")
	tabs.add_child(progress_tab)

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
		_show_toast("Welcome gift: +%d acorns, on the house — no strings attached." % int(gift["coins"]))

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


func _build_tutorial_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var content := VBoxContainer.new()
	var title := Label.new()
	title.text = "Welcome to Payback Town"
	title.add_theme_font_size_override("font_size", 20)
	content.add_child(title)
	var instructions := Label.new()
	instructions.text = "Your first minute: tap two empty tiles to forage, tap the two Acorns to merge them, then spend the reward on a decoration. Rivals unlock the daily payback loop."
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD
	content.add_child(instructions)
	var dismiss := Button.new()
	dismiss.text = "Got it — start building"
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
	watch_ad_btn.text = "Watch an ad for +1 merge energy"
	watch_ad_btn.pressed.connect(_on_watch_ad_energy)
	container.add_child(watch_ad_btn)

	var hint := Label.new()
	hint.text = "Tap an empty tile to forage. Tap two matching tiles to merge them. Tap a lone Golden Acorn to collect it and free the tile."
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
	leaderboard_label = Label.new()
	leaderboard_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(leaderboard_label)
	history_label = Label.new()
	history_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(history_label)

	var steal_btn := Button.new()
	steal_btn.text = "Sneak over to %s" % GameState.rival_name
	steal_btn.pressed.connect(_on_payback_pressed)
	container.add_child(steal_btn)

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


func _build_progress_tab() -> Control:
	var container := VBoxContainer.new()
	var title := Label.new()
	title.text = "First-session checklist"
	title.add_theme_font_size_override("font_size", 22)
	container.add_child(title)
	var help := Label.new()
	help.text = "Complete the three small goals to learn the full loop. Rewards can only be claimed once."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(help)
	missions_box = VBoxContainer.new()
	container.add_child(missions_box)
	collection_label = Label.new()
	collection_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(collection_label)
	return container


func _build_discoveries_tab() -> Control:
	var container := VBoxContainer.new()
	var hint := Label.new()
	hint.text = "Merge your way up the chain to find out what's next."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	for i in range(GameState.MAX_TIER):
		var lbl := Label.new()
		container.add_child(lbl)
		discovery_labels.append(lbl)

	return container


func _on_cell_pressed(i: int) -> void:
	if GameState.grid[i] == 0:
		var spawned := GameState.try_spawn(i)
		if spawned:
			SfxManager.play_spawn()
			_animate_cell(i)
		selected_cell = -1
	elif selected_cell == -1:
		if GameState.grid[i] == GameState.MAX_TIER:
			if GameState.collect_tile(i):
				SfxManager.play_reward()
				_animate_cell(i)
		else:
			selected_cell = i
	elif selected_cell == i:
		selected_cell = -1
	else:
		var first_cell := selected_cell
		var merged := GameState.try_merge(selected_cell, i)
		if merged:
			SfxManager.play_merge()
			_animate_merge(first_cell, i)
		selected_cell = -1
	if not GameState.last_action_message.is_empty():
		_show_toast(GameState.last_action_message)
	_refresh_all()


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
	for index in [first_cell, second_cell]:
		var button: Button = grid_buttons[index]
		button.scale = Vector2(1.12, 1.12)
		var tween := create_tween()
		tween.tween_property(button, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _on_watch_ad_energy() -> void:
	AdsManager.show_rewarded(func(granted: bool):
		if granted:
			SfxManager.play_reward()
			GameState.spawn_energy = mini(GameState.SPAWN_ENERGY_MAX, GameState.spawn_energy + 1)
			GameState._save_game()
			_show_toast("Energy refilled, thanks for watching!")
		else:
			_show_toast("Give it a few seconds before watching another ad.")
		_refresh_all()
	)


func _on_buy_decoration(i: int) -> void:
	if GameState.buy_decoration(i):
		SfxManager.play_reward()
		_show_toast("Placed a new decoration in %s!" % GameState.player_village_name)
	else:
		var def: Dictionary = GameState.DECOR_DEFS[i]
		if GameState.village_rating() < int(def["unlock_rating"]):
			_show_toast("Locked until your Village Rating reaches %d." % int(def["unlock_rating"]))
		else:
			_show_toast("Not enough acorns for that yet — sell some merged items first.")
	_refresh_all()


func _on_payback_pressed() -> void:
	var result: Dictionary = GameState.try_daily_payback()
	if result["success"]:
		SfxManager.play_payback()
	_show_toast(result["message"])
	_refresh_all()


func _on_collect_payback() -> void:
	if GameState.collect_incoming_payback():
		_show_toast(GameState.last_action_message)
	else:
		_show_toast("No new prank notices right now.")
	_refresh_all()


func _on_claim_mission(mission_id: String) -> void:
	if GameState.claim_mission(mission_id):
		_show_toast(GameState.last_action_message)
	else:
		_show_toast("Finish that goal before claiming its reward.")
	_refresh_all()


func _on_sync_pressed() -> void:
	GameState.sync_to_backend()
	_show_toast("Village sync requested.")
	_refresh_all()


func _show_toast(msg: String) -> void:
	toast_label.text = msg


func _refresh_all() -> void:
	header_label.text = GameState.player_village_name
	coins_label.text = "Acorns: %d" % GameState.coins
	backend_label.text = "Backend: %s" % GameState.backend_status
	if tutorial_panel != null:
		tutorial_panel.visible = not GameState.tutorial_completed
	if goal_label != null:
		if GameState.decorations_owned.size() > 0 and GameState.last_payback_date == GameState.today_string():
			goal_label.text = "Demo loop complete — your hollow is decorated and you made today's payback."
		elif GameState.decorations_owned.size() > 0:
			goal_label.text = "Next goal: visit Rivals and make today's payback."
		elif GameState.coins > 20:
			goal_label.text = "Next goal: spend your acorns on the first decoration."
		else:
			goal_label.text = "First goal: forage two acorns, then tap both matching tiles to merge them."

	var streak_text := "Streak: %d day(s)" % GameState.streak_count
	if GameState.streak_freeze_available:
		streak_text += " (1-day freeze ready, in case you miss a day)"
	streak_label.text = streak_text

	energy_label.text = "Merge energy: %d / %d" % [GameState.spawn_energy, GameState.SPAWN_ENERGY_MAX]
	if combo_label != null:
		combo_label.text = "Best combo: x%d  •  Board: %d/%d occupied" % [GameState.best_combo, GameState.occupied_cells(), GameState.GRID_ROWS * GameState.GRID_COLS]
		if GameState.occupied_cells() >= GameState.GRID_ROWS * GameState.GRID_COLS - 3:
			combo_label.text += "  •  Board is nearly full — merge before foraging!"
	var current_rating := GameState.village_rating()
	rating_label.text = "Village Rating: %d" % current_rating
	# Decorations are repeatable, so rating has no real ceiling. Without this, a
	# dedicated player quickly pins the bar at 100% forever, breaking the "visible
	# progression" hook the design relies on as its core retention mechanism.
	rating_bar.max_value = maxf(float(GameState.max_possible_rating()), float(current_rating + 50))
	rating_bar.value = current_rating

	rival_label.text = "%s — Rating %d. Feud Season score: %d. They've hit your village back %d time(s)." % [
		GameState.rival_name, GameState.rival_rating, GameState.feud_score, GameState.times_i_got_hit
	]
	if incoming_label != null:
		if GameState.incoming_payback_pending:
			incoming_label.text = "New notice: %s left a prank worth %d acorns in your hollow." % [GameState.incoming_payback_from, GameState.incoming_payback_amount]
		else:
			incoming_label.text = "No new prank notices. Check back after your next payback."
	if leaderboard_label != null:
		var lines := ["Feud Season — nearby leaderboard"]
		var rank := 1
		for entry in GameState.feud_leaderboard():
			lines.append("%d. %s  •  %d points  •  Rating %d" % [rank, entry["name"], entry["score"], entry["rating"]])
			rank += 1
		leaderboard_label.text = "\n".join(lines)
	if season_label != null:
		season_label.text = GameState.season_summary()
	if history_label != null:
		var history_lines := ["Recent paybacks"]
		if GameState.payback_history.is_empty():
			history_lines.append("No paybacks yet. Your first visit guarantees a rival response.")
		else:
			for event in GameState.payback_history:
				var response := "They hit back" if bool(event.get("got_hit", false)) else "Quiet getaway"
				history_lines.append("%s  •  %s  •  +%d acorns  •  %s" % [event.get("date", ""), event.get("rival", "Rival"), int(event.get("amount", 0)), response])
		history_label.text = "\n".join(history_lines)

	for i in range(grid_buttons.size()):
		var tier: int = GameState.grid[i]
		var btn: Button = grid_buttons[i]
		if tier == 0:
			btn.text = "Forage"
		elif tier == GameState.MAX_TIER:
			btn.text = "%s\n(tap to collect)" % GameState.tier_display_name(tier)
		else:
			btn.text = GameState.tier_display_name(tier)
		btn.modulate = Color(1, 1, 0.4) if i == selected_cell else Color(1, 1, 1)
		_apply_cell_style(btn, tier)

	for i in range(decor_buttons.size()):
		var def: Dictionary = GameState.DECOR_DEFS[i]
		var btn: Button = decor_buttons[i]
		var owned_count := decorations_owned_count(i)
		var unlocked: bool = GameState.village_rating() >= int(def["unlock_rating"])
		if not unlocked:
			btn.text = "%s — locked (need Village Rating %d)" % [def["name"], int(def["unlock_rating"])]
		else:
			btn.text = "%s (%d acorns) — owned x%d" % [def["name"], int(def["cost"]), owned_count]

	var discoveries: Array = GameState.discoveries_list()
	for i in range(discovery_labels.size()):
		var entry: Dictionary = discoveries[i]
		var lbl: Label = discovery_labels[i]
		lbl.text = "Tier %d: %s" % [entry["tier"], entry["name"]]
	if village_preview != null:
		village_preview.set_decoration_count(GameState.decorations_owned.size())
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
			claim.text = "Claimed" if mission["claimed"] else "Claim"
			claim.disabled = mission["claimed"] or mission["progress"] < mission["target"]
			claim.pressed.connect(_on_claim_mission.bind(mission["id"]))
			row.add_child(claim)
			missions_box.add_child(row)
	if collection_label != null:
		var discovered := 0
		for entry in GameState.discoveries_list():
			if entry["discovered"]:
				discovered += 1
		collection_label.text = "Collection: %d/%d tiers discovered. %s" % [discovered, GameState.MAX_TIER, "First session complete! Your hollow is ready for tomorrow." if GameState.session_completed() else "Keep merging to reveal the full chain."]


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
