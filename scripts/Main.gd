extends Control
## Payback Town — Main UI and Game Loop.
## Orchestrates per-tab UI scripts (VillageTab, RivalsTab, DiscoveriesTab,
## ProgressTab, SeasonalTab, PrestigeTab, AchievementsTab, PetsTab, SettingsTab)
## and cross-cutting concerns (toast, header bar, daily login, tutorial).

const CRITTER_AVATAR := preload("res://scripts/CritterAvatar.gd")
const VILLAGE_PREVIEW := preload("res://scripts/VillagePreview.gd")
const VILLAGE_TAB := preload("res://scripts/ui/VillageTab.gd")
const RIVALS_TAB := preload("res://scripts/ui/RivalsTab.gd")
const DISCOVERIES_TAB := preload("res://scripts/ui/DiscoveriesTab.gd")
const PROGRESS_TAB := preload("res://scripts/ui/ProgressTab.gd")
const SEASONAL_TAB := preload("res://scripts/ui/SeasonalTab.gd")
const PRESTIGE_TAB := preload("res://scripts/ui/PrestigeTab.gd")
const ACHIEVEMENTS_TAB := preload("res://scripts/ui/AchievementsTab.gd")
const PETS_TAB := preload("res://scripts/ui/PetsTab.gd")
const SETTINGS_TAB := preload("res://scripts/ui/SettingsTab.gd")

var header_label: Label
var coins_label: Label
var streak_label: Label
var backend_label: Label
var toast_label: Label
var tutorial_panel: PanelContainer

var village_tab: Node
var rivals_tab: Node
var discoveries_tab: Node
var progress_tab: Node
var seasonal_tab: Node
var prestige_tab: Node
var achievements_tab: Node
var pets_tab: Node
var settings_tab: Node

func _t(key: String, args: Array = []) -> String:
	return I18n.t(key, args)

## Public: tabs call this to show a toast message.
func show_toast(msg: String) -> void:
	toast_label.text = msg

## Public: tabs call this to get the shared theme.
func get_game_theme() -> Theme:
	return _build_game_theme()

func _ready() -> void:
	# Headless smoke test mode: godot --headless --path . --quit --run-smoke-test
	if OS.get_cmdline_args().has("--run-smoke-test"):
		var test := preload("res://tests/DemoFlowTest.gd").new()
		add_child(test)
		return

	# Headless unit tests: godot --headless --path . --quit --run-unit-tests
	if OS.get_cmdline_args().has("--run-unit-tests"):
		var unit_test := preload("res://tests/unit/gamestate_unit.gd").new()
		add_child(unit_test)
		return

	# Headless i18n audit mode: godot --headless --path . --quit --run-i18n-audit
	if OS.get_cmdline_args().has("--run-i18n-audit"):
		var audit := preload("res://tests/i18n_audit.gd").new()
		add_child(audit)
		return

	# Headless schema validation mode: godot --headless --path . --quit --run-schema-test
	if OS.get_cmdline_args().has("--run-schema-test"):
		var test := preload("res://tests/schema_test.gd").new()
		add_child(test)
		return

	# Headless test runner: godot --headless --path . --quit --run-all-tests
	if OS.get_cmdline_args().has("--run-all-tests"):
		var runner := preload("res://tests/run_all.gd").new()
		add_child(runner)
		return

	# Headless economy simulation: godot --headless --path . --quit --run-economy-sim
	if OS.get_cmdline_args().has("--run-economy-sim"):
		var sim: Node = preload("res://tests/sim/economy_sim.gd").new()
		add_child(sim)
		return

	# Headless fuzz test: godot --headless --path . --quit --run-fuzz-test [seed]
	if OS.get_cmdline_args().has("--run-fuzz-test"):
		var fuzz: Node = preload("res://tests/fuzz/fuzz_test.gd").new()
		add_child(fuzz)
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

	village_tab = _scroll_tab(VILLAGE_TAB.new().build(), _t("tab.my_hollow"))
	tabs.add_child(village_tab)

	rivals_tab = _scroll_tab(RIVALS_TAB.new().build(), _t("tab.rivals"))
	tabs.add_child(rivals_tab)

	discoveries_tab = _scroll_tab(DISCOVERIES_TAB.new().build(), _t("tab.discoveries"))
	tabs.add_child(discoveries_tab)

	progress_tab = _scroll_tab(PROGRESS_TAB.new().build(), _t("tab.progress"))
	tabs.add_child(progress_tab)

	seasonal_tab = _scroll_tab(SEASONAL_TAB.new().build(), _t("tab.seasonal"))
	tabs.add_child(seasonal_tab)

	prestige_tab = _scroll_tab(PRESTIGE_TAB.new().build(), _t("tab.prestige"))
	tabs.add_child(prestige_tab)

	achievements_tab = _scroll_tab(ACHIEVEMENTS_TAB.new().build(), _t("tab.achievements"))
	tabs.add_child(achievements_tab)

	pets_tab = _scroll_tab(PETS_TAB.new().build(), _t("pets.title"))
	tabs.add_child(pets_tab)

	settings_tab = _scroll_tab(SETTINGS_TAB.new().build(), _t("settings.title"))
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


func _check_daily_login_bonus() -> void:
	## Check if this is a new day login and show daily bonus animation
	var today := GameState.today_string()
	if GameState.last_login_date != today and GameState.last_login_date != "":
		# Daily login handled by GameState._check_daily_login() on _ready
		pass


func _build_tutorial_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme = _build_game_theme()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)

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
	dismiss.pressed.connect(func():
		GameState.complete_tutorial()
		tutorial_panel.visible = false
		_show_toast("Your hollow is ready. Start with the empty tiles.")
	)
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


func _refresh_all() -> void:
	header_label.text = GameState.player_village_name
	coins_label.text = _t("acorns") % GameState.coins
	backend_label.text = _t("backend") % GameState.backend_status
	if tutorial_panel != null:
		tutorial_panel.visible = not GameState.tutorial_completed

	# Refresh each tab
	if village_tab != null and village_tab.has_method("refresh"):
		village_tab.refresh()
	if rivals_tab != null and rivals_tab.has_method("refresh"):
		rivals_tab.refresh()
	if discoveries_tab != null and discoveries_tab.has_method("refresh"):
		discoveries_tab.refresh()
	if progress_tab != null and progress_tab.has_method("refresh"):
		progress_tab.refresh()
	if seasonal_tab != null and seasonal_tab.has_method("refresh"):
		seasonal_tab.refresh()
	if prestige_tab != null and prestige_tab.has_method("refresh"):
		prestige_tab.refresh()
	if achievements_tab != null and achievements_tab.has_method("refresh"):
		achievements_tab.refresh()
	if pets_tab != null and pets_tab.has_method("refresh"):
		pets_tab.refresh()
	if settings_tab != null and settings_tab.has_method("refresh"):
		settings_tab.refresh()


func _show_toast(msg: String) -> void:
	toast_label.text = msg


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
