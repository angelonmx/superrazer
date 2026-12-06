extends Node2D
## Demo run: drive as far as possible before the dummy's head hits or fuel runs out.
##
## Test modes (debug only): `--autodrive` or a `user://autodrive` file lets a bot drive;
## `--bench` or a `user://bench` file adds three bot vehicles and never ends the run.

const FUEL_SECONDS := 45.0
const PX_PER_M := 100.0
const START_X := 500.0
const RESULTS_DELAY := 0.9
const SLOW_MOTION := 0.35
const TURBO_SECONDS := 3.0
const TURBO_COOLDOWN := 7.0
const TURBO_ACCEL := 1100.0
const SUPER_BONUS_COINS := 100
## Bonus pickups by kind; repeats set how often each turns up. 3 in 8 are bad.
const BONUS_TABLE := [0, 0, 0, 1, 1, 2, 2, 3, 4, 5]
const BOOST_SECONDS := 6.0
const TANK_LITRES := 40.0
const SLOW_SECONDS := 6.0
const SWIPE_PIXELS := 150.0
const LANE_SWIPE_PIXELS := 50.0
const BRAKE_DRAG_PIXELS := 60.0
const LANE_REPEAT_SECONDS := 0.6
const BRAKE_TAP_SECONDS := 0.7
const LANE_PAN := 0.85
const BENCH_BOTS := 3
const PERF_WINDOW := 5.0
const STUCK_SPEED := 40.0
const STUCK_SECONDS := 3.0
const LAG_BEHIND := 1800.0
const SHAKE_DECAY := 40.0
const CRASH_SHAKE := 16.0

var _terrain: Terrain
var _car: Vehicle
var _bots: Array[Vehicle] = []
var _stuck := {}
var _cam: Camera2D
var _hud: Hud
var _stunts: Stunts
var _shake := 0.0
var _fuel := 1.0
var _coins := 0
var _bonuses := 0
var _tricks := 0
var _near_misses := 0
var _boost_left := 0.0
var _two_start := 0.0
var _two_moved := false
var _prev_gas := false
var _brake_snd := 0.0
var _pop_cool := 0.0
var _slow_left := 0.0
var _near_chain := 0
var _last_near := -100.0
var _best := 0.0
var _running := true
var _stopped_for := 0.0
var _touches := {}
var _was_grounded := true
var _tilt: TiltCue
var _road: RoadEvents
var _pan := 0.0
var _start_pos := {}
var _cur_pos := {}
var _gesture_done := false
var _accel := false
var _brake_hold := false
var _lane_timer := 0.0
var _brake_time := 0.0
var _lane := 0
var _autopilot := false
var _turbo_left := 0.0
var _turbo_cool := 0.0
var _next_km := 100
var _fuel_warned := 0
var _air_since := 0.0
var _last_vy := 0.0
var _coin_chain := 0
var _last_coin_time := -10.0
var _autodrive := false
var _bench := false
var _ticks := 0
var _perf_frames := 0
var _perf_time := 0.0
var _perf_worst := 0.0


