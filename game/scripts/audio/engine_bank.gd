class_name EngineBank
extends RefCounted
## Synthesises the small-petrol-engine loops and holds the rpm-to-layer maths.
##
## Four seamless loops sit at fixed rpm stops. Each is an uneven firing-pulse train driven through
## two resonant filters (one follows the firing rate, one is a fixed "exhaust" boom), plus a little
## noise and soft clipping. At run time EngineSound crossfades the two neighbouring loops and
## pitch-scales each so the firing rate matches the wanted rpm.

const STOPS_RPM: Array[float] = [1000.0, 1900.0, 3500.0, 6000.0]
const PULSES_PER_LOOP: Array[int] = [16, 30, 58, 100]
const IDLE_RPM := 1000.0
const REDLINE_RPM := 6400.0
## Each crossfade only happens in the middle of the gap between two stops (from this fraction to
## one minus it), so a fading layer is never left stretched far from its natural pitch.
const CROSSFADE_START := 0.25
const FIRING_PULSES_PER_REV := 2.0
const PULSE_WIDTH := 0.34
## Relative strength of the four cylinders in firing order; blended in by `_unevenness`.
const CYLINDER_STRENGTH: Array[float] = [1.0, 0.6, 0.85, 0.5]
const BOOM_HZ := 300.0
const BOOM_Q := 3.0
const FORMANT_Q := 2.2
const FORMANT_BASE_HZ := 150.0
const FORMANT_PER_FIRING_HZ := 3.0
const FORMANT_MAX_HZ := 2800.0
const DRIVE := 1.9
const DC_BLOCK_HZ := 30.0
const LOOP_PEAK := 0.8
const SEED := 7919

## Recorded loops (CC0, see NOTICE). The six files rise in pitch; each car uses four of them
## (its engine set). Their rpm stops are their fundamentals scaled so the lowest is idle, and the
## redline is lower than the synthetic one so a recording is never stretched into a squeak.
const FUNDAMENTALS := {0: 42.8, 1: 60.0, 2: 64.46, 3: 69.8, 4: 72.92, 5: 76.24, 6: 120.0}
const SETS := {
	"a": [0, 1, 3, 5], "b": [0, 2, 4, 5], "c": [1, 2, 3, 4], "d": [0, 1, 2, 4], "e": [0, 3, 4, 5],
	"f": [1, 2, 4, 5], "g": [0, 2, 3, 5], "h": [1, 3, 4, 5], "i": [0, 1, 3, 4], "j": [2, 3, 4, 5], "k": [0, 2, 3, 4], "l": [1, 2, 3, 5],
	"s0": [0, 1, 2, 3],
	"s1": [0, 1, 2, 4],
	"s2": [0, 1, 2, 5],
	"s3": [0, 1, 3, 4],
	"s4": [0, 1, 3, 5],
	"s5": [0, 1, 4, 5],
	"s6": [0, 2, 3, 4],
	"s7": [0, 2, 3, 5],
	"s8": [0, 2, 4, 5],
	"s9": [0, 3, 4, 5],
	"s10": [1, 2, 3, 4],
	"s11": [1, 2, 3, 5],
	"s12": [1, 2, 4, 5],
	"s13": [1, 3, 4, 5],
	"s14": [2, 3, 4, 5],
	# Electric motor hum (space cars): one seamless recorded loop at every stop.
	"ev0": [6, 6, 6, 6], "ev1": [6, 6, 6, 6], "ev2": [6, 6, 6, 6],
}
const RECORDED_REDLINE_RPM := 3300.0
## Maps each engine set to an HQ engine folder in the optional pack (user://audio_hq/engine/<key>).
## Sets without an entry keep the bundled recordings; the electric sets always do.
const HQ_SETS := {
	"a": "jetta", "b": "focus", "c": "cruze", "d": "taurus",
	"e": "mustang", "f": "shelby", "g": "corvette", "h": "cordoba",
	"i": "aventador", "j": "gt3", "k": "fxxk", "l": "p918",
	"s0": "mx5", "s1": "jetta", "s2": "focus", "s3": "rs5", "s4": "boxster",
	"s5": "scuderia", "s6": "db11", "s7": "m3gtr", "s8": "mustang", "s9": "corvette",
	"s10": "aventador", "s11": "gt3", "s12": "pista", "s13": "fxxk", "s14": "p918",
}

