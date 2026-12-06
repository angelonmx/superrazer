extends Node
## Scene test for the screen reader and the new settings screens. It needs the autoloads, so it
## runs as a scene: `$GODOT --headless --path game res://tests/reader_test.tscn`.

var _failures := 0
var _checks := 0


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _ready() -> void:
	Loc._loaded = true
	Loc.language = "en"
	await get_tree().process_frame
	await _run()
	await _test_gestures()
	print("READER TESTS %d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _show(screen: Control) -> void:
	add_child(screen)


func _run() -> void:
	var home := HomeScreen.new()
	_show(home)
	await get_tree().process_frame
	await get_tree().process_frame
	var texts: Array[String] = []
	for item in ScreenReader.collect(home):
		texts.append(ScreenReader.describe(item))
	print("home items: ", texts)
	_check(texts.any(func(t: String) -> bool: return t.begins_with("DRIVE")), "reader finds the DRIVE button")
	_check(texts.any(func(t: String) -> bool: return t.begins_with("SETTINGS")), "reader finds SETTINGS")
	_check(texts.any(func(t: String) -> bool: return t.ends_with("coins")), "coin balance is read as coins")
	home.queue_free()
	var settings := ReaderSettingsScreen.new("voice")
	_show(settings)
	await get_tree().process_frame
	await get_tree().process_frame
	var found: UiSlider
	for item in ScreenReader.collect(settings):
		if item is UiSlider and (item as UiSlider).label == "Speech speed":
			found = item
	_check(found != null, "voice page has a speech speed slider")
	if found != null:
		var before := ScreenReader.rate
		found.nudge(1)
		_check(ScreenReader.rate > before, "swipe up (nudge +1) raises the speech rate")
		found.nudge(-1)
		_check(is_equal_approx(ScreenReader.rate, before), "swipe down (nudge -1) lowers it back")
		_check(ScreenReader.describe(found).contains("percent"), "slider reads its value in percent")
	settings.queue_free()
	var general := ReaderSettingsScreen.new("general")
	_show(general)
	await get_tree().process_frame
	await get_tree().process_frame
	var toggles := 0
	for item in ScreenReader.collect(general):
		if item is UiToggle:
			toggles += 1
			var text := ScreenReader.describe(item)
			_check(text.ends_with("on") or text.ends_with("off"), "toggle reads its state: " + text)
	_check(toggles == 5, "general page has five toggles")
	general.queue_free()
	var about := AboutScreen.new()
	_show(about)
	await get_tree().process_frame
	var about_text: Array[String] = []
	for item in ScreenReader.collect(about):
		about_text.append(ScreenReader.describe(item))
	_check(about_text.any(func(t: String) -> bool: return t.contains("Angelonmx")), "about screen credits Angelonmx")
	about.queue_free()
	# v0.10: circular navigation, never "end of screen"
	var home2 := HomeScreen.new()
	_show(home2)
	await get_tree().process_frame
	await get_tree().process_frame
	var items := ScreenReader.collect(home2)
	_check(items.size() > 2, "home has several items")
	ScreenReader.focus_item(items[items.size() - 1])
	ScreenReader.move(1)
	_check(ScreenReader._focus == items[0], "swiping past the last item wraps to the first")
	ScreenReader.move(-1)
	_check(ScreenReader._focus == items[items.size() - 1], "swiping before the first item wraps back to the last")
	ScreenReader._focus = null
	home2.queue_free()


func _touch(index: int, pressed: bool, pos: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = pos
	ScreenReader._input(event)


func _three_finger_tap() -> void:
	for i in 3:
		_touch(i, true, Vector2(300 + i * 80, 300))
	for i in 3:
		_touch(i, false, Vector2(300 + i * 80, 300))


func _test_gestures() -> void:
	var garage := GarageScreen.new()
	_show(garage)
	await get_tree().process_frame
	await get_tree().process_frame
	var texts: Array[String] = []
	for item in ScreenReader.collect(garage):
		texts.append(ScreenReader.describe(item))
	print("garage items: ", texts)
	_check(texts.any(func(t: String) -> bool: return t.begins_with("Hatchback, selected")), "garage car button is read")
	_check(not texts.any(func(t: String) -> bool: return t.contains("locked")), "garage only lists the cars you own")
	_check(not ScreenReader.enabled, "reader is off by default")
	_three_finger_tap()
	_three_finger_tap()
	_check(not ScreenReader.enabled, "two three-finger taps are not enough")
	_three_finger_tap()
	_check(ScreenReader.enabled, "three three-finger taps turn the reader on")
	_touch(0, true, Vector2(100, 300))
	_touch(0, false, Vector2(300, 300))
	var first := ScreenReader.collect(garage)[0]
	_check(ScreenReader._focus == first, "swipe right focuses the first item")
	_touch(0, true, Vector2(100, 300))
	_touch(0, false, Vector2(300, 300))
	_check(ScreenReader._focus == ScreenReader.collect(garage)[1], "swipe right again moves to the second")
	_touch(0, true, Vector2(300, 300))
	_touch(0, false, Vector2(100, 300))
	_check(ScreenReader._focus == first, "swipe left goes back")
	_three_finger_tap()
	_three_finger_tap()
	_three_finger_tap()
	_check(not ScreenReader.enabled, "three more taps turn it off")
	ScreenReader.enabled = false
	garage.queue_free()
