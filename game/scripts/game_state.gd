extends Node
## Autoload "GameState": everything the player keeps between runs, saved to user://save.cfg.
##
## Coins, owned vehicles and stages, upgrade levels, the selected vehicle and stage, best
## distances and the settings. Every change saves immediately. Reads never throw: a missing file
## starts a fresh game and a damaged one is copied aside (save.corrupt.cfg) and then ignored.
##
## Save layout (ConfigFile): [meta] [owned] [upgrades.<vehicle>] [best.<stage>] [stats] [settings].
## An old file that only has [run] best=... is migrated to the Meadow / Hatchback best.

signal coins_changed(coins: int)
signal progress_changed
signal settings_changed

const SAVE_PATH := "user://save.cfg"
const SAVE_VERSION := 1
const START_VEHICLE := "hatchback"
const START_STAGE := "meadow"
const LEGACY_SECTION := "run"
const LEGACY_KEY := "best"

## Menu screen to open the next time the menu loads ("main", "garage", "stages", "settings").
var pending_screen := ""
## Where the save lives. Tests point this somewhere else before calling load_game().
var save_path := SAVE_PATH

var coins: int:
	get:
		return _coins
var selected_vehicle: String:
	get:
		return _selected_vehicle
var selected_stage: String:
	get:
		return _selected_stage
var music_on: bool:
	get:
		return _music_on
var sfx_on: bool:
	get:
		return _sfx_on
var runs_played: int:
	get:
		return _runs
var total_distance_m: float:
	get:
		return _total_distance
var total_coins_earned: int:
	get:
		return _total_coins

var _coins := 0
var _selected_vehicle := START_VEHICLE
var _selected_stage := START_STAGE
var _owned_vehicles := {}
var _owned_stages := {}
var _perks := {"autopilot": true}
var _upgrades := {}
var _autos := {}
var _challenges := {}
var _best := {}
var _odometer := {}
var _runs := 0
var _total_distance := 0.0
var _total_coins := 0
var _music_on := true
var _sfx_on := true
var _hq_audio := true


func _ready() -> void:
	load_game()
	AudioBuses.set_music_enabled(_music_on)
	AudioBuses.set_sfx_enabled(_sfx_on)


# Coins

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	_coins += amount
	coins_changed.emit(_coins)
	save_game()


func can_afford(price: int) -> bool:
	return price <= _coins


# Vehicles and stages

func owns_vehicle(vehicle_id: String) -> bool:
	return _owned_vehicles.has(vehicle_id)


## Every owned vehicle id, including apex variants won in challenges.
func owned_vehicle_ids() -> Array[String]:
	var ids: Array[String] = []
	for id: Variant in _owned_vehicles:
		ids.append(str(id))
	return ids


func owns_stage(stage_id: String) -> bool:
	return _owned_stages.has(stage_id)


## Returns true if the vehicle was bought. False if unknown, already owned or too expensive.
func level() -> int:
	return Catalog.level_for_distance(_total_distance)


func is_reward_car(vehicle_id: String) -> bool:
	return Catalog.vehicle_data(vehicle_id).has("reward")


func required_level(vehicle_id: String) -> int:
	return int(Catalog.vehicle_data(vehicle_id).get("min_level", 1))


func challenge_done(challenge_id: String) -> bool:
	return _challenges.has(challenge_id)


## Checks a finished run against every open challenge and pays the rewards. `stats` has
## stage, distance, coins, bonuses, tricks and near_misses. Returns one sentence per completed challenge.
func complete_challenges(stats: Dictionary) -> Array[String]:
	var notes: Array[String] = []
	var open := Catalog.challenges_up_to(level())
	for id: String in open:
		if challenge_done(id):
			continue
		var data: Dictionary = open[id]
		if data.has("stage") and data["stage"] != stats.get("stage", ""):
			continue
		if float(stats.get(data["metric"], 0)) < float(data["target"]):
			continue
		_challenges[id] = true
		var reward: Dictionary = data["reward"]
		if reward.has("coins"):
			_coins += int(reward["coins"])
			notes.append(Loc.t("Challenge complete: %s. You win %d coins.") % [Loc.t(data["name"]), int(reward["coins"])])
		else:
			var car := str(reward["car"])
			_owned_vehicles[car] = true
			notes.append(Loc.t("Challenge complete: %s. You win the %s.") % [Loc.t(data["name"]), Loc.t(str(Catalog.vehicle_data(car)["name"]))])
	if not notes.is_empty():
		_commit()
	return notes


func buy_vehicle(vehicle_id: String) -> bool:
	if Catalog.vehicle_data(vehicle_id).is_empty() or owns_vehicle(vehicle_id):
		return false
	if is_reward_car(vehicle_id) or level() < required_level(vehicle_id):
		return false
	var price: int = Catalog.vehicle_data(vehicle_id)["price"]
	if not can_afford(price):
		return false
	_coins -= price
	_owned_vehicles[vehicle_id] = true
	_commit()
	return true


