class_name Weather
extends Node
## Each stage has its own ambience and its own random event: rain on green hills, snow squalls on
## ice, sandstorms in the desert, meteor showers on the moon and rumbling on volcanic rock. Events
## start by themselves, are announced, and some change how slippery the road is.
## Mountain stages also get cartoon animals on the road (see Animal).

enum Kind { RAIN, SNOW, SAND, METEOR, RUMBLE }

const FIRST_EVENT := [18.0, 35.0]
const GAP := [40.0, 85.0]
const LENGTH := [22.0, 42.0]
const AMBIENCE_DB := -26.0
const EVENT_DB := -14.0
const MOUNTAIN_STAGES := ["meadow", "emerald", "mixed", "storm", "nightmare", "tundra"]
const ANIMAL_GAP := [22.0, 40.0]

static var _streams := {}


static func dbg(text: String) -> void:
	if FileAccess.file_exists("user://autodrive"):
		print("DBG ", text)


var kind := Kind.RAIN
var raining := false

var _car: Vehicle
var _terrain: Terrain
var _cam: Camera2D
var _say: Callable
var _timer := 25.0
var _left := 0.0
var _ambient: AudioStreamPlayer
var _event: AudioStreamPlayer
var _particles: CPUParticles2D
var _thunder_timer := 0.0
var _animals := false
var _animal_timer := 20.0
var _stage := ""
var _active_animals: Array = []


static func kind_for(stage_id: String) -> Kind:
	var base := str(Catalog.STAGES[stage_id].get("base", stage_id))
	if stage_id in ["volcano", "inferno"]:
		return Kind.RUMBLE
	match base:
		"desert":
			return Kind.SAND
		"arctic":
			return Kind.SNOW
		"moon":
			return Kind.METEOR
	return Kind.RAIN


func setup(car: Vehicle, terrain: Terrain, cam: Camera2D, stage_id: String, say: Callable) -> void:
	_car = car
	_terrain = terrain
	_cam = cam
	_say = say
	_stage = stage_id
	kind = kind_for(stage_id)
	_animals = stage_id in MOUNTAIN_STAGES
	_timer = randf_range(FIRST_EVENT[0], FIRST_EVENT[1])
	AudioBuses.ensure()
	_ambient = AudioStreamPlayer.new()
	_ambient.bus = AudioBuses.SFX
	_ambient.stream = _stream("amb_%d" % kind)
	_ambient.volume_db = AMBIENCE_DB
	add_child(_ambient)
	_ambient.play()
	_event = AudioStreamPlayer.new()
	_event.bus = AudioBuses.SFX
	_event.volume_db = -80.0
	add_child(_event)
	_particles = _make_particles()
	_cam.add_child(_particles)


func _process(delta: float) -> void:
	if _car == null or not is_instance_valid(_car):
		return
	if _left > 0.0:
		_left -= delta
		_event.volume_db = move_toward(_event.volume_db, EVENT_DB, 30.0 * delta)
		_tick_event(delta)
		if _left <= 0.0:
			_end_event()
	else:
		_event.volume_db = move_toward(_event.volume_db, -80.0, 20.0 * delta)
		if _event.volume_db <= -79.0:
			_event.stop()
		_timer -= delta
		if _timer <= 0.0:
			_start_event()
	if _animals:
		_animal_timer -= delta
		if _animal_timer <= 0.0:
			_animal_timer = randf_range(ANIMAL_GAP[0], ANIMAL_GAP[1])
			_spawn_animal()
	_cleanup_animals()


func _start_event() -> void:
	_left = randf_range(LENGTH[0], LENGTH[1])
	dbg("weather start kind %d for %.0fs" % [kind, _left])
	_timer = _left + randf_range(GAP[0], GAP[1])
	raining = true
	_event.stream = _stream("evt_%d" % kind)
	_event.volume_db = -60.0
	_event.play()
	_particles.emitting = kind != Kind.METEOR and kind != Kind.RUMBLE
	match kind:
		Kind.RAIN:
			_terrain.friction_scale = 0.7
			_say.call("It starts to rain. The road is slippery.")
		Kind.SNOW:
			_terrain.friction_scale = 0.85
			_say.call("A snow squall begins.")
		Kind.SAND:
			_say.call("A sandstorm is blowing.")
		Kind.METEOR:
			_say.call("Meteor shower!")
		Kind.RUMBLE:
			_say.call("The ground is rumbling.")
	_thunder_timer = randf_range(4.0, 9.0)