func _ready() -> void:
	Lane.current = 0
	var args := OS.get_cmdline_user_args()
	_bench = args.has("--bench") or FileAccess.file_exists("user://bench")
	_autodrive = _bench or args.has("--autodrive") or FileAccess.file_exists("user://autodrive")
	_best = GameState.best_for(GameState.selected_stage, GameState.selected_vehicle)
	var stage_id: String = GameState.selected_stage
	Sfx.warm_up()
	ScreenMusic.shared().play_track("race")
	_apply_stage_gravity(stage_id)
	var backdrop := Backdrop.new()
	backdrop.configure(stage_id)
	add_child(backdrop)
	_terrain = Terrain.new()
	_terrain.configure(stage_id)
	_terrain.chunk_created.connect(_on_chunk_created)
	add_child(_terrain)
	_terrain.update(START_X)
	_car = _spawn_vehicle(START_X, _autodrive)
	_car.gearbox.shifted.connect(_on_shifted)
	if _bench:
		for i in BENCH_BOTS:
			_bots.append(_spawn_vehicle(START_X - 230.0 * (i + 1), true))
	if not _bench:
		StageLibrary.set_player_level(GameState.level())
		EngineBank.current_set = Catalog.engine_set_for(GameState.selected_vehicle)
		var engine := EngineSound.new()
		engine.pitch_bias = Catalog.engine_pitch_for(GameState.selected_vehicle)
		add_child(engine)
		engine.bind(_car)
		_tilt = TiltCue.new()
		add_child(_tilt)
		_road = RoadEvents.new()
		add_child(_road)
		_road.setup(_car, _terrain, _say)
		_road.near_miss.connect(_on_near_miss)
	_cam = Camera2D.new()
	_cam.position = _car.position + Vector2(240.0, -60.0)
	_cam.zoom = Vector2(1.25, 1.25)
	add_child(_cam)
	_cam.make_current()
	if not _bench:
		var weather := Weather.new()
		add_child(weather)
		weather.setup(_car, _terrain, _cam, stage_id, _say)
	_cam.reset_physics_interpolation()
	_hud = Hud.new()
	add_child(_hud)
	_stunts = Stunts.new()
	_stunts.trick_landed.connect(_on_trick_landed)
	add_child(_stunts)
	_stunts.watch(_car)


## Gravity lives in the physics space, which survives scene reloads, so it is set at every run start.
func _apply_stage_gravity(stage_id: String) -> void:
	var gravity: float = Catalog.STAGES[stage_id]["gravity"]
	var space := get_viewport().find_world_2d().space
	PhysicsServer2D.area_set_param(space, PhysicsServer2D.AREA_PARAM_GRAVITY, gravity)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_cur_pos[event.index] = event.position
		else:
			_cur_pos.erase(event.index)
		# Every finger change restarts the gesture from where the fingers are now.
		var before := _start_pos.size()
		var now_s := Time.get_ticks_msec() / 1000.0
		if event.pressed and _cur_pos.size() == 2:
			_two_start = now_s
			_two_moved = false
		elif not event.pressed and before == 2 and _cur_pos.size() == 1 and not _two_moved and not _gesture_done and now_s - _two_start < 0.35:
			_speak_status()
		_start_pos = _cur_pos.duplicate()
		_lane_timer = 0.0
		if _start_pos.is_empty():
			_gesture_done = false
	elif event is InputEventScreenDrag:
		_cur_pos[event.index] = event.position
		if _start_pos.has(event.index) and (_start_pos[event.index] as Vector2).distance_to(event.position) > 40.0:
			_two_moved = true
		_check_swipes()


func _physics_process(delta: float) -> void:
	var body := _car.chassis
	_brake_time = maxf(_brake_time - delta, 0.0)
	_tick_finger(delta)
	var gas := _accel or Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_UP)
	var brake := _brake_hold or _brake_time > 0.0 or Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_DOWN)
	if not _autodrive:
		_car.gas = gas and _running and _fuel > 0.0
		_car.brake = brake and _running
	_hud.set_pedals(_car.gas, _car.brake)
	_landing_sound(delta, body)
	_car.autopilot = _autopilot and _fuel > 0.0 and _running
	_tick_turbo(delta, body)
	_tick_bonus_effects(delta, body)
	_tick_car_sounds(delta, body)
	_update_pan(delta)
	if _tilt != null and _running:
		_tilt.update(body.rotation, body.angular_velocity, _car.grounded == 0, delta)
	elif _tilt != null:
		_tilt.update(0.0, 0.0, false, delta)
	if _running and not _bench:
		_tick_run(delta, body)
	if _bench:
		_tick_bench(delta)
	_terrain.update(body.global_position.x)
	_follow(delta, body)
	_ticks += 1
	if _autodrive and not _bench and _ticks % 120 == 0:
		print("t=%ds x=%.0f y=%.0f v=%.0f rot=%.2f grounded=%d" % [_ticks / 120, body.global_position.x, body.global_position.y, body.linear_velocity.length(), body.rotation, _car.grounded])