static var use_recorded := true
## Optional HQ pack: real engine recordings per set. Off unless the pack is downloaded.
static var use_hq := true
## Which engine set the next EngineSound uses. Set it before creating the sound.
static var current_set := "a"
static var _loops: Array[AudioStreamWAV] = []
static var _recorded := {}
static var _hq := {}
static var _hq_index: Variant = null


## The HQ pack index (engine folders, fundamentals, sweeps), parsed once from the download.
static func hq_index() -> Dictionary:
	if _hq_index == null:
		_hq_index = {}
		var text := FileAccess.get_file_as_string(AudioPack.HQ_DIR.path_join("index.json")) if AudioPack.has_hq("index.json") else "{}"
		var data: Variant = JSON.parse_string(text)
		if data is Dictionary:
			_hq_index = data
	return _hq_index


## The HQ engine for the current set, or "" when the set has none or it is not downloaded.
static func hq_engine() -> String:
	if not use_hq:
		return ""
	var key: String = HQ_SETS.get(current_set, "")
	if key == "":
		return ""
	var engines: Dictionary = hq_index().get("engines", {})
	if not engines.has(key):
		return ""
	for loop: Variant in engines[key].get("loops", []):
		if not AudioPack.has_hq(str(loop)):
			return ""
	return key


## True when the current set plays HQ recordings.
static func hq_active() -> bool:
	return hq_engine() != ""


## Accel/decel sweep streams for the current HQ engine, empty when it has none.
static func hq_sweeps() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	var key := hq_engine()
	if key == "":
		return out
	var engine: Dictionary = hq_index()["engines"][key]
	for field in ["accel", "decel"]:
		var rel := str(engine.get(field, ""))
		var stream := AudioPack.load_hq(rel) if rel != "" else null
		out.append(stream)
	return out


