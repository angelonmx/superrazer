class_name WorkshopScreen
extends MenuScreen
## Upgrade workshop for one car. Every upgrade is a single button that reads its own state.

var _buttons := {}
var _coins_label: Label


func _init() -> void:
	super()
	back_target = "vehicle"


func _ready() -> void:
	var id := GarageScreen.current_vehicle
	var column := _list_page("WORKSHOP")
	_coins_label = UiKit.label("", 28, UiKit.CREAM_DIM)
	column.add_child(_coins_label)
	for key: String in Catalog.UPGRADE_KEYS:
		var button := _row_button("")
		button.name = "Upgrade_" + key
		button.pressed.connect(_on_upgrade.bind(key))
		column.add_child(button)
		_buttons[key] = button
	var gearbox := _row_button("")
	gearbox.name = "Gearbox"
	gearbox.pressed.connect(_on_gearbox)
	column.add_child(gearbox)
	_buttons["gearbox"] = gearbox
	var cancel := _row_button(Loc.t("Cancel and back to the car"), UiButton.Kind.GHOST)
	cancel.name = "CancelBack"
	cancel.pressed.connect(go.bind("vehicle"))
	column.add_child(cancel)
	_refresh()


func _upgrade_text(id: String, key: String) -> String:
	var level := GameState.upgrade_level(id, key)
	var cost := GameState.next_upgrade_cost(id, key)
	var name := Loc.t(Catalog.UPGRADE_NAMES[key])
	if cost < 0:
		return Loc.t("%s, level %d of %d, %s, fully upgraded") % [name, level, Catalog.MAX_UPGRADE_LEVEL, Loc.t(Catalog.UPGRADE_HELP[key])]
	return Loc.t("%s, level %d of %d, %s, upgrade, costs %d coins") % [name, level, Catalog.MAX_UPGRADE_LEVEL, Loc.t(Catalog.UPGRADE_HELP[key]), cost]


func _gearbox_text(id: String) -> String:
	if GameState.has_automatic(id):
		return Loc.t("Gearbox: automatic, %d gears, installed") % Gearbox.AUTO_GEARS
	return Loc.t("Gearbox: manual, %d gears. Buy the automatic with %d gears, costs %d coins") % [Gearbox.MANUAL_GEARS, Gearbox.AUTO_GEARS, Gearbox.gearbox_cost(id)]


func _on_gearbox() -> void:
	var id := GarageScreen.current_vehicle
	if GameState.has_automatic(id):
		ScreenReader.speak(Loc.t("Already automatic"))
	elif GameState.buy_automatic(id):
		Sfx.play_ui_purchase()
		_refresh()
		ScreenReader.speak(_gearbox_text(id))
	else:
		Sfx.play_out_of_fuel()
		ScreenReader.speak(Loc.t("Not enough coins"))


func _refresh() -> void:
	var id := GarageScreen.current_vehicle
	(_buttons["gearbox"] as UiButton).text = _gearbox_text(id)
	_coins_label.text = Loc.t("You have %d coins") % GameState.coins
	for key: String in Catalog.UPGRADE_KEYS:
		(_buttons[key] as UiButton).text = _upgrade_text(id, key)


func _on_upgrade(key: String) -> void:
	var id := GarageScreen.current_vehicle
	if GameState.upgrade(id, key):
		Sfx.play_ui_purchase()
		_refresh()
		ScreenReader.speak(_upgrade_text(id, key))
	else:
		Sfx.play_out_of_fuel()
		ScreenReader.speak(Loc.t("Not enough coins") if GameState.next_upgrade_cost(id, key) >= 0 else Loc.t("Already fully upgraded"))