## Hold-and-drag steering. One finger on the screen means go. Keep it still and the car stays in
## its lane. Move it left or right from where it landed and the lane changes, again and again while
## it stays moved; move it back and the lane changes back. Move it down to brake, back up to go.
## Two fingers moving up toggle the autopilot, down fire the turbo. Three fingers moving up shift up,
## down shift down (manual cars).
func _check_swipes() -> void:
	if _gesture_done or not _running or _start_pos.size() < 2:
		return
	var ids: Array = _start_pos.keys()
	var used := mini(ids.size(), 3)
	var total := Vector2.ZERO
	for id: Variant in ids.slice(0, used):
		total += (_cur_pos[id] as Vector2) - (_start_pos[id] as Vector2)
	total /= float(used)
	if absf(total.y) < SWIPE_PIXELS or absf(total.y) < absf(total.x):
		return
	_gesture_done = true
	if used >= 3:
		_shift(total.y < 0.0)
	elif total.y < 0.0:
		_toggle_autopilot()
	else:
		_fire_turbo()


func _tick_finger(delta: float) -> void:
	_accel = not _start_pos.is_empty()
	_brake_hold = false
	if _start_pos.size() != 1:
		return
	var id: Variant = _start_pos.keys()[0]
	var offset: Vector2 = (_cur_pos[id] as Vector2) - (_start_pos[id] as Vector2)
	if offset.y > BRAKE_DRAG_PIXELS and offset.y > absf(offset.x) * 0.6:
		_brake_hold = true
		_accel = false
	_lane_timer = maxf(_lane_timer - delta, 0.0)
	if absf(offset.x) > LANE_SWIPE_PIXELS:
		if _lane_timer <= 0.0:
			_change_lane(1 if offset.x > 0.0 else -1)
			_lane_timer = LANE_REPEAT_SECONDS
	else:
		_lane_timer = 0.0


## Two-finger tap: speaks speed, gear and fuel.
func _speak_status() -> void:
	if not _running:
		return
	var kmh := int(roundf(_car.chassis.linear_velocity.length() / 100.0 * 3.6))
	var tank := TANK_LITRES * Catalog.upgrade_effect("fuel", GameState.upgrade_level(GameState.selected_vehicle, "fuel"))
	var percent := int(roundf(_fuel * 100.0))
	var litres := int(roundf(_fuel * tank))
	ScreenReader.speak(Loc.t("%d kilometers per hour, gear %d, fuel %d percent, %d liters") % [kmh, _car.gearbox.gear, percent, litres], true)


func _shift(up: bool) -> void:
	var box := _car.gearbox
	if box.automatic or _car.autopilot:
		_say("Automatic gearbox")
		return
	var ok := box.shift_up() if up else box.shift_down()
	if ok:
		_say(Loc.t("Gear %d") % box.gear)
	else:
		Sfx.play_out_of_fuel()
		_say("Top gear" if up else "First gear")


func _set_accelerating(on: bool) -> void:
	_accel = on


func _change_lane(step: int) -> void:
	var target := clampi(_lane + step, -1, 1)
	if target == _lane:
		Sfx.play_out_of_fuel()
		return
	_lane = target
	Lane.current = target
	get_tree().call_group("lane_bodies", "apply_lane")
	Sfx.play_trick(0)
	_say(Lane.name_of(target))


func _say(text: String) -> void:
	if ScreenReader.callouts:
		ScreenReader.speak(text, true)


func _toggle_autopilot() -> void:
	if not GameState.owns_perk("autopilot"):
		_say("You do not have the autopilot. Buy it in the shop.")
		return
	_autopilot = not _autopilot
	Sfx.play_trick(1 if _autopilot else 0)
	_say("Autopilot on." if _autopilot else "Autopilot off.")


func _fire_turbo() -> void:
	var body_for_turbo := _car.chassis
	if not GameState.owns_perk("turbo"):
		_say("You do not have the turbo. Buy it in the shop.")
		return
	if _turbo_left > 0.0:
		return
	if _turbo_cool > 0.0:
		_say("Turbo recharging.")
		return
	_turbo_left = TURBO_SECONDS
	Sfx.play_turbo_bang()
	body_for_turbo.apply_central_impulse(body_for_turbo.global_transform.x * body_for_turbo.mass * 500.0 * _turbo_kit())
	_say("Turbo!")


