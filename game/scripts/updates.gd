class_name Updates
extends Node
## Checks GitHub Releases and downloads a verified APK into private app storage on Android.

signal checked(info: Dictionary)
signal download_progress(downloaded_bytes: int, total_bytes: int)
signal download_finished(result: Dictionary)

const CFG_PATH := "user://updates.cfg"
const CURRENT_VERSION := "1.0.3"
const API_URL := "https://api.github.com/repos/angelonmx/superrazer/releases/latest"
const APK_URL_PREFIX := "https://github.com/angelonmx/superrazer/releases/download/"
const APK_PATH := "user://updates/superrazer.apk"
const MAX_APK_BYTES := 300 * 1024 * 1024

var _download_http: HTTPRequest
var _download_expected_size := 0
var _progress_elapsed := 0.0
var _last_progress_bytes := -1


static func autocheck_enabled() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		return bool(cfg.get_value("updates", "autocheck", false))
	return false


static func set_autocheck(enabled: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value("updates", "autocheck", enabled)
	cfg.save(CFG_PATH)


## "v1.2.3" or "1.2" -> [1, 2, 3]
static func parse_version(tag: String) -> Array[int]:
	var out: Array[int] = []
	for part in tag.trim_prefix("v").split("."):
		out.append(int(part) if part.is_valid_int() else 0)
	while out.size() < 3:
		out.append(0)
	return out


static func is_newer(tag: String) -> bool:
	var latest := parse_version(tag)
	var current := parse_version(current_version())
	for i in 3:
		if latest[i] != current[i]:
			return latest[i] > current[i]
	return false


static func current_version() -> String:
	var version := str(ProjectSettings.get_setting("application/config/version", CURRENT_VERSION)).strip_edges()
	return version if not version.is_empty() else CURRENT_VERSION


## Prefer the universal release asset. If its name is not standardized, accept a single APK only.
static func select_apk_asset(assets: Array) -> Dictionary:
	var apks: Array[Dictionary] = []
	for asset: Variant in assets:
		if not asset is Dictionary:
			continue
		var name := str(asset.get("name", ""))
		if name.to_lower().ends_with(".apk"):
			apks.append(asset)
	if apks.is_empty():
		return {}
	for asset: Dictionary in apks:
		var name := str(asset.get("name", "")).to_lower()
		if name in ["superrazer-universal-release.apk", "superrazer-universal.apk"]:
			return asset
	for asset: Dictionary in apks:
		if str(asset.get("name", "")).to_lower() == "superrazer.apk":
			return asset
	return apks[0] if apks.size() == 1 else {}


static func is_allowed_apk_url(url: String) -> bool:
	if not url.begins_with(APK_URL_PREFIX):
		return false
	var suffix := url.trim_prefix(APK_URL_PREFIX).split("?", false)[0]
	return suffix.count("/") >= 1 and not suffix.contains("..") and not suffix.contains("\\")


## Starts an async release check. The `checked` signal fires exactly once.
func check_now() -> void:
	var http := HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_on_check_completed.bind(http))
	var err := http.request(API_URL, ["Accept: application/vnd.github+json", "User-Agent: superrazer-updater"])
	if err != OK:
		http.queue_free()
		checked.emit({"error": "no connection"})


func _on_check_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		checked.emit({"error": "no connection"})
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary or not data.has("tag_name"):
		checked.emit({"error": "no connection"})
		return
	var tag := str(data["tag_name"])
	var newer := is_newer(tag)
	if not newer:
		checked.emit({"error": "", "has_update": false, "tag": tag, "url": "", "size_bytes": 0, "changelog": str(data.get("body", ""))})
		return
	var asset := select_apk_asset(data.get("assets", []))
	if asset.is_empty():
		checked.emit({"error": "no apk"})
		return
	var url := str(asset.get("browser_download_url", ""))
	if not is_allowed_apk_url(url):
		checked.emit({"error": "no apk"})
		return
	checked.emit({"error": "", "has_update": true, "tag": tag, "url": url,
		"asset_name": str(asset.get("name", "")), "size_bytes": int(asset.get("size", 0)),
		"changelog": str(data.get("body", ""))})


static func android_installer_available() -> bool:
	if OS.get_name() != "Android":
		return false
	return JavaClassWrapper.wrap("com.angelonmx.superrazer.UpdaterBridge") != null


