class_name TipsScreen
extends MenuScreen
## Short tips about the screen reader gestures and the game.

const TIPS: Array[String] = [
	"Turn the screen reader on or off outside of driving with a three-finger triple tap.",
	"Tap to hear what is under your finger. Swipe right or left to go to the next or previous item.",
	"Double tap anywhere to activate the selected item.",
	"On a slider, swipe up to increase and down to decrease.",
	"A two-finger tap stops the speech.",
	"Two fingers swipe up while driving to switch the autopilot on or off. Two fingers swipe down for the turbo, if you own it.",
	"While driving, a tone follows the car's rotation: higher when the nose is up, lower when it is down, pulsing when it spins in the air.",
	"Collect coins to buy and upgrade vehicles in the garage.",
	"While driving, keep one finger on the screen to go. Hold it still to stay in your lane, and move it down to brake.",
	"Move the finger a little left or right to change lane. Keep it moved and the lane keeps changing; move it back to return. There are three lanes. Hazards and pickups only matter in their own lane, and the engine sound moves with your lane.",
	"Rocks tick, cars hum, and bonuses chime. Each one is placed to the left, centre or right of you by its lane, and gets louder as it gets closer.",
	"Super bonuses are worth 100 coins.",
	"Manual cars: three fingers up shifts up, three fingers down shifts down. Automatic cars shift by themselves.",
]


func _init() -> void:
	super()
	back_target = "settings"


func _ready() -> void:
	var page := build_page("TIPS")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var panel := UiKit.panel(UiKit.PANEL_FILL, UiKit.PANEL_RADIUS, 22)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	var column := UiKit.vbox(16)
	panel.add_child(column)
	for tip in TIPS:
		var label := UiKit.label(tip, 28, UiKit.CREAM)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(860.0, 0.0)
		column.add_child(label)