func owns_perk(perk_id: String) -> bool:
	return bool(_perks.get(perk_id, false))


func buy_perk(perk_id: String) -> bool:
	if not Catalog.PERKS.has(perk_id) or owns_perk(perk_id):
		return false
	var price: int = Catalog.PERKS[perk_id]["price"]
	if not can_afford(price):
		return false
	_coins -= price
	_perks[perk_id] = true
	_commit()
	return true


func has_automatic(vehicle_id: String) -> bool:
	if Catalog.vehicle_data(vehicle_id).is_empty():
		return false
	return Catalog.vehicle_data(vehicle_id).get("gearbox", "manual") == "auto" or _autos.has(vehicle_id)


## Buys the automatic gearbox for one owned manual car.
func buy_automatic(vehicle_id: String) -> bool:
	if not owns_vehicle(vehicle_id) or has_automatic(vehicle_id):
		return false
	var price := Gearbox.gearbox_cost(vehicle_id)
	if not can_afford(price):
		return false
	_coins -= price
	_autos[vehicle_id] = true
	_commit()
	return true


func buy_stage(stage_id: String) -> bool:
	if not Catalog.STAGES.has(stage_id) or owns_stage(stage_id):
		return false
	var price: int = Catalog.STAGES[stage_id]["price"]
	if not can_afford(price):
		return false
	_coins -= price
	_owned_stages[stage_id] = true
	_commit()
	return true


func select_vehicle(vehicle_id: String) -> bool:
	if not owns_vehicle(vehicle_id):
		return false
	_selected_vehicle = vehicle_id
	_commit(false)
	return true


func select_stage(stage_id: String) -> bool:
	if not owns_stage(stage_id):
		return false
	_selected_stage = stage_id
	_commit(false)
	return true


# Upgrades

func upgrade_level(vehicle_id: String, key: String) -> int:
	var levels: Dictionary = _upgrades.get(vehicle_id, {})
	return int(levels.get(key, 0))


## A copy with every upgrade key: {"engine": 0, "suspension": 0, "tyres": 0, "fuel": 0}.
func upgrades_for(vehicle_id: String) -> Dictionary:
	var levels := {}
	for key: String in Catalog.UPGRADE_KEYS:
		levels[key] = upgrade_level(vehicle_id, key)
	return levels


## Coins for the next level of this upgrade, or -1 when it is already at the maximum.
func next_upgrade_cost(vehicle_id: String, key: String) -> int:
	var level := upgrade_level(vehicle_id, key)
	if level >= Catalog.MAX_UPGRADE_LEVEL:
		return -1
	return Catalog.upgrade_cost(vehicle_id, level, key)


## Buys one level. Needs an owned vehicle, a known key, a level below the cap and enough coins.
func upgrade(vehicle_id: String, key: String) -> bool:
	if not owns_vehicle(vehicle_id) or not Catalog.UPGRADE_KEYS.has(key):
		return false
	var cost := next_upgrade_cost(vehicle_id, key)
	if cost < 0 or not can_afford(cost):
		return false
	_coins -= cost
	var levels: Dictionary = _upgrades.get(vehicle_id, {})
	levels[key] = upgrade_level(vehicle_id, key) + 1
	_upgrades[vehicle_id] = levels
	_commit()
	return true


# Runs

## Best distance in metres for this stage and vehicle (0 if never driven).
func best_for(stage_id: String, vehicle_id: String) -> float:
	var per_vehicle: Dictionary = _best.get(stage_id, {})
	return float(per_vehicle.get(vehicle_id, 0.0))


## Stores a finished run. Returns true when distance_m beats the stored best.
## It updates the best distance and the lifetime stats only; it never changes the coin
## balance. The caller adds the coins with add_coins().
func record_run(stage_id: String, vehicle_id: String, distance_m: float, coins_earned: int) -> bool:
	if not Catalog.STAGES.has(stage_id) or Catalog.vehicle_data(vehicle_id).is_empty():
		push_error("record_run: unknown stage '%s' or vehicle '%s'" % [stage_id, vehicle_id])
		return false
	var distance := maxf(distance_m, 0.0)
	var is_new_best := distance > best_for(stage_id, vehicle_id)
	if is_new_best:
		var per_vehicle: Dictionary = _best.get(stage_id, {})
		per_vehicle[vehicle_id] = distance
		_best[stage_id] = per_vehicle
	_runs += 1
	_total_distance += distance
	_total_coins += maxi(coins_earned, 0)
	_odometer[vehicle_id] = float(_odometer.get(vehicle_id, 0.0)) + distance
	_commit(false)
	return is_new_best


