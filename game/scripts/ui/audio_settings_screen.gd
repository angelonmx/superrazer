class_name AudioSettingsScreen
extends MenuScreen
## Audio settings: music and effects (on/off and volume), 3D audio and the HQ sound pack.

const PANEL_WIDTH := 880.0

var _hq_service: AudioPack
var _hq_status: Label
var _hq_progress: ProgressBar
var _hq_download: UiButton
var _hq_remove: UiButton
var _hq_toggle: UiToggle
var _last_spoken_percent := -1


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
	column.add_child(_hq_section())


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


## High quality pack: real engine recordings, downloaded on demand. Optional; the bundled
## sounds keep working without it.
func _hq_section() -> Control:
	var box := UiKit.vbox(8)
	box.add_child(UiKit.label(Loc.t("High quality sound pack"), 30, UiKit.CREAM, true))
	_hq_status = UiKit.label("", 24, UiKit.CREAM_DIM)
	_hq_status.name = "HqStatus"
	_hq_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_hq_status)
	_hq_progress = ProgressBar.new()
	_hq_progress.min_value = 0.0
	_hq_progress.max_value = 100.0
	_hq_progress.show_percentage = false
	_hq_progress.custom_minimum_size = Vector2(0.0, 20.0)
	_hq_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hq_progress.visible = false
	box.add_child(_hq_progress)
	var row := UiKit.hbox(10)
	_hq_remove = UiButton.create("Delete", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 26)
	_hq_remove.name = "HqRemove"
	_hq_remove.pressed.connect(_on_hq_remove)
	row.add_child(_hq_remove)
	_hq_download = UiButton.create("Download", UiButton.Kind.PRIMARY, UiKit.BUTTON_HEIGHT, 26)
	_hq_download.name = "HqDownload"
	_hq_download.pressed.connect(_on_hq_download)
	row.add_child(_hq_download)
	box.add_child(row)
	_hq_toggle = _toggle("Use high quality sounds", GameState.use_hq_audio(), func(on: bool) -> void:
		GameState.set_hq_audio(on))
	box.add_child(_hq_toggle)
	_refresh_hq()
	return box


func _refresh_hq() -> void:
	var downloaded := AudioPack.hq_downloaded()
	_hq_download.visible = not downloaded
	_hq_remove.visible = downloaded
	_hq_toggle.visible = downloaded
	_hq_progress.visible = false
	if downloaded:
		var bytes := 0
		for rel in AudioPack.hq_manifest_files():
			var path := AudioPack.HQ_DIR.path_join(rel)
			if FileAccess.file_exists(path):
				bytes += FileAccess.get_file_as_bytes(path).size()
		var mb := int(round(bytes / 1048576.0))
		_hq_status.text = Loc.t("Downloaded. It takes up about %d MB.") % mb
	else:
		_hq_status.text = Loc.t("Not downloaded. These are real engine recordings; the game works the same without them.")


func _on_hq_download() -> void:
	_hq_service = AudioPack.new()
	add_child(_hq_service)
	_hq_service.download_progress.connect(_on_hq_progress)
	_hq_service.download_finished.connect(_on_hq_finished)
	_hq_download.disabled = true
	_hq_progress.visible = true
	_last_spoken_percent = -1
	_hq_status.text = Loc.t("Downloading the high quality sounds. It is a large file, it can take a while.")
	if ScreenReader.enabled:
		ScreenReader.speak(_hq_status.text)
	_hq_service.download_hq()


func _on_hq_progress(done: int, total: int) -> void:
	if total <= 0:
		return
	var percent := int(done * 100.0 / total)
	_hq_progress.value = percent
	if percent != _last_spoken_percent and percent % 25 == 0:
		_last_spoken_percent = percent
		_hq_status.text = Loc.t("%d percent") % percent
		if ScreenReader.enabled:
			ScreenReader.speak(_hq_status.text)


func _on_hq_finished(result: Dictionary) -> void:
	if _hq_service != null:
		_hq_service.queue_free()
		_hq_service = null
	_hq_download.disabled = false
	if result.get("ok", false):
		_refresh_hq()
		if ScreenReader.enabled:
			ScreenReader.speak(Loc.t("High quality sounds ready"))
	else:
		_refresh_hq()
		_hq_status.text = Loc.t("The download did not finish. Check your connection and try again.")
		if ScreenReader.enabled:
			ScreenReader.speak(_hq_status.text)


func _on_hq_remove() -> void:
	AudioPack.remove_hq()
	_refresh_hq()
	if ScreenReader.enabled:
		ScreenReader.speak(Loc.t("High quality sounds deleted"))
