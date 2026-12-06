class_name ReaderChoiceScreen
extends MenuScreen
## A list of speech engines or voices. Activating an item selects it and goes back.

var kind := "voices"


func _init(list_kind: String = "voices") -> void:
	super()
	kind = list_kind
	back_target = "reader_voice"


func _ready() -> void:
	var column := _list_page("SPEECH ENGINE" if kind == "engines" else "VOICE")
	var items := _items()
	if items.is_empty():
		var note := UiKit.label("Nothing to choose here on this device.", 28, UiKit.CREAM_DIM)
		column.add_child(note)
	for i in items.size():
		var entry: Dictionary = items[i]
		var button := _row_button(_text(entry))
		button.name = "Choice_%d" % i
		button.pressed.connect(_choose.bind(entry))
		column.add_child(button)


func _items() -> Array:
	if kind == "engines":
		var list: Array = [{"id": "", "name": Loc.t("System default")}]
		list.append_array(ScreenReader.engines())
		return list
	return ScreenReader.all_voices()


func _is_current(entry: Dictionary) -> bool:
	if kind == "engines":
		return str(entry.get("id", "")) == ScreenReader.engine_id
	return str(entry.get("id", "")) == ScreenReader._pick_voice()


func _text(entry: Dictionary) -> String:
	var name := str(entry.get("name", entry.get("id", "")))
	if kind == "voices" and str(entry.get("language", "")) != "":
		name += ", " + str(entry["language"])
	return Loc.t("%s, selected") % name if _is_current(entry) else name


func _choose(entry: Dictionary) -> void:
	if kind == "engines":
		ScreenReader.set_engine(str(entry.get("id", "")))
	else:
		ScreenReader.set_voice(str(entry.get("id", "")))
	Sfx.play_ui_purchase()
	ScreenReader.speak(Loc.t("%s selected") % str(entry.get("name", entry.get("id", ""))), true)
	go(back_target)
