class_name TractorSpec
extends VehicleSpec
## Tractor: huge pulling power at low speed, tall and tippy.

const BODY := Color("3d7a3a")
const BODY_LIGHT := Color("79b56e")
const BODY_DARK := Color("26501f")
const TRIM := Color("1c2230")
const SILL := 34.0

const OUTLINE: Array[Vector2] = [
	Vector2(-70, 34), Vector2(-76, 10), Vector2(-70, -6), Vector2(-34, -10), Vector2(-30, -64), Vector2(-16, -70),
	Vector2(4, -70), Vector2(10, -64), Vector2(12, -12), Vector2(52, -10), Vector2(66, -2), Vector2(72, 12),
	Vector2(70, 34),
]


func _init() -> void:
	mass = 12.0
	gyration = 58.0
	center_of_mass = Vector2(-8.0, 10.0)
	hull = hull_from(OUTLINE, SILL, 26.0, 48.0, 10.0)
	dummy_pos = Vector2(-12.0, -34.0)
	head_center = Vector2(-10.0, -60.0)
	head_radius = 13.0
	wheel_radius = 34.0
	wheel_mass = 2.4
	wheel_xs = PackedFloat32Array([-52.0, 54.0])
	mount_y = 12.0
	rest_offset = 30.0
	travel = 40.0
	spring_k = 700.0
	spring_c = 34.0
	drive_torque = 320000.0
	drive_share = PackedFloat32Array([1.0, 0.1])
	brake_torque = 130000.0
	max_spin = 34.0
	reaction = 0.2
	air_accel = 3.5
	base_grip = 0.45
	bot_air_gain = 0.5
	bot_air_lead = 0.12
	dust_color = Color(0.8, 0.7, 0.5, 0.3)
	add_strut(0, Vector2(-24, 12), 8.0, TRIM)
	add_strut(1, Vector2(28, 8), 6.0, TRIM)


func draw_body(body: Node2D, _overlay: Node2D) -> Node2D:
	VehicleArt.stroke(body, PackedVector2Array(OUTLINE), VehicleArt.INK, 4.5, true)
	VehicleArt.shaded(body, Shapes.rounded(PackedVector2Array(OUTLINE), 6.0), BODY_LIGHT, BODY)
	# Cab windows and exhaust stack.
	VehicleArt.window_interior(body, PackedVector2Array([Vector2(-28, -58), Vector2(-16, -64), Vector2(2, -64), Vector2(6, -58), Vector2(6, -16), Vector2(-28, -16)]))
	VehicleArt.stroke(body, PackedVector2Array([Vector2(24, -12), Vector2(24, -56)]), TRIM, 5.0)
	VehicleArt.stroke(body, PackedVector2Array([Vector2(20, -56), Vector2(28, -56)]), TRIM, 4.0)
	# Hood grill and lights.
	VehicleArt.soft(body, PackedVector2Array([Vector2(40, -8), Vector2(64, -2), Vector2(66, 12), Vector2(42, 10)]), BODY_DARK, 3.0)
	VehicleArt.headlight(body, Vector2(60, -6), Vector2(8, 7), 12.0)
	VehicleArt.merged(body, [VehicleArt.rect(-70, 20, 70, 26)], BODY_DARK)
	var dummy := VehicleArt.add_dummy(body, dummy_pos)
	return dummy


func draw_wheel(wheel: Node2D, index: int) -> void:
	VehicleArt.draw_wheel(wheel, wheel_radius, {
		"tread": 14 if index == 0 else 20, "depth": 4.6 if index == 0 else 3.0, "rim": 0.5, "spokes": 6, "spoke_width": 4.5, "bolts": 6,
		"rim_color": Color("e8c53d"), "hub_color": BODY_DARK,
	})
