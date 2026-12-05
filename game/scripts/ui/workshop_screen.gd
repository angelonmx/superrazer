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
		return Loc.t("%s, level %d of %d, fully upgraded") % [name, level, Catalog.MAX_UPGRADE_LEVEL]
	return Loc.t("%s, level %d of %d, upgrade, costs %d coins") % [name, level, Catalog.MAX_UPGRADE_LEVEL, cost]


func _refresh() -> void:
	var id := GarageScreen.current_vehicle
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