func _turbo_kit() -> float:
	return Catalog.upgrade_effect("turbo_kit", GameState.upgrade_level(GameState.selected_vehicle, "turbo_kit"))


func _tick_turbo(delta: float, body: RigidBody2D) -> void:
	if _turbo_left > 0.0 and _running:
		_turbo_left -= delta
		body.apply_central_force(body.global_transform.x * body.mass * TURBO_ACCEL * _turbo_kit())
		if _turbo_left <= 0.0:
			_turbo_cool = TURBO_COOLDOWN / _turbo_kit()
	elif _turbo_cool > 0.0:
		_turbo_cool -= delta
		if _turbo_cool <= 0.0:
			Sfx.play_coin(3)
			_say("Turbo ready.")


func _announce_progress() -> void:
	var meters := int(_distance())
	if meters >= _next_km:
		_say(Loc.t("%d meters") % (meters / 100 * 100))
		_next_km = meters / 100 * 100 + 100
	if _fuel < 0.1 and _fuel_warned < 2:
		_fuel_warned = 2
		Sfx.play_out_of_fuel()
		_say("Fuel almost empty.")
	elif _fuel < 0.25 and _fuel_warned < 1:
		_fuel_warned = 1
		_say("Low fuel.")
	elif _fuel > 0.4:
		_fuel_warned = 0


## The engine sits in the car's lane: left lane pans it left, right lane pans it right.
func _update_pan(delta: float) -> void:
	var target := 0.0
	if ScreenReader.spatial_audio and _running:
		target = float(_lane) * LANE_PAN
	_pan = move_toward(_pan, target, 5.0 * delta)
	AudioBuses.set_engine_pan(_pan)


func _landing_sound(delta: float, body: RigidBody2D) -> void:
	var grounded := _car.grounded > 0
	if grounded:
		if not _was_grounded and _air_since > 0.15 and _running:
			Sfx.play_landing(clampf(_last_vy / 900.0, 0.0, 1.0))
		_air_since = 0.0
	else:
		_air_since += delta
		_last_vy = maxf(body.linear_velocity.y, 0.0)
	_was_grounded = grounded


func _process(delta: float) -> void:
	_hud.set_stats(_distance(), maxf(_best, _distance()), _coins, _fuel)
	if OS.is_debug_build():
		_log_perf(delta)


func _log_perf(delta: float) -> void:
	_perf_frames += 1
	_perf_time += delta
	_perf_worst = maxf(_perf_worst, delta)
	if _perf_time < PERF_WINDOW:
		return
	print("PERF fps=%.1f worst_ms=%.1f physics_ms=%.2f process_ms=%.2f vehicles=%d x=%.0f" % [
		_perf_frames / _perf_time, _perf_worst * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		1 + _bots.size(), _car.chassis.global_position.x])
	_perf_frames = 0
	_perf_time = 0.0
	_perf_worst = 0.0


func _spawn_vehicle(x: float, bot: bool) -> Vehicle:
	var vehicle := Vehicle.new()
	vehicle.is_bot = bot
	if not bot or _autodrive:
		var id: String = GameState.selected_vehicle
		vehicle.setup(id, GameState.upgrades_for(id), GameState.has_automatic(id))
	vehicle.position = Vector2(x, _terrain.height_at(x) - 80.0)
	vehicle.crashed.connect(_on_crashed.bind(vehicle))
	add_child(vehicle)
	return vehicle


func _tick_run(delta: float, body: RigidBody2D) -> void:
	_announce_progress()
	_fuel = maxf(_fuel - delta / (_car.fuel_seconds() * (1.3 if GameState.owns_perk("fuel_saver") else 1.0)), 0.0)
	if _fuel <= 0.0:
		_stopped_for = _stopped_for + delta if body.linear_velocity.length() < 30.0 else 0.0
		if _stopped_for > 1.2:
			Sfx.play_out_of_fuel()
			_end_run("OUT OF FUEL")
	if body.global_position.y > _terrain.height_at(body.global_position.x) + 500.0:
		_end_run("CRASHED!")


