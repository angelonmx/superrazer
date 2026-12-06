class_name BikeSpec
extends VehicleSpec
## Motorcycle: very light, revs high, wheelies easily and steers quickly in the air.

const BODY := Color("d14b32")
const BODY_LIGHT := Color("ff8a6b")
const BODY_DARK := Color("8a2a1c")
const TRIM := Color("1c2230")
const SILL := 26.0

const OUTLINE: Array[Vector2] = [
	Vector2(-64, 26), Vector2(-70, 10), Vector2(-58, -2), Vector2(-30, -10), Vector2(-6, -16), Vector2(10, -30),
	Vector2(24, -34), Vector2(34, -28), Vector2(40, -12), Vector2(58, -4), Vector2(66, 8), Vector2(62, 26),
]


func _init() -> void:
	mass = 5.0
	gyration = 40.0
	center_of_mass = Vector2(0.0, 8.0)
	angular_damp = 0.9
	hull = hull_from(OUTLINE, SILL, 20.0, 44.0, 8.0)
	dummy_pos = Vector2(-4.0, -30.0)
	head_center = Vector2(0.0, -58.0)
	head_radius = 13.0
	wheel_radius = 24.0
	wheel_mass = 1.0
	wheel_xs = PackedFloat32Array([-48.0, 48.0])
	mount_y = 8.0
	rest_offset = 26.0
	travel = 44.0
	spring_k = 420.0
	spring_c = 22.0
	drive_torque = 95000.0
	drive_share = PackedFloat32Array([1.0, 0.0])
	brake_torque = 70000.0
	max_spin = 78.0
	reaction = 0.22
	air_accel = 9.0
	base_grip = 0.15
	bot_air_gain = 0.4
	bot_air_lead = 0.15
	add_strut(0, Vector2(-18, 4), 5.0, TRIM)
	add_strut(1, Vector2(20, -8), 5.0, TRIM)


func draw_body(body: Node2D, _overlay: Node2D) -> Node2D:
	VehicleArt.stroke(body, PackedVector2Array(OUTLINE), VehicleArt.INK, 4.0, true)
	VehicleArt.shaded(body, Shapes.rounded(PackedVector2Array(OUTLINE), 6.0), BODY_LIGHT, BODY)
	# Tank and seat.
	VehicleArt.soft(body, PackedVector2Array([Vector2(-26, -8), Vector2(-4, -14), Vector2(4, -26), Vector2(-12, -30), Vector2(-28, -20)]), BODY_DARK, 4.0)
	VehicleArt.soft(body, PackedVector2Array([Vector2(-46, -4), Vector2(-26, -8), Vector2(-26, -14), Vector2(-44, -12)]), TRIM, 3.0)
	# Handlebar and fork.
	VehicleArt.stroke(body, PackedVector2Array([Vector2(20, -8), Vector2(34, -30)]), TRIM, 4.0)
	VehicleArt.stroke(body, PackedVector2Array([Vector2(28, -32), Vector2(40, -34)]), TRIM, 3.5)
	VehicleArt.stroke(body, PackedVector2Array([Vector2(30, -10), Vector2(48, 26)]), VehicleArt.CHROME, 3.5)
	VehicleArt.headlight(body, Vector2(38, -18), Vector2(8, 7), 12.0)
	VehicleArt.taillight(body, Vector2(-48, -8), Vector2(5, 6), 8.0)
	var dummy := VehicleArt.add_dummy(body, dummy_pos)
	return dummy


func draw_wheel(wheel: Node2D, _index: int) -> void:
	VehicleArt.draw_wheel(wheel, wheel_radius, {
		"tread": 18, "depth": 2.6, "rim": 0.55, "spokes": 6, "spoke_width": 2.4, "bolts": 3,
		"rim_color": Color("d8d2c6"), "hub_color": BODY,
	})
