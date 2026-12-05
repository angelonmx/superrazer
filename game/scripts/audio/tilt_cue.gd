class_name TiltCue
extends Node
## A steady tone that follows the car's rotation so a blind player can hear it turn.
## Nose up is a higher pitch, nose down a lower one. The tone is silent while the car is level
## and on the ground. While spinning in the air it pulses faster the faster the car rotates.

const RATE := 22050
const BASE_HZ := 440
const SILENT_DB := -80.0
const MIN_ANGLE := 0.16
const MAX_ANGLE := 1.4
const QUIET_DB := -26.0
const LOUD_DB := -10.0

var _player: AudioStreamPlayer
var _phase := 0.0


func _ready() -> void:
	AudioBuses.ensure()
	_player = AudioStreamPlayer.new()
	_player.stream = _make_stream()
	_player.bus = AudioBuses.SFX
	_player.volume_db = SILENT_DB
	add_child(_player)
	_player.play()


## angle: chassis rotation in radians (negative is nose up). spin: angular velocity in rad/s.
func update(angle: float, spin: float, airborne: bool, delta: float) -> void:
	var a := wrapf(angle, -PI, PI)
	var tilt := clampf((absf(a) - MIN_ANGLE) / (MAX_ANGLE - MIN_ANGLE), 0.0, 1.0)
	var spinning := airborne and absf(spin) > 1.2
	if tilt <= 0.0 and not spinning:
		_player.volume_db = SILENT_DB
		return
	_player.pitch_scale = pow(2.0, clampf(-a, -1.5, 1.5) / 1.5)
	var db := lerpf(QUIET_DB, LOUD_DB, tilt)
	if spinning:
		_phase += absf(spin) * delta * 1.2
		db += linear_to_db(0.55 + 0.45 * sin(_phase * TAU))
		db = maxf(db, QUIET_DB - 8.0)
	_player.volume_db = db


func _make_stream() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE * 2)
	for i in RATE:
		var s := sin(TAU * BASE_HZ * i / RATE) * 0.5
		data.encode_s16(i * 2, int(s * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = RATE
	stream.data = data
	return stream
