class_name ScreenMusic
extends Node
## Recorded music (CC0, see NOTICE): one track per kind of screen, crossfaded when the screen changes.
## Each track has its own volume, saved on the device in user://music.cfg.

const CFG_PATH := "user://music.cfg"
const TRACKS: Array[String] = ["main", "garage", "workshop", "race", "settings", "about"]
const TRACK_NAMES := {"main": "Main menu", "garage": "Garage", "workshop": "Workshop", "race": "Race", "settings": "Settings", "about": "About"}
const SCREEN_TRACK := {
	"main": "main", "stages": "main", "garage": "garage", "vehicle": "garage",
	"workshop": "workshop", "shop": "workshop", "settings": "settings", "settings_general": "settings",
	"settings_audio": "settings", "music_volumes": "settings", "tips": "settings", "reader": "settings",
	"reader_general": "settings", "reader_voice": "settings", "about": "about",
}
const BASE_DB := -7.0
const SILENT_DB := -60.0
const FADE := 1.0

static var _shared: ScreenMusic
static var _volumes := {}
static var _loaded := false

var track := ""
var _players: Array[AudioStreamPlayer] = []
var _front := 0
var _tween: Tween


static func shared() -> ScreenMusic:
	if is_instance_valid(_shared):
		return _shared
	_shared = ScreenMusic.new()
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_shared)
	return _shared


static func volume_of(track_id: String) -> float:
	_load()
	return float(_volumes.get(track_id, 1.0))


static func set_volume(track_id: String, value: float) -> void:
	_load()
	_volumes[track_id] = clampf(value, 0.0, 1.0)
	var cfg := ConfigFile.new()
	for id: String in _volumes:
		cfg.set_value("volumes", id, _volumes[id])
	cfg.save(CFG_PATH)
	if is_instance_valid(_shared):
		_shared._apply_volume(track_id)


## Forget cached values so the next read comes from the file (after a backup import).
static func reread() -> void:
	_loaded = false
	_volumes = {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return
	for id in TRACKS:
		_volumes[id] = clampf(float(cfg.get_value("volumes", id, 1.0)), 0.0, 1.0)


static func play_for_screen(screen_id: String) -> void:
	shared().play_track(SCREEN_TRACK.get(screen_id, "main"))


func _ready() -> void:
	name = "ScreenMusic"
	AudioBuses.ensure()
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = AudioBuses.MUSIC
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	if not track.is_empty():
		var wanted := track
		track = ""
		play_track(wanted)


func play_track(track_id: String) -> void:
	if track_id == track or not TRACKS.has(track_id):
		return
	if _players.is_empty():
		track = track_id
		return
	track = track_id
	var path := "res://audio/music/%s.ogg" % track_id
	if not AudioPack.has_pack(path):
		return
	var stream := AudioPack.load_stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	var old := _players[_front]
	_front = 1 - _front
	var fresh := _players[_front]
	fresh.stream = stream
	fresh.volume_db = SILENT_DB
	fresh.play()
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(fresh, "volume_db", _target_db(track_id), FADE)
	_tween.tween_property(old, "volume_db", SILENT_DB, FADE)
	_tween.chain().tween_callback(old.stop)


func _target_db(track_id: String) -> float:
	return BASE_DB + linear_to_db(maxf(volume_of(track_id), 0.0001))


func _apply_volume(track_id: String) -> void:
	if track_id == track and not _players.is_empty():
		_players[_front].volume_db = _target_db(track_id)
