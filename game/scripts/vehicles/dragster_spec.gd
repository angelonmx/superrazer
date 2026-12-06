class_name DragsterSpec
extends VehicleSpec
## Dragster: a very long, very light rail with a huge engine. Violent launches, tippy hills.

const BODY := Color("3d3f4a")
const BODY_LIGHT := Color("8a8fa0")
const BODY_DARK := Color("22242c")
const ACCENT := Color("ff5a3c")
const TRIM := Color("1c2230")
const SILL := 22.0

const OUTLINE: Array[Vector2] = [
	Vector2(-118, 22), Vector2(-122, 10), Vector2(-110, 2), Vector2(-60, -4), Vector2(-30, -22), Vector2(-14, -26),
	Vector2(20, -14), Vector2(90, -8), Vector2(118, -2), Vector2(120, 10), Vector2(116, 22),
]


func _init() -> void:
	recorded_engine = "v8"
	mass = 8.0
	gyration = 66.0
	center_of_mass = Vector2(-14.0, 6.0)
	linear_damp = 0.02
	hull = hull_from(OUTLINE, SILL, 40.0, 80.0, 8.0)
	dummy_pos = Vector2(-24.0, -22.0)
	head_center = Vector2(-22.0, -46.0)
	head_radius = 12.0
	wheel_radius = 26.0
	wheel_mass = 1.3
	wheel_xs = PackedFloat32Array([-86.0, 88.0])
	mount_y = 6.0
	rest_offset = 24.0
	travel = 34.0
	spring_k = 560.0
	spring_c = 30.0
	drive_torque = 420000.0
	drive_share = PackedFloat32Array([1.0, 0.0])
	brake_torque = 160000.0
	max_spin = 84.0
	reaction = 0.26
	air_accel = 4.5
	base_grip = 0.5
	bot_air_gain = 0.5
	bot_air_lead = 0.15
	dust_color = Color(0.6, 0.6, 0.65, 0.3)
	add_strut(0, Vector2(-50, 4), 5.0, TRIM)
	add_strut(1, Vector2(56, 2), 4.0, TRIM)


func draw_body(body: Node2D, _overlay: Node2D) -> Node2D:
	VehicleArt.beam(body, Vector2(118, 0), 320.0, 30.0)
	VehicleArt.stroke(body, PackedVector2Array(OUTLINE), VehicleArt.INK, 4.0, true)
	VehicleArt.shaded(body, Shapes.rounded(PackedVector2Array(OUTLINE), 5.0), BODY_LIGHT, BODY)
	# Exposed engine and exhaust pipes.
	VehicleArt.soft(body, PackedVector2Array([Vector2(-44, -6), Vector2(-30, -24), Vector2(-12, -26), Vector2(-8, -6)]), BODY_DARK, 3.0)
	for i in 3:
		VehicleArt.stroke(body, PackedVector2Array([Vector2(-40 + i * 8, -8), Vector2(-44 + i * 8, 8)]), VehicleArt.CHROME, 3.0)
	# Rear wing and stripe.
	VehicleArt.shaded(body, PackedVector2Array([Vector2(-118, 2), Vector2(-126, -14), Vector2(-104, -14), Vector2(-100, 2)]), ACCENT.lightened(0.2), ACCENT)
	VehicleArt.merged(body, [VehicleArt.rect(-100, 6, 100, 10)], ACCENT)
	VehicleArt.headlight(body, Vector2(112, -4), Vector2(8, 5), 14.0)
	var dummy := VehicleArt.add_dummy(body, dummy_pos)
	return dummy


func draw_wheel(wheel: Node2D, index: int) -> void:
	VehicleArt.draw_wheel(wheel, wheel_radius, {
		"tread": 10 if index == 1 else 16, "depth": 2.0, "rim": 0.62, "spokes": 5, "spoke_width": 3.4, "bolts": 5,
		"rim_color": Color("e8e2d6"), "hub_color": ACCENT,
	})
