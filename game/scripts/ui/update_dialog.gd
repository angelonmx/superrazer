class_name UpdateDialog
extends Control
## Update dialog with an in-app APK download and Android's user-confirmed installer flow.

enum Phase { READY, PERMISSION, DOWNLOADING, INSTALL, STARTED, ERROR }

const PANEL_SIZE := Vector2(980.0, 600.0)

var _url := ""
var _size_bytes := 0
var _phase := Phase.READY
var _install_after_permission := false
var _retryable_error := false
var _service: Updates
var _status: Label
var _progress: ProgressBar
var _primary: UiButton
var _cancel: UiButton
var _last_spoken_percent := -1


static func show_update(parent: Node, tag: String, size_bytes: int, changelog: String, url: String) -> UpdateDialog:
	var dialog := UpdateDialog.new()
	dialog._url = url
	dialog._size_bytes = size_bytes
	parent.add_child(dialog)
	dialog._build(tag, size_bytes, changelog)
	return dialog


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _build(tag: String, size_bytes: int, changelog: String) -> void:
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
	var column := UiKit.vbox(12)
	panel.add_child(column)
	var title := UiKit.label(Loc.t("Update available"), 44, UiKit.CREAM, true)
	column.add_child(title)
	var info := Loc.t("Version %s") % tag
	if size_bytes > 0:
		info += "  -  " + Loc.t("Size: %.1f MB") % (float(size_bytes) / 1048576.0)
	column.add_child(UiKit.label(info, 28, UiKit.CREAM_DIM))
	if changelog.strip_edges() != "":
		column.add_child(UiKit.label(Loc.t("Changelog"), 26, UiKit.TEAL))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0.0, 155.0)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var body := UiKit.label(changelog.strip_edges(), 24, UiKit.CREAM_DIM)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		scroll.add_child(body)
		column.add_child(scroll)
	else:
		column.add_child(UiKit.spacer())
	_status = UiKit.label("", 23, UiKit.CREAM_DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.visible = false
	column.add_child(_status)
	_progress = ProgressBar.new()
	_progress.min_value = 0.0
	_progress.max_value = 100.0
	_progress.value = 0.0
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0.0, 20.0)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress.visible = false
	column.add_child(_progress)
	var row := UiKit.hbox(14)
	_cancel = UiButton.create("Later", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 28)
	_cancel.name = "Later"
	_cancel.pressed.connect(_dismiss)
	row.add_child(_cancel)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	_primary = UiButton.create("Update", UiButton.Kind.PRIMARY, UiKit.BUTTON_HEIGHT, 28)
	_primary.name = "Update"
	_primary.pressed.connect(_on_primary_pressed)
	row.add_child(_primary)
	column.add_child(row)
	if ScreenReader.enabled:
		ScreenReader.speak(Loc.t("Update available") + ". " + info)


func _on_primary_pressed() -> void:
	match _phase:
		Phase.READY:
			_begin_download()
		Phase.ERROR:
			if _retryable_error:
				_begin_download()
			else:
				_dismiss()
		Phase.PERMISSION:
			if Updates.can_install_packages():
				if _install_after_permission:
					_open_installer()
				else:
					_begin_download()
			else:
				if not Updates.open_install_settings():
					_show_error(Loc.t("Could not open Android install settings."), false)
				else:
					_set_status(Loc.t("Allow installations from Super Razer in Android settings. After enabling it, tap Open install settings again."))
		Phase.INSTALL:
			_open_installer()
		Phase.STARTED:
			queue_free()
		Phase.DOWNLOADING:
			pass


