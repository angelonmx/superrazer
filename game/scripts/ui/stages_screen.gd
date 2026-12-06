class_name StagesScreen
extends MenuScreen
## Stage select: one button per stage that says everything about it and does the right thing.
## Locked: it buys the stage (and selects it). Owned: it selects it.

var _buttons := {}
var _coins_label: Label


func _ready() -> void:
	var column := _list_page("STAGES")
	_coins_label = UiKit.label("", 28, UiKit.CREAM_DIM)
	column.add_child(_coins_label)
	for stage_id: String in Catalog.STAGE_ORDER:
		var button := _row_button("")
		button.name = "Stage_" + stage_id
		button.pressed.connect(_on_stage.bind(stage_id))
		column.add_child(button)
		_buttons[stage_id] = button
	GameState.progress_changed.connect(_refresh)
	GameState.coins_changed.connect(_on_coins_changed)
	_refresh()


func stage_text(stage_id: String) -> String:
	var data: Dictionary = Catalog.STAGES[stage_id]
	var name := Loc.t(data["name"])
	if not GameState.owns_stage(stage_id):
		var price: int = data["price"]
		var action := Loc.t("buy") if GameState.can_afford(price) else Loc.t("not enough coins")
		return Loc.t("%s, locked, %d coins, %s") % [name, price, action]
	var best := GameState.best_for(stage_id, GameState.selected_vehicle)
	var best_text := Loc.t("best %d meters") % int(best) if best > 0.0 else Loc.t("no run yet")
	var level_text := Loc.t("track level %d") % GameState.level()
	if stage_id == GameState.selected_stage:
		return Loc.t("%s, selected, %s, %s") % [name, best_text, level_text]
	return Loc.t("%s, available, %s, %s, select") % [name, best_text, level_text]


func _refresh() -> void:
	_coins_label.text = Loc.t("You have %d coins") % GameState.coins
	for stage_id: String in Catalog.STAGE_ORDER:
		var button: UiButton = _buttons[stage_id]
		button.text = stage_text(stage_id)
		var owned := GameState.owns_stage(stage_id)
		if owned and stage_id == GameState.selected_stage:
			button.apply_kind(UiButton.Kind.ACTIVE, 30)
		elif owned:
			button.apply_kind(UiButton.Kind.SECONDARY, 30)
		else:
			button.apply_kind(UiButton.Kind.PRIMARY, 30)


func _on_coins_changed(_coins: int) -> void:
	_refresh()


func _on_stage(stage_id: String) -> void:
	if not GameState.owns_stage(stage_id):
		if GameState.buy_stage(stage_id):
			Sfx.play_ui_purchase()
			GameState.select_stage(stage_id)
			ScreenReader.speak(Loc.t("Bought %s") % Loc.t(Catalog.STAGES[stage_id]["name"]))
		else:
			Sfx.play_out_of_fuel()
			ScreenReader.speak(Loc.t("Not enough coins"))
		return
	GameState.select_stage(stage_id)
	_refresh()
	ScreenReader.speak(stage_text(stage_id))
