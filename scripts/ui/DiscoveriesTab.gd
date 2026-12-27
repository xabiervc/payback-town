class_name DiscoveriesTab
extends Control
## Discoveries tab UI: album of merge tiers with discovery state.
## Built once via build(); refresh() updates card states on each UI pass.

var discovery_progress_label: Label
var discovery_cards: Array = []

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

func build() -> Control:
	var container := VBoxContainer.new()

	var hint := Label.new()
	hint.text = _t("discoveries.hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	container.add_child(hint)

	discovery_progress_label = Label.new()
	container.add_child(discovery_progress_label)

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
		discovery_cards.append({
			"card": card,
			"icon": icon_lbl,
			"title": title_lbl,
			"desc": desc_lbl
		})

	return container

func refresh() -> void:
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
