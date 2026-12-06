class_name GeneralSettingsScreen
extends MenuScreen
## General settings: language and a two-step reset of all progress.

const PANEL_WIDTH := 820.0
const ERASED_MESSAGE := "Progress erased. You are back to the start."

var _reset_box: VBoxContainer
var _status: Label


func _init() -> void:
	super()
	back_target = "settings"


func _ready() -> void:
	var page := build_page("GENERAL")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 22)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	var column := UiKit.vbox(14)
	panel.add_child(column)
	column.add_child(_build_language())
	column.add_child(_build_divider())
	column.add_child(_backup_button("Export backup (settings and progress)", _export_backup))
	column.add_child(_backup_button("Import backup (restore from a file)", _import_backup))
	column.add_child(_build_divider())
	_reset_box = UiKit.vbox(10)
	column.add_child(_reset_box)
	_status = UiKit.label("", 22, UiKit.TEAL)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.visible = false
	column.add_child(_status)
	_show_reset(false)


func _backup_button(caption: String, action: Callable) -> UiButton:
	var button := UiButton.create("", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 28)
	button.text = Loc.t(caption)
	button.name = "Backup_" + str(action.get_method())
	button.pressed.connect(action)
	return button


func _tell(text: String) -> void:
	_status.text = Loc.t(text)
	_status.visible = true
	ScreenReader.speak(text)


func _dialogs_available() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


func _export_backup() -> void:
	if _dialogs_available():
		DisplayServer.file_dialog_show(Loc.t("Save backup"), "", Backup.FILE_NAME, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.srpbk"]), _on_export_chosen)
		return
	# No system dialog: save into the Documents folder (and keep a private copy too).
	var path := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join(Backup.FILE_NAME)
	Backup.write_to("user://" + Backup.FILE_NAME)
	_tell("Backup saved." if Backup.write_to(path) else "Could not save the backup.")


func _on_export_chosen(status: bool, paths: PackedStringArray, _filter: int) -> void:
	if not status or paths.is_empty():
		_tell("Backup cancelled.")
		return
	_tell("Backup saved." if Backup.write_to(paths[0]) else "Could not save the backup.")


func _import_backup() -> void:
	if _dialogs_available():
		DisplayServer.file_dialog_show(Loc.t("Choose a backup"), "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.srpbk"]), _on_import_chosen)
		return
	var path := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join(Backup.FILE_NAME)
	_finish_import(path)


func _on_import_chosen(status: bool, paths: PackedStringArray, _filter: int) -> void:
	if not status or paths.is_empty():
		_tell("Restore cancelled.")
		return
	_finish_import(paths[0])


func _finish_import(path: String) -> void:
	var data := Backup.read_from(path)
	if data.is_empty() or not Backup.restore(data):
		_tell("That file is not a valid backup, or it has been changed. Nothing was restored.")
		return
	ScreenReader.speak(Loc.t("Backup restored."))
	go("settings_general")


func _build_language() -> UiButton:
	var button := UiButton.create("", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 32)
	button.text = Loc.t("Language: %s") % Loc.language_name()
	button.name = "Language"
	button.pressed.connect(_on_language_pressed)
	return button


func _on_language_pressed() -> void:
	Loc.set_language(Loc.next_language())
	go("settings_general")


func _build_divider() -> Control:
	var line := ColorRect.new()
	line.color = Color(1.0, 1.0, 1.0, 0.12)
	line.custom_minimum_size = Vector2(0.0, 2.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## Swaps the reset area between its idle button and the confirm step.
func _show_reset(confirming: bool) -> void:
	for child in _reset_box.get_children():
		_reset_box.remove_child(child)
		child.queue_free()
	if confirming:
		_build_confirm()
	else:
		_build_idle()


func _build_idle() -> void:
	var caption := UiKit.label("Erase coins, vehicles, stages, upgrades and best distances.", 22, UiKit.CREAM_DIM)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reset_box.add_child(caption)
	var reset := UiButton.create("RESET PROGRESS", UiButton.Kind.DANGER, UiKit.BUTTON_HEIGHT, 32)
	reset.name = "Reset"
	reset.pressed.connect(_on_reset_pressed)
	_reset_box.add_child(reset)


func _build_confirm() -> void:
	var ask := UiKit.label("Erase everything? This cannot be undone.", 28, UiKit.CREAM)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reset_box.add_child(ask)
	var row := UiKit.hbox(14)
	var cancel := UiButton.create("CANCEL", UiButton.Kind.GHOST, UiKit.BUTTON_HEIGHT, 32)
	cancel.name = "CancelReset"
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(_show_reset.bind(false))
	row.add_child(cancel)
	var confirm := UiButton.create("YES, ERASE", UiButton.Kind.DANGER, UiKit.BUTTON_HEIGHT, 32)
	confirm.name = "ConfirmReset"
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.pressed.connect(_on_confirm_pressed)
	row.add_child(confirm)
	_reset_box.add_child(row)


func _on_reset_pressed() -> void:
	_status.visible = false
	_show_reset(true)


func _on_confirm_pressed() -> void:
	GameState.reset_progress()
	_show_reset(false)
	_status.text = Loc.t(ERASED_MESSAGE)
	_status.visible = true
