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


static func name_of(lane: int) -> String:
	return Loc.t(NAMES[clampi(lane, -1, 1)])


static func place(player: AudioStreamPlayer2D, world_x: float, lane: int, base_db: float) -> void:
	player.global_position = listener + Vector2(float(lane - current) * OFFSET, 0.0)
	var closeness := 1.0 - clampf(absf(world_x - listener.x) / FADE_PX, 0.0, 1.0)
	player.volume_db = base_db - (1.0 - closeness) * QUIET_DROP_DB


static func make_player(stream: AudioStreamPlayer2D, base_db: float) -> void:
	stream.top_level = true
	stream.bus = AudioBuses.SFX
	stream.max_distance = 3000.0
	stream.attenuation = 0.0001
	stream.volume_db = base_db
	if not ScreenReader.spatial_audio:
		stream.panning_strength = 0.0
