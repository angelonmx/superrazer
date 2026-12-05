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
	GameState.add_coins(3000)
	for id in ["main", "garage", "vehicle", "workshop", "shop", "stages", "settings", "settings_general", "settings_audio", "tips", "about", "reader"]:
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
	game._car.gas = true
	game._touches[7] = true
	for i in 120:
		await get_tree().physics_frame
	_check(game._pan > 0.5, "engine pans right on gas: %f" % game._pan)
	game._touches.erase(7)
	game._touches[8] = false
	for i in 120:
		await get_tree().physics_frame
	_check(game._pan < -0.5, "engine pans left on brake: %f" % game._pan)
	print("SCREEN TESTS %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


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
