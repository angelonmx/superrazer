class_name GarageScreen
extends MenuScreen
## Garage: one button per car. Tapping a car opens its own menu (VehicleScreen).
## Cars are bought in the shop, upgrades are bought in each car's workshop.

## The car the vehicle menu and the workshop are about.
static var current_vehicle := "hatchback"

var _column: VBoxContainer


func _ready() -> void:
	_column = _list_page("GARAGE")
	for id: String in Catalog.VEHICLE_ORDER:
		var button := _row_button(_car_text(id), UiButton.Kind.PRIMARY if id == GameState.selected_vehicle else UiButton.Kind.SECONDARY)
		button.name = "Car_" + id
		button.pressed.connect(_open.bind(id))
		_column.add_child(button)


func _car_text(id: String) -> String:
	var name: String = Loc.t(Catalog.VEHICLES[id]["name"])
	if not GameState.owns_vehicle(id):
		return Loc.t("%s, locked. Buy it in the shop.") % name
	if id == GameState.selected_vehicle:
		return Loc.t("%s, selected") % name
	return Loc.t("%s, owned") % name


func _open(id: String) -> void:
	current_vehicle = id
	go("vehicle")