## Lifetime meters driven with one car (its odometer).
func odometer_for(vehicle_id: String) -> float:
	return float(_odometer.get(vehicle_id, 0.0))


## Wipes coins, vehicles, stages, upgrades, bests and stats. Settings are kept.
func reset_progress() -> void:
	_reset_progress_state()
	_commit()


# Settings

func set_music(enabled: bool) -> void:
	if enabled == _music_on:
		return
	_music_on = enabled
	AudioBuses.set_music_enabled(enabled)
	settings_changed.emit()
	save_game()


func set_sfx(enabled: bool) -> void:
	if enabled == _sfx_on:
		return
	_sfx_on = enabled
	AudioBuses.set_sfx_enabled(enabled)
	settings_changed.emit()
	save_game()


## Whether downloaded HQ engine sounds are used when present (default on).
func use_hq_audio() -> bool:
	return _hq_audio


func set_hq_audio(enabled: bool) -> void:
	if enabled == _hq_audio:
		return
	_hq_audio = enabled
	EngineBank.use_hq = enabled
	settings_changed.emit()
	save_game()


## Returns the screen the menu should open on, once. Empty means the main screen.
func take_pending_screen() -> String:
	var screen := pending_screen
	pending_screen = ""
	return screen if not screen.is_empty() else "main"


# Save and load

## Writes the save file (to a temporary file first, then renamed over the real one).
func save_game() -> bool:
	var file := ConfigFile.new()
	_write_meta(file)
	_write_owned(file)
	_write_upgrades(file)
	_write_best(file)
	for vehicle_id: String in _odometer:
		file.set_value("odometer", vehicle_id, snappedf(float(_odometer[vehicle_id]), 0.1))
	file.set_value("stats", "runs", _runs)
	file.set_value("stats", "total_distance", _total_distance)
	file.set_value("stats", "total_coins", _total_coins)
	file.set_value("settings", "music", _music_on)
	file.set_value("settings", "sfx", _sfx_on)
	file.set_value("settings", "hq_audio", _hq_audio)
	var temp_path := save_path + ".tmp"
	var error := file.save(temp_path)
	if error == OK:
		error = DirAccess.rename_absolute(temp_path, save_path)
	if error != OK:
		push_error("Could not save progress: %s" % error_string(error))
		return false
	return true


## Reads the save file. Missing or damaged files give a fresh game; bad values are repaired.
func load_game() -> void:
	_reset_progress_state()
	_music_on = true
	_sfx_on = true
	_hq_audio = true
	if not FileAccess.file_exists(save_path):
		_announce()
		return
	var file := ConfigFile.new()
	var error := file.load(save_path)
	if error != OK:
		_set_corrupt_file_aside(error)
		_announce()
		return
	if file.has_section("meta"):
		_read_progress(file)
	else:
		_migrate_legacy(file)
	_announce()


func _commit(coins_changed_too: bool = true) -> void:
	if coins_changed_too:
		coins_changed.emit(_coins)
	progress_changed.emit()
	save_game()


func _announce() -> void:
	coins_changed.emit(_coins)
	progress_changed.emit()
	settings_changed.emit()


func _reset_progress_state() -> void:
	_coins = 0
	_selected_vehicle = START_VEHICLE
	_selected_stage = START_STAGE
	_owned_vehicles = {START_VEHICLE: true}
	_owned_stages = {START_STAGE: true}
	_perks = {"autopilot": true}
	_upgrades = {}
	_autos = {}
	_challenges = {}
	_best = {}
	_odometer = {}
	_runs = 0
	_total_distance = 0.0
	_total_coins = 0


func _set_corrupt_file_aside(error: int) -> void:
	var backup := save_path.get_basename() + ".corrupt.cfg"
	DirAccess.copy_absolute(save_path, backup)
	push_warning("Save file unreadable (%s). Starting fresh; the old file is kept at %s." % [error_string(error), backup])


func _migrate_legacy(file: ConfigFile) -> void:
	var legacy := _to_float(file.get_value(LEGACY_SECTION, LEGACY_KEY, 0.0))
	if legacy > 0.0:
		_best[START_STAGE] = {START_VEHICLE: legacy}


# Reading

