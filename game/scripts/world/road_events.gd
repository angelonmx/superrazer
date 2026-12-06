class_name RoadEvents
extends Node
## Everything that happens on the road besides the terrain: the audio listener that follows the car,
## rocks that call out their distance, and traffic that comes and goes. Warnings are spoken through
## the `say` callable, with the side (right is ahead, left is behind).

signal near_miss(fast: bool)

const PX_PER_M := 100.0
const MAX_CARS := 3
const FIRST_CAR_AFTER_M := 40.0
const OBSTACLE_WARN_M := [50, 25]
const CAR_WARN_M := 40.0
const MIN_SAY_GAP := 1.1

var _car: Vehicle
var _terrain: Terrain
var _say: Callable
var _listener: AudioListener2D
var _obstacles: Array = []
var _cars: Array = []
var _spawn_timer := 6.0
var _last_say := -10.0


func setup(car: Vehicle, terrain: Terrain, say: Callable) -> void:
	_car = car
	_terrain = terrain
	_say = say
	_listener = AudioListener2D.new()
	add_child(_listener)
	_listener.make_current()


func add_obstacle(obstacle: Node2D) -> void:
	_obstacles.append(obstacle)


func traffic_count() -> int:
	return _cars.size()


func _physics_process(delta: float) -> void:
	if _car == null or not is_instance_valid(_car):
		return
	var px := _car.chassis.global_position.x
	_listener.global_position = _car.chassis.global_position
	Lane.listener = _car.chassis.global_position
	Lane.listener_velocity = _car.chassis.linear_velocity.x
	_spawn_traffic(delta, px)
	_check_obstacles(px)
	_check_cars(px)


func _spawn_traffic(delta: float, px: float) -> void:
	if (px - 500.0) / PX_PER_M < FIRST_CAR_AFTER_M:
		return
	_spawn_timer -= delta
	if _spawn_timer > 0.0 or _cars.size() >= MAX_CARS:
		return
	_spawn_timer = randf_range(7.0, 12.0)
	var car := TrafficCar.new()
	var roll := randf()
	car.kind = TrafficCar.Kind.NORMAL if roll < 0.5 else (TrafficCar.Kind.FAST if roll < 0.8 else TrafficCar.Kind.WOBBLY)
	if (px - 500.0) / PX_PER_M > 800.0 and randf() < 0.22:
		car.kind = TrafficCar.Kind.TRUCK
	car.terrain = _terrain
	car.lane = [-1, -1, 0, 1, 1][randi() % 5]
	var oncoming := randf() < 0.65
	if oncoming:
		car.speed = -620.0 if car.kind == TrafficCar.Kind.FAST else (-180.0 if car.kind == TrafficCar.Kind.TRUCK else -260.0)
		car.position.x = px + 4200.0
	else:
		car.speed = maxf(_car.chassis.linear_velocity.x + 250.0, 600.0)
		car.position.x = px - 2400.0
	car.position.y = _terrain.height_at(car.position.x)
	get_parent().add_child(car)
	_cars.append(car)


func _check_obstacles(px: float) -> void:
	for i in range(_obstacles.size() - 1, -1, -1):
		var rock: Node2D = _obstacles[i] as Node2D
		if rock == null or not is_instance_valid(rock):
			_obstacles.remove_at(i)
			continue
		var metres := (rock.global_position.x - px) / PX_PER_M
		if metres < -5.0:
			_obstacles.remove_at(i)
			continue
		var lane_now: int = (rock.get("lane") as int)
		var thresholds: Array = OBSTACLE_WARN_M if lane_now == Lane.current else [50]
		for threshold: int in thresholds:
			var key := "warn%d" % threshold
			if metres <= threshold and not rock.has_meta(key):
				for other: int in OBSTACLE_WARN_M:
					if other >= threshold:
						rock.set_meta("warn%d" % other, true)
				_speak(Loc.t("obstacle %d meters, %s") % [threshold, Lane.name_of(lane_now)])
				break


func _check_cars(px: float) -> void:
	for i in range(_cars.size() - 1, -1, -1):
		var car := _cars[i] as TrafficCar
		if car == null or not is_instance_valid(car):
			_cars.remove_at(i)
			continue
		var dx := car.global_position.x - px
		if (car.speed < 0.0 and dx < -2200.0) or (car.speed > 0.0 and dx > 3800.0):
			car.queue_free()
			_cars.remove_at(i)
			continue
		if not car.has_meta("near") and absi(car.lane - Lane.current) == 1 and absf(dx) < 130.0:
			car.set_meta("near", true)
			near_miss.emit(car.kind == TrafficCar.Kind.FAST)
		if not car.warned and absf(dx) / PX_PER_M <= CAR_WARN_M and _approaching(car, dx):
			car.warned = true
			_speak(_car_phrase(car, dx))


func _approaching(car: TrafficCar, dx: float) -> bool:
	return (dx > 0.0 and car.speed < _car.chassis.linear_velocity.x) or (dx < 0.0 and car.speed > _car.chassis.linear_velocity.x)


func _car_phrase(car: TrafficCar, _dx: float) -> String:
	var where := Lane.name_of(car.lane)
	match car.kind:
		TrafficCar.Kind.FAST:
			return Loc.t("car approaching at high speed, %s") % where
		TrafficCar.Kind.TRUCK:
			return Loc.t("truck approaching, %s") % where
		TrafficCar.Kind.WOBBLY:
			return Loc.t("car with a wobbly driver, %s") % where
	return Loc.t("car approaching, %s") % where


func _speak(text: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_say < MIN_SAY_GAP:
		return
	_last_say = now
	_say.call(text)
