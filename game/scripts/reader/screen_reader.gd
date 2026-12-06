extends Node
## Autoload "ScreenReader": a small built-in screen reader with its own speech and gestures.
##
## Off by default. A three-finger triple tap turns it on or off on every screen except while
## driving. While it is on, touches never reach the buttons directly (they are swallowed here)
## and these gestures work instead:
##   tap                      focus and read the item under the finger
##   swipe right / left       next / previous item
##   double tap               activate the focused item
##   swipe up / down          on a slider: increase / decrease it
##   two-finger tap           stop speaking
##   three-finger triple tap  screen reader on / off
## Items are the visible buttons, labels, pip bars and sliders of the current screen, in tree order.
## Speech uses the system text-to-speech engine through DisplayServer.

signal changed

const CFG_PATH := "user://reader.cfg"
const GAMEPLAY_SCENE := "res://main.tscn"
const GROUP_MENU := "reader_menu"
const TAP_MAX_MOVE := 30.0
const SWIPE_MIN := 70.0
const DOUBLE_TAP_TIME := 0.35
const DOUBLE_TAP_DISTANCE := 90.0
const MULTI_TAP_TIME := 0.45
const TRIPLE_WINDOW := 1.4
const SCREEN_SETTLE := 0.35
const CHANGE_SETTLE := 0.3
const SAMPLE_TEXT := "This is how I sound."
const NODE_NAME_TEXT := {
	"PrevVehicle": "Previous vehicle",
	"NextVehicle": "Next vehicle",
	"Back": "Back",
}

var enabled := false
var speak_roles := true
var speak_hints := true
var announce_screens := true
var spatial_audio := true
var callouts := true
var voice_ids := {}
## Package of the chosen text-to-speech engine. Empty means the system default, spoken through Godot.
var engine_id := ""
var _bridge: Object
var rate := 1.0
var pitch := 1.0
var volume := 100
var music_volume := 1.0
var sfx_volume := 1.0

const EXPLORE_HOLD := 0.22
var earcons := true
var _focus: Node
var _explored: Node
var _exploring := false
var _touches := {}
var _gesture_max := 0
var _gesture_moved := false
var _gesture_start := 0.0
var _multi_taps: Array[float] = []
var _last_tap_time := -10.0
var _last_tap_pos := Vector2.ZERO
var _tap_token := 0
var _screen_sig := ""
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_audio()
	_start_engine()


func _process(_delta: float) -> void:
	var sig := _current_signature()
	if sig == _screen_sig:
		return
	_screen_sig = sig
	_focus = null
	earcon(&"earcon_screen")
	if enabled and not in_gameplay():
		_announce_screen()
	elif in_gameplay():
		stop()