func _read_progress(file: ConfigFile) -> void:
	_coins = maxi(_to_int(file.get_value("meta", "coins", 0)), 0)
	for id in _valid_ids(file.get_value("owned", "vehicles", []), Catalog.VEHICLES):
		_owned_vehicles[id] = true
	for id in _valid_ids(file.get_value("owned", "stages", []), Catalog.STAGES):
		_owned_stages[id] = true
	_perks = {"autopilot": true}
	var saved_perks: Variant = file.get_value("owned", "perks", [])
	if saved_perks is Array:
		for id: Variant in saved_perks:
			if Catalog.PERKS.has(str(id)):
				_perks[str(id)] = true
	var vehicle := str(file.get_value("meta", "vehicle", START_VEHICLE))
	_selected_vehicle = vehicle if owns_vehicle(vehicle) else START_VEHICLE
	var stage := str(file.get_value("meta", "stage", START_STAGE))
	_selected_stage = stage if owns_stage(stage) else START_STAGE
	_read_upgrades(file)
	for id in _valid_ids(file.get_value("owned", "autos", []), Catalog.VEHICLES):
		_autos[id] = true
	for id in _valid_ids(file.get_value("owned", "challenges", []), Catalog.CHALLENGES):
		_challenges[id] = true
	var saved_challenges: Variant = file.get_value("owned", "challenges", [])
	if saved_challenges is Array:
		for id: Variant in saved_challenges:
			if CatalogGen.is_level_challenge(str(id)):
				_challenges[str(id)] = true
	if file.has_section("odometer"):
		for vehicle_id: String in file.get_section_keys("odometer"):
			var meters := _to_float(file.get_value("odometer", vehicle_id, 0.0))
			if meters > 0.0:
				_odometer[vehicle_id] = meters
	_read_best(file)
	_runs = maxi(_to_int(file.get_value("stats", "runs", 0)), 0)
	_total_distance = maxf(_to_float(file.get_value("stats", "total_distance", 0.0)), 0.0)
	_total_coins = maxi(_to_int(file.get_value("stats", "total_coins", 0)), 0)
	_music_on = bool(file.get_value("settings", "music", true))
	_sfx_on = bool(file.get_value("settings", "sfx", true))
	_hq_audio = bool(file.get_value("settings", "hq_audio", true))
	EngineBank.use_hq = _hq_audio


func _read_upgrades(file: ConfigFile) -> void:
	var ids: Array[String] = []
	for id: String in Catalog.VEHICLES:
		ids.append(id)
	for section: String in file.get_sections():
		if section.begins_with("upgrades.") and not ids.has(section.trim_prefix("upgrades.")):
			ids.append(section.trim_prefix("upgrades."))
	for vehicle_id: String in ids:
		var section := "upgrades." + vehicle_id
		var levels := {}
		for key: String in Catalog.UPGRADE_KEYS:
			var level := _to_int(file.get_value(section, key, 0))
			levels[key] = clampi(level, 0, Catalog.MAX_UPGRADE_LEVEL)
		_upgrades[vehicle_id] = levels


func _read_best(file: ConfigFile) -> void:
	for stage_id: String in Catalog.STAGES:
		var section := "best." + stage_id
		var per_vehicle := {}
		var keys: Array[String] = []
		if file.has_section(section):
			for key: String in file.get_section_keys(section):
				keys.append(key)
		for vehicle_id: String in keys:
			var distance := _to_float(file.get_value(section, vehicle_id, 0.0))
			if distance > 0.0:
				per_vehicle[vehicle_id] = distance
		if not per_vehicle.is_empty():
			_best[stage_id] = per_vehicle


## Keeps only the ids that exist in `known` (a catalog dictionary).
func _valid_ids(value: Variant, known: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	if typeof(value) != TYPE_ARRAY and typeof(value) != TYPE_PACKED_STRING_ARRAY:
		return ids
	for item in value:
		var id := str(item)
		if known.has(id) and not ids.has(id):
			ids.append(id)
	return ids


func _to_int(value: Variant) -> int:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return int(value)
	return 0


func _to_float(value: Variant) -> float:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return float(value)
	return 0.0


# Writing

func _write_meta(file: ConfigFile) -> void:
	file.set_value("meta", "version", SAVE_VERSION)
	file.set_value("meta", "coins", _coins)
	file.set_value("meta", "vehicle", _selected_vehicle)
	file.set_value("meta", "stage", _selected_stage)


func _write_owned(file: ConfigFile) -> void:
	file.set_value("owned", "vehicles", _owned_vehicles.keys())
	file.set_value("owned", "stages", _owned_stages.keys())
	file.set_value("owned", "perks", _perks.keys())
	file.set_value("owned", "autos", _autos.keys())
	file.set_value("owned", "challenges", _challenges.keys())


func _write_upgrades(file: ConfigFile) -> void:
	for vehicle_id: String in Catalog.VEHICLES:
		for key: String in Catalog.UPGRADE_KEYS:
			file.set_value("upgrades." + vehicle_id, key, upgrade_level(vehicle_id, key))


func _write_best(file: ConfigFile) -> void:
	for stage_id: String in _best:
		var per_vehicle: Dictionary = _best[stage_id]
		for vehicle_id: String in per_vehicle:
			file.set_value("best." + stage_id, vehicle_id, per_vehicle[vehicle_id])