## Keeps every benchmark vehicle moving: one that is stuck or far behind is put back.
func _tick_bench(delta: float) -> void:
	var lead_x := _car.chassis.global_position.x
	for i in _bots.size():
		var bot := _bots[i]
		var body := bot.chassis
		var slow := body.linear_velocity.length() < STUCK_SPEED
		_stuck[bot] = _stuck.get(bot, 0.0) + delta if slow else 0.0
		if _stuck[bot] > STUCK_SECONDS or body.global_position.x < lead_x - LAG_BEHIND:
			_stuck.erase(bot)
			bot.queue_free()
			_bots[i] = _spawn_vehicle(lead_x - 260.0 * (i + 1), true)
	var slow_lead := _car.chassis.linear_velocity.length() < STUCK_SPEED
	_stuck[_car] = _stuck.get(_car, 0.0) + delta if slow_lead else 0.0
	if _stuck[_car] > STUCK_SECONDS:
		_respawn_lead()


func _respawn_lead() -> void:
	_stuck.erase(_car)
	var x := _car.chassis.global_position.x + 200.0
	_car.queue_free()
	_car = _spawn_vehicle(x, true)
	_stunts.watch(_car)


func _follow(delta: float, body: RigidBody2D) -> void:
	var v := body.linear_velocity
	var target := body.global_position + Vector2(240.0 + v.x * 0.28, -60.0 + clampf(v.y * 0.1, -80.0, 120.0))
	_cam.global_position = _cam.global_position.lerp(target, 1.0 - exp(-5.0 * delta))
	_shake = move_toward(_shake, 0.0, SHAKE_DECAY * delta)
	_cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	var zoom := lerpf(1.25, 0.9, clampf(v.length() / 1500.0, 0.0, 1.0))
	_cam.zoom = _cam.zoom.lerp(Vector2(zoom, zoom), 1.0 - exp(-2.0 * delta))


func _distance() -> float:
	return maxf((_car.chassis.global_position.x - START_X) / PX_PER_M, 0.0)


func _is_gas_side(point: Vector2) -> bool:
	return point.x >= get_viewport_rect().size.x * 0.5


func _on_chunk_created(chunk: Node2D, index: int) -> void:
	var x0 := index * Terrain.CHUNK_WIDTH
	for group in 1:
		var group_x := x0 + 1100.0
		if group_x < START_X + 700.0:
			continue
		for k in 5:
			var x := group_x + k * 72.0
			var lift := 72.0 + sin(PI * k / 4.0) * 48.0
			_spawn_pickup(chunk, Pickup.COIN, Vector2(x, _terrain.height_at(x) - lift), _lane_of(index, 11))
	if index >= 2 and _road != null:
		for offset in [300.0, 2000.0]:
			if absi(hash(Vector2i(index, int(offset)))) % 3 == 0:
				var rock := Obstacle.new()
				var rx: float = x0 + offset
				rock.lane = _lane_of(index, int(offset) + 5)
				rock.position = Vector2(rx, _terrain.height_at(rx) - Obstacle.RADIUS * 0.3)
				chunk.add_child(rock)
				_road.add_obstacle(rock)
	if index > 0 and index % 6 == 4:
		var fuel_x := x0 + 1500.0
		_spawn_pickup(chunk, Pickup.FUEL, Vector2(fuel_x, _terrain.height_at(fuel_x) - 66.0), _lane_of(index, 23))
	if index >= 1 and absi(hash(Vector2i(index, 77))) % 4 != 0:
		var bonus_x := x0 + 700.0
		_spawn_pickup(chunk, Pickup.BONUS, Vector2(bonus_x, _terrain.height_at(bonus_x) - 90.0), _lane_of(index, 41))
	if index >= 1 and absi(hash(Vector2i(index, 78))) % 3 == 0:
		var bonus_x2 := x0 + 1900.0
		_spawn_pickup(chunk, Pickup.BONUS, Vector2(bonus_x2, _terrain.height_at(bonus_x2) - 110.0), _lane_of(index, 43))


