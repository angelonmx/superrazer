class_name ReaderSettingsScreen
extends MenuScreen
## Screen reader settings. One class builds the category list ("root") and each category page
## ("general", "voice", "audio").

const PANEL_WIDTH := 880.0
const TITLES := {"root": "SCREEN READER", "general": "GENERAL", "voice": "VOICE", "audio": "AUDIO"}

var category := "root"
var _voice_button: UiButton
var _reader_toggle: UiToggle


func _init(category_id: String = "root") -> void:
	super()
	category = category_id
	back_target = "settings" if category == "root" else "reader"


func _ready() -> void:
	var page := build_page(TITLES.get(category, "SCREEN READER"))
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 22)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	var column := UiKit.vbox(12)
	panel.add_child(column)
	match category:
		"general":
			_build_general(column)
		"voice":
			_build_voice(column)
		"audio":
			_build_audio(column)
		_:
			_build_root(column)
	ScreenReader.changed.connect(_on_reader_changed)


func _build_root(column: VBoxContainer) -> void:
	for entry: Array in [["GENERAL", "reader_general"], ["VOICE", "reader_voice"], ["AUDIO", "reader_audio"]]:
		var button := UiButton.create(entry[0], UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 34)
		button.name = (entry[0] as String).capitalize()
		button.pressed.connect(go.bind(entry[1]))
		column.add_child(button)
	var note := UiKit.label("Three-finger triple tap turns the reader on or off outside of driving.", 22, UiKit.CREAM_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)


func _build_general(column: VBoxContainer) -> void:
	_reader_toggle = _toggle("Screen reader", ScreenReader.enabled, func(on: bool) -> void: ScreenReader.set_enabled(on))
	column.add_child(_reader_toggle)
	column.add_child(_toggle("Say control types", ScreenReader.speak_roles, func(on: bool) -> void: _set_flag("speak_roles", on)))
	column.add_child(_toggle("Say hints", ScreenReader.speak_hints, func(on: bool) -> void: _set_flag("speak_hints", on)))
	column.add_child(_toggle("Announce screens", ScreenReader.announce_screens, func(on: bool) -> void: _set_flag("announce_screens", on)))


func _build_voice(column: VBoxContainer) -> void:
	_voice_button = UiButton.create("Voice: %s" % ScreenReader.voice_name(), UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 30)
	_voice_button.name = "Voice"
	_voice_button.pressed.connect(_on_voice_pressed)
	column.add_child(_voice_button)
	column.add_child(_slider("Speech speed", 50, 300, 10, ScreenReader.rate * 100.0, func(v: float) -> void: _set_number("rate", v / 100.0)))
	column.add_child(_slider("Pitch", 50, 150, 10, ScreenReader.pitch * 100.0, func(v: float) -> void: _set_number("pitch", v / 100.0)))
	column.add_child(_slider("Voice volume", 10, 100, 10, ScreenReader.volume, func(v: float) -> void: _set_number("volume", int(v))))
	var test := UiButton.create("TEST VOICE", UiButton.Kind.PRIMARY, UiKit.BUTTON_HEIGHT, 30)
	test.name = "TestVoice"
	test.pressed.connect(func() -> void: ScreenReader.speak(ScreenReader.SAMPLE_TEXT))
	column.add_child(test)


func _build_audio(column: VBoxContainer) -> void:
	column.add_child(_toggle("3D audio", ScreenReader.spatial_audio, func(on: bool) -> void: _set_flag("spatial_audio", on)))
	column.add_child(_slider("Music volume", 0, 100, 10, ScreenReader.music_volume * 100.0, func(v: float) -> void: _set_number("music_volume", v / 100.0)))
	column.add_child(_slider("Effects volume", 0, 100, 10, ScreenReader.sfx_volume * 100.0, func(v: float) -> void: _set_number("sfx_volume", v / 100.0)))


func _toggle(title: String, is_on: bool, setter: Callable) -> UiToggle:
	var toggle := UiToggle.make_toggle(title, is_on)
	toggle.name = "Toggle_" + title.replace(" ", "")
	toggle.toggled.connect(setter)
	return toggle


func _slider(title: String, low: float, high: float, step: float, current: float, setter: Callable) -> UiSlider:
	var slider := UiSlider.make(title, low, high, step, current)
	slider.name = "Slider_" + title.replace(" ", "")
	slider.value_changed.connect(setter)
	return slider


func _set_flag(property: String, on: bool) -> void:
	ScreenReader.set(property, on)
	ScreenReader.save_settings()


func _set_number(property: String, value: Variant) -> void:
	ScreenReader.set(property, value)
	ScreenReader.save_settings()
	if property == "music_volume" or property == "sfx_volume":
		ScreenReader.apply_audio()


func _on_voice_pressed() -> void:
	ScreenReader.cycle_voice()
	_voice_button.text = "Voice: %s" % ScreenReader.voice_name()


func _on_reader_changed() -> void:
	if _reader_toggle != null and is_instance_valid(_reader_toggle):
		_reader_toggle.set_pressed_no_signal(ScreenReader.enabled)
		_reader_toggle.queue_redraw()
