extends Node
## Scene test: every menu screen builds, the shop/workshop buy things, and the driving
## gestures (two-finger swipes) switch autopilot and turbo.

var _checks := 0
var _failures := 0


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _texts(screen: Control) -> Array[String]:
	var out: Array[String] = []
	for item in ScreenReader.collect(screen):
		out.append(ScreenReader.describe(item))
	return out


func _ready() -> void:
	Loc._loaded = true
	Loc.language = "en"
	GameState.reset_progress()
	GameState.add_coins(25000)
	for id in ["main", "garage", "vehicle", "workshop", "shop", "stages", "settings", "settings_general", "settings_audio", "settings_updates", "settings_permissions", "music_volumes", "tips", "about", "reader", "reader_engines", "reader_voices", "challenge_cars"]:
		var root := MenuRoot.new()
		add_child(root)
		await get_tree().process_frame
		root.show_screen(id)
		await get_tree().process_frame
		_check(root.current_screen() != null, "screen " + id)
		if id == "workshop" or id == "shop" or id == "vehicle":
			print(id, ": ", _texts(root.current_screen()))
		root.queue_free()
		await get_tree().process_frame
	# Shop and workshop purchases
	GarageScreen.current_vehicle = "hatchback"
	var shop := ShopScreen.new()
	add_child(shop)
	await get_tree().process_frame
	_check(not GameState.owns_perk("turbo"), "turbo starts unowned")
	(shop._items["perk:turbo"] as Button).pressed.emit()
	_check(GameState.owns_perk("turbo"), "turbo can be bought")
	(shop._items["car:pickup"] as Button).pressed.emit()
	_check(GameState.owns_vehicle("pickup"), "car can be bought in the shop")
	shop.queue_free()
	# The shop only lists cars you can buy: level-locked, prize and owned cars are hidden.
	var shop2 := ShopScreen.new()
	add_child(shop2)
	await get_tree().process_frame
	_check(not shop2._items.has("car:comet"), "level-locked cars are hidden from the shop")
	_check(not shop2._items.has("car:hauler"), "prize cars are hidden from the shop")
	_check(not shop2._items.has("car:pickup"), "owned cars are hidden from the shop")
	_check(shop2._items.has("car:zip"), "buyable cars are still listed")
	_check(shop2.get_node_or_null("%ChallengeCarsHeader") == null, "challenge cars are hidden before their level")
	shop2.queue_free()
	# The garage only lists the cars you own.
	var garage := GarageScreen.new()
	add_child(garage)
	await get_tree().process_frame
	var garage_names: Array[String] = []
	for child in garage._column.get_children():
		garage_names.append(child.name)
	_check(garage_names.has("Car_hatchback"), "owned cars are in the garage")
	_check(garage_names.has("Car_pickup"), "the car bought in the shop is in the garage")
	_check(not garage_names.has("Car_comet"), "unowned cars are not in the garage")
	garage.queue_free()
	# Challenge cars appear in their own shop section once the player's level meets them.
	GameState.record_run("meadow", "hatchback", 21000.0, 10)  # level 10+
	_check(GameState.level() >= 10, "21000 meters of driving reaches level 10")
	var shop3 := ShopScreen.new()
	add_child(shop3)
	await get_tree().process_frame
	_check(shop3._items.has("car:hauler"), "prize cars appear in the shop at their level")
	_check(shop3._items.has("car:apex_10"), "apex cars appear in the shop at their level")
	_check(shop3._items.has("car:apex_" + str(GameState.level())), "apex cars up to the player's level")
	_check(shop3.find_child("ChallengeCarsHeader", true, false) != null, "challenge cars have their own header")
	# The main menu has a challenge-cars entry leading to its own screen.
	var home := HomeScreen.new()
	add_child(home)
	await get_tree().process_frame
	var challenge_nav := home.find_child("Challenge Cars", true, false)
	_check(challenge_nav != null, "the main menu has a challenge cars entry")
	home.queue_free()
	var ccars := ChallengeCarsScreen.new()
	add_child(ccars)
	await get_tree().process_frame
	_check(ccars.find_child("Car_hauler", true, false) != null, "challenge cars screen lists prize cars")
	_check(ccars.find_child("Car_apex_10", true, false) != null, "challenge cars screen lists apex cars")
	ccars.queue_free()
	# Updates: the switch persists and the version compare works.
	Updates.set_autocheck(false)
	_check(not Updates.autocheck_enabled(), "update autocheck starts off")
	var updates_screen := UpdatesScreen.new()
	add_child(updates_screen)
	await get_tree().process_frame
	(updates_screen.find_child("Autocheck", true, false) as UiToggle).toggled.emit(true)
	_check(Updates.autocheck_enabled(), "update autocheck switch persists")
	Updates.set_autocheck(false)
	_check(Updates.is_newer("v1.1.0") and not Updates.is_newer("v1.0.0") and not Updates.is_newer("v0.9.0"), "update version comparison")
	# Permissions: on a desktop build everything counts as granted, and the section shows it.
	_check(AppPermissions.all_granted(), "permissions count as granted off Android")
	var perms := PermissionsScreen.new()
	add_child(perms)
	await get_tree().process_frame
	var perm_texts := _texts(perms)
	_check(perm_texts.any(func(t: String) -> bool: return t.contains("granted")), "permissions screen shows the status")
	perms.queue_free()
	_check(PermissionsDialog.show_if_needed(self) == null, "no permissions prompt when everything is granted")
	_check(AudioPackDialog.show_if_needed(self) == null, "no sound download prompt when nothing is missing")
	var project_version := Updates.current_version()
	_check(project_version == str(ProjectSettings.get_setting("application/config/version", "")) and project_version != "", "updater reads the project's current version")
	ProjectSettings.set_setting("application/config/version", "1.1.0")
	_check(not Updates.is_newer("v1.1.0") and Updates.is_newer("v1.1.1"), "updater stops offering the installed release version")
	ProjectSettings.set_setting("application/config/version", project_version)
	var apk_assets: Array = [
		{"name": "superrazer-arm64.apk", "size": 1},
		{"name": "SuperRazer-Universal-Release.apk", "size": 2},
	]
	_check(Updates.select_apk_asset(apk_assets).get("name", "") == "SuperRazer-Universal-Release.apk", "updater prefers the universal release APK")
	_check(Updates.select_apk_asset([{"name": "arm64.apk"}, {"name": "x86.apk"}]).is_empty(), "updater refuses ambiguous split APKs")
	_check(Updates.is_allowed_apk_url("https://github.com/angelonmx/superrazer/releases/download/v1.1.0/SuperRazer-Universal-Release.apk") and not Updates.is_allowed_apk_url("https://example.com/update.apk"), "updater restricts APK downloads to this GitHub release")
	var update_dialog := UpdateDialog.show_update(self, "v1.1.0", 1, "", "")
	update_dialog._show_error("Permanent update error", false)
	_check(not update_dialog._primary.disabled and update_dialog._primary.text == Loc.t("Close"), "permanent update errors have an active Close button")
	update_dialog._on_primary_pressed()
	await get_tree().process_frame
	_check(not is_instance_valid(update_dialog), "the update error Close button dismisses the dialog")
	updates_screen.queue_free()
	var challenge_coins := GameState.coins
	(shop3._items["car:hauler"] as Button).pressed.emit()
	_check(not GameState.owns_vehicle("hauler") and GameState.coins == challenge_coins, "challenge cars cannot be bought")
	shop3.queue_free()
	# Odometer: every car counts its own kilometers, saved to disk.
	GameState.record_run("meadow", "hatchback", 2500.0, 10)
	_check(GameState.odometer_for("hatchback") >= 2500.0, "the odometer tracks a car's distance")
	_check(GameState.level() >= 4, "2500 meters of driving reaches level 4")
	GameState.save_game()
	GameState.load_game()
	_check(GameState.odometer_for("hatchback") >= 2500.0, "the odometer survives a save")
	# Endless level challenges complete, pay and persist.
	var coins_before: int = GameState.coins
	GameState.complete_challenges({"stage": "meadow", "distance": 100000.0, "coins": 999999, "bonuses": 99, "tricks": 99, "near_misses": 99})
	_check(GameState.challenge_done("lc_2_0"), "a level challenge completes")
	_check(GameState.coins >= coins_before + 5000, "the first level challenge pays 5000 coins")
	_check(GameState.challenge_done("first_km"), "base challenges still complete")
	GameState.save_game()
	GameState.load_game()
	_check(GameState.challenge_done("lc_2_0"), "level challenge progress survives a save")
	GameState.add_coins(1000)
	var workshop := WorkshopScreen.new()
	add_child(workshop)
	await get_tree().process_frame
	var before := GameState.upgrade_level("hatchback", "tyres")
	(workshop._buttons["tyres"] as Button).pressed.emit()
	_check(GameState.upgrade_level("hatchback", "tyres") == before + 1, "workshop upgrade works")
	_check((workshop._buttons["tyres"] as Button).text.contains("level 1 of 10"), "upgrade text updates: " + (workshop._buttons["tyres"] as Button).text)
	workshop.queue_free()
	# Gameplay gestures
	var game: Node = load("res://main.tscn").instantiate()
	add_child(game)
	for i in 30:
		await get_tree().physics_frame
	_two_finger_swipe(game, -200.0)
	_check(game._autopilot, "two-finger swipe up turns autopilot on")
	for i in 5:
		await get_tree().physics_frame
	_two_finger_swipe(game, 200.0)
	_check(game._turbo_left > 0.0, "two-finger swipe down fires the turbo")
	for i in 240:
		await get_tree().physics_frame
	print("autopilot x=", game._car.chassis.global_position.x, " turbo left=", game._turbo_left, " cool=", game._turbo_cool)
	_check(game._car.chassis.global_position.x > 1000.0, "autopilot drives forward")
	game._road._spawn_timer = 0.0
	var saw_rock := false
	var saw_car := false
	for i in 1800:
		await get_tree().physics_frame
		game._fuel = 1.0
		if false:
			pass
		saw_rock = saw_rock or game._road._obstacles.size() > 0
		saw_car = saw_car or game._road.traffic_count() > 0
	print("running=", game._running, " fuel=", game._fuel, " rocks near: ", game._road._obstacles.map(func(r): return r.global_position.x))
	print("rocks=", saw_rock, " cars=", saw_car, " x=", game._car.chassis.global_position.x)
	_check(saw_rock, "rocks appear on the road")
	_check(saw_car, "traffic appears on the road")
	# Lanes and controls
	game._autopilot = false
	_swipe(game, Vector2(100, 0), 1)
	_check(game._lane == 1 and Lane.current == 1, "moving the finger right moves to the right lane")
	_swipe(game, Vector2(100, 0), 2)
	_check(game._lane == 1, "lane is clamped at the right")
	_swipe(game, Vector2(-100, 0), 1)
	_check(game._lane == 0, "moving the finger left returns to the centre")
	_swipe(game, Vector2(-100, 0), 2)
	_check(game._lane == -1, "holding the finger left keeps changing lanes")
	_swipe(game, Vector2(0, 0), 3)
	_check(game._lane == -1, "a still finger stays in its lane")
	for i in 120:
		await get_tree().physics_frame
	_check(game._pan < -0.5, "engine pans left in the left lane: %f" % game._pan)
	_swipe(game, Vector2(0, 0), 1, true)
	_check(game._accel and not game._brake_hold, "a finger on the screen accelerates")
	_swipe(game, Vector2(0, 150), 1, true)
	_check(not game._accel and game._brake_hold, "moving the finger down brakes")
	_swipe(game, Vector2(0, 0), 1, false)
	_check(not game._accel, "lifting the finger stops accelerating")
	_check(game._lane == -1, "lane unchanged by gas and brake")
	var rock := Obstacle.new()
	rock.lane = 1
	game.add_child(rock)
	await get_tree().process_frame
	_check(rock.collision_layer == 0, "rock in another lane is not solid")
	game._change_lane(1)
	game._change_lane(1)
	await get_tree().physics_frame
	_check(rock.collision_layer == 1, "rock is solid in its own lane")
	# Backup round trip
	GameState.add_coins(123)
	var coins_now := GameState.coins
	var text := Backup.build()
	GameState.reset_progress()
	_check(GameState.coins == 0, "reset cleared coins")
	_check(Backup.restore(text) and GameState.coins == coins_now, "backup restores progress")
	_check(Backup.parse("not json".to_utf8_buffer()).is_empty(), "bad backup rejected")
	_check(text.slice(0, 6).get_string_from_utf8() == "SRPBK1", "backup has the srpbk header")
	_check(text.get_string_from_utf8().find("coins") == -1, "backup is not readable text")
	var tampered := text.duplicate()
	tampered[tampered.size() / 2] = int(tampered[tampered.size() / 2]) ^ 1
	_check(Backup.parse(tampered).is_empty(), "an edited backup is rejected")
	var cut := text.slice(0, text.size() - 5)
	_check(Backup.parse(cut).is_empty(), "a truncated backup is rejected")
	var tag_changed := text.duplicate()
	tag_changed[tag_changed.size() - 1] = int(tag_changed[tag_changed.size() - 1]) ^ 1
	_check(Backup.parse(tag_changed).is_empty(), "a changed tag is rejected")
	GameState.reset_progress()
	_check(Backup.restore(text) and GameState.coins == coins_now, "the untouched backup still restores")
	ScreenMusic.set_volume("race", 0.4)
	_check(absf(ScreenMusic.volume_of("race") - 0.4) < 0.001, "music volume saved")
	ScreenMusic.set_volume("race", 1.0)
	print("SCREEN TESTS %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## Puts one finger down, moves it by `delta`, lets `ticks` lane steps pass and lifts it
## (unless `keep` is true, which leaves it down so the held state can be read).
func _swipe(game: Node, delta: Vector2, ticks: int, keep: bool = false) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = Vector2(600, 400)
	game._input(down)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(600, 400) + delta
	game._input(drag)
	for i in ticks:
		game._tick_finger(0.7)
	if keep:
		return
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = Vector2(600, 400) + delta
	game._input(up)
	game._tick_finger(0.0)


func _tap(game: Node) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = Vector2(900, 400)
	game._input(down)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = Vector2(900, 400)
	game._input(up)


func _two_finger_swipe(game: Node, dy: float) -> void:
	for i in 2:
		var down := InputEventScreenTouch.new()
		down.index = i
		down.pressed = true
		down.position = Vector2(400 + i * 200, 500)
		game._input(down)
	for i in 2:
		var drag := InputEventScreenDrag.new()
		drag.index = i
		drag.position = Vector2(400 + i * 200, 500 + dy)
		game._input(drag)
	for i in 2:
		var up := InputEventScreenTouch.new()
		up.index = i
		up.pressed = false
		up.position = Vector2(400 + i * 200, 500 + dy)
		game._input(up)