static func recorded_available() -> bool:
	if not _recorded.has(current_set):
		var streams: Array[AudioStreamWAV] = []
		var hq_key := hq_engine()
		if hq_key != "":
			if not _hq.has(current_set):
				var hq_streams: Array[AudioStreamWAV] = []
				for loop: Variant in hq_index()["engines"][hq_key]["loops"]:
					var stream := (AudioPack.load_hq(str(loop)) as AudioStreamWAV).duplicate() as AudioStreamWAV
					stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
					stream.loop_begin = 0
					stream.loop_end = stream.data.size() / 2
					hq_streams.append(stream)
				_hq[current_set] = hq_streams
			_hq[current_set] = (_hq[current_set] as Array).duplicate()
			_recorded[current_set] = _hq[current_set]
			return true
		for index: int in SETS[current_set]:
			var path := "res://audio/engine/loop_%d.wav" % index
			if not AudioPack.has_pack(path):
				streams.clear()
				break
			var stream := (AudioPack.load_stream(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = stream.data.size() / 2
			streams.append(stream)
		_recorded[current_set] = streams
	return not (_recorded[current_set] as Array).is_empty()


static func _using_recorded() -> bool:
	return use_recorded and recorded_available()


static func _stops() -> Array[float]:
	if not _using_recorded():
		return STOPS_RPM
	var out: Array[float] = []
	var hq_key := hq_engine()
	if hq_key != "":
		var fundamentals: Array = hq_index()["engines"][hq_key]["fundamentals"]
		var first := float(fundamentals[0])
		for fundamental: Variant in fundamentals:
			out.append(float(fundamental) / first * IDLE_RPM)
		return out
	var first: float = FUNDAMENTALS[SETS[current_set][0]]
	for index: int in SETS[current_set]:
		out.append(float(FUNDAMENTALS[index]) / first * IDLE_RPM)
	return out


## The four loops, built once on first use.
static func loops() -> Array[AudioStreamWAV]:
	if _using_recorded():
		return _recorded[current_set]
	if _loops.is_empty():
		for index in STOPS_RPM.size():
			_loops.append(AudioSynth.to_stream(build_layer(index), true))
	return _loops


## Drops the cached loops so their memory can be freed.
static func clear() -> void:
	_loops.clear()


## Virtual engine rpm for a 0..1 engine speed.
static func real_rpm(rpm01: float) -> float:
	var top := RECORDED_REDLINE_RPM if _using_recorded() else REDLINE_RPM
	var hq_key := hq_engine()
	if hq_key != "":
		top = float(hq_index()["engines"][hq_key].get("redline", RECORDED_REDLINE_RPM))
	return lerpf(IDLE_RPM, top, clampf(rpm01, 0.0, 1.0))


## Equal-power crossfade weights over the loops for a 0..1 engine speed (squares sum to 1).
static func layer_weights(rpm01: float) -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	weights.resize(_stops().size())
	var rpm := real_rpm(rpm01)
	var stops := _stops()
	var last := stops.size() - 1
	if rpm <= stops[0]:
		weights[0] = 1.0
		return weights
	if rpm >= stops[last]:
		weights[last] = 1.0
		return weights
	var upper := 1
	while rpm > stops[upper]:
		upper += 1
	var gap := log(rpm / stops[upper - 1]) / log(stops[upper] / stops[upper - 1])
	var blend := clampf((gap - CROSSFADE_START) / (1.0 - 2.0 * CROSSFADE_START), 0.0, 1.0)
	weights[upper - 1] = cos(blend * PI * 0.5)
	weights[upper] = sin(blend * PI * 0.5)
	return weights


## Playback pitch that makes loop `index` fire at the rate of the wanted rpm.
static func layer_pitch(index: int, rpm01: float) -> float:
	return real_rpm(rpm01) / _stops()[index]


## One loop as raw samples (peak LOOP_PEAK). Its length is a whole number of firing pulses.
static func build_layer(index: int) -> PackedFloat32Array:
	var fire_hz := STOPS_RPM[index] / 60.0 * FIRING_PULSES_PER_REV
	var period := AudioSynth.SAMPLE_RATE / fire_hz
	var pulses := PULSES_PER_LOOP[index]
	var length := roundi(pulses * period)
	var excitation := _excitation(index, pulses, period, length)
	var hiss := AudioSynth.noise(length, SEED + index)
	var out := _resonate(excitation, hiss, index, fire_hz)
	AudioSynth.normalize(out, LOOP_PEAK)
	return out


static func _unevenness(index: int) -> float:
	return lerpf(1.0, 0.25, index / float(STOPS_RPM.size() - 1))


## One half-sine pulse per firing, louder or softer per cylinder, with a little random variation.
static func _excitation(index: int, pulses: int, period: float, length: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + index
	var width := maxi(roundi(period * PULSE_WIDTH), 4)
	var uneven := _unevenness(index)
	for k in pulses:
		var strength := lerpf(1.0, CYLINDER_STRENGTH[k % CYLINDER_STRENGTH.size()], uneven)
		var amp := strength * rng.randf_range(0.92, 1.08)
		var start := roundi(k * period)
		for j in width:
			out[(start + j) % length] += amp * sin(PI * j / width)
	return out


## Runs the pulses through the filters twice and keeps the second pass, so the loop seam is clean.
static func _resonate(excitation: PackedFloat32Array, hiss: PackedFloat32Array, index: int, fire_hz: float) -> PackedFloat32Array:
	var length := excitation.size()
	var rate := float(AudioSynth.SAMPLE_RATE)
	var formant_hz := minf(fire_hz * FORMANT_PER_FIRING_HZ + FORMANT_BASE_HZ, FORMANT_MAX_HZ)
	var f_formant := 2.0 * sin(PI * formant_hz / rate)
	var f_boom := 2.0 * sin(PI * BOOM_HZ / rate)
	var damp_formant := 1.0 / FORMANT_Q
	var damp_boom := 1.0 / BOOM_Q
	var noise_level := lerpf(0.05, 0.14, index / float(STOPS_RPM.size() - 1))
	var dc_coeff := 1.0 - exp(-TAU * DC_BLOCK_HZ / rate)
	var low_a := 0.0
	var band_a := 0.0
	var low_b := 0.0
	var band_b := 0.0
	var dc := 0.0
	var out := PackedFloat32Array()
	out.resize(length)
	for pass_index in 2:
		for i in length:
			var x := excitation[i] + hiss[i] * noise_level
			low_a += f_formant * band_a
			var high_a := x - low_a - damp_formant * band_a
			band_a += f_formant * high_a
			low_b += f_boom * band_b
			var high_b := x - low_b - damp_boom * band_b
			band_b += f_boom * high_b
			var y := tanh((low_a + 0.5 * band_a + 0.7 * low_b) * DRIVE)
			dc += dc_coeff * (y - dc)
			out[i] = y - dc
	return out
