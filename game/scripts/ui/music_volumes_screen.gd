class_name MusicVolumesScreen
extends MenuScreen
## One volume slider per screen's music. Saved on the device.


func _init() -> void:
	super()
	back_target = "settings_audio"


func _ready() -> void:
	var column := _list_page("MUSIC BY SCREEN")
	for id: String in ScreenMusic.TRACKS:
		var slider := UiSlider.make(ScreenMusic.TRACK_NAMES[id], 0, 100, 10, ScreenMusic.volume_of(id) * 100.0)
		slider.name = "Slider_" + id
		slider.value_changed.connect(func(value: float) -> void: ScreenMusic.set_volume(id, value / 100.0))
		column.add_child(slider)
