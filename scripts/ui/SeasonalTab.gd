class_name SeasonalTab
extends Control
## Seasonal Events tab UI: active event info, claim button, offline preview.
## Built once via build(); refresh() updates event state on each UI pass.

var seasonal_event_box: VBoxContainer
var seasonal_event_label: Label
var seasonal_event_claim_btn: Button
var offline_label: Label

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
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
	offline_label = Label.new()
	offline_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	offline_vbox.add_child(offline_label)
	offline_box.add_child(offline_vbox)
	container.add_child(offline_box)

	return container

func refresh() -> void:
	if seasonal_event_box == null:
		return
	var event: Dictionary = GameState.get_current_seasonal_event()
	if event.is_empty():
		seasonal_event_label.text = _t("no.seasonal")
		seasonal_event_claim_btn.visible = false
	else:
		seasonal_event_label.text = _t("seasonal.info") % [
			event["name"], event["icon"], event["description"],
			event["days_left"], event["bonus_forage"], event["bonus_merge"]
		]
		seasonal_event_claim_btn.visible = not event["claimed"]
		seasonal_event_claim_btn.disabled = event["claimed"]
		seasonal_event_claim_btn.text = _t("claim.seasonal") if not event["claimed"] else _t("claimed")

	# Offline progression preview
	if offline_label != null:
		var preview: Dictionary = GameState.get_offline_reward_preview()
		if preview["hours"] > 0.1:
			offline_label.text = "You were away for %.1f hours. Estimated welcome-back bonus: %d acorns (based on Village Rating %d × prestige multiplier %.2fx)." % [
				preview["hours"], preview["coins"], GameState.village_rating(), GameState.get_prestige_multiplier()
			]
		else:
			offline_label.text = "Play daily to accumulate offline bonuses! Your hollow generates acorns while you're away."

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)

func _on_claim_seasonal_reward() -> void:
	if GameState.claim_seasonal_event_reward():
		SfxManager.play_fanfare()
		_show_toast(GameState.last_action_message)
	else:
		_show_toast(_t("toast.seasonal_none"))
