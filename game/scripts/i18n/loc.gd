class_name Loc
extends RefCounted
## Tiny translation layer. Game text is written in English and looked up here; `t()` returns the
## Spanish text when the language is Spanish and the English text otherwise (also for any text
## that has no entry). Formatted strings are translated first and formatted afterwards:
## `Loc.t("Need %s more coins") % amount`.

const CFG_PATH := "user://lang.cfg"
const DEFAULT := "es"
const NAMES := {"es": "Español", "en": "English"}
const ORDER: Array[String] = ["es", "en"]

static var language := DEFAULT
static var _loaded := false


static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		var code := str(cfg.get_value("lang", "code", DEFAULT))
		if NAMES.has(code):
			language = code


## Re-reads the saved language (after a backup import).
static func reread() -> void:
	_loaded = false
	language = DEFAULT
	ensure()


static func t(text: String) -> String:
	ensure()
	if language == "es":
		return str(LocEs.STRINGS.get(text, LocEs2.STRINGS.get(text, CatalogGen.spanish().get(text, text))))
	return text


static func set_language(code: String) -> void:
	ensure()
	if not NAMES.has(code):
		return
	language = code
	var cfg := ConfigFile.new()
	cfg.set_value("lang", "code", code)
	cfg.save(CFG_PATH)


static func next_language() -> String:
	ensure()
	return ORDER[(ORDER.find(language) + 1) % ORDER.size()]


static func language_name() -> String:
	ensure()
	return NAMES[language]
