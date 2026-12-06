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
		# The shop only lists cars you can buy: not owned, not a challenge prize, level met.
		if GameState.owns_vehicle(id) or GameState.is_reward_car(id) or GameState.required_level(id) > GameState.level():
			continue
		_add_item("car:" + id)
	# Challenge cars: cars that can only be won in the challenges. They appear as the player
	# levels up and stay hidden until then.
	var challenge_ids: Array[String] = []
	for id: String in Catalog.VEHICLE_ORDER:
		if GameState.is_reward_car(id) and GameState.required_level(id) <= GameState.level():
			challenge_ids.append(id)
	for level in range(CatalogGen.APEX_START_LEVEL, GameState.level() + 1):
		challenge_ids.append("apex_%d" % level)
	if not challenge_ids.is_empty():
		var header := UiKit.label(Loc.t("CHALLENGE CARS"), 26, UiKit.CREAM_DIM)
		header.name = "ChallengeCarsHeader"
		_column.add_child(header)
		for id: String in challenge_ids:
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
	var data: Dictionary = Catalog.PERKS[parts[1]] if parts[0] == "perk" else Catalog.vehicle_data(parts[1])
	var owned := GameState.owns_perk(parts[1]) if parts[0] == "perk" else GameState.owns_vehicle(parts[1])
	var is_perk: bool = parts[0] == "perk"
	return {"name": Loc.t(data["name"]), "price": int(data["price"]), "owned": owned, "perk": is_perk,
		"reward": not is_perk and GameState.is_reward_car(parts[1]),
		"level": 1 if is_perk else GameState.required_level(parts[1])}


func _refresh() -> void:
	_coins_label.text = Loc.t("You have %d coins") % GameState.coins
	for key: String in _items:
		var info := _info(key)
		var button := _items[key] as UiButton
		if info["owned"]:
			button.text = Loc.t("%s, owned") % info["name"]
		elif info.get("reward", false):
			button.text = Loc.t("%s, win it in the challenges") % info["name"]
		elif int(info.get("level", 1)) > GameState.level():
			button.text = Loc.t("%s, needs level %d, you are level %d") % [info["name"], info["level"], GameState.level()]
		else:
			button.text = Loc.t("%s, buy, costs %d coins") % [info["name"], info["price"]]


func _buy(key: String) -> void:
	var info := _info(key)
	if info["owned"]:
		ScreenReader.speak(Loc.t("You already own %s") % info["name"])
		return
	if info["reward"]:
		ScreenReader.speak(Loc.t("%s, win it in the challenges") % info["name"])
		return
	if int(info["level"]) > GameState.level():
		ScreenReader.speak(Loc.t("%s, needs level %d, you are level %d") % [info["name"], info["level"], GameState.level()])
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
