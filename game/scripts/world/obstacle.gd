class_name Obstacle
extends StaticBody2D
## A rock on the road. It has a ticking beacon that is positional: it sits ahead (right) of the
## car until you pass it, then behind (left).

const RADIUS := 20.0
const BASE_DB := -7.0
## Each kind has its own colour and its own beacon: pitch (Hz) and number of blips.
const KINDS := [
	{"name": "rock", "color": Color(0.42, 0.40, 0.44), "hz": 330.0, "blips": 1},
	{"name": "barrel", "color": Color(0.85, 0.4, 0.12), "hz": 440.0, "blips": 2},
	{"name": "crate", "color": Color(0.55, 0.38, 0.2), "hz": 262.0, "blips": 3},
	{"name": "cone", "color": Color(0.9, 0.2, 0.15), "hz": 560.0, "blips": 1},
	{"name": "log", "color": Color(0.32, 0.22, 0.14), "hz": 196.0, "blips": 2},
]
static var _beacons := {}

var kind := -1

var lane := 0
var _player: AudioStreamPlayer2D


func _ready() -> void:
	add_to_group("lane_bodies")
	if kind < 0:
		kind = absi(hash(Vector2i(int(position.x), 3))) % KINDS.size()
	var info: Dictionary = KINDS[kind]
	collision_layer = 1 if lane == Lane.current else 0
	modulate.a = 1.0 if lane == Lane.current else 0.5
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
	rock.color = info["color"]
	add_child(rock)
	var shade := Polygon2D.new()
	shade.polygon = points
	shade.scale = Vector2(0.62, 0.62)
	shade.position = Vector2(-5, -6)
	shade.color = (info["color"] as Color).lightened(0.25)
	add_child(shade)
	AudioBuses.ensure()
	if not _beacons.has(kind):
		_beacons[kind] = Tones.beacon(info["hz"], info["blips"])
	_player = AudioStreamPlayer2D.new()
	_player.stream = _beacons[kind]
	Lane.make_player(_player, BASE_DB)
	add_child(_player)
	_player.play(randf() * 0.5)


func apply_lane() -> void:
	set_deferred("collision_layer", 1 if lane == Lane.current else 0)
	modulate.a = 1.0 if lane == Lane.current else 0.5


func _process(_delta: float) -> void:
	Lane.place(_player, global_position.x, lane, BASE_DB)
	_player.pitch_scale = Lane.doppler(global_position.x)