## A stable lane (-1, 0 or 1) for things placed in a chunk.
func _lane_of(index: int, salt: int) -> int:
	return absi(hash(Vector2i(index, salt))) % 3 - 1


func _spawn_pickup(chunk: Node2D, kind: int, at: Vector2, lane: int = 0) -> void:
	var pickup := Pickup.new()
	pickup.lane = lane
	pickup.kind = kind
	if kind == Pickup.BONUS:
		pickup.sub = BONUS_TABLE[absi(hash(Vector2i(int(at.x), 91))) % BONUS_TABLE.size()]
	pickup.position = at
	pickup.collected.connect(_on_collected)
	chunk.add_child(pickup)


func _boosted(amount: int) -> int:
	return int(round(amount * 1.5)) if GameState.owns_perk("coin_boost") else amount


## A coin is worth anything from 1 to 1000 coins, mostly small.
func _random_coin() -> int:
	var r := randf()
	if r < 0.55:
		return randi_range(1, 15)
	if r < 0.82:
		return randi_range(15, 60)
	if r < 0.94:
		return randi_range(60, 200)
	if r < 0.99:
		return randi_range(200, 600)
	return randi_range(600, 1000)


func _on_collected(kind: int, sub: int) -> void:
	if kind == Pickup.COIN:
		var value := _boosted(_random_coin())
		Weather.dbg("coin %d" % value)
		_coins += value
		var now := Time.get_ticks_msec() / 1000.0
		_coin_chain = _coin_chain + 1 if now - _last_coin_time < 0.8 else 0
		_last_coin_time = now
		Sfx.play_coin(_coin_chain)
		if value >= 100:
			Sfx.play_trick(mini(value / 150, 4))
			_say(Loc.t("%d coins!") % value)
	elif kind == Pickup.BONUS:
		_collect_bonus(sub)
	else:
		Sfx.play_fuel()
		_fuel = 1.0
		_stopped_for = 0.0


func _collect_bonus(sub: int) -> void:
	Weather.dbg("bonus %d" % sub)
	match sub:
		Pickup.B_SUPER:
			_bonuses += 1
			_coins += _boosted(SUPER_BONUS_COINS * (2 if GameState.owns_perk("bonus_boost") else 1))
			Sfx.play_trick(3)
			_say("Super bonus!")
		Pickup.B_SPEED:
			_bonuses += 1
			_boost_left = BOOST_SECONDS
			Sfx.play_trick(4)
			_say("Speed boost!")
		Pickup.B_FUEL:
			_bonuses += 1
			_fuel = minf(_fuel + 0.5, 1.0)
			_stopped_for = 0.0
			Sfx.play_fuel()
			_say("Fuel bonus!")
		Pickup.B_SLOW:
			_slow_left = SLOW_SECONDS
			Sfx.play_out_of_fuel()
			_say("Heavy load! Slowing down.")
		Pickup.B_LEAK:
			_fuel = maxf(_fuel - 0.35, 0.02)
			Sfx.play_out_of_fuel()
			_say("Fuel leak!")
		Pickup.B_THIEF:
			var lost := mini(_coins, maxi(50, int(_coins * 0.3)))
			_coins -= lost
			Sfx.play_out_of_fuel()
			_say(Loc.t("Thief! You lose %d coins.") % lost)


