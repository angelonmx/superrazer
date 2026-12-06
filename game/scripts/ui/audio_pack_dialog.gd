class_name AudioPackDialog
extends Control
## Startup prompt when sound files are missing: explains in Spanish and downloads the pack
## with an accessible progress bar. The game keeps working with synthesized sounds meanwhile.

const PANEL_SIZE := Vector2(920.0, 480.0)

var _service: AudioPack
var _status: Label
var _progress: ProgressBar
var _primary: UiButton
var _later: UiButton
var _last_spoken_percent := -1


static func show_if_needed(parent: Node) -> AudioPackDialog:
	if AudioPack.missing().is_empty():
		return null
	var dialog := AudioPackDialog.new()
	parent.add_child(dialog)
	dialog._build()
	return dialog


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 24)
	panel.custom_minimum_size = PANEL_SIZE
	center.add_child(panel)
	var column := UiKit.vbox(14)
	panel.add_child(column)
	column.add_child(UiKit.label(Loc.t("Missing sounds"), 40, UiKit.CREAM, true))
	var why := UiKit.label(Loc.t("You are missing the sounds. Download them, because otherwise the game will not work correctly."), 26, UiKit.CREAM_DIM)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(why)
	_status = UiKit.label("", 23, UiKit.CREAM_DIM)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)
	_progress = ProgressBar.new()
	_progress.min_value = 0.0
	_progress.max_value = 100.0
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0.0, 20.0)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.visible = false
	column.add_child(_progress)
	var row := UiKit.hbox(14)
	_later = UiButton.create("Later", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 28)
	_later.name = "Later"
	_later.pressed.connect(queue_free)
	row.add_child(_later)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	_primary = UiButton.create("Download sounds", UiButton.Kind.PRIMARY, UiKit.BUTTON_HEIGHT, 28)
	_primary.name = "Download"
	_primary.pressed.connect(_start)
	row.add_child(_primary)
	column.add_child(row)
	if ScreenReader.enabled:
		ScreenReader.speak(Loc.t("Missing sounds") + ". " + why.text)


func _start() -> void:
	_service = AudioPack.new()
	add_child(_service)
	_service.download_progress.connect(_on_progress)
	_service.download_finished.connect(_on_finished)
	_primary.disabled = true
	_progress.visible = true
	_progress.value = 0.0
	_status.text = Loc.t("Downloading sounds...")
	if ScreenReader.enabled:
		ScreenReader.speak(_status.text)
	_service.download_pack()


func _on_progress(downloaded: int, total: int) -> void:
	var ratio := clampf(float(downloaded) / float(total), 0.0, 1.0) if total > 0 else 0.0
	_progress.value = ratio * 100.0
	var percent := roundi(ratio * 100.0)
	_status.text = Loc.t("Downloading update: %.0f%%") % float(percent)
	if ScreenReader.enabled and percent >= _last_spoken_percent + 25:
		_last_spoken_percent = percent
		ScreenReader.speak(_status.text)


func _on_finished(result: Dictionary) -> void:
	if is_instance_valid(_service):
		_service.queue_free()
	_service = null
	if result.get("ok", false):
		_status.text = Loc.t("Sounds ready. Enjoy them.")
		_progress.value = 100.0
		_primary.visible = false
		_later.text = Loc.t("Close")
		if ScreenReader.enabled:
			ScreenReader.speak(_status.text)
		return
	_primary.disabled = false
	_status.text = Loc.t("The sounds could not be downloaded. Check your connection and try again.")
	if ScreenReader.enabled:
		ScreenReader.speak(_status.text)
