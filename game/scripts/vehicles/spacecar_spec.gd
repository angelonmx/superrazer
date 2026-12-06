class_name SpacecarSpec
extends VehicleSpec
## Space car: all-wheel drive, soft floaty springs and a humming electric motor.

const BODY := Color("7a6ff0")
const BODY_LIGHT := Color("c2baff")
const BODY_DARK := Color("463da8")
const TRIM := Color("1c2230")
const SILL := 28.0

const OUTLINE: Array[Vector2] = [
	Vector2(-98, 28), Vector2(-104, 12), Vector2(-96, -4), Vector2(-48, -18), Vector2(-20, -40), Vector2(8, -46),
	Vector2(30, -40), Vector2(58, -18), Vector2(96, -8), Vector2(104, 6), Vector2(100, 20), Vector2(96, 28),
]
const CANOPY: Array[Vector2] = [
	Vector2(-44, -18), Vector2(-18, -38), Vector2(6, -42), Vector2(26, -36), Vector2(50, -18),
]


func _init() -> void:
	mass = 9.0
	gyration = 56.0
	center_of_mass = Vector2(0.0, 10.0)
	linear_damp = 0.02
	hull = hull_from(OUTLINE, SILL, 32.0, 64.0, 12.0)
	dummy_pos = Vector2(-2.0, -18.0)
	head_center = Vector2(2.0, -44.0)
	head_radius = 13.0
	wheel_radius = 27.0
	wheel_mass = 1.4
	wheel_xs = PackedFloat32Array([-64.0, 64.0])
	mount_y = 10.0
	rest_offset = 32.0
	travel = 64.0
	spring_k = 460.0
	spring_c = 34.0
	drive_torque = 240000.0
	drive_share = PackedFloat32Array([1.0, 1.0])
	brake_torque = 140000.0
	max_spin = 64.0
	reaction = 0.08
	air_accel = 8.0
	base_grip = 0.3
	bot_air_gain = 0.3
	bot_air_lead = 0.2
	dust_color = Color(0.7, 0.7, 1.0, 0.3)
	add_strut(0, Vector2(-32, 10), 6.0, TRIM)
	add_strut(1, Vector2(32, 10), 6.0, TRIM)


func draw_body(body: Node2D, overlay: Node2D) -> Node2D:
	VehicleArt.beam(body, Vector2(100, -2), 260.0, 34.0)
	VehicleArt.stroke(body, PackedVector2Array(OUTLINE), VehicleArt.INK, 4.5, true)
	VehicleArt.shaded(body, Shapes.rounded(PackedVector2Array(OUTLINE), 9.0), BODY_LIGHT, BODY)
	VehicleArt.window_interior(body, PackedVector2Array(CANOPY))
	VehicleArt.stroke(body, PackedVector2Array(CANOPY), VehicleArt.INK, 3.0)
	# Glowing side strip and thrusters.
	VehicleArt.merged(body, [VehicleArt.rect(-92, 2, 92, 7)], Color("9df2ff"))
	VehicleArt.soft(body, PackedVector2Array([Vector2(-104, 8), Vector2(-92, 8), Vector2(-92, 22), Vector2(-104, 22)]), TRIM, 3.0)
	VehicleArt.merged(body, [Shapes.circle(3.4, Vector2(-100, 15), 10)], Color("9df2ff"))
	VehicleArt.headlight(body, Vector2(94, -2), Vector2(10, 6), 16.0)
	var dummy := VehicleArt.add_dummy(body, dummy_pos)
	for i in wheel_xs.size():
		var center := Vector2(wheel_xs[i], mount_y + rest_offset)
		var cut := asin((center.y - SILL) / (wheel_radius + 7.0))
		var well := VehicleArt.arc(center, wheel_radius + 6.0, PI + cut, TAU - cut, 16)
		Shapes.poly(body, well, VehicleArt.WELL)
		VehicleArt.stroke(overlay, VehicleArt.arc(center, wheel_radius + 8.5, PI + cut - 0.08, TAU - cut + 0.08, 16), BODY_DARK, 5.0)
	return dummy


func draw_wheel(wheel: Node2D, _index: int) -> void:
	VehicleArt.draw_wheel(wheel, wheel_radius, {
		"tread": 26, "depth": 2.2, "rim": 0.7, "spokes": 8, "spoke_width": 3.0, "bolts": 1,
		"rim_color": Color("b9b3e8"), "hub_color": Color("9df2ff"),
	})
