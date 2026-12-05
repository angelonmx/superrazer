extends SceneTree
## Headless test runner: `$GODOT --headless --path game -s res://tests/run_all.gd`.
## Exits with code 1 if any check fails.

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_test_upgrade_costs()
	_test_v09()
	_test_upgrade_effects()
	_test_terrain_is_deterministic()
	_test_stunt_flip_count()
	_test_gearbox()
	_test_content()
	print("TESTS %d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _test_v09() -> void:
	_check(Catalog.VEHICLES.size() >= 50, "at least 50 cars")
	_check(Catalog.STAGES.size() >= 70, "at least 70 stages")
	_check(Catalog.UPGRADE_KEYS.size() >= 15, "many upgrades")
	_check(not Catalog.UPGRADE_KEYS.has("radio"), "no radio upgrade yet")
	for key: String in Catalog.UPGRADE_KEYS:
		_check(Catalog.UPGRADE_NAMES.has(key) and Catalog.UPGRADE_HELP.has(key), "upgrade %s has a name and help" % key)
		_check(Catalog.upgrade_cost("hatchback", 0, key) > 0, "upgrade %s has a price" % key)
	var sets := {}
	for id: String in Catalog.VEHICLES:
		var key := "%s:%.2f" % [Catalog.ENGINE_SET.get(id, "a"), float(Catalog.ENGINE_PITCH.get(id, 1.0))]
		_check(not sets.has(key), "car %s has its own engine sound" % id)
		sets[key] = true
		_check(EngineBank.SETS.has(Catalog.ENGINE_SET.get(id, "a")), "car %s engine set exists" % id)
	for stage_id: String in Catalog.STAGES:
		_check(int(Weather.kind_for(stage_id)) >= 0, "stage %s has weather" % stage_id)
	_check(Gearbox.new(false).count == Gearbox.MANUAL_GEARS, "cars are manual by default")
	_check(not Catalog.BASE_VEHICLES["hatchback"].has("gearbox"), "the starter car is manual")


func _test_upgrade_costs() -> void:
	for id: String in Catalog.VEHICLE_ORDER:
		var previous := 0
		for level in Catalog.MAX_UPGRADE_LEVEL:
			var cost := Catalog.upgrade_cost(id, level, "engine")
			_check(cost > previous, "%s upgrade cost must rise at level %d (%d <= %d)" % [id, level, cost, previous])
			_check(cost % 10 == 0, "%s upgrade cost %d should be a round number" % [id, cost])
			previous = cost
	_check(Catalog.upgrade_cost("hatchback", 0) <= 200, "first hatchback upgrade must be affordable after about one run")


func _test_upgrade_effects() -> void:
	_check(is_equal_approx(Catalog.upgrade_effect("engine", 0), 1.0), "stock engine is x1")
	_check(Catalog.upgrade_effect("engine", 10) > Catalog.upgrade_effect("engine", 5), "engine upgrades must help")
	_check(is_equal_approx(Catalog.upgrade_effect("suspension", 10), 1.0), "max suspension quality is 1")


func _test_terrain_is_deterministic() -> void:
	var a := Terrain.new()
	var b := Terrain.new()
	for x in [0.0, 650.0, 1234.5, 9000.0, 52000.0]:
		_check(is_equal_approx(a.height_at(x), b.height_at(x)), "terrain height must match at x=%s" % x)
	_check(is_equal_approx(a.height_at(0.0), a.height_at(500.0)), "the start area must be flat")
	a.free()
	b.free()


func _test_stunt_flip_count() -> void:
	var tolerance := Stunts.FLIP_TOLERANCE
	_check(int((TAU - 0.4 + tolerance) / TAU) == 1, "a slightly short rotation still counts as a flip")
	_check(int((PI + tolerance) / TAU) == 0, "half a rotation is not a flip")
	_check(int((2.0 * TAU + tolerance) / TAU) == 2, "two rotations count as two flips")


func _test_gearbox() -> void:
	var manual := Gearbox.new(false)
	manual.assist = true
	var auto := Gearbox.new(true)
	_check(manual.count == 5 and auto.count == 7, "gear counts")
	_check(is_equal_approx(manual.cap_of(5), 1.0) and is_equal_approx(auto.cap_of(7), 1.0), "top gear is full speed")
	for i in 100:
		manual.update(0.05, 1.0, true)
		auto.update(0.05, 1.0, true)
	_check(manual.gear == 5 and auto.gear == 7, "gearboxes reach the top gear at full speed")
	manual.update(0.05, 0.0, false)
	_check(manual.gear == 4, "downshift when slow")
	var m2 := Gearbox.new(false)
	m2.assist = true
	m2.update(0.01, 1.0, true)
	_check(m2.shifting() and m2.torque_mult() == 0.0, "manual cuts power while shifting")
	_check(Gearbox.new(true).torque_mult() > Gearbox.new(false).torque_mult(), "automatic pulls harder")
	_check(Gearbox.gearbox_cost("pickup") > Gearbox.gearbox_cost("hatchback"), "gearbox cost scales with the car")
	_check(Vehicle.top_speed_kmh("supercar", 0) > Vehicle.top_speed_kmh("hatchback", 0), "supercar is faster")
	var hand := Gearbox.new(false)
	hand.update(0.05, 1.0, true)
	_check(hand.gear == 1, "a manual box held by a person does not shift itself")
	_check(hand.shift_up() and hand.gear == 2 and hand.shifting(), "shift up works and costs power")
	_check(hand.shift_down() and hand.gear == 1 and not hand.shift_down(), "shift down stops at first")


func _test_content() -> void:
	_check(Catalog.VEHICLE_ORDER.size() == Catalog.VEHICLES.size(), "every car is in the order list")
	for id: String in Catalog.VEHICLE_ORDER:
		var spec := VehicleSpecs.make(id)
		_check(spec.wheel_xs.size() >= 2 and spec.max_spin > 0.0, "%s has a valid spec" % id)
		_check(Catalog.ENGINE_SET.has(id) and EngineBank.SETS.has(Catalog.ENGINE_SET[id]), "%s has an engine set" % id)
		_check(Catalog.VEHICLES[id].has("blurb") and Catalog.VEHICLES[id].has("stats"), "%s has a blurb and stats" % id)
	_check(Catalog.STAGE_ORDER.size() == Catalog.STAGES.size(), "every stage is in the order list")
	for id: String in Catalog.STAGE_ORDER:
		var spec := StageLibrary.get_spec(id)
		var shape := TerrainShape.new(spec)
		_check(absf(shape.height_at(8000.0)) < 3000.0, "%s terrain is sane" % id)
		_check(spec.sky_colors.size() > 0, "%s has a sky" % id)
	_check(Catalog.level_for_distance(0.0) == 1 and Catalog.level_for_distance(250.0) == 2 and Catalog.level_for_distance(25000.0) == 11, "level curve")
	for id: String in Catalog.CHALLENGE_ORDER:
		var reward: Dictionary = Catalog.CHALLENGES[id]["reward"]
		_check(reward.has("coins") or Catalog.VEHICLES.has(reward["car"]), "%s reward exists" % id)
	for id: String in Catalog.VEHICLE_ORDER:
		if Catalog.VEHICLES[id].has("reward"):
			_check(Catalog.CHALLENGES.has(Catalog.VEHICLES[id]["reward"]), "%s reward car has its challenge" % id)
