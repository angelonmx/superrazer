class_name VehicleSpecs
extends RefCounted
## Looks up the spec for a Catalog vehicle id. A vehicle may name a "base" spec and a "tune"
## (torque, spin, mass, grip multipliers) so one body can become several cars.


static func make(vehicle_id: String) -> VehicleSpec:
	var data: Dictionary = Catalog.VEHICLES.get(vehicle_id, {})
	var spec := _base(str(data.get("base", vehicle_id)))
	var tune: Dictionary = data.get("tune", {})
	spec.drive_torque *= float(tune.get("torque", 1.0))
	spec.max_spin *= float(tune.get("spin", 1.0))
	spec.mass *= float(tune.get("mass", 1.0))
	spec.base_grip += float(tune.get("grip", 0.0))
	spec.hue = float(data.get("hue", 0.0))
	return spec


static func _base(vehicle_id: String) -> VehicleSpec:
	match vehicle_id:
		"pickup":
			return PickupSpec.new()
		"monster":
			return MonsterSpec.new()
		"supercar":
			return SupercarSpec.new()
		"hatchback":
			return HatchbackSpec.new()
		"motorcycle":
			return BikeSpec.new()
		"spacecar":
			return SpacecarSpec.new()
		"aeroplane":
			return PlaneSpec.new()
		"bus":
			return BusSpec.new()
		"tractor":
			return TractorSpec.new()
		"dragster":
			return DragsterSpec.new()
	push_error("Unknown vehicle id '%s', using the hatchback" % vehicle_id)
	return HatchbackSpec.new()
