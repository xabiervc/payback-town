class_name AchievementsTab
extends Control
## Achievements tab UI: list of achievements with progress.
## Built once via build(); refresh() rebuilds achievement rows on each UI pass.

var achievements_box: VBoxContainer
var achievements_progress_label: Label

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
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

func refresh() -> void:
	if achievements_box == null:
		return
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
		achievements_progress_label.text = "Achievements: %d / %d unlocked (%d%%)" % [
			unlocked_count, achievements.size(), int((float(unlocked_count) / float(achievements.size())) * 100.0)
		]

func _show_toast(msg: String) -> void:
	var main := get_node_or_null("/root/Main")
	if main != null and main.has_method("show_toast"):
		main.show_toast(msg)
