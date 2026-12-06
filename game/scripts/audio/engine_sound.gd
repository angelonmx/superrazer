class_name EngineSound
extends Node
## Engine noise for one vehicle: four looped layers crossfaded and pitch-scaled from an rpm value.
##
## Either call `update(rpm, throttle)` every frame, or `bind(vehicle)` and the node reads
## `vehicle.spin_ratio()` and `vehicle.gas` itself. The rpm it plays follows the target with lag:
## it revs up quickly and falls away slowly. Off-throttle it is quieter and duller.

const REV_UP_RATE := 7.0
const REV_DOWN_RATE := 2.4
const LOAD_UP_RATE := 10.0
const LOAD_DOWN_RATE := 4.5
const AIR_RATE := 5.0
const FADE_RATE := 3.0
## The engine revs up when the throttle is pressed even if the wheels have not caught up yet.
const THROTTLE_REV_FLOOR := 0.24
const IDLE_WOBBLE_HZ := 3.3
const IDLE_WOBBLE_DEPTH := 0.014
const MASTER_DB := -7.0
const OFF_THROTTLE_DB := -6.0
const AIRBORNE_DB := -3.0
const BRIGHT_OFF_THROTTLE_DB := -6.0
const SILENT_DB := -80.0
const MIN_GAIN := 0.0001

## Per-vehicle voice: below 1.0 is deeper (monster truck), above is higher (supercar).
var pitch_bias := 1.0
var airborne := false
## Fades the engine out (false) or back in (true). Stopped players are not mixed at all.
var active := true:
	set(value):
		active = value
		if value and is_inside_tree():
			_start_players()

var _rpm := 0.0
var _load := 0.0
var _air := 0.0
var _fade := 1.0
var _clock := 0.0
var _vehicle: Node
var _warned := false
var _players: Array[AudioStreamPlayer] = []
var _v8_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	AudioBuses.ensure()
	for stream in EngineBank.loops():
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = AudioBuses.engine_bus()
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	_apply()
	_start_players()


func _exit_tree() -> void:
	_stop_players()


## Follows `vehicle` every frame (needs `spin_ratio()` and `gas`; fades out on its `crashed` signal).
func bind(vehicle: Node) -> void:
	_vehicle = vehicle
	var variant := ""
	if vehicle.has_method("engine_sound_variant"):
		variant = str(vehicle.call("engine_sound_variant"))
	if variant == "v8" or not EngineBank.hq_sweeps().is_empty():
		_add_recorded_v8_layers()
	if vehicle.has_signal("crashed") and not vehicle.is_connected("crashed", _on_vehicle_crashed):
		vehicle.connect("crashed", _on_vehicle_crashed)


## Advances the engine by one frame. `rpm` is 0..1 (wheel spin or engine speed).
func update(rpm: float, throttle: bool, delta: float = -1.0) -> void:
	var dt := delta if delta >= 0.0 else get_process_delta_time()
	var target := clampf(rpm, 0.0, 1.0)
	if throttle:
		target = maxf(target, THROTTLE_REV_FLOOR)
	var rate := REV_UP_RATE if target > _rpm else REV_DOWN_RATE
	_rpm = lerpf(_rpm, target, 1.0 - exp(-rate * dt))
	var load_target := 1.0 if throttle else 0.0
	var load_rate := LOAD_UP_RATE if throttle else LOAD_DOWN_RATE
	_load = lerpf(_load, load_target, 1.0 - exp(-load_rate * dt))
	_air = lerpf(_air, 1.0 if airborne else 0.0, 1.0 - exp(-AIR_RATE * dt))
	_fade = move_toward(_fade, 1.0 if active else 0.0, FADE_RATE * dt)
	_clock += dt
	_apply()
	if _fade <= 0.0 and not active:
		_stop_players()


## The rpm currently being played, 0..1 (after the lag).
func current_rpm() -> float:
	return _rpm


func _process(delta: float) -> void:
	if _vehicle == null:
		return
	if not is_instance_valid(_vehicle):
		_vehicle = null
		active = false
		return
	airborne = int(_vehicle.get("grounded")) == 0
	update(_read_spin(), bool(_vehicle.get("gas")), delta)


