class_name RivalsTab
extends Control
## Rivals tab UI: rival targets, steal button, leaderboard, history, sync.
## Built once via build(); refresh() updates rival data on each UI pass.

var rival_label: Label
var season_label: Label
var leaderboard_label: Label
var history_label: Label
var incoming_label: Label
var steal_btn: Button
var rival_target_buttons: Array = []
var selected_rival_index: int = 0

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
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
	collect_btn.text = _t("collect.prank")
	collect_btn.pressed.connect(_on_collect_payback)
	container.add_child(collect_btn)

	var sync_btn := Button.new()
	sync_btn.text = _t("sync.village")
	sync_btn.pressed.connect(_on_sync_pressed)
	container.add_child(sync_btn)

	return container

func refresh() -> void:
	rival_label.text = _t("rival.label") % [GameState.rival_name, GameState.rival_rating, GameState.feud_score, GameState.times_i_got_hit]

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

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)

func _on_select_rival_target(idx: int) -> void:
	selected_rival_index = idx
	if idx >= 0 and idx < GameState.rivals_data.size():
		var rival: Dictionary = GameState.rivals_data[idx]
		GameState.rival_name = rival["name"]
		GameState.rival_rating = int(rival["rating"])

func _on_payback_pressed() -> void:
	var result: Dictionary = GameState.try_daily_payback(selected_rival_index)
	if result["success"]:
		SfxManager.play_payback()
		if result.get("got_hit", false):
			SfxManager.play_prank()
	_show_toast(result["message"])

func _on_collect_payback() -> void:
	if GameState.collect_incoming_payback():
		SfxManager.play_reward()
		_show_toast(GameState.last_action_message)
	else:
		_show_toast("No new prank notices right now.")

func _on_sync_pressed() -> void:
	GameState.sync_to_backend()
	_show_toast(_t("toast.sync"))
