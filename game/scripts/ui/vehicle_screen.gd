class_name VehicleScreen
extends MenuScreen
## Menu for one car: select it, open its upgrade workshop, hear its engine, or go back.

var _showcase: VehicleShowcase
var _preview: EngineSound
var _preview_time := -1.0


func _init() -> void:
	super()
	back_target = "garage"


func _ready() -> void:
	var id := GarageScreen.current_vehicle
	var owned := GameState.owns_vehicle(id)
	var page := build_page(str(Catalog.vehicle_data(id)["name"]))
	var body := UiKit.hbox(24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	_showcase = VehicleShowcase.new()
	_showcase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_showcase.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_showcase)
	var column := UiKit.vbox(12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(column)
	var blurb := UiKit.label(Loc.t(str(Catalog.vehicle_data(id)["blurb"])), 24, UiKit.CREAM_DIM)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(blurb)
	var kind := Loc.t("automatic") if GameState.has_automatic(id) else Loc.t("manual")
	var gears := Gearbox.AUTO_GEARS if GameState.has_automatic(id) else Gearbox.MANUAL_GEARS
	var facts_text := Loc.t("Top speed %d kilometers per hour. Gearbox %s, %d gears.") % [Vehicle.top_speed_kmh(id, GameState.upgrade_level(id, "engine")), kind, gears]
	var km := GameState.odometer_for(id) / 1000.0
	facts_text += " " + (Loc.t("This car has driven %d kilometers.") % int(roundf(km)))
	var facts := UiKit.label(facts_text, 24, UiKit.CREAM_DIM)
	facts.name = "Facts"
	facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(facts)
	if owned:
		var select := _button("Select this car" if id != GameState.selected_vehicle else "Selected. This is your car", UiButton.Kind.PRIMARY)
		select.name = "Select"
		select.pressed.connect(_select.bind(id))
		column.add_child(select)
		var shop := _button("Go to the upgrade workshop for this car", UiButton.Kind.SECONDARY)
		shop.name = "Workshop"
		shop.pressed.connect(go.bind("workshop"))
		column.add_child(shop)
	else:
		var buy := _button("This car is locked. Go to the shop to buy it", UiButton.Kind.PRIMARY)
		buy.name = "ToShop"
		buy.pressed.connect(go.bind("shop"))
		column.add_child(buy)
	var sound := _button("Preview sound", UiButton.Kind.SECONDARY)
	sound.name = "PreviewSound"
	sound.pressed.connect(_play_preview.bind(id))
	column.add_child(sound)
	var cancel := _button("Cancel and back to the garage", UiButton.Kind.GHOST)
	cancel.name = "CancelBack"
	cancel.pressed.connect(go.bind("garage"))
	column.add_child(cancel)
	_showcase.show_vehicle(id, owned)


func _button(text: String, kind: UiButton.Kind) -> UiButton:
	var button := UiButton.create("", kind, 104.0, 30)
	button.text = Loc.t(text)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


func _select(id: String) -> void:
	GameState.select_vehicle(id)
	ScreenReader.speak(Loc.t("%s selected") % Loc.t(str(Catalog.vehicle_data(id)["name"])))
	go("garage")


func _play_preview(id: String) -> void:
	if _preview != null:
		_preview.queue_free()
	EngineBank.current_set = Catalog.engine_set_for(id)
	_preview = EngineSound.new()
	_preview.pitch_bias = Catalog.engine_pitch_for(id)
	add_child(_preview)
	_preview_time = 0.0


func _process(delta: float) -> void:
	if _preview == null:
		return
	_preview_time += delta
	var t := _preview_time / 3.5
	if t >= 1.0:
		_preview.queue_free()
		_preview = null
		return
	var rpm := sin(t * PI)
	_preview.update(rpm, t < 0.5, delta)