func _read_spin() -> float:
	if _vehicle.has_method("spin_ratio"):
		return _vehicle.call("spin_ratio")
	if not _warned:
		_warned = true
		push_warning("EngineSound: %s has no spin_ratio(); engine will only idle and rev on throttle." % _vehicle.name)
	return 0.0


func _on_vehicle_crashed() -> void:
	active = false


func _apply() -> void:
	var weights := EngineBank.layer_weights(_rpm)
	var wobble := 1.0 + sin(_clock * TAU * IDLE_WOBBLE_HZ) * IDLE_WOBBLE_DEPTH * (1.0 - _rpm)
	var master_db := MASTER_DB + lerpf(OFF_THROTTLE_DB, 0.0, _load) + AIRBORNE_DB * _air
	if not _v8_players.is_empty():
		master_db -= 3.0
	if _rpm > 0.96 and _load > 0.8 and _air < 0.5:
		master_db -= 5.0 * (0.5 + 0.5 * sin(_clock * TAU * 15.0)) # rev limiter: the engine strains at its limit
	for i in _players.size():
		var bright := i / float(_players.size() - 1)
		var layer_db := master_db + BRIGHT_OFF_THROTTLE_DB * bright * (1.0 - _load)
		var gain := weights[i] * _fade
		var player := _players[i]
		player.volume_db = SILENT_DB if gain < MIN_GAIN else layer_db + linear_to_db(gain)
		player.pitch_scale = EngineBank.layer_pitch(i, _rpm) * pitch_bias * wobble
	if _v8_players.size() == 2:
		var recorded_pitch := lerpf(0.82, 1.22, _rpm) * pitch_bias * wobble
		var accel_gain := clampf(_load * _fade, 0.0, 1.0)
		var coast_gain := clampf((0.2 + 0.8 * (1.0 - _load)) * (0.35 + 0.65 * _rpm) * _fade, 0.0, 1.0)
		_v8_players[0].volume_db = SILENT_DB if accel_gain < MIN_GAIN else MASTER_DB - 8.0 + linear_to_db(accel_gain)
		_v8_players[1].volume_db = SILENT_DB if coast_gain < MIN_GAIN else MASTER_DB - 10.0 + linear_to_db(coast_gain)
		for player in _v8_players:
			player.pitch_scale = recorded_pitch


func _add_recorded_v8_layers() -> void:
	# The HQ pack's own accel/decel sweeps win over the bundled V8 ones when downloaded.
	var hq := EngineBank.hq_sweeps()
	if not hq.is_empty() and hq[0] != null and hq[1] != null:
		for source: AudioStream in hq:
			var hq_stream := source.duplicate() as AudioStream
			if hq_stream is AudioStreamOggVorbis:
				(hq_stream as AudioStreamOggVorbis).loop = true
			var hq_player := AudioStreamPlayer.new()
			hq_player.stream = hq_stream
			hq_player.bus = AudioBuses.engine_bus()
			hq_player.volume_db = SILENT_DB
			add_child(hq_player)
			_v8_players.append(hq_player)
		return
	for path in ["res://audio/engine/v8_acceleration.ogg", "res://audio/engine/v8_deceleration.ogg"]:
		if not AudioPack.has_pack(path):
			push_warning("EngineSound: missing recorded V8 sample %s" % path)
			return
		var source := AudioPack.load_stream(path) as AudioStreamOggVorbis
		if source == null:
			push_warning("EngineSound: unsupported recorded V8 sample %s" % path)
			return
		var stream := source.duplicate() as AudioStreamOggVorbis
		stream.loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = AudioBuses.engine_bus()
		player.volume_db = SILENT_DB
		add_child(player)
		_v8_players.append(player)
	_start_players()
	_apply()


func _start_players() -> void:
	for player in _players + _v8_players:
		if not player.playing:
			player.play()


func _stop_players() -> void:
	for player in _players + _v8_players:
		player.stop()
