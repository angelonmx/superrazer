class_name UpdatesScreen
extends MenuScreen
## Updates: a switch for checking at startup and a manual check button. When a newer
## release exists on GitHub, a button offers to open the APK download.

const PANEL_WIDTH := 860.0

var _status: Label
var _updates: Updates


func _init() -> void:
	super()
	back_target = "settings"


func _ready() -> void:
	var page := build_page("UPDATES")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 22)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	var column := UiKit.vbox(14)
	panel.add_child(column)
	column.add_child(UiKit.label(Loc.t("Current version: %s") % Updates.CURRENT_VERSION, 26, UiKit.CREAM_DIM))
	var toggle := UiToggle.make_toggle("Check for updates at startup", Updates.autocheck_enabled())
	toggle.name = "Autocheck"
	toggle.toggled.connect(func(on: bool) -> void: Updates.set_autocheck(on))
	column.add_child(toggle)
	var check := UiButton.create("Check for updates now", UiButton.Kind.PRIMARY, UiKit.BUTTON_HEIGHT, 28)
	check.name = "CheckNow"
	check.pressed.connect(_check_now)
	column.add_child(check)
	_status = UiKit.label("", 24, UiKit.TEAL)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)


func _check_now() -> void:
	_status.text = Loc.t("Checking for updates...")
	if _updates != null:
		_updates.queue_free()
	_updates = Updates.new()
	add_child(_updates)
	_updates.checked.connect(_on_checked)
	_updates.check_now()


func _on_checked(info: Dictionary) -> void:
	if info.get("error", "") != "":
		_status.text = Loc.t("No compatible APK was found in this release.") if info.get("error", "") == "no apk" else Loc.t("Could not check. No connection, try again later.")
	elif info.get("has_update", false):
		_status.text = Loc.t("New version available: %s") % str(info["tag"])
		UpdateDialog.show_update(self, str(info["tag"]), int(info["size_bytes"]), str(info["changelog"]), str(info["url"]))
	else:
		_status.text = Loc.t("You have the latest version: %s") % Updates.CURRENT_VERSION
	if ScreenReader.enabled:
		ScreenReader.speak(_status.text)
