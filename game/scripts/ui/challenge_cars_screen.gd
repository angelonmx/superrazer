class_name ChallengeCarsScreen
extends MenuScreen
## Challenge vehicles: the cars that can only be won in the challenges. Each one appears
## when the player's level meets it; tapping it opens the challenges.

var _column: VBoxContainer


func _init() -> void:
	super()
	back_target = "main"


func _ready() -> void:
	_column = _list_page("CHALLENGE CARS")
	var shown := 0
	for id: String in Catalog.VEHICLE_ORDER:
		if GameState.is_reward_car(id) and GameState.required_level(id) <= GameState.level():
			_add_car(id)
			shown += 1
	for level in range(CatalogGen.APEX_START_LEVEL, GameState.level() + 1):
		_add_car("apex_%d" % level)
		shown += 1
	if shown == 0:
		_column.add_child(UiKit.label(Loc.t("No challenge cars yet. They appear as you level up."), 26, UiKit.CREAM_DIM))


func _add_car(id: String) -> void:
	var button := _row_button(_text(id))
	button.name = "Car_" + id
	button.pressed.connect(go.bind("challenges"))
	_column.add_child(button)


func _text(id: String) -> String:
	var name := Loc.t(str(Catalog.vehicle_data(id)["name"]))
	if GameState.owns_vehicle(id):
		return Loc.t("%s, owned") % name
	return Loc.t("%s, win it in the challenges") % name
