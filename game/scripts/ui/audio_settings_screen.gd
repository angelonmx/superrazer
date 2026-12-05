class_name AudioSettingsScreen
extends MenuScreen
## Audio settings: music and effects (on/off and volume) and 3D audio.

const PANEL_WIDTH := 880.0


func _init() -> void:
	super()
	back_target = "settings"


func _ready() -> void:
	var page := build_page("AUDIO")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 22)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	var column := UiKit.vbox(10)
	panel.add_child(column)
	column.add_child(_toggle("Music", GameState.music_on, GameState.set_music))
	column.add_child(_toggle("Sound effects", GameState.sfx_on, GameState.set_sfx))
	column.add_child(_slider("Music volume", ScreenReader.music_volume * 100.0, func(v: float) -> void: _volume("music_volume", v)))
	column.add_child(_slider("Effects volume", ScreenReader.sfx_volume * 100.0, func(v: float) -> void: _volume("sfx_volume", v)))
	var by_screen := UiButton.create("Music volume per screen", UiButton.Kind.SECONDARY, 88.0, 28)
	by_screen.name = "MusicVolumes"
	by_screen.pressed.connect(go.bind("music_volumes"))
	column.add_child(by_screen)
	column.add_child(_toggle("Spoken callouts while driving", ScreenReader.callouts, func(on: bool) -> void:
		ScreenReader.callouts = on
		ScreenReader.save_settings()))
	column.add_child(_toggle("3D audio", ScreenReader.spatial_audio, func(on: bool) -> void:
		ScreenReader.spatial_audio = on
		ScreenReader.save_settings()))


func _toggle(title: String, is_on: bool, setter: Callable) -> UiToggle:
	var toggle := UiToggle.make_toggle(title, is_on)
	toggle.name = "Toggle_" + title.replace(" ", "")
	toggle.toggled.connect(setter)
	return toggle


func _slider(title: String, current: float, setter: Callable) -> UiSlider:
	var slider := UiSlider.make(title, 0, 100, 10, current)
	slider.name = "Slider_" + title.replace(" ", "")
	slider.value_changed.connect(setter)
	return slider


func _volume(property: String, percent: float) -> void:
	ScreenReader.set(property, percent / 100.0)
	ScreenReader.save_settings()
	ScreenReader.apply_audio()
	Sfx.play_ui_click()
