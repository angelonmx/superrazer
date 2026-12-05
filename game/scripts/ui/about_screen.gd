class_name AboutScreen
extends MenuScreen
## About: who made the game, the license, and a button that opens the project page.

const GITHUB_URL := "https://github.com/angelonmx/superrazer"
const PANEL_WIDTH := 880.0


func _init() -> void:
	super()
	back_target = "settings"


func _ready() -> void:
	var page := build_page("ABOUT")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 24)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	var column := UiKit.vbox(14)
	panel.add_child(column)
	column.add_child(UiKit.label("Super Razer", 56, UiKit.CREAM, true))
	column.add_child(UiKit.label("Created by Angelonmx.", 34, UiKit.TEAL))
	var text := UiKit.label("A redesign of the open-source game Hill Game, built with the Godot engine and made to be played with a built-in screen reader. Free software under the GNU GPL v3.", 24, UiKit.CREAM_DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	column.add_child(open_github_button())


static func open_github_button() -> UiButton:
	var button := UiButton.create("OPEN GITHUB PAGE", UiButton.Kind.PRIMARY, UiKit.BUTTON_HEIGHT, 30)
	button.name = "Github"
	button.pressed.connect(func() -> void: OS.shell_open(GITHUB_URL))
	return button
