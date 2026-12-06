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
const MAX_PACK_BYTES := 100 * 1024 * 1024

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


## Finds the pack's download URL in the latest release and downloads it.
func download_pack() -> void:
	var api := HTTPRequest.new()
	api.timeout = 15.0
	add_child(api)
	api.request_completed.connect(_on_api_completed.bind(api))
	if api.request(API_URL, ["Accept: application/vnd.github+json", "User-Agent: superrazer-audiopack"]) != OK:
		api.queue_free()
		download_finished.emit({"ok": false, "error": "no connection"})


func _on_api_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, api: HTTPRequest) -> void:
	api.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		download_finished.emit({"ok": false, "error": "no connection"})
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary:
		download_finished.emit({"ok": false, "error": "no connection"})
		return
	for asset: Variant in data.get("assets", []):
		if str(asset.get("name", "")) == PACK_ASSET:
			_start_download(str(asset["browser_download_url"]), int(asset.get("size", 0)))
			return
	download_finished.emit({"ok": false, "error": "no pack"})


func _start_download(url: String, expected_size: int) -> void:
	if expected_size > MAX_PACK_BYTES:
		download_finished.emit({"ok": false, "error": "file too large"})
		return
	_http = HTTPRequest.new()
	_http.timeout = 30.0
	add_child(_http)
	set_process(true)
	_http.download_file = ProjectSettings.globalize_path(ZIP_PATH)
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
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ZIP_PATH))
		download_finished.emit({"ok": false, "error": "no connection"})
		return
	var error := _extract(ProjectSettings.globalize_path(ZIP_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ZIP_PATH))
	if error != "":
		download_finished.emit({"ok": false, "error": error})
		return
	download_finished.emit({"ok": missing().is_empty(), "error": ""})


## Unzips the pack into user://audio. Only paths under audio/ with no traversal are written.
static func _extract(zip_path: String) -> String:
	var reader := ZIPReader.new()
	if reader.open(zip_path) != OK:
		return "invalid pack"
	for entry in reader.get_files():
		var rel := entry.strip_edges()
		if rel.ends_with("/") or not rel.begins_with("audio/") or rel.contains("..") or rel.contains("\\"):
			continue
		var target := USER_DIR.path_join(rel.trim_prefix("audio/"))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
		var out := FileAccess.open(target, FileAccess.WRITE)
		if out == null:
			reader.close()
			return "write failed"
		out.store_buffer(reader.read_file(entry))
		out.close()
	reader.close()
	return ""