func _end_event() -> void:
	raining = false
	_particles.emitting = false
	_terrain.friction_scale = 1.0
	_say.call(["The rain stops.", "The snow stops.", "The sandstorm dies down.", "The meteors have passed.", "The rumbling stops."][kind])


func _tick_event(delta: float) -> void:
	_thunder_timer -= delta
	if _thunder_timer > 0.0:
		return
	_thunder_timer = randf_range(3.0, 8.0)
	match kind:
		Kind.RAIN:
			if _stage == "storm" or randf() < 0.5:
				_one_shot("thunder", randf_range(-10.0, -4.0))
		Kind.METEOR:
			_one_shot("meteor", -8.0)
			_shake_camera()
		Kind.RUMBLE:
			_one_shot("quake", -6.0)
			_shake_camera()
		Kind.SNOW, Kind.SAND:
			_one_shot("gust", -14.0)


func _shake_camera() -> void:
	var main := get_parent()
	if main != null and "_shake" in main:
		main.set("_shake", maxf(float(main.get("_shake")), 7.0))


func _one_shot(id: String, db: float) -> void:
	var player := AudioStreamPlayer.new()
	player.bus = AudioBuses.SFX
	player.stream = _stream(id)
	player.volume_db = db
	player.pitch_scale = randf_range(0.85, 1.15)
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _make_particles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = 160
	p.lifetime = 0.9
	p.local_coords = false
	p.position = Vector2(0.0, -420.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(900.0, 10.0)
	p.z_index = 50
	match kind:
		Kind.SNOW:
			p.direction = Vector2(-0.3, 1.0)
			p.initial_velocity_min = 120.0
			p.initial_velocity_max = 220.0
			p.scale_amount_min = 2.5
			p.scale_amount_max = 4.5
			p.color = Color(1, 1, 1, 0.85)
			p.lifetime = 4.0
			p.amount = 220
		Kind.SAND:
			p.direction = Vector2(-1.0, 0.1)
			p.initial_velocity_min = 700.0
			p.initial_velocity_max = 1100.0
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.5
			p.color = Color(0.85, 0.65, 0.4, 0.5)
			p.emission_rect_extents = Vector2(10.0, 500.0)
			p.position = Vector2(900.0, -200.0)
			p.lifetime = 1.6
		_:
			p.direction = Vector2(-0.25, 1.0)
			p.spread = 4.0
			p.initial_velocity_min = 900.0
			p.initial_velocity_max = 1200.0
			p.scale_amount_min = 1.5
			p.scale_amount_max = 3.0
			p.color = Color(0.7, 0.8, 1.0, 0.55)
			p.lifetime = 0.9
	return p


func _spawn_animal() -> void:
	if _active_animals.size() >= 2:
		return
	dbg("animal spawn")
	var animal := Animal.new()
	animal.kind = randi() % Animal.KINDS.size()
	animal.lane = randi_range(-1, 1)
	animal.car = _car
	animal.say = _say
	var x := _car.chassis.global_position.x + 3600.0
	animal.position = Vector2(x, _terrain.height_at(x))
	animal.terrain = _terrain
	get_parent().add_child(animal)
	_active_animals.append(animal)


func _cleanup_animals() -> void:
	for i in range(_active_animals.size() - 1, -1, -1):
		var a = _active_animals[i]
		if a == null or not is_instance_valid(a):
			_active_animals.remove_at(i)
		elif a.global_position.x < _car.chassis.global_position.x - 2500.0:
			a.queue_free()
			_active_animals.remove_at(i)


## Real recordings (CC0, see NOTICE) live under audio/ambience and audio/fx; when a file is
## missing the synthesised version from `_build` is used instead.
static func _stream(id: String) -> AudioStream:
	if not _streams.has(id):
		_streams[id] = _recorded(id)
		if _streams[id] == null:
			_streams[id] = _build(id)
	return _streams[id]


static func _recorded(id: String) -> AudioStream:
	var looping := id.begins_with("amb_") or id.begins_with("evt_")
	var path := ("res://audio/ambience/%s.ogg" if looping else "res://audio/fx/%s.ogg") % id
	if not AudioPack.has_pack(path):
		return null
	var stream := (AudioPack.load_stream(path) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	if stream == null:
		return null
	stream.loop = looping
	return stream


static func _looped(buf: PackedFloat32Array) -> AudioStreamWAV:
	AudioSynth.normalize(buf, 0.8)
	return AudioSynth.to_stream(buf, true)


static func _build(id: String) -> AudioStreamWAV:
	var buf := AudioSynth.blank(3.0)
	match id:
		"amb_0": # calm hills: soft wind with a few birds
			AudioSynth.add_hiss(buf, 0.0, 3.0, 500.0, 0.5, 100000.0, 301)
			for t in [0.4, 1.3, 2.2]:
				AudioSynth.add_tone(buf, t, 0.12, 3200.0, 2600.0, 0.18, 0.05, 0.05)
				AudioSynth.add_tone(buf, t + 0.16, 0.12, 3600.0, 2900.0, 0.14, 0.05, 0.05)
			return _looped(buf)
		"amb_1": # cold wind
			AudioSynth.add_band_noise(buf, 0.0, 3.0, 450.0, 0.9, 0.7, 100000.0, 302)
			return _looped(buf)
		"amb_2": # dry desert wind
			AudioSynth.add_hiss(buf, 0.0, 3.0, 700.0, 0.45, 100000.0, 303)
			return _looped(buf)
		"amb_3": # moon: a faint low hum
			AudioSynth.add_tone(buf, 0.0, 3.0, 55.0, 55.0, 0.6, 100000.0, 0.01)
			AudioSynth.add_tone(buf, 0.0, 3.0, 82.5, 82.5, 0.25, 100000.0, 0.01)
			return _looped(buf)
		"amb_4": # volcanic rock: deep rumble
			AudioSynth.add_band_noise(buf, 0.0, 3.0, 90.0, 0.8, 1.0, 100000.0, 304)
			return _looped(buf)
		"evt_0": # rain
			AudioSynth.add_hiss(buf, 0.0, 3.0, 4200.0, 0.9, 100000.0, 311)
			AudioSynth.add_hiss(buf, 0.0, 3.0, 1500.0, 0.4, 100000.0, 312)
			return _looped(buf)
		"evt_1": # snow squall: whistling wind
			AudioSynth.add_band_noise(buf, 0.0, 3.0, 1100.0, 2.5, 0.9, 100000.0, 313)
			return _looped(buf)
		"evt_2": # sandstorm
			AudioSynth.add_hiss(buf, 0.0, 3.0, 1800.0, 1.0, 100000.0, 314)
			AudioSynth.add_band_noise(buf, 0.0, 3.0, 400.0, 0.8, 0.6, 100000.0, 315)
			return _looped(buf)
		"evt_3": # meteors: crackle
			AudioSynth.add_hiss(buf, 0.0, 3.0, 2500.0, 0.3, 100000.0, 316)
			return _looped(buf)
		"evt_4": # rumble
			AudioSynth.add_band_noise(buf, 0.0, 3.0, 60.0, 0.9, 1.0, 100000.0, 317)
			AudioSynth.add_band_noise(buf, 0.0, 3.0, 140.0, 0.9, 0.6, 100000.0, 318)
			return _looped(buf)
		"thunder":
			buf = AudioSynth.blank(2.5)
			AudioSynth.add_band_noise(buf, 0.0, 0.1, 2000.0, 0.7, 1.0, 0.03, 321)
			AudioSynth.add_band_noise(buf, 0.1, 2.2, 120.0, 0.8, 1.0, 0.7, 322)
			AudioSynth.add_band_noise(buf, 0.5, 1.5, 70.0, 0.8, 0.8, 0.5, 323)
		"gust":
			buf = AudioSynth.blank(2.0)
			AudioSynth.add_hiss(buf, 0.0, 2.0, 1500.0, 1.0, 0.5, 324, 0.6)
		"meteor":
			buf = AudioSynth.blank(1.6)
			AudioSynth.add_tone(buf, 0.0, 1.0, 2200.0, 160.0, 0.5, 0.5, 0.35)
			AudioSynth.add_hiss(buf, 0.0, 1.0, 3000.0, 0.5, 0.4, 325, 0.1)
			AudioSynth.add_tone(buf, 0.9, 0.6, 90.0, 40.0, 1.0, 0.2, 0.05)
			AudioSynth.add_band_noise(buf, 0.9, 0.5, 200.0, 0.8, 0.9, 0.15, 326)
		"quake":
			buf = AudioSynth.blank(2.0)
			AudioSynth.add_band_noise(buf, 0.0, 1.8, 55.0, 0.8, 1.0, 0.6, 327)
			AudioSynth.add_tone(buf, 0.0, 1.5, 48.0, 32.0, 0.9, 0.5, 0.4)
	return AudioSynth.to_stream(AudioSynth.finish(buf, 0.9))
