class_name PermissionsScreen
extends MenuScreen
## Permissions: current status of each runtime permission and a way to grant it.

const PANEL_WIDTH := 860.0

var _column: VBoxContainer


func _init() -> void:
	super()
	back_target = "settings"


func _ready() -> void:
	var page := build_page("PERMISSIONS")
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 22)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	_column = UiKit.vbox(14)
	panel.add_child(_column)
	_refresh()


func _refresh() -> void:
	for child in _column.get_children():
		child.queue_free()
	var notifications := AppPermissions.notifications_granted()
	var n_button := UiButton.create("", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 26)
	n_button.name = "Notifications"
	n_button.text = Loc.t("Notifications: granted") if notifications else Loc.t("Notifications: not granted. Tap to allow.")
	n_button.pressed.connect(func() -> void:
		AppPermissions.request_notifications()
		_refresh())
	_column.add_child(n_button)
	var install := AppPermissions.install_updates_granted()
	var i_button := UiButton.create("", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 26)
	i_button.name = "InstallUpdates"
	i_button.text = Loc.t("Install updates: granted") if install else Loc.t("Install updates: not granted. Tap to open the setting.")
	i_button.pressed.connect(func() -> void:
		AppPermissions.open_install_settings()
		_refresh())
	_column.add_child(i_button)
	if notifications and install:
		_column.add_child(UiKit.label(Loc.t("All permissions granted. Thank you."), 24, UiKit.TEAL))
