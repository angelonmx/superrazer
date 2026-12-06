class_name BusSpec
extends VehicleSpec
## Bus: heavy, long and steady. Slow to flip, slow to stop, climbs patiently.

const BODY := Color("e8a33d")
const BODY_LIGHT := Color("ffce7a")
const BODY_DARK := Color("a86a1c")
const TRIM := Color("1c2230")
const SILL := 34.0

const OUTLINE: Array[Vector2] = [
	Vector2(-112, 34), Vector2(-116, 16), Vector2(-116, -52), Vector2(-108, -60), Vector2(104, -60), Vector2(114, -50),
	Vector2(116, 10), Vector2(112, 34),
]


func _init() -> void:
	mass = 17.0
	gyration = 72.0
	center_of_mass = Vector2(0.0, 12.0)
	angular_damp = 2.2
	hull = hull_from(OUTLINE, SILL, 44.0, 78.0, 14.0)
	dummy_pos = Vector2(78.0, -22.0)
	head_center = Vector2(80.0, -48.0)
	head_radius = 13.0
	wheel_radius = 30.0
	wheel_mass = 2.2
	wheel_xs = PackedFloat32Array([-76.0, 76.0])
	mount_y = 12.0
	rest_offset = 34.0
	travel = 52.0
	spring_k = 980.0
	spring_c = 46.0
	drive_torque = 300000.0
	drive_share = PackedFloat32Array([1.0, 0.15])
	brake_torque = 200000.0
	max_spin = 44.0
	reaction = 0.05
	air_accel = 3.0
	base_grip = 0.2
	bot_air_gain = 0.5
	bot_air_lead = 0.1
	dust_color = Color(0.9, 0.85, 0.7, 0.25)
	add_strut(0, Vector2(-40, 14), 9.0, TRIM)
	add_strut(1, Vector2(40, 14), 9.0, TRIM)


func draw_body(body: Node2D, overlay: Node2D) -> Node2D:
	VehicleArt.stroke(body, PackedVector2Array(OUTLINE), VehicleArt.INK, 5.0, true)
	VehicleArt.shaded(body, Shapes.rounded(PackedVector2Array(OUTLINE), 6.0), BODY_LIGHT, BODY)
	# Windows.
	for i in 5:
		var x := -92.0 + i * 38.0
		VehicleArt.window_interior(body, PackedVector2Array([Vector2(x, -34), Vector2(x + 28, -34), Vector2(x + 28, -14), Vector2(x, -14)]))
	VehicleArt.window_interior(body, PackedVector2Array([Vector2(92, -44), Vector2(110, -40), Vector2(110, -14), Vector2(92, -14)]))
	VehicleArt.merged(body, [VehicleArt.rect(-116, -6, 116, 0)], BODY_DARK)
	VehicleArt.headlight(body, Vector2(110, 0), Vector2(9, 9), 14.0)
	VehicleArt.taillight(body, Vector2(-116, 0), Vector2(7, 12), 10.0)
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
		"tread": 20, "depth": 3.0, "rim": 0.55, "spokes": 6, "spoke_width": 4.0, "bolts": 6,
		"rim_color": Color("d8d2c6"), "hub_color": BODY_DARK,
	})
