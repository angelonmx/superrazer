class_name TrafficCar
extends AnimatableBody2D
## A car sharing the road. Oncoming cars come from the right (ahead) and drive left. Overtaking cars
## come from the left (behind). Each has a positional engine hum that is higher when it is fast.

enum Kind { NORMAL, FAST, WOBBLY, TRUCK }

const BASE_DB := -5.0
static var _hums: Array[AudioStreamWAV] = []
static var _passby_stream: AudioStream

var kind := Kind.NORMAL
var speed := -260.0 ## px/s along x; negative drives left
var terrain: Terrain
var warned := false
var lane := 0
var _clock := randf() * 10.0
var _player: AudioStreamPlayer2D
var _passby_player: AudioStreamPlayer2D
var _base_pitch := 1.0
var _base_passby_pitch := 1.0
var _base_wobble := 1.0


func _ready() -> void:
	add_to_group("lane_bodies")
	collision_layer = 1 if lane == Lane.current else 0
	modulate.a = 1.0 if lane == Lane.current else 0.5
	collision_mask = 0
	sync_to_physics = true
	var box := RectangleShape2D.new()
	box.size = Vector2(130.0, 44.0) * (Vector2(1.7, 1.6) if kind == Kind.TRUCK else Vector2.ONE)
	var collider := CollisionShape2D.new()
	collider.shape = box
	collider.position = Vector2(0.0, -22.0 * (1.6 if kind == Kind.TRUCK else 1.0))
	add_child(collider)
	var art := Node2D.new()
	art.scale.x = -1.0 if speed < 0.0 else 1.0
	if kind == Kind.TRUCK:
		art.scale = Vector2(art.scale.x * 1.7, 1.6)
	add_child(art)
	var color: Color = [Color(0.25, 0.5, 0.85), Color(0.9, 0.25, 0.2), Color(0.5, 0.8, 0.3), Color(0.85, 0.6, 0.15)][kind]
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-65, 0), Vector2(65, 0), Vector2(65, -26), Vector2(30, -28), Vector2(14, -46), Vector2(-34, -46), Vector2(-50, -28), Vector2(-65, -26)])
	body.color = color
	art.add_child(body)
	for x in [-38.0, 38.0]:
		var wheel := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 12:
			pts.append(Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0)) * 14.0)
		wheel.polygon = pts
		wheel.position = Vector2(x, -4)
		wheel.color = Color(0.1, 0.1, 0.12)
		art.add_child(wheel)
	AudioBuses.ensure()
	if _hums.is_empty() and not Tones.recorded_hums().is_empty():
		_hums = Tones.recorded_hums() + Tones.recorded_loops()
	if _hums.is_empty():
		_hums = [Tones.car_hum(110.0, 0), Tones.car_hum(88.0, 1), Tones.car_hum(132.0, 2), Tones.car_hum(99.0, 1)]
	_player = AudioStreamPlayer2D.new()
	_player.stream = _hums[randi() % _hums.size()]
	Lane.make_player(_player, BASE_DB)
	_player.pitch_scale = (1.7 if kind == Kind.FAST else (0.7 if kind == Kind.TRUCK else 1.0)) * randf_range(0.75, 1.35)
	_base_pitch = _player.pitch_scale
	add_child(_player)
	_player.play(randf() * 0.8)
	if kind != Kind.TRUCK:
		if _passby_stream == null and ResourceLoader.exists("res://audio/fx/traffic_passby.ogg"):
			_passby_stream = load("res://audio/fx/traffic_passby.ogg") as AudioStream
		if _passby_stream != null:
			_passby_player = AudioStreamPlayer2D.new()
			_passby_player.stream = _passby_stream
			Lane.make_player(_passby_player, -13.0)
			_base_passby_pitch = randf_range(0.94, 1.06)
			_passby_player.pitch_scale = _base_passby_pitch
			add_child(_passby_player)
			var relative_speed := maxf(absf(speed - Lane.listener_velocity), 100.0)
			var time_to_pass := absf(position.x - Lane.listener.x) / relative_speed
			var pass_peak := minf(8.0, _passby_stream.get_length() - 0.1)
			_passby_player.play(clampf(pass_peak - time_to_pass, 0.0, _passby_stream.get_length() - 0.1))


func _physics_process(delta: float) -> void:
	_clock += delta
	var v := speed
	if kind == Kind.WOBBLY:
		v *= 1.0 + 0.45 * sin(_clock * 2.2)
		_base_wobble = 1.0 + 0.25 * sin(_clock * 2.2)
	position.x += v * delta
	var y := terrain.height_at(position.x)
	var ahead := terrain.height_at(position.x + 20.0)
	position.y = y
	rotation = atan2(ahead - y, 20.0)


func apply_lane() -> void:
	set_deferred("collision_layer", 1 if lane == Lane.current else 0)
	modulate.a = 1.0 if lane == Lane.current else 0.5


func _process(_delta: float) -> void:
	Lane.place(_player, global_position.x, lane, BASE_DB)
	_player.pitch_scale = _base_pitch * _base_wobble * Lane.doppler(global_position.x)
	if _passby_player != null:
		Lane.place(_passby_player, global_position.x, lane, -13.0)
		_passby_player.pitch_scale = _base_passby_pitch * Lane.doppler(global_position.x)
