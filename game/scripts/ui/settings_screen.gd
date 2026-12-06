class_name SettingsScreen
extends MenuScreen
## Settings hub: one button per section.

const PANEL_WIDTH := 980.0
const SECTIONS := [
	["GENERAL", "settings_general"],
	["AUDIO", "settings_audio"],
	["SCREEN READER", "reader"],
	["UPDATES", "settings_updates"],
	["PERMISSIONS", "settings_permissions"],
	["TIPS", "tips"],
	["ABOUT", "about"],
]


func _ready() -> void:
	var page := build_page("SETTINGS")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 22)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	panel.add_child(grid)
	for entry: Array in SECTIONS:
		var button := UiButton.create(entry[0], UiButton.Kind.SECONDARY, 96.0, 30)
		button.name = (entry[0] as String).capitalize().replace(" ", "")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(go.bind(entry[1]))
		grid.add_child(button)
	var github := AboutScreen.open_github_button()
	github.text = Loc.t("GITHUB")
	github.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(github)
