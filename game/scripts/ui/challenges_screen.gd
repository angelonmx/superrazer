class_name ChallengesScreen
extends MenuScreen
## Lists every challenge with its goal, reward and whether it is done. Cars are won here.

func _ready() -> void:
	var column := _list_page("CHALLENGES")
	var level := UiKit.label(Loc.t("Level %d. Drive further to level up and unlock cars in the shop.") % GameState.level(), 26, UiKit.CREAM_DIM)
	level.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(level)
	for id: String in Catalog.challenges_up_to(GameState.level()):
		var button := _row_button(_text(id), UiButton.Kind.GHOST if GameState.challenge_done(id) else UiButton.Kind.SECONDARY)
		button.name = "Challenge_" + id
		button.pressed.connect(func() -> void: ScreenReader.speak(_text(id)))
		column.add_child(button)


func _reward_text(id: String) -> String:
	var reward: Dictionary = Catalog.challenges_up_to(GameState.level())[id]["reward"]
	if reward.has("coins"):
		return Loc.t("%d coins") % int(reward["coins"])
	return Loc.t(str(Catalog.vehicle_data(str(reward["car"]))["name"]))


func _text(id: String) -> String:
	var data: Dictionary = Catalog.challenges_up_to(GameState.level())[id]
	var state := Loc.t("done") if GameState.challenge_done(id) else Loc.t("open")
	return Loc.t("%s, %s Reward: %s. %s") % [Loc.t(data["name"]), Loc.t(data["text"]), _reward_text(id), state]
