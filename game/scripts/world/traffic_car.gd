class_name TrafficCar
extends AnimatableBody2D
## A car sharing the road. Oncoming cars come from the right (ahead) and drive left. Overtaking cars
## come from the left (behind). Each has a positional engine hum that is higher when it is fast.

enum Kind { NORMAL, FAST, WOBBLY }

static var _hum_stream: AudioStreamWAV

var kind := Kind.NORMAL
var speed := -260.0 ## px/s along x; negative drives left
var terrain: Terrain
var warned := false
var _clock := randf() * 10.0
var _player: AudioStreamPlayer2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	var box := RectangleShape2D.new()
	box.size = Vector2(130.0, 44.0)
	var collider := CollisionShape2D.new()
	collider.shape = box
	collider.position = Vector2(0.0, -22.0)
	add_child(collider)
	var art := Node2D.new()
	art.scale.x = -1.0 if speed < 0.0 else 1.0
	add_child(art)
	var color: Color = [Color(0.25, 0.5, 0.85), Color(0.9, 0.25, 0.2), Color(0.5, 0.8, 0.3)][kind]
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
	if _hum_stream == null:
		_hum_stream = Tones.car_hum()
	_player = AudioStreamPlayer2D.new()
	_player.stream = _hum_stream
	_player.bus = AudioBuses.SFX
	_player.max_distance = 3500.0
	_player.attenuation = 1.1
	_player.volume_db = -9.0
	_player.pitch_scale = 1.7 if kind == Kind.FAST else 1.0
	if not ScreenReader.spatial_audio:
		_player.panning_strength = 0.0
	add_child(_player)
	_player.play()


func _physics_process(delta: float) -> void:
	_clock += delta
	var v := speed
	if kind == Kind.WOBBLY:
		v *= 1.0 + 0.45 * sin(_clock * 2.2)
		_player.pitch_scale = 1.0 + 0.25 * sin(_clock * 2.2)
	position.x += v * delta
	var y := terrain.height_at(position.x)
	var ahead := terrain.height_at(position.x + 20.0)
	position.y = y
	rotation = atan2(ahead - y, 20.0)