static func can_install_packages() -> bool:
	if not android_installer_available():
		return false
	var bridge = JavaClassWrapper.wrap("com.angelonmx.superrazer.UpdaterBridge")
	return bool(bridge.canInstallPackages())


static func open_install_settings() -> bool:
	if not android_installer_available():
		return false
	var bridge = JavaClassWrapper.wrap("com.angelonmx.superrazer.UpdaterBridge")
	return bool(bridge.openInstallSettings())


static func install_downloaded_apk() -> String:
	if not android_installer_available():
		return "unsupported"
	var bridge = JavaClassWrapper.wrap("com.angelonmx.superrazer.UpdaterBridge")
	return str(bridge.installDownloadedApk())


## Downloads only from the release URL returned by this repository's GitHub API.
func download_apk(url: String, expected_size: int = 0) -> void:
	if _download_http != null:
		download_finished.emit({"ok": false, "error": "already downloading"})
		return
	if not is_allowed_apk_url(url):
		download_finished.emit({"ok": false, "error": "invalid url"})
		return
	if expected_size < 0 or expected_size > MAX_APK_BYTES:
		download_finished.emit({"ok": false, "error": "file too large"})
		return
	var directory := ProjectSettings.globalize_path("user://updates")
	var mkdir_error := DirAccess.make_dir_recursive_absolute(directory)
	if mkdir_error != OK and mkdir_error != ERR_ALREADY_EXISTS:
		download_finished.emit({"ok": false, "error": "write failed"})
		return
	_remove_download_file()
	_download_expected_size = expected_size
	_progress_elapsed = 0.0
	_last_progress_bytes = -1
	var http := HTTPRequest.new()
	http.timeout = 180.0
	http.body_size_limit = MAX_APK_BYTES
	http.download_file = ProjectSettings.globalize_path(APK_PATH)
	add_child(http)
	_download_http = http
	http.request_completed.connect(_on_download_completed.bind(http))
	var request_error := http.request(url, ["Accept: application/vnd.android.package-archive", "User-Agent: superrazer-updater"], HTTPClient.METHOD_GET)
	if request_error != OK:
		_download_http = null
		http.queue_free()
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "no connection"})


func cancel_download() -> void:
	if _download_http == null:
		return
	var http := _download_http
	_download_http = null
	http.cancel_request()
	http.queue_free()
	_remove_download_file()
	download_finished.emit({"ok": false, "error": "cancelled"})


func _process(delta: float) -> void:
	if _download_http == null:
		return
	_progress_elapsed += delta
	if _progress_elapsed < 0.12:
		return
	_progress_elapsed = 0.0
	var downloaded := maxi(_download_http.get_downloaded_bytes(), 0)
	if downloaded == _last_progress_bytes:
		return
	_last_progress_bytes = downloaded
	var total := _download_http.get_body_size()
	if total <= 0:
		total = _download_expected_size
	download_progress.emit(downloaded, total)


func _on_download_completed(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray, http: HTTPRequest) -> void:
	if http != _download_http:
		return
	_download_http = null
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "no connection"})
		return
	if not FileAccess.file_exists(APK_PATH):
		download_finished.emit({"ok": false, "error": "write failed"})
		return
	var file := FileAccess.open(APK_PATH, FileAccess.READ)
	if file == null:
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "write failed"})
		return
	var actual_size := file.get_length()
	var header := file.get_buffer(4)
	file.close()
	if actual_size <= 0 or actual_size > MAX_APK_BYTES:
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "file too large" if actual_size > MAX_APK_BYTES else "invalid apk"})
		return
	if _download_expected_size > 0 and actual_size != _download_expected_size:
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "size mismatch"})
		return
	if header.size() != 4 or header[0] != 0x50 or header[1] != 0x4b:
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "invalid apk"})
		return
	var zip := ZIPReader.new()
	if zip.open(APK_PATH) != OK:
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "invalid apk"})
		return
	var entries := zip.get_files()
	zip.close()
	if not entries.has("AndroidManifest.xml") or not entries.has("classes.dex"):
		_remove_download_file()
		download_finished.emit({"ok": false, "error": "invalid apk"})
		return
	download_progress.emit(actual_size, actual_size)
	download_finished.emit({"ok": true, "path": APK_PATH, "size_bytes": actual_size})


func _remove_download_file() -> void:
	if FileAccess.file_exists(APK_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(APK_PATH))