# Settings

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return
	enabled = bool(cfg.get_value("reader", "enabled", false))
	speak_roles = bool(cfg.get_value("reader", "speak_roles", true))
	speak_hints = bool(cfg.get_value("reader", "speak_hints", true))
	announce_screens = bool(cfg.get_value("reader", "announce_screens", true))
	earcons = bool(cfg.get_value("reader", "earcons", true))
	spatial_audio = bool(cfg.get_value("audio", "spatial", true))
	callouts = bool(cfg.get_value("audio", "callouts", true))
	engine_id = str(cfg.get_value("voice", "engine", ""))
	var saved: Variant = cfg.get_value("voice", "ids", {})
	voice_ids = saved if saved is Dictionary else {}
	rate = clampf(float(cfg.get_value("voice", "rate", 1.0)), 0.5, 10.0)
	pitch = clampf(float(cfg.get_value("voice", "pitch", 1.0)), 0.5, 1.5)
	volume = clampi(int(cfg.get_value("voice", "volume", 100)), 10, 100)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("reader", "enabled", enabled)
	cfg.set_value("reader", "speak_roles", speak_roles)
	cfg.set_value("reader", "speak_hints", speak_hints)
	cfg.set_value("reader", "announce_screens", announce_screens)
	cfg.set_value("reader", "earcons", earcons)
	cfg.set_value("audio", "spatial", spatial_audio)
	cfg.set_value("audio", "callouts", callouts)
	cfg.set_value("voice", "engine", engine_id)
	cfg.set_value("voice", "ids", voice_ids)
	cfg.set_value("voice", "rate", rate)
	cfg.set_value("voice", "pitch", pitch)
	cfg.set_value("voice", "volume", volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.save(CFG_PATH)


func apply_audio() -> void:
	AudioBuses.set_music_volume(music_volume)
	AudioBuses.set_sfx_volume(sfx_volume)


func set_enabled(value: bool, say := true) -> void:
	if enabled == value:
		return
	if say:
		speak("Screen reader on." if value else "Screen reader off.", true)
	enabled = value
	_focus = null
	save_settings()
	changed.emit()
	if value and not in_gameplay():
		_announce_screen(true)


# Speech

func speak(text: String, interrupt := true) -> void:
	if text.strip_edges().is_empty():
		return
	if _bridge_active():
		_bridge.speak(_speakable(Loc.t(text)), _pick_voice(), rate, pitch, volume, interrupt)
		return
	DisplayServer.tts_speak(_speakable(Loc.t(text)), "" if engine_id != "" else _pick_voice(), volume, pitch, rate, 0, interrupt)


func stop() -> void:
	if _bridge_active():
		_bridge.stop()
	DisplayServer.tts_stop()


# Engines (Android only: the game talks to the chosen engine itself)

func _start_engine() -> void:
	if OS.get_name() != "Android":
		return
	_bridge = JavaClassWrapper.wrap("com.angelonmx.superrazer.TtsBridge")
	if _bridge != null and engine_id != "":
		_bridge.start(engine_id)


func _bridge_active() -> bool:
	return engine_id != "" and _bridge != null and _bridge.isReady()


## Installed engines as [{id, name}]. Empty where the system cannot list them.
func engines() -> Array:
	var list: Array = []
	if _bridge == null:
		return list
	for line in str(_bridge.engines()).split("\n", false):
		var parts := line.split("|")
		if parts.size() >= 2:
			list.append({"id": parts[0], "name": parts[1]})
	return list


func engine_name() -> String:
	if engine_id == "":
		return Loc.t("System default")
	for entry: Dictionary in engines():
		if entry["id"] == engine_id:
			return str(entry["name"])
	return engine_id


## Moves to the next engine (system default first). The voice list is ready a moment later.
func cycle_engine() -> void:
	var list := engines()
	if list.is_empty():
		return
	var index := -1
	for i in list.size():
		if (list[i] as Dictionary)["id"] == engine_id:
			index = i
	if index + 1 >= list.size():
		engine_id = ""
	else:
		engine_id = str((list[index + 1] as Dictionary)["id"])
	if _bridge != null:
		_bridge.start(engine_id)
	save_settings()


func _bridge_voices() -> Array:
	var out: Array = []
	for line in str(_bridge.voices()).split("\n", false):
		var parts := line.split("|")
		if parts.size() >= 2:
			out.append({"id": parts[0], "name": parts[0], "language": parts[1]})
	return out


## Voices of the current language (or every voice when none matches).
func voices() -> Array:
	var all: Array = _bridge_voices() if _bridge_active() else DisplayServer.tts_get_voices()
	var matching: Array = []
	for voice: Dictionary in all:
		if _voice_matches(voice):
			matching.append(voice)
	return matching if not matching.is_empty() else all


func _voice_matches(voice: Dictionary) -> bool:
	var code := str(voice.get("language", "")).to_lower().replace("-", "_")
	if Loc.language == "es":
		return code.begins_with("es") or code.begins_with("spa")
	return code.begins_with("en")


## Every voice the engine offers, the ones for the current language first.
func all_voices() -> Array:
	var all: Array = _bridge_voices() if _bridge_active() else DisplayServer.tts_get_voices()
	var first: Array = []
	var rest: Array = []
	for voice: Dictionary in all:
		if _voice_matches(voice):
			first.append(voice)
		else:
			rest.append(voice)
	return first + rest


func set_engine(id: String) -> void:
	engine_id = id
	if _bridge != null:
		_bridge.start(engine_id)
	save_settings()


func set_voice(id: String) -> void:
	voice_ids[Loc.language] = id
	save_settings()


func voice_name() -> String:
	for voice: Dictionary in all_voices():
		if voice.get("id", "") == _pick_voice():
			return str(voice.get("name", "Default"))
	return "Default"


func cycle_voice() -> void:
	var list := voices()
	if list.is_empty():
		return
	var index := -1
	for i in list.size():
		if (list[i] as Dictionary).get("id", "") == _pick_voice():
			index = i
	voice_ids[Loc.language] = str((list[posmod(index + 1, list.size())] as Dictionary).get("id", ""))
	save_settings()
	if not enabled:
		speak(SAMPLE_TEXT)


func _pick_voice() -> String:
	var saved_id := str(voice_ids.get(Loc.language, ""))
	if saved_id != "":
		for voice: Dictionary in all_voices():
			if voice.get("id", "") == saved_id:
				return saved_id
	var list := voices()
	if list.is_empty():
		return ""
	var saved := str(voice_ids.get(Loc.language, ""))
	for voice: Dictionary in list:
		if voice.get("id", "") == saved:
			return saved
	return str((list[0] as Dictionary).get("id", ""))


## Makes symbols and shouted captions read naturally.
static func _speakable(text: String) -> String:
	var out := text.replace("\n", ". ").replace(" / ", " of ").replace("  -  ", ", ").replace(" - ", ", ")
	if out.begins_with("+"):
		out = "plus " + out.substr(1)
	return out.replace("!", ".")


# Items

func in_gameplay() -> bool:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != GAMEPLAY_SCENE:
		return false
	return get_tree().get_first_node_in_group(GROUP_MENU) == null


func _scope() -> Node:
	var results := get_tree().get_first_node_in_group(GROUP_MENU)
	return results if results != null else get_tree().current_scene


func _current_signature() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	var results := get_tree().get_first_node_in_group(GROUP_MENU)
	var sig := str(scene.get_instance_id())
	if results != null:
		sig += "r" + str(results.get_instance_id())
	if scene.has_method("current_screen"):
		var screen: Object = scene.call("current_screen")
		if screen != null:
			sig += "s" + str((screen as Object).get_instance_id())
	return sig


## All readable items of the current screen in reading order.
func collect(root: Node = null) -> Array[Node]:
	var out: Array[Node] = []
	var scope := root if root != null else _scope()
	if scope != null:
		_walk(scope, out)
	return out


func _walk(node: Node, out: Array[Node]) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is BaseButton or node is UiSlider:
		if (node as Control).size.x > 1.0:
			out.append(node)
		return
	if node is Label:
		if not (node as Label).text.strip_edges().is_empty():
			out.append(node)
		return
	if node is PipBar:
		out.append(node)
		return
	for child in node.get_children():
		_walk(child, out)


func is_slider(node: Node) -> bool:
	return node is UiSlider


func describe(node: Node) -> String:
	if node is Label:
		var text := (node as Label).text.strip_edges()
		if _inside(node, "CoinBadge"):
			return Loc.t("%s coins") % text
		return Loc.t(text)
	if node is PipBar:
		return Loc.t("%d of %d") % [(node as PipBar).filled, (node as PipBar).total]
	if node is UiSlider:
		var slider := node as UiSlider
		return "%s, %s" % [Loc.t(slider.label), slider.display()]
	if node is BaseButton:
		return _describe_button(node as BaseButton)
	return ""


func _describe_button(button: BaseButton) -> String:
	var parts: Array[String] = []
	var own := ""
	if button is Button:
		own = (button as Button).text.strip_edges()
	if button is UiButton and not (button as UiButton).caption().is_empty():
		own = (button as UiButton).caption().strip_edges()
	if not own.is_empty():
		parts.append(own)
	_collect_labels(button, parts, own.is_empty())
	if parts.is_empty():
		parts.append(Loc.t(NODE_NAME_TEXT.get(String(button.name), String(button.name).capitalize())))
	var text := ". ".join(parts)
	if button.toggle_mode:
		return "%s, %s" % [text, Loc.t("on") if button.button_pressed else Loc.t("off")]
	return text


func _collect_labels(node: Node, parts: Array[String], include_title: bool) -> void:
	for child in node.get_children():
		if child is Label and (child as CanvasItem).visible:
			var text := (child as Label).text.strip_edges()
			if text.is_empty():
				continue
			if include_title or text != (parts[0] if not parts.is_empty() else ""):
				if text.replace(",", "").is_valid_int():
					text += " " + Loc.t("coins")
				if not parts.has(text):
					parts.append(text)
		_collect_labels(child, parts, include_title)


func _inside(node: Node, class_name_text: String) -> bool:
	var parent := node.get_parent()
	while parent != null:
		if parent.get_class() == "PanelContainer" and parent.get_script() != null and (parent.get_script() as Script).get_global_name() == class_name_text:
			return true
		parent = parent.get_parent()
	return false


func role_text(node: Node) -> String:
	if not speak_roles:
		return ""
	if node is UiSlider:
		return Loc.t("slider")
	if node is BaseButton:
		if (node as BaseButton).disabled:
			return Loc.t("button, unavailable")
		return Loc.t("switch") if (node as BaseButton).toggle_mode else Loc.t("button")
	return ""


func hint_text(node: Node) -> String:
	if not speak_hints:
		return ""
	if node is UiSlider:
		return Loc.t("Swipe up or down to adjust.")
	if node is BaseButton and not (node as BaseButton).disabled:
		return Loc.t("Double tap to activate.")
	return ""


## What is spoken when an item gets the focus.
func full_text(node: Node) -> String:
	var parts: Array[String] = [describe(node)]
	var role := role_text(node)
	if not role.is_empty():
		parts.append(role)
	var hint := hint_text(node)
	if not hint.is_empty():
		parts.append(hint)
	return ". ".join(parts)


## Plays a reader earcon (when the reader is on and earcons are enabled).
func earcon(id: StringName, pitch: float = 1.0) -> void:
	if enabled and earcons:
		Sfx.play(id, 0.0, pitch)


func focus_item(node: Node) -> void:
	_focus = node
	speak(full_text(node), true)


func move(step: int) -> void:
	var items := collect()
	if items.is_empty():
		speak("Nothing here.")
		return
	var index := items.find(_focus)
	if index == -1:
		index = -1 if step > 0 else items.size()
	var next := posmod(index + step, items.size())
	earcon(&"earcon_flip")
	focus_item(items[next])


func item_at(position: Vector2) -> Node:
	var found: Node
	for item in collect():
		if item is Control and (item as Control).get_global_rect().has_point(position):
			found = item
	return found


func adjust(direction: int) -> void:
	if _focus is UiSlider and is_instance_valid(_focus):
		var slider := _focus as UiSlider
		slider.nudge(direction)
		var span := maxf(slider.max_value - slider.min_value, 0.001)
		earcon(&"earcon_slider", 0.55 + 1.6 * (slider.value - slider.min_value) / span)
		speak(slider.display(), true)
	else:
		speak("Not adjustable.", true)


func activate() -> void:
	if _busy:
		return
	if _focus == null or not is_instance_valid(_focus):
		speak("Nothing focused. Swipe right to explore.")
		return
	if _focus is BaseButton:
		var button := _focus as BaseButton
		if button.disabled:
			speak("Unavailable.")
			return
		_busy = true
		earcon(&"earcon_activate")
		var before := _snapshot()
		var sig := _screen_sig
		if button.toggle_mode:
			button.button_pressed = not button.button_pressed
		button.pressed.emit()
		await get_tree().create_timer(CHANGE_SETTLE).timeout
		_busy = false
		if _screen_sig != sig or _current_signature() != sig:
			return
		_speak_changes(before)
	elif _focus is UiSlider:
		speak(full_text(_focus), true)


func _snapshot() -> Dictionary:
	var out := {}
	for item in collect():
		out[item.get_instance_id()] = describe(item)
	return out


func _speak_changes(before: Dictionary) -> void:
	var lines: Array[String] = []
	var focus_changed := false
	for item in collect():
		var id := item.get_instance_id()
		var now := describe(item)
		if before.get(id, "") != now:
			if item == _focus:
				focus_changed = true
			else:
				lines.append(now)
	if focus_changed and is_instance_valid(_focus):
		lines.push_front(describe(_focus))
	if not lines.is_empty():
		speak(". ".join(lines), true)


func _announce_screen(force := false) -> void:
	if not (announce_screens or force):
		return
	await get_tree().create_timer(SCREEN_SETTLE).timeout
	if not enabled or in_gameplay():
		return
	var labels: Array[String] = []
	var results := get_tree().get_first_node_in_group(GROUP_MENU) != null
	for item in collect():
		if item is Label:
			labels.append(describe(item))
			if not results:
				break
	if labels.is_empty():
		return
	speak(". ".join(labels) + ".", true)


# Gestures

func _input(event: InputEvent) -> void:
	if in_gameplay():
		_touches.clear()
		return
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
	if enabled and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion):
		get_viewport().set_input_as_handled()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _touches.is_empty():
			_gesture_max = 0
			_gesture_moved = false
			_exploring = false
			_explored = null
			_gesture_start = _now()
		_touches[event.index] = event.position
		_gesture_max = maxi(_gesture_max, _touches.size())
		return
	if not _touches.has(event.index):
		return
	var start: Vector2 = _touches[event.index]
	_touches.erase(event.index)
	if _touches.is_empty():
		_finish_gesture(start, event.position)


