class_name UpdateDialog
extends Control
## Modal "update available" dialog (landscape): version, size and changelog, with
## "Later" at the bottom left and "Update" at the bottom right. Fully readable and
## operable with the screen reader.

const PANEL_SIZE := Vector2(980.0, 560.0)

var _url := ""


static func show_update(parent: Node, tag: String, size_bytes: int, changelog: String, url: String) -> UpdateDialog:
	var dialog := UpdateDialog.new()
	dialog._url = url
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
	var column := UiKit.vbox(14)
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
		scroll.custom_minimum_size = Vector2(0.0, 220.0)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var body := UiKit.label(changelog.strip_edges(), 24, UiKit.CREAM_DIM)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		scroll.add_child(body)
		column.add_child(scroll)
	else:
		column.add_child(UiKit.spacer())
	var row := UiKit.hbox(14)
	var later := UiButton.create("Later", UiButton.Kind.SECONDARY, UiKit.BUTTON_HEIGHT, 28)
	later.name = "Later"
	later.pressed.connect(queue_free)
	row.add_child(later)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var update := UiButton.create("Update", UiButton.Kind.PRIMARY, UiKit.BUTTON_HEIGHT, 28)
	update.name = "Update"
	update.pressed.connect(_update)
	row.add_child(update)
	column.add_child(row)
	if ScreenReader.enabled:
		ScreenReader.speak(Loc.t("Update available") + ". " + info)


func _update() -> void:
	OS.shell_open(_url)
	queue_free()