func _begin_download() -> void:
	if OS.get_name() != "Android":
		_show_error(Loc.t("In-app APK installation is available on Android only."), false)
		return
	if not Updates.android_installer_available():
		_show_error(Loc.t("Android updater is not available in this build."), false)
		return
	if not Updates.can_install_packages():
		_install_after_permission = false
		_phase = Phase.PERMISSION
		_primary.text = Loc.t("Open install settings")
		_set_status(Loc.t("Android requires permission to install apps from Super Razer. No storage permission is needed."))
		if ScreenReader.enabled:
			ScreenReader.speak(_status.text)
		return
	if not Updates.is_allowed_apk_url(_url):
		_show_error(Loc.t("No compatible APK is available for this release."), false)
		return
	_service = Updates.new()
	add_child(_service)
	_service.download_progress.connect(_on_download_progress)
	_service.download_finished.connect(_on_download_finished)
	_phase = Phase.DOWNLOADING
	_primary.disabled = true
	_cancel.text = Loc.t("Cancel")
	_status.visible = true
	_status.text = Loc.t("Downloading update...")
	_progress.visible = true
	_progress.value = 0.0
	if ScreenReader.enabled:
		ScreenReader.speak(_status.text)
	_service.download_apk(_url, _size_bytes)


func _on_download_progress(downloaded: int, total: int) -> void:
	if _phase != Phase.DOWNLOADING:
		return
	var ratio := clampf(float(downloaded) / float(total), 0.0, 1.0) if total > 0 else 0.0
	_progress.value = ratio * 100.0
	var percent := roundi(ratio * 100.0)
	_status.text = Loc.t("Downloading update: %.0f%%") % float(percent)
	if ScreenReader.enabled and percent >= _last_spoken_percent + 25:
		_last_spoken_percent = percent
		ScreenReader.speak(_status.text)


func _on_download_finished(result: Dictionary) -> void:
	if is_instance_valid(_service):
		_service.queue_free()
	_service = null
	if result.get("error", "") == "cancelled":
		return
	if not result.get("ok", false):
		var error := str(result.get("error", "no connection"))
		var message := Loc.t("Update download failed. Check your connection and try again.")
		if error in ["invalid apk", "size mismatch"]:
			message = Loc.t("The downloaded APK is invalid or incomplete. Try downloading again.")
		elif error == "file too large":
			message = Loc.t("The APK is larger than the allowed download limit.")
		_show_error(message, error not in ["file too large", "invalid url"])
		return
	_phase = Phase.INSTALL
	_primary.disabled = false
	_primary.text = Loc.t("Install update")
	_cancel.text = Loc.t("Later")
	_progress.value = 100.0
	_set_status(Loc.t("Download complete. Tap Install to open Android's installer."))
	if ScreenReader.enabled:
		ScreenReader.speak(_status.text)


func _open_installer() -> void:
	var result := Updates.install_downloaded_apk()
	match result:
		"install_started":
			_phase = Phase.STARTED
			_primary.disabled = false
			_primary.text = Loc.t("Done")
			_cancel.visible = false
			_progress.value = 100.0
			_set_status(Loc.t("Android installer opened. Review and confirm the installation there."))
			if ScreenReader.enabled:
				ScreenReader.speak(_status.text)
		"permission_required":
			_install_after_permission = true
			_phase = Phase.PERMISSION
			_primary.disabled = false
			_primary.text = Loc.t("Open install settings")
			_set_status(Loc.t("Allow installations from Super Razer in Android settings. After enabling it, tap Open install settings again."))
		"package_mismatch":
			_show_error(Loc.t("This APK is for a different app and cannot update Super Razer."), false)
		"signature_mismatch":
			_show_error(Loc.t("This APK was signed with a different key and Android will not allow it to update this installation."), false)
		"invalid_apk":
			_show_error(Loc.t("The downloaded APK is invalid or incomplete. Try downloading again."), true)
		"unsupported":
			_show_error(Loc.t("Android updater is not available in this build."), false)
		_:
			_show_error(Loc.t("Could not open Android's package installer."), false)


func _set_status(text: String) -> void:
	_status.text = text
	_status.visible = true


func _show_error(text: String, retryable: bool) -> void:
	_phase = Phase.ERROR
	_retryable_error = retryable
	_primary.disabled = false
	_primary.text = Loc.t("Try again") if retryable else Loc.t("Close")
	_set_status(text)
	if ScreenReader.enabled:
		ScreenReader.speak(text)


func _dismiss() -> void:
	if _phase == Phase.DOWNLOADING and _service != null:
		_service.cancel_download()
	queue_free()