func _on_drag(event: InputEventScreenDrag) -> void:
	if _touches.has(event.index):
		var start: Vector2 = _touches[event.index]
		if start.distance_to(event.position) > TAP_MAX_MOVE:
			if not _gesture_moved and enabled and _touches.size() == 1 and _gesture_max == 1:
				# A finger that rests before it moves explores; a quick flick is a swipe.
				_exploring = _now() - _gesture_start >= EXPLORE_HOLD
			_gesture_moved = true
		if _exploring and enabled and _touches.size() == 1:
			var item := item_at(event.position)
			if item != null and item != _explored:
				_explored = item
				earcon(&"earcon_explore")
				focus_item(item)


func _finish_gesture(start: Vector2, end: Vector2) -> void:
	var elapsed := _now() - _gesture_start
	if _exploring and _gesture_max == 1:
		_exploring = false
		return
	if _gesture_max >= 3:
		if not _gesture_moved and elapsed < MULTI_TAP_TIME:
			_on_three_finger_tap()
		return
	if _gesture_max == 2 and _gesture_moved and (end - start).length() >= SWIPE_MIN:
		_scroll_screen(end - start)
		return
	if not enabled:
		return
	if _gesture_max == 2:
		if not _gesture_moved and elapsed < MULTI_TAP_TIME:
			stop()
		return
	var delta := end - start
	if delta.length() < TAP_MAX_MOVE:
		_on_tap(end)
	elif delta.length() >= SWIPE_MIN:
		_on_swipe(delta)


