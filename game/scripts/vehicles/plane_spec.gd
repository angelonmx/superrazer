class_name PlaneSpec
extends VehicleSpec
## Aeroplane: light with big wings. It cannot truly fly, but it glides: at speed in the air the
## wings lift, so jumps carry far and landings are gentle (see `air_lift`).

const BODY := Color("e8e2d6")
const BODY_LIGHT := Color("ffffff")
const BODY_DARK := Color("9a9484")
const WING := Color("c94f3d")
const TRIM := Color("1c2230")
const SILL := 24.0

const OUTLINE: Array[Vector2] = [
	Vector2(-88, 24), Vector2(-96, 12), Vector2(-92, 0), Vector2(-70, -8), Vector2(-72, -26), Vector2(-60, -30),
	Vector2(-58, -10), Vector2(10, -12), Vector2(46, -18), Vector2(88, -12), Vector2(98, -2), Vector2(96, 12),
	Vector2(88, 24),
]


func _init() -> void:
	mass = 7.0
	gyration = 50.0
	center_of_mass = Vector2(-4.0, 8.0)
	angular_damp = 1.6
	hull = hull_from(OUTLINE, SILL, 24.0, 56.0, 8.0)
	dummy_pos = Vector2(-2.0, -12.0)
	head_center = Vector2(0.0, -38.0)
	head_radius = 12.0
	wheel_radius = 18.0
	wheel_mass = 0.9
	wheel_xs = PackedFloat32Array([-46.0, 52.0])
	mount_y = 6.0
	rest_offset = 22.0
	travel = 34.0
	spring_k = 380.0
	spring_c = 26.0
	drive_torque = 150000.0
	drive_share = PackedFloat32Array([1.0, 0.4])
	brake_torque = 60000.0
	max_spin = 58.0
	reaction = 0.05
	air_accel = 11.0
	air_lift = 3.4
	base_grip = 0.05
	bot_air_gain = 0.6
	bot_air_lead = 0.25
	dust_color = Color(1.0, 1.0, 1.0, 0.2)
	add_strut(0, Vector2(-20, 6), 4.5, TRIM)
	add_strut(1, Vector2(26, 4), 4.5, TRIM)


func draw_body(body: Node2D, _overlay: Node2D) -> Node2D:
	# Wings behind the fuselage.
	VehicleArt.stroke(body, PackedVector2Array([Vector2(-20, -10), Vector2(6, -58), Vector2(30, -58), Vector2(14, -10)]), VehicleArt.INK, 3.5, true)
	VehicleArt.shaded(body, PackedVector2Array([Vector2(-20, -10), Vector2(6, -58), Vector2(30, -58), Vector2(14, -10)]), WING.lightened(0.25), WING)
	VehicleArt.stroke(body, PackedVector2Array(OUTLINE), VehicleArt.INK, 4.0, true)
	VehicleArt.shaded(body, Shapes.rounded(PackedVector2Array(OUTLINE), 7.0), BODY_LIGHT, BODY)
	# Tail fin and stripe.
	VehicleArt.shaded(body, PackedVector2Array([Vector2(-70, -8), Vector2(-72, -26), Vector2(-60, -30), Vector2(-58, -10)]), WING.lightened(0.25), WING)
	VehicleArt.merged(body, [VehicleArt.rect(-56, -4, 84, 1)], WING)
	# Canopy and propeller.
	VehicleArt.window_interior(body, PackedVector2Array([Vector2(-14, -12), Vector2(-8, -30), Vector2(8, -32), Vector2(16, -12)]))
	VehicleArt.stroke(body, PackedVector2Array([Vector2(98, -22), Vector2(98, 20)]), TRIM, 4.5)
	VehicleArt.merged(body, [Shapes.circle(4.0, Vector2(98, -1), 10)], TRIM)
	var dummy := VehicleArt.add_dummy(body, dummy_pos)
	return dummy


func draw_wheel(wheel: Node2D, _index: int) -> void:
	VehicleArt.draw_wheel(wheel, wheel_radius, {
		"tread": 12, "depth": 2.0, "rim": 0.6, "spokes": 4, "spoke_width": 2.4, "bolts": 3,
		"rim_color": Color("e8e2d6"), "hub_color": WING,
	})