## Speed boost pushes forward, heavy load drags back.
## Exhaust pops and backfires (only with the Exhaust upgrade) and brake squeal.
func _tick_car_sounds(delta: float, body: RigidBody2D) -> void:
	if not _running:
		_prev_gas = false
		return
	var level := GameState.upgrade_level(GameState.selected_vehicle, "exhaust")
	_pop_cool -= delta
	if level > 0 and _prev_gas and not _car.gas and _car.spin_ratio() > 0.4 and _pop_cool <= 0.0:
		_pop_cool = 0.6
		var pops := randi_range(1, 1 + level / 3)
		Weather.dbg("pops %d" % pops)
		for i in pops:
			get_tree().create_timer(0.07 * i + randf() * 0.05).timeout.connect(Sfx.play_pop.bind(randf() < 0.1 * level))
	_prev_gas = _car.gas
	_brake_snd -= delta
	var speed := body.linear_velocity.x / 1400.0
	var slip := _car.slip_ratio()
	var hard_brake := _car.brake and speed > 0.12
	var sliding := slip > 0.58 and speed > 0.18
	if _car.grounded > 0 and (hard_brake or sliding) and _brake_snd <= 0.0:
		Sfx.play_brake(maxf(speed, slip))
		_brake_snd = 0.5


## An animal bumped the car: it spends a little fuel.
func animal_bite(amount: float) -> void:
	_fuel = maxf(_fuel - amount, 0.02)


func _on_shifted(_gear: int) -> void:
	Sfx.play_shift()
	var level := GameState.upgrade_level(GameState.selected_vehicle, "exhaust")
	if level >= 2 and _running and randf() < 0.15 * level:
		Sfx.play_pop(level >= 4)


func _tick_bonus_effects(delta: float, body: RigidBody2D) -> void:
	if _boost_left > 0.0 and _running:
		_boost_left -= delta
		body.apply_central_force(body.global_transform.x * body.mass * TURBO_ACCEL * 0.5)
	if _slow_left > 0.0 and _running:
		_slow_left -= delta
		body.apply_central_force(-body.linear_velocity * body.mass * 0.9)


## Passing a car in the next lane at close range pays a bonus. Chain them within 8 seconds for more.
func _on_near_miss(fast: bool) -> void:
	if not _running:
		return
	var now := Time.get_ticks_msec() / 1000.0
	_near_chain = _near_chain + 1 if now - _last_near < 8.0 else 1
	_last_near = now
	_near_misses += 1
	Weather.dbg("near miss")
	var pay := _boosted((40 if fast else 20) * mini(_near_chain, 5))
	_coins += pay
	Sfx.play_trick(mini(_near_chain, 4))
	if _near_chain > 1:
		_say(Loc.t("Near miss, chain %d, plus %d coins") % [_near_chain, pay])
	else:
		_say(Loc.t("Near miss, plus %d coins") % pay)


func _on_trick_landed(label: String, coins: int, combo: int) -> void:
	if not _running:
		return
	_tricks += 1
	_coins += _boosted(coins)
	Sfx.play_trick(combo)
	_hud.show_trick(label, coins, combo)
	_shake = maxf(_shake, 3.0 + combo)
	if _autodrive:
		print("TRICK %s +%d x%d" % [label, coins, combo])


func _on_crashed(vehicle: Vehicle) -> void:
	if _bench:
		if vehicle == _car:
			_respawn_lead.call_deferred()
		return
	if not _running or vehicle != _car:
		return
	if _autodrive:
		print("HEAD HIT at x=%.0f" % _car.chassis.global_position.x)
	Sfx.play_crash()
	Engine.time_scale = SLOW_MOTION
	_shake = CRASH_SHAKE
	_stunts.break_combo()
	_end_run("CRASHED!")


func _end_run(title: String) -> void:
	if not _running:
		return
	_running = false
	var distance := _distance()
	var is_best := GameState.record_run(GameState.selected_stage, GameState.selected_vehicle, distance, _coins)
	GameState.add_coins(_coins)
	var notes := GameState.complete_challenges({"stage": GameState.selected_stage, "distance": distance, "coins": _coins, "bonuses": _bonuses, "tricks": _tricks, "near_misses": _near_misses})
	await get_tree().create_timer(RESULTS_DELAY, true, false, true).timeout
	Engine.time_scale = 1.0
	var panel := ResultsPanel.new()
	add_child(panel)
	panel.show_results(title, distance, _coins, is_best)
	if not notes.is_empty():
		panel.add_notes(notes)