## Two fingers moving up scroll the current screen down, moving down scroll it up.
func _scroll_screen(delta: Vector2) -> void:
	if absf(delta.y) < absf(delta.x):
		return
	var scope := _scope()
	if scope == null:
		return
	var box := _find_scroll(scope)
	if box == null:
		return
	var page := box.size.y * 0.7
	var before := box.scroll_vertical
	box.scroll_vertical = maxi(0, int(box.scroll_vertical + (page if delta.y < 0.0 else -page)))
	if box.scroll_vertical != before:
		earcon(&"earcon_flip", 0.8)
		if enabled:
			speak(Loc.t("Scrolled down") if delta.y < 0.0 else Loc.t("Scrolled up"), true)
	elif enabled:
		speak(Loc.t("End of list") if delta.y < 0.0 else Loc.t("Top of list"), true)


func _find_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer and (node as CanvasItem).is_visible_in_tree():
		var box := node as ScrollContainer
		if box.get_v_scroll_bar().max_value > box.size.y + 1.0:
			return box
	for child in node.get_children():
		var found := _find_scroll(child)
		if found != null:
			return found
	return null


func _on_three_finger_tap() -> void:
	var now := _now()
	_multi_taps.append(now)
	while not _multi_taps.is_empty() and now - _multi_taps[0] > TRIPLE_WINDOW:
		_multi_taps.pop_front()
	if _multi_taps.size() >= 3:
		_multi_taps.clear()
		set_enabled(not enabled)


func _on_tap(position: Vector2) -> void:
	var now := _now()
	if now - _last_tap_time < DOUBLE_TAP_TIME and position.distance_to(_last_tap_pos) < DOUBLE_TAP_DISTANCE:
		# Second tap: activate whatever has the focus. The first tap has not moved the focus yet.
		_last_tap_time = -10.0
		_tap_token += 1
		activate()
		return
	_last_tap_time = now
	_last_tap_pos = position
	_tap_token += 1
	var token := _tap_token
	await get_tree().create_timer(DOUBLE_TAP_TIME).timeout
	if token != _tap_token or not enabled:
		return
	var item := item_at(position)
	if item != null:
		focus_item(item)


func _on_swipe(delta: Vector2) -> void:
	_last_tap_time = -10.0
	_tap_token += 1
	if absf(delta.x) >= absf(delta.y):
		move(1 if delta.x > 0.0 else -1)
	else:
		adjust(1 if delta.y < 0.0 else -1)
