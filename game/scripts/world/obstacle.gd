class_name Obstacle
extends StaticBody2D
## A rock on the road. It has a ticking beacon that is positional: it sits ahead (right) of the
## car until you pass it, then behind (left).

const RADIUS := 20.0
static var _beacon_stream: AudioStreamWAV

var _player: AudioStreamPlayer2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	var collider := CollisionShape2D.new()
	collider.shape = circle
	add_child(collider)
	var points := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0
		points.append(Vector2(cos(a), sin(a)) * RADIUS * (0.88 + 0.12 * sin(i * 2.3)))
	var rock := Polygon2D.new()
	rock.polygon = points
	rock.color = Color(0.42, 0.40, 0.44)
	add_child(rock)
	var shade := Polygon2D.new()
	shade.polygon = points
	shade.scale = Vector2(0.62, 0.62)
	shade.position = Vector2(-5, -6)
	shade.color = Color(0.56, 0.54, 0.58)
	add_child(shade)
	AudioBuses.ensure()
	if _beacon_stream == null:
		_beacon_stream = Tones.beacon()
	_player = AudioStreamPlayer2D.new()
	_player.stream = _beacon_stream
	_player.bus = AudioBuses.SFX
	_player.max_distance = 3000.0
	_player.attenuation = 1.2
	_player.volume_db = -12.0
	if not ScreenReader.spatial_audio:
		_player.panning_strength = 0.0
	add_child(_player)
	_player.play(randf() * 0.5)
