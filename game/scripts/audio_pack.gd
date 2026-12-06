class_name AudioPack
extends Node
## Sound pack recovery. The audio ships inside the APK, so a normal install never downloads
## anything. If files are missing (a damaged install or a future slim build), the game says so
## in Spanish at startup and downloads the pack from the GitHub release asset
## superrazer-audio.zip into user://audio, with accessible progress. Streams prefer the
## downloaded copy when present.

signal download_progress(downloaded_bytes: int, total_bytes: int)
signal download_finished(result: Dictionary)

const MANIFEST := "res://audio/manifest.txt"
const PACK_ASSET := "superrazer-audio.zip"
const ZIP_PATH := "user://audio_pack.zip"
const USER_DIR := "user://audio"
const API_URL := "https://api.github.com/repos/angelonmx/superrazer/releases/latest"
const RELEASES_URL := "https://api.github.com/repos/angelonmx/superrazer/releases?per_page=30"
const MAX_PACK_BYTES := 100 * 1024 * 1024
## Optional high-quality pack: real recordings, downloaded on demand from the release asset
## superrazer-audio-hq.zip into user://audio_hq. Never bundled; the game works without it.
const HQ_ASSET := "superrazer-audio-hq.zip"
const HQ_ZIP := "user://audio_hq_pack.zip"
const HQ_DIR := "user://audio_hq"
const HQ_MANIFEST := "res://audio/manifest_hq.txt"
const HQ_MAX_BYTES := 2100 * 1024 * 1024

var _http: HTTPRequest


func _ready() -> void:
	set_process(false)


## Every audio file the game expects, relative to res:// (from the committed manifest).
static func manifest_files() -> Array[String]:
	var out: Array[String] = []
	var text := FileAccess.get_file_as_string(MANIFEST)
	for line in text.split("\n"):
		var rel := line.strip_edges()
		if rel != "":
			out.append(rel)
	return out


## Files with no copy in the APK and none downloaded.
static func missing() -> Array[String]:
	var out: Array[String] = []
	for rel in manifest_files():
		var res_path := "res://" + rel
		if not ResourceLoader.exists(res_path) and not FileAccess.file_exists(USER_DIR.path_join(rel.trim_prefix("audio/"))):
			out.append(rel)
	return out


## Loads a stream, preferring the downloaded copy over the bundled one.
static func load_stream(res_path: String) -> AudioStream:
	var rel := res_path.trim_prefix("res://audio/")
	var user_path := USER_DIR.path_join(rel)
	if FileAccess.file_exists(user_path):
		var real := ProjectSettings.globalize_path(user_path)
		if res_path.ends_with(".ogg"):
			return AudioStreamOggVorbis.load_from_file(real)
		if res_path.ends_with(".wav"):
			return AudioStreamWAV.load_from_file(real)
	if ResourceLoader.exists(res_path):
		return load(res_path) as AudioStream
	return null


static func has_pack(res_path: String) -> bool:
	var rel := res_path.trim_prefix("res://audio/")
	return ResourceLoader.exists(res_path) or FileAccess.file_exists(USER_DIR.path_join(rel))


## Files the HQ pack should contain (from the committed manifest), relative to user://audio_hq.
static func hq_manifest_files() -> Array[String]:
	var out: Array[String] = []
	var text := FileAccess.get_file_as_string(HQ_MANIFEST)
	for line in text.split("\n"):
		var rel := line.strip_edges()
		if rel != "":
			out.append(rel)
	return out


## HQ files not yet downloaded.
static func hq_missing() -> Array[String]:
	var out: Array[String] = []
	for rel in hq_manifest_files():
		if not FileAccess.file_exists(HQ_DIR.path_join(rel)):
			out.append(rel)
	return out


## True when the whole HQ pack sits in user://audio_hq.
static func hq_downloaded() -> bool:
	var files := hq_manifest_files()
	return not files.is_empty() and hq_missing().is_empty()


## Loads a stream from the HQ pack, or null when it is not downloaded. Paths are relative to
## user://audio_hq ("engine/aventador/idle.wav"). Supports wav, ogg and mp3.
static func load_hq(rel: String) -> AudioStream:
	var user_path := HQ_DIR.path_join(rel)
	if not FileAccess.file_exists(user_path):
		return null
	var real := ProjectSettings.globalize_path(user_path)
	if rel.ends_with(".ogg"):
		return AudioStreamOggVorbis.load_from_file(real)
	if rel.ends_with(".mp3"):
		return AudioStreamMP3.load_from_file(real)
	if rel.ends_with(".wav"):
		return AudioStreamWAV.load_from_file(real)
	return null


