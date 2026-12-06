class_name UiSlider
extends Control
## Settings slider: a caption and value on top, a track below. Drag it with a finger, or let the
## screen reader nudge it (swipe up increases, swipe down decreases).

signal value_changed(value: float)

const TRACK_HEIGHT := 18.0
const KNOB_RADIUS := 20.0
const FEEDBACK_INTERVAL_MS := 75

var label := ""
var min_value := 0.0
var max_value := 100.0
var step := 5.0
var unit := "%"
var _last_feedback_ms := -1000
var value := 50.0:
	set(new_value):
		value = clampf(snappedf(new_value, step), min_value, max_value)
		queue_redraw()


static func make(caption_text: String, low: float, high: float, step_size: float, current: float, unit_text := "%") -> UiSlider:
	var slider := UiSlider.new()
	slider.label = caption_text
	slider.min_value = low
	slider.max_value = high
	slider.step = step_size
	slider.unit = unit_text
	slider.value = current
	return slider


func _init() -> void:
	custom_minimum_size = Vector2(0.0, UiKit.BUTTON_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func display() -> String:
	var shown := str(roundi(value))
	return "%s %s" % [shown, Loc.t("percent")] if unit == "%" else "%s %s" % [shown, unit]


func nudge(direction: int) -> void:
	var before := value
	value = value + step * direction
	if value != before:
		_play_value_feedback()
		value_changed.emit(value)


func _gui_input(event: InputEvent) -> void:
	var pressed := false
	var x := 0.0
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pressed = (event as InputEventMouseButton).pressed
		x = (event as InputEventMouseButton).position.x
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		pressed = true
		x = (event as InputEventMouseMotion).position.x
	if not pressed:
		return
	var span := maxf(size.x - 2.0 * KNOB_RADIUS, 1.0)
	var ratio := clampf((x - KNOB_RADIUS) / span, 0.0, 1.0)
	var before := value
	value = min_value + ratio * (max_value - min_value)
	if value != before:
		_play_value_feedback()
		value_changed.emit(value)


## A short earcon confirms slider movement without flooding the audio bus during a drag.
func _play_value_feedback() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_feedback_ms < FEEDBACK_INTERVAL_MS:
		return
	_last_feedback_ms = now
	var ratio := 0.0 if max_value <= min_value else (value - min_value) / (max_value - min_value)
	Sfx.play(&"earcon_slider", -10.0, lerpf(0.75, 1.5, ratio))


func _draw() -> void:
	var font := get_theme_default_font()
	draw_string(font, Vector2(8.0, 34.0), Loc.t(label), HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.65, 30, UiKit.CREAM)
	draw_string(font, Vector2(size.x - 8.0 - 220.0, 34.0), display().replace(" " + Loc.t("percent"), "%"), HORIZONTAL_ALIGNMENT_RIGHT, 220.0, 28, UiKit.TEAL)
	var top := size.y - KNOB_RADIUS - TRACK_HEIGHT * 0.5 - 6.0
	var track := Rect2(Vector2(KNOB_RADIUS, top), Vector2(maxf(size.x - 2.0 * KNOB_RADIUS, 1.0), TRACK_HEIGHT))
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1.0, 1.0, 1.0, 0.18)
	back.set_corner_radius_all(roundi(TRACK_HEIGHT * 0.5))
	draw_style_box(back, track)
	var ratio := 0.0 if max_value <= min_value else (value - min_value) / (max_value - min_value)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiKit.TEAL
	fill.set_corner_radius_all(roundi(TRACK_HEIGHT * 0.5))
	draw_style_box(fill, Rect2(track.position, Vector2(maxf(track.size.x * ratio, TRACK_HEIGHT), TRACK_HEIGHT)))
	draw_circle(track.position + Vector2(track.size.x * ratio, TRACK_HEIGHT * 0.5), KNOB_RADIUS, UiKit.CREAM)
