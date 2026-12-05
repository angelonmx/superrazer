class_name ShopScreen
extends MenuScreen
## Shop: buy cars and the gameplay abilities (turbo, autopilot). Upgrades are in the garage.

var _column: VBoxContainer
var _coins_label: Label
var _items := {}


func _ready() -> void:
	_column = _list_page("SHOP")
	_coins_label = UiKit.label("", 28, UiKit.CREAM_DIM)
	_column.add_child(_coins_label)
	for id: String in Catalog.PERK_ORDER:
		_add_item("perk:" + id)
	for id: String in Catalog.VEHICLE_ORDER:
		_add_item("car:" + id)
	_refresh()


func _add_item(key: String) -> void:
	var button := _row_button("")
	button.name = "Buy_" + key.replace(":", "_")
	button.pressed.connect(_buy.bind(key))
	_column.add_child(button)
	_items[key] = button


func _info(key: String) -> Dictionary:
	var parts := key.split(":")
	var data: Dictionary = Catalog.PERKS[parts[1]] if parts[0] == "perk" else Catalog.VEHICLES[parts[1]]
	var owned := GameState.owns_perk(parts[1]) if parts[0] == "perk" else GameState.owns_vehicle(parts[1])
	return {"name": Loc.t(data["name"]), "price": int(data["price"]), "owned": owned, "perk": parts[0] == "perk"}


func _refresh() -> void:
	_coins_label.text = Loc.t("You have %d coins") % GameState.coins
	for key: String in _items:
		var info := _info(key)
		var button := _items[key] as UiButton
		if info["owned"]:
			button.text = Loc.t("%s, owned") % info["name"]
		else:
			button.text = Loc.t("%s, buy, costs %d coins") % [info["name"], info["price"]]


func _buy(key: String) -> void:
	var info := _info(key)
	if info["owned"]:
		ScreenReader.speak(Loc.t("You already own %s") % info["name"])
		return
	var parts := key.split(":")
	var ok := GameState.buy_perk(parts[1]) if info["perk"] else GameState.buy_vehicle(parts[1])
	if ok:
		Sfx.play_ui_purchase()
		_refresh()
		ScreenReader.speak(Loc.t("Bought %s") % info["name"])
	else:
		Sfx.play_out_of_fuel()
		ScreenReader.speak(Loc.t("Not enough coins"))
