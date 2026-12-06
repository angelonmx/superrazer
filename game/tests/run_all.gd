extends Node
## Headless test runner: `$GODOT --headless --path game res://tests/run_all.tscn`.
## Exits with code 1 if any check fails.

var _failures := 0
var _checks := 0


func _ready() -> void:
	_test_upgrade_costs()
	_test_v09()
	_test_upgrade_effects()
	_test_terrain_is_deterministic()
	_test_stunt_flip_count()
	_test_gearbox()
	_test_content()
	_test_v10()
	_test_economy_631()
	_test_driving_feel()
	_test_audio_pack()
	print("TESTS %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _test_audio_pack() -> void:
	var files := AudioPack.manifest_files()
	_check(files.size() >= 39, "the audio manifest lists every bundled sound")
	_check(AudioPack.missing().is_empty(), "no sounds are missing in a normal install")
	# A downloaded copy wins over the bundled one.
	var probe := "user://audio/fx/__probe.ogg"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(probe.get_base_dir()))
	var f := FileAccess.open(probe, FileAccess.WRITE)
	f.store_string("probe")
	f.close()
	_check(AudioPack.has_pack("res://audio/fx/__probe.ogg"), "downloaded sounds count as present")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(probe))
	# The extractor refuses traversal and writes under user://audio.
	var zip_path := ProjectSettings.globalize_path("user://test_pack.zip")
	DirAccess.make_dir_recursive_absolute(zip_path.get_base_dir())
	var writer := ZIPPacker.new()
	_check(writer.open(zip_path) == OK, "test pack zip opens")
	writer.start_file("audio/fx/packed_test.txt")
	writer.write_file("packed".to_utf8_buffer())
	writer.close_file()
	writer.start_file("../evil.txt")
	writer.write_file("no".to_utf8_buffer())
	writer.close_file()
	writer.close()
	_check(AudioPack._extract_to(zip_path, AudioPack.USER_DIR, "audio/") == "", "the extractor accepts a clean pack")
	_check(FileAccess.file_exists("user://audio/fx/packed_test.txt"), "the extractor writes into user://audio")
	_check(not FileAccess.file_exists("user://evil.txt"), "the extractor refuses path traversal")
	DirAccess.remove_absolute(zip_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://audio/fx/packed_test.txt"))
	# HQ pack: manifest present, nothing downloaded in a clean test run, extractor targets audio_hq.
	_check(AudioPack.hq_manifest_files().size() >= 100, "the HQ manifest lists the optional pack")
	_check(not AudioPack.hq_downloaded(), "the HQ pack is absent until downloaded")
	_check(EngineBank.hq_engine() == "", "without the pack the bundled engines are used")
	var hq_zip := ProjectSettings.globalize_path("user://test_hq.zip")
	var hw := ZIPPacker.new()
	hw.open(hq_zip)
	hw.start_file("audio_hq/hqtest/a.txt")
	hw.write_file("a".to_utf8_buffer())
	hw.close_file()
	hw.start_file("audio/outside.txt")
	hw.write_file("x".to_utf8_buffer())
	hw.close_file()
	hw.close()
	_check(AudioPack._extract_to(hq_zip, AudioPack.HQ_DIR, "audio_hq/") == "", "the HQ extractor accepts a clean pack")
	_check(AudioPack.has_hq("hqtest/a.txt"), "HQ files land in user://audio_hq")
	_check(not AudioPack.has_hq("outside.txt"), "HQ extractor ignores entries outside audio_hq")
	DirAccess.remove_absolute(hq_zip)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://audio_hq/hqtest/a.txt"))


func _test_driving_feel() -> void:
	# The power curve pushes hard at low revs and tapers towards the gear's limit.
	var box := Gearbox.new(true)
	_check(box.power_curve(0.0) > 1.2, "a gear pulls hardest right after the shift")
	_check(box.power_curve(1.0) < 0.6, "power tapers near the gear limit")
	_check(box.power_curve(0.0) > box.power_curve(0.5) and box.power_curve(0.5) > box.power_curve(1.0), "power falls as revs rise")
	# Engine braking: strongest in first gear, gentle in the top gear.
	box.gear = 1
	var first := box.engine_brake_mult()
	box.gear = box.count
	_check(first > box.engine_brake_mult() and box.engine_brake_mult() > 0.0, "engine braking is strongest in low gears")
	var automatic := Gearbox.new(true)
	automatic.gear = 5
	automatic.update(0.01, automatic.cap_of(4) * 0.85, true)
	_check(automatic.gear == 4 and automatic.shifting(), "automatic kickdown drops a gear under strong throttle")
	var manual := Gearbox.new(false)
	manual.assist = true
	manual.gear = 4
	manual.update(0.01, manual.cap_of(3) * 0.85, true)
	_check(manual.gear == 4, "manual transmissions do not use automatic kickdown")
	_check(is_zero_approx(Vehicle.calculate_slip_ratio(300.0, 300.0)), "a tyre rolling at road speed has no slip")
	_check(Vehicle.calculate_slip_ratio(200.0, 420.0) > 0.5, "a spinning tyre reports strong slip")
	_check(Vehicle.calculate_slip_ratio(-400.0, 300.0) <= 1.0, "tyre slip remains normalised")


func _test_economy_631() -> void:
	# Angel 2026-12-05: the first car costs around 5000 coins; very expensive tracks exist.
	var prices: Array[int] = []
	for id: String in Catalog.VEHICLE_ORDER:
		var v: Dictionary = Catalog.vehicle_data(id)
		if not v.has("reward") and int(v["price"]) > 0:
			prices.append(int(v["price"]))
	prices.sort()
	_check(prices[0] >= 5000 and prices[0] <= 6000, "the cheapest car costs around 5000 coins")
	var stage_prices: Array[int] = []
	for id: String in Catalog.STAGE_ORDER:
		stage_prices.append(int(Catalog.STAGES[id]["price"]))
	stage_prices.sort()
	_check(stage_prices.any(func(p: int) -> bool: return p >= 2000000), "a track costs over 2 million coins")
	_check(stage_prices.any(func(p: int) -> bool: return p >= 3000000), "a track costs over 3 million coins")
	_check(stage_prices.any(func(p: int) -> bool: return p >= 4000000), "a track costs over 4 million coins")
	_check(int(Catalog.vehicle_data("hauler").get("min_level", 1)) == 5, "prize cars unlock by level")
	# Apex cars: generated as the player levels up, win-only, deterministic, self-tuned.
	var a10 := CatalogGen.apex_car(10)
	_check(CatalogGen.is_apex_id("apex_10"), "apex car ids are recognized")
	_check(a10.hash() == CatalogGen.apex_car(10).hash(), "apex cars are deterministic")
	_check(CatalogGen.apex_car_data("apex_10").hash() == a10.hash(), "apex car id resolves its level data")
	_check(int(a10["price"]) == 0 and a10.has("reward"), "apex cars are won, not bought")
	_check(float(a10["tune"]["torque"]) > 1.0, "apex cars are tuned stronger than stock")
	_check(Catalog.vehicle_data("apex_10").get("name", "") == a10["name"], "vehicle_data resolves apex cars")
	_check(int(Catalog.vehicle_data("apex_10").get("min_level", 1)) == 10, "apex cars unlock at their level")
	_check(Catalog.vehicle_data("apex_10").has("reward"), "apex cars count as challenge cars")
	_check(float(CatalogGen.apex_car(60)["tune"]["torque"]) > float(a10["tune"]["torque"]), "apex cars get stronger with level")
	# Level challenges reward the apex car from level 10.
	var ch: Dictionary = Catalog.challenges_up_to(12)["lc_12_2"]
	_check(ch["reward"]["car"] == "apex_12" and ch["metric"] == "distance", "level challenges reward the apex car")
	# Tracks level up with the player: a higher player level makes them harder.
	StageLibrary.set_player_level(1)
	var spec1 := StageLibrary.get_spec("meadow")
	StageLibrary.set_player_level(20)
	var spec20 := StageLibrary.get_spec("meadow")
	StageLibrary.set_player_level(1)
	_check(spec20.ramp_floor > spec1.ramp_floor, "owned tracks get harder as the player levels up")
	_check(spec20.gravity > spec1.gravity, "track gravity rises with the player's level")


func _test_v10() -> void:
	# No level cap: cars reach level 200 and the dearest cost over 10 million coins.
	_check(Catalog.level_for_distance(Catalog.distance_for_level(200)) == 200, "level 200 is reachable")
	var top_price := 0
	var top_level := 0
	for id: String in Catalog.VEHICLE_ORDER:
		top_price = maxi(top_price, int(Catalog.VEHICLES[id]["price"]))
		top_level = maxi(top_level, int(Catalog.VEHICLES[id].get("min_level", 1)))
	_check(top_price > 10000000, "a car costs over 10 million coins")
	_check(top_level >= 200, "a car unlocks at level 200")
	_check(Catalog.VEHICLES.size() >= 70, "many cars now, bikes and planes included")
	# The new vehicle kinds all have working specs; planes glide.
	for base: String in ["motorcycle", "spacecar", "aeroplane", "bus", "tractor", "dragster"]:
		var spec := VehicleSpecs.make(base)
		_check(spec.wheel_xs.size() >= 2 and spec.max_spin > 0.0, "%s has a valid spec" % base)
	_check(VehicleSpecs.make("aeroplane").air_lift > 0.0, "planes glide on their wings")
	_check(VehicleSpecs.make("hatchback").air_lift == 0.0, "ordinary cars do not glide")
	# Endless level challenges: three per level from level 2, deterministic, growing rewards.
	var first := CatalogGen.level_challenges(2)
	_check(first["order"].size() == 3, "three challenges per level")
	_check(int(first["challenges"]["lc_2_0"]["reward"]["coins"]) == 5000, "the first level challenge pays 5000 coins")
	var again := CatalogGen.level_challenges(2)
	_check(again["challenges"]["lc_2_1"]["reward"]["coins"] == first["challenges"]["lc_2_1"]["reward"]["coins"], "level challenges are deterministic")
	_check(int(CatalogGen.level_challenges(50)["challenges"]["lc_50_0"]["reward"]["coins"]) > 10000, "later challenges pay far more")
	_check(CatalogGen.is_level_challenge("lc_12_2"), "level challenge id recognised")
	_check(not CatalogGen.is_level_challenge("first_km") and not CatalogGen.is_level_challenge("lc_x_1"), "plain ids are not level challenges")
	var upto := Catalog.challenges_up_to(4)
	_check(upto.has("first_km") and upto.has("lc_2_0") and upto.has("lc_4_2") and not upto.has("lc_5_0"), "challenges appear as you level up")
	# Real recordings where we have them, synthesized fallbacks where we do not.
	_check(SfxBank.build(&"crash") is AudioStreamOggVorbis, "crash uses a real recording")
	_check(SfxBank.build(&"brake_squeal") is AudioStreamOggVorbis, "brakes use a real recording")
	_check(SfxBank.build(&"shift") is AudioStreamOggVorbis, "gear shift uses a real recording")
	_check(SfxBank.build(&"coin") is AudioStreamOggVorbis, "coin uses a real recording")
	_check(Weather._stream("amb_0") is AudioStreamOggVorbis, "meadow ambience is a real recording")
	_check(Weather._stream("thunder") is AudioStreamOggVorbis, "thunder is a real recording")
	_check(EngineBank.SETS.has("ev0") and EngineBank.FUNDAMENTALS.has(6), "electric engine set exists")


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