static func has_hq(rel: String) -> bool:
	return FileAccess.file_exists(HQ_DIR.path_join(rel))


## Deletes the downloaded HQ pack. Returns true when nothing is left.
static func remove_hq() -> bool:
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(HQ_DIR)):
		for rel in hq_manifest_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(HQ_DIR.path_join(rel)))
	return hq_missing().size() == hq_manifest_files().size()


## Downloads the HQ pack from the latest release.
func download_hq() -> void:
	_download_asset(HQ_ASSET, HQ_ZIP, HQ_DIR, HQ_MAX_BYTES, true)


## Finds the pack's download URL in the latest release and downloads it.
func download_pack() -> void:
	_download_asset(PACK_ASSET, ZIP_PATH, USER_DIR, MAX_PACK_BYTES, false)


var _asset := ""
var _zip := ""
var _dir := ""
var _max := 0
var _is_hq := false


func _download_asset(asset: String, zip_path: String, dir: String, max_bytes: int, is_hq: bool) -> void:
	_asset = asset
	_zip = zip_path
	_dir = dir
	_max = max_bytes
	_is_hq = is_hq
	var api := HTTPRequest.new()
	api.timeout = 15.0
	add_child(api)
	api.request_completed.connect(_on_api_completed.bind(api))
	if api.request(RELEASES_URL if is_hq else API_URL, ["Accept: application/vnd.github+json", "User-Agent: superrazer-audiopack"]) != OK:
		api.queue_free()
		download_finished.emit({"ok": false, "error": "no connection"})


func _on_api_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, api: HTTPRequest) -> void:
	api.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		download_finished.emit({"ok": false, "error": "no connection"})
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	var releases: Array = []
	if data is Dictionary:
		releases = [data]
	elif data is Array:
		releases = data
	else:
		download_finished.emit({"ok": false, "error": "no connection"})
		return
	for release: Variant in releases:
		for asset: Variant in release.get("assets", []):
			if str(asset.get("name", "")) == _asset:
				_start_download(str(asset["browser_download_url"]), int(asset.get("size", 0)))
				return
	download_finished.emit({"ok": false, "error": "no pack"})


func _start_download(url: String, expected_size: int) -> void:
	if expected_size > _max:
		download_finished.emit({"ok": false, "error": "file too large"})
		return
	_http = HTTPRequest.new()
	_http.timeout = 30.0
	add_child(_http)
	set_process(true)
	_http.download_file = ProjectSettings.globalize_path(_zip)
	_http.request_completed.connect(_on_pack_downloaded)
	if _http.request(url, ["User-Agent: superrazer-audiopack"]) != OK:
		_http.queue_free()
		_http = null
		download_finished.emit({"ok": false, "error": "no connection"})


func _process(_delta: float) -> void:
	if _http != null:
		download_progress.emit(_http.get_downloaded_bytes(), _http.get_body_length())


func _on_pack_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_http.queue_free()
	_http = null
	set_process(false)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_zip))
		download_finished.emit({"ok": false, "error": "no connection"})
		return
	var prefix := "audio_hq/" if _is_hq else "audio/"
	var error := _extract_to(ProjectSettings.globalize_path(_zip), _dir, prefix)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_zip))
	if error != "":
		download_finished.emit({"ok": false, "error": error})
		return
	var left := hq_missing() if _is_hq else missing()
	download_finished.emit({"ok": left.is_empty(), "error": ""})


## Unzips a pack into dir. Only paths under prefix with no traversal are written.
static func _extract_to(zip_path: String, dir: String, prefix: String) -> String:
	var reader := ZIPReader.new()
	if reader.open(zip_path) != OK:
		return "invalid pack"
	for entry in reader.get_files():
		var rel := entry.strip_edges()
		if rel.ends_with("/") or not rel.begins_with(prefix) or rel.contains("..") or rel.contains("\\"):
			continue
		var target := dir.path_join(rel.trim_prefix(prefix))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
		var out := FileAccess.open(target, FileAccess.WRITE)
		if out == null:
			reader.close()
			return "write failed"
		out.store_buffer(reader.read_file(entry))
		out.close()
	reader.close()
	return ""
