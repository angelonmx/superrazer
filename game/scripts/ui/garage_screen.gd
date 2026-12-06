class_name GarageScreen
extends MenuScreen
## Garage: one button per car you own. Tapping a car opens its own menu (VehicleScreen).
## Cars are bought in the shop, upgrades are bought in each car's workshop.

## The car the vehicle menu and the workshop are about.
static var current_vehicle := "hatchback"

var _column: VBoxContainer


func _ready() -> void:
	_column = _list_page("GARAGE")
	var shown := 0
	for id: String in Catalog.VEHICLE_ORDER:
		if not GameState.owns_vehicle(id):
			continue
		_add_car(id)
		shown += 1
	# Apex variants won in the level challenges are not in the static catalog order.
	var apex_ids: Array[String] = []
	for id: String in GameState.owned_vehicle_ids():
		if CatalogGen.is_apex_id(id):
			apex_ids.append(id)
	apex_ids.sort_custom(func(a: String, b: String) -> bool: return int(a.trim_prefix("apex_")) < int(b.trim_prefix("apex_")))
	for id: String in apex_ids:
		_add_car(id)
		shown += 1
	if shown == 0:
		_column.add_child(UiKit.label(Loc.t("No cars yet. Visit the shop."), 26, UiKit.CREAM_DIM))


func _add_car(id: String) -> void:
	var button := _row_button(_car_text(id), UiButton.Kind.PRIMARY if id == GameState.selected_vehicle else UiButton.Kind.SECONDARY)
	button.name = "Car_" + id
	button.pressed.connect(_open.bind(id))
	_column.add_child(button)


func _car_text(id: String) -> String:
	var name: String = Loc.t(str(Catalog.vehicle_data(id)["name"]))
	if id == GameState.selected_vehicle:
		return Loc.t("%s, selected") % name
	return Loc.t("%s, owned") % name


func _open(id: String) -> void:
	current_vehicle = id
	go("vehicle")
