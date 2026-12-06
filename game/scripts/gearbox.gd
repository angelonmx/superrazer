class_name Gearbox
extends RefCounted
## A simple gearbox. A manual car has 5 gears and loses power for a moment on each shift.
## An automatic has 7 gears, shifts faster and pushes a little harder. Low gears give more
## torque but a lower wheel speed limit; the top gear has the car's full top speed.

signal shifted(gear: int)

const MANUAL_GEARS := 5
const AUTO_GEARS := 7
const MANUAL_CUT := 0.30
const AUTO_CUT := 0.10
const AUTO_TORQUE := 1.06
const LOW_GEAR_TORQUE := 0.5
const UPSHIFT_AT := 0.95
const DOWNSHIFT_AT := 0.75
const KICKDOWN_AT := 0.9

var automatic := false
var gear := 1
var count := MANUAL_GEARS
var _cut := 0.0
## Transmission upgrade: 1.0 is stock, lower shifts faster.
var cut_scale := 1.0
## True when the box shifts itself: automatic cars, bots and the autopilot. A manual car driven by
## a person waits for shift_up and shift_down.
var assist := false


func _init(is_automatic: bool = false) -> void:
	automatic = is_automatic
	assist = is_automatic
	count = AUTO_GEARS if automatic else MANUAL_GEARS


func cap_of(g: int) -> float:
	return pow(float(g) / count, 0.8)


## Share of the top wheel speed allowed in the current gear.
func cap_fraction() -> float:
	return cap_of(gear)


func shifting() -> bool:
	return _cut > 0.0


func torque_mult() -> float:
	if _cut > 0.0:
		return 0.0
	var low := LOW_GEAR_TORQUE * float(count - gear) / float(count - 1)
	return (1.0 + low) * (AUTO_TORQUE if automatic else 1.0)


## Engine speed against the current gear's limit, 0-1.
func rpm_ratio(spin_fraction: float) -> float:
	return clampf(spin_fraction / cap_fraction(), 0.0, 1.0)


## Power delivery within a gear, as a multiplier of the gear's torque: a strong push at low
## revs that tapers as the engine approaches the gear's limit, so each gear pulls hardest
## right after the shift and the upshift matters. Inspired by the feel of audio racing games
## like Top Speed; the numbers are our own.
func power_curve(rpm: float) -> float:
	return 1.35 - 0.9 * rpm * rpm


## Engine braking with the pedal released, stronger in low gears: the car slows naturally
## instead of rolling forever.
func engine_brake_mult() -> float:
	return float(count - gear + 1) / float(count)


func update(delta: float, spin_fraction: float, gas: bool) -> void:
	_cut = maxf(_cut - delta, 0.0)
	if _cut > 0.0 or not assist:
		return
	if automatic and gas and gear > 1 and spin_fraction < cap_of(gear - 1) * KICKDOWN_AT:
		gear -= 1
		_cut = AUTO_CUT * cut_scale
		shifted.emit(gear)
	elif gas and gear < count and spin_fraction >= cap_fraction() * UPSHIFT_AT:
		gear += 1
		_cut = (AUTO_CUT if automatic else MANUAL_CUT) * cut_scale
		shifted.emit(gear)
	elif gear > 1 and spin_fraction < cap_of(gear - 1) * DOWNSHIFT_AT:
		gear -= 1
		shifted.emit(gear)


func shift_up() -> bool:
	if gear >= count:
		return false
	gear += 1
	_cut = (AUTO_CUT if automatic else MANUAL_CUT) * cut_scale
	shifted.emit(gear)
	return true


func shift_down() -> bool:
	if gear <= 1:
		return false
	gear -= 1
	shifted.emit(gear)
	return true


static func gearbox_cost(vehicle_id: String) -> int:
	return int(Catalog.vehicle_data(vehicle_id)["upgrade_base"]) * 10
