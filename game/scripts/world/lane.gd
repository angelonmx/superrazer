class_name Lane
extends RefCounted
## Three virtual lanes (-1 left, 0 centre, 1 right). Hazards and pickups belong to a lane and only
## matter when the car is in it. Their sounds are placed to the left or right of the car by the
## lane difference, and get quieter with the real distance along the road.

const OFFSET := 600.0
const FADE_PX := 4200.0
const QUIET_DROP_DB := 30.0
const NAMES := {-1: "left lane", 0: "center lane", 1: "right lane"}

static var current := 0
static var listener := Vector2.ZERO
static var listener_velocity := 0.0


static func name_of(lane: int) -> String:
	return Loc.t(NAMES[clampi(lane, -1, 1)])


## Sounds sit ahead on the right and swing to the left as you pass them. The lane adds a side
## offset on top, so a car in the left lane that is still ahead is heard a little left of centre.
const SWEEP_PX := 1800.0
const SWEEP_WIDTH := 1.0
const BEHIND_DROP_DB := 14.0


static func place(player: AudioStreamPlayer2D, world_x: float, lane: int, base_db: float) -> void:
	var dx := world_x - listener.x
	var sweep := clampf(dx / SWEEP_PX, -1.0, 1.0) * OFFSET * 1.3
	player.global_position = listener + Vector2(float(lane - current) * OFFSET * 0.6 + sweep, 0.0)
	var closeness := 1.0 - clampf(absf(dx) / FADE_PX, 0.0, 1.0)
	var behind := clampf(-dx / 1500.0, 0.0, 1.0)
	player.volume_db = base_db - (1.0 - closeness) * QUIET_DROP_DB - behind * BEHIND_DROP_DB


## Pitch factor for a source passing the listener: a little high while it comes, lower once it is
## behind, changing fastest right at the pass.
static func doppler(world_x: float) -> float:
	var dx := world_x - listener.x
	return lerpf(0.9, 1.08, smoothstep(-500.0, 500.0, dx))


static func make_player(stream: AudioStreamPlayer2D, base_db: float) -> void:
	stream.top_level = true
	stream.bus = AudioBuses.SFX
	stream.max_distance = 3000.0
	stream.attenuation = 0.0001
	stream.volume_db = base_db
	if not ScreenReader.spatial_audio:
		stream.panning_strength = 0.0
