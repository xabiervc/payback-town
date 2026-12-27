class_name ProgressTab
extends Control
## Progress tab UI: missions list and collection label.
## Built once via build(); refresh() rebuilds mission rows on each UI pass.

var missions_box: VBoxContainer
var collection_label: Label

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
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

func refresh() -> void:
	if missions_box == null:
		return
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

		# Double reward via rewarded ad (player-initiated, Phase 3.2)
		var dbl_btn := Button.new()
		dbl_btn.text = "2x"
		dbl_btn.set_tooltip_text("Watch ad for double reward")
		dbl_btn.disabled = mission["claimed"] or mission["progress"] < mission["target"]
		dbl_btn.pressed.connect(_on_double_mission_reward.bind(mission["id"], mission["reward"]))
		row.add_child(dbl_btn)
		missions_box.add_child(row)

	if collection_label != null:
		var discoveries: Array = GameState.discoveries_list()
		var total_disc := 0
		for entry in discoveries:
			if entry["discovered"]:
				total_disc += 1
		collection_label.text = _t("collection") % [
			total_disc, GameState.MAX_TIER,
			"First session complete! Your hollow is ready for tomorrow." if GameState.session_completed() else "Keep merging to reveal the full chain."
		]

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)

func _on_claim_mission(mission_id: String) -> void:
	if GameState.claim_mission(mission_id):
		SfxManager.play_fanfare()
		_show_toast(GameState.last_action_message)
	else:
		_show_toast(_t("mission.finish"))

## Double mission reward via rewarded ad (Phase 3.2).
## Player-initiated: watches ad, then mission reward is doubled.
func _on_double_mission_reward(mission_id: String, reward: int) -> void:
	AdsManager.show_rewarded(func(granted: bool):
		if granted:
			GameState.coins += reward
			GameState.last_action_message = "Double reward! +%d acorns (ad bonus)." % reward
			GameState._save_game()
			_show_toast(GameState.last_action_message)
		else:
			_show_toast(_t("toast.energy_denied"))
	)
