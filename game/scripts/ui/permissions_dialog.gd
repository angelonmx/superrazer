class_name PermissionsDialog
extends Control
## Startup prompt for the permissions the game needs: notifications and installing updates.
## Spanish and reader-accessible; reappears on each start until both are granted.

const PANEL_SIZE := Vector2(920.0, 520.0)


static func show_if_needed(parent: Node) -> PermissionsDialog:
	if AppPermissions.all_granted():
		return null
	var dialog := PermissionsDialog.new()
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
	column.add_child(UiKit.label(Loc.t("Permissions needed"), 40, UiKit.CREAM, true))
	column.add_child(UiKit.label(Loc.t("Super Razer needs two permissions to keep you up to date: notifications, and installing updates it downloads itself."), 26, UiKit.CREAM_DIM))
	var notifications := UiButton.create("", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 26)
	notifications.name = "GrantNotifications"
	notifications.text = Loc.t("Notifications: not granted. Tap to allow.")
	notifications.pressed.connect(func() -> void:
		AppPermissions.request_notifications()
		_refresh_row(notifications))
	column.add_child(notifications)
	var install := UiButton.create("", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 26)
	install.name = "GrantInstall"
	install.text = Loc.t("Install updates: not granted. Tap to open the setting.")
	install.pressed.connect(func() -> void:
		AppPermissions.open_install_settings()
		_refresh_row(install))
	column.add_child(install)
	var row := UiKit.hbox(14)
	var later := UiButton.create("Later", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 28)
	later.name = "Later"
	later.pressed.connect(queue_free)
	row.add_child(later)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	column.add_child(row)
	_refresh_row(notifications)
	_refresh_row(install)
	if ScreenReader.enabled:
		ScreenReader.speak(Loc.t("Permissions needed") + ". " + Loc.t("Super Razer needs two permissions to keep you up to date: notifications, and installing updates it downloads itself."))


func _refresh_row(button: UiButton) -> void:
	if button.name == "GrantNotifications":
		var granted := AppPermissions.notifications_granted()
		button.text = Loc.t("Notifications: granted") if granted else Loc.t("Notifications: not granted. Tap to allow.")
	else:
		var granted := AppPermissions.install_updates_granted()
		button.text = Loc.t("Install updates: granted") if granted else Loc.t("Install updates: not granted. Tap to open the setting.")
	if AppPermissions.all_granted():
		if ScreenReader.enabled:
			ScreenReader.speak(Loc.t("All permissions granted. Thank you."))
		queue_free()
