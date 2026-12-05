class_name Animal
extends Node2D
## A cartoon animal standing on the road in one lane (mountain stages). It calls out so you can
## hear where it is. Drive through its lane and it bumps you, takes a bit of fuel and bounces off
## with a comic "boing". Nothing is hurt.

const KINDS := [
	{"name": "goat", "color": Color(0.9, 0.88, 0.8), "hz": 480.0, "blips": 2, "text": "A goat head-butts you!", "ahead": "goat ahead"},
	{"name": "bear", "color": Color(0.45, 0.3, 0.2), "hz": 140.0, "blips": 3, "text": "A grumpy bear swats you!", "ahead": "bear ahead"},
	{"name": "wolf", "color": Color(0.55, 0.58, 0.62), "hz": 300.0, "blips": 1, "text": "A wolf snaps at you!", "ahead": "wolf ahead"},
	{"name": "boar", "color": Color(0.5, 0.35, 0.3), "hz": 210.0, "blips": 2, "text": "A wild boar rams you!", "ahead": "boar ahead"},
]
const BASE_DB := -6.0
const HIT_RADIUS := 90.0
const FUEL_BITE := 0.12

static var _sounds := {}

var kind := 0
var lane := 0
var car: Vehicle
var terrain: Terrain
var say: Callable
var _player: AudioStreamPlayer2D
var _hit := false
var _warned := false
var _clock := randf() * 6.0


func _ready() -> void:
	add_to_group("lane_bodies")
	modulate.a = 1.0 if lane == Lane.current else 0.5
	var info: Dictionary = KINDS[kind]
	var color: Color = info["color"]
	_poly([Vector2(-34, -34), Vector2(34, -34), Vector2(38, -10), Vector2(30, 0), Vector2(-30, 0), Vector2(-38, -10)], color)
	_poly([Vector2(22, -48), Vector2(50, -44), Vector2(52, -24), Vector2(26, -26)], color.darkened(0.1))
	_poly([Vector2(26, -48), Vector2(30, -62), Vector2(36, -48)], color.darkened(0.3))
	for x in [-24.0, 24.0]:
		_poly([Vector2(x - 5, 0), Vector2(x + 5, 0), Vector2(x + 4, 14), Vector2(x - 4, 14)], color.darkened(0.35))
	_poly([Vector2(38, -42), Vector2(44, -42), Vector2(44, -36), Vector2(38, -36)], Color.WHITE)
	AudioBuses.ensure()
	if not _sounds.has(kind):
		_sounds[kind] = Tones.beacon(info["hz"], info["blips"])
	_player = AudioStreamPlayer2D.new()
	_player.stream = _sounds[kind]
	Lane.make_player(_player, BASE_DB)
	add_child(_player)
	_player.play(randf() * 0.4)


func _poly(points: Array, color: Color) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array(points)
	p.color = color
	add_child(p)


func apply_lane() -> void:
	modulate.a = 1.0 if lane == Lane.current else 0.5


func _process(delta: float) -> void:
	_clock += delta
	if car == null or not is_instance_valid(car):
		return
	var info: Dictionary = KINDS[kind]
	position.y = terrain.height_at(position.x)
	var dx := global_position.x - car.chassis.global_position.x
	Lane.place(_player, global_position.x, lane, BASE_DB)
	_player.pitch_scale = Lane.doppler(global_position.x)
	scale.y = 1.0 + 0.05 * sin(_clock * 6.0)
	if not _warned and dx < 4000.0 and dx > 0.0:
		_warned = true
		if say.is_valid():
			say.call(Loc.t("%s, %s") % [Loc.t(str(info["ahead"])), Lane.name_of(lane)])
	if not _hit and lane == Lane.current and absf(dx) < HIT_RADIUS:
		_hit = true
		_bump(info)


func _bump(info: Dictionary) -> void:
	Weather.dbg("animal bump " + str(info["name"]))
	var body := car.chassis
	body.apply_central_impulse(Vector2(-body.mass * 260.0, -body.mass * 180.0))
	Sfx.play_crash()
	Sfx.play_pop(false)
	var main := get_parent()
	if main != null and main.has_method("animal_bite"):
		main.call("animal_bite", FUEL_BITE)
	if say.is_valid():
		say.call(Loc.t(str(info["text"])))
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 220.0, 0.3)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)
