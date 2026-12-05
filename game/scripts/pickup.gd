class_name Pickup
extends Area2D
## Coin or fuel can floating above the track.

signal collected(kind: int, sub: int)

enum { COIN, FUEL, BONUS }
## Bonus kinds. The first three are good, the last three are bad (low buzzing sound, red star).
enum { B_SUPER, B_SPEED, B_FUEL, B_SLOW, B_LEAK, B_THIEF }
const BAD_FROM := 3
static var _bad_beacon: AudioStreamWAV
var sub := 0

var kind := COIN
var lane := 0
static var _chime: AudioStreamWAV
var _sound: AudioStreamPlayer2D

var _art := Node2D.new()
var _taken := false
var _phase := 0.0


func _ready() -> void:
	add_to_group("lane_bodies")
	modulate.a = 1.0 if lane == Lane.current else 0.5
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	monitoring = lane == Lane.current
	var circle := CircleShape2D.new()
	circle.radius = 24.0 if kind == COIN else 40.0
	var collider := CollisionShape2D.new()
	collider.shape = circle
	add_child(collider)
	add_child(_art)
	if kind == COIN:
		_draw_coin()
	elif kind == BONUS:
		_draw_bonus()
	else:
		_draw_fuel()
	if kind != COIN:
		if _chime == null:
			_chime = Tones.chime()
		_sound = AudioStreamPlayer2D.new()
		if kind == BONUS and sub >= BAD_FROM:
			if _bad_beacon == null:
				_bad_beacon = Tones.beacon(110.0, 3)
			_sound.stream = _bad_beacon
		else:
			_sound.stream = _chime if kind == BONUS else Tones.beacon()
		Lane.make_player(_sound, -10.0)
		_sound.pitch_scale = 0.6 if kind != BONUS else [1.0, 1.45, 0.8, 1.0, 1.0, 1.0][sub]
		add_child(_sound)
		_sound.play(randf())
	_phase = position.x * 0.01
	body_entered.connect(_on_body_entered)


func apply_lane() -> void:
	set_deferred("monitoring", lane == Lane.current)
	modulate.a = 1.0 if lane == Lane.current else 0.5


func _process(delta: float) -> void:
	if _sound != null and not _taken:
		Lane.place(_sound, global_position.x, lane, -10.0)
	elif _sound != null:
		_sound.stop()
	_phase += delta * 3.0
	_art.position.y = sin(_phase) * 5.0


func _glow(color: Color, size: float) -> void:
	var glow := Sprite2D.new()
	glow.texture = Shapes.glow_texture(64, color)
	glow.scale = Vector2.ONE * size / 64.0
	glow.material = Shapes.additive()
	_art.add_child(glow)


func _draw_coin() -> void:
	_glow(Color(1.0, 0.75, 0.25, 0.55), 110.0)
	Shapes.poly(_art, Shapes.circle(17.0), Color("f29a1f"))
	Shapes.poly(_art, Shapes.circle(13.0), Color("ffd45c"))
	Shapes.poly(_art, Shapes.circle(8.0), Color("ffbf3a"))
	Shapes.line(_art, PackedVector2Array([Vector2(-9, -3), Vector2(-4, -9)]), Color(1, 1, 1, 0.85), 3.0)


func _draw_bonus() -> void:
	_glow(Color(0.4, 1.0, 0.9, 0.6), 200.0)
	var star := PackedVector2Array()
	for i in 10:
		var radius := 34.0 if i % 2 == 0 else 15.0
		var a := -PI / 2.0 + TAU * i / 10.0
		star.append(Vector2(cos(a), sin(a)) * radius)
	var bad := sub >= BAD_FROM
	Shapes.poly(_art, star, Color("c93030") if bad else (Color("e0b020") if sub == B_SPEED else Color("1fbfae")))
	var inner := PackedVector2Array()
	for p in star:
		inner.append(p * 0.62)
	Shapes.poly(_art, inner, Color("ffb0b0") if bad else Color("9ffff0"))


func _draw_fuel() -> void:
	_glow(Color(1.0, 0.35, 0.35, 0.5), 170.0)
	Shapes.line(_art, PackedVector2Array([Vector2(-8, -24), Vector2(-8, -31), Vector2(8, -31), Vector2(8, -24)]), Color("c9303f"), 5.0)
	Shapes.poly(_art, Shapes.rounded(PackedVector2Array([Vector2(-19, -24), Vector2(19, -24), Vector2(19, 24), Vector2(-19, 24)]), 6.0), Color("ff4d5e"))
	Shapes.poly(_art, Shapes.rounded(PackedVector2Array([Vector2(-19, 12), Vector2(19, 12), Vector2(19, 24), Vector2(-19, 24)]), 5.0), Color("c9303f"))
	Shapes.poly(_art, PackedVector2Array([Vector2(0, -14), Vector2(8, -1), Vector2(0, 7), Vector2(-8, -1)]), Color("fff1d6"))
	Shapes.poly(_art, Shapes.circle(6.5, Vector2(0, 1), 18), Color("fff1d6"))


func _on_body_entered(_body: Node) -> void:
	if _taken:
		return
	_taken = true
	collected.emit(kind, sub)
	var tween := create_tween().set_parallel()
	tween.tween_property(_art, "scale", Vector2.ONE * 1.8, 0.2)
	tween.tween_property(_art, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)
