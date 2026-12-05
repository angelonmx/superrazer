class_name Backup
extends RefCounted
## Backup and restore of everything saved on the device: progress, settings, language and music
## volumes. The backup is one JSON text file. Export asks the system where to save it; import asks
## which file to read.

const APP_ID := "superrazer-backup"
const VERSION := 1
const FILE_NAME := "superrazer-backup.json"
const FILES: Array[String] = ["user://save.cfg", "user://reader.cfg", "user://lang.cfg", "user://music.cfg"]


## The backup as text.
static func build() -> String:
	GameState.save_game()
	var files := {}
	for path in FILES:
		if FileAccess.file_exists(path):
			files[path.get_file()] = FileAccess.get_file_as_string(path)
	return JSON.stringify({"app": APP_ID, "version": VERSION, "files": files}, "\t")


## Checks a backup text and returns its files {name: text}, or an empty dictionary if it is not ours.
static func parse(text: String) -> Dictionary:
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY or data.get("app", "") != APP_ID:
		return {}
	var files: Variant = data.get("files", {})
	if typeof(files) != TYPE_DICTIONARY:
		return {}
	var allowed := FILES.map(func(p: String) -> String: return p.get_file())
	var out := {}
	for name: String in files:
		if allowed.has(name) and typeof(files[name]) == TYPE_STRING:
			out[name] = files[name]
	return out


## Writes the files back and reloads every system that reads them. Returns false if nothing was restored.
static func restore(text: String) -> bool:
	var files := parse(text)
	if files.is_empty():
		return false
	for name: String in files:
		var file := FileAccess.open("user://" + name, FileAccess.WRITE)
		if file == null:
			return false
		file.store_string(files[name])
		file.close()
	GameState.load_game()
	ScreenReader.load_settings()
	ScreenReader.apply_audio()
	Loc.reread()
	ScreenMusic.reread()
	return true


static func write_to(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(build())
	file.close()
	return true


static func read_from(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)
