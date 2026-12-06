class_name Updates
extends Node
## Update checker. Compares the running version against the latest GitHub release of
## angelonmx/superrazer and offers to open the download page. The "check at startup"
## preference is stored in user://updates.cfg.

signal checked(info: Dictionary)

const CFG_PATH := "user://updates.cfg"
const CURRENT_VERSION := "1.0.3"
const CURRENT_VERSION_CODE := 1003
const API_URL := "https://api.github.com/repos/angelonmx/superrazer/releases/latest"
const RELEASES_URL := "https://github.com/angelonmx/superrazer/releases/latest"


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
	var current := parse_version(CURRENT_VERSION)
	for i in 3:
		if latest[i] != current[i]:
			return latest[i] > current[i]
	return false


## Starts an async check. The `checked` signal fires exactly once.
func check_now() -> void:
	var http := HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_on_completed.bind(http))
	var err := http.request(API_URL, ["Accept: application/vnd.github+json", "User-Agent: superrazer-updater"])
	if err != OK:
		http.queue_free()
		checked.emit({"error": "no connection"})


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		checked.emit({"error": "no connection"})
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary or not data.has("tag_name"):
		checked.emit({"error": "no connection"})
		return
	var tag := str(data["tag_name"])
	var url := str(data.get("html_url", RELEASES_URL))
	var size := 0
	for asset: Variant in data.get("assets", []):
		if str(asset.get("name", "")).ends_with(".apk"):
			url = str(asset["browser_download_url"])
			size = int(asset.get("size", 0))
			break
	checked.emit({"error": "", "has_update": is_newer(tag), "tag": tag, "url": url,
		"size_bytes": size, "changelog": str(data.get("body", ""))})
