class_name Tones
extends RefCounted
## Small generated loops for the world sounds (obstacle beacon, traffic engines).

const RATE := 22050


static func _stream(data: PackedByteArray, samples: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples
	stream.data = data
	return stream


## A short blip repeated twice a second.
static func beacon(hz: float = 330.0, blips: int = 1) -> AudioStreamWAV:
	var samples := RATE / 2
	var data := PackedByteArray()
	data.resize(samples * 2)
	var blip := int(RATE * 0.07)
	var gap := int(RATE * 0.11)
	for i in samples:
		var s := 0.0
		var k := i / gap
		var local := i - k * gap
		if k < blips and local < blip:
			var env := sin(PI * float(local) / blip)
			s = sin(TAU * hz * i / RATE) * env * 0.8 + sin(TAU * hz * 2.0 * i / RATE) * env * 0.2
		data.encode_s16(i * 2, int(s * 30000.0))
	return _stream(data, samples)


## One short tick (not looped). shape 0 sine, 1 hollow (odd harmonics), 2 click, 3 thud, 4 two-tone.
static func tick(hz: float, shape: int = 0) -> AudioStreamWAV:
	var samples := int(RATE * 0.09)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in samples:
		var t := float(i) / RATE
		var env := exp(-t * (38.0 if shape != 3 else 24.0)) * minf(t * 900.0, 1.0)
		var f := hz * (1.0 + (0.6 * exp(-t * 60.0) if shape == 3 else 0.0))
		var s := sin(TAU * f * t)
		match shape:
			1:
				s = s * 0.7 + sin(TAU * f * 3.0 * t) * 0.25 + sin(TAU * f * 5.0 * t) * 0.12
			2:
				s = signf(s) * 0.45 + s * 0.4
			4:
				s = s * 0.6 + sin(TAU * f * 1.5 * t) * 0.45
		data.encode_s16(i * 2, int(clampf(s * env, -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream


## Higher, brighter blip for bonuses.
static func chime() -> AudioStreamWAV:
	var samples := RATE
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in samples:
		var t := float(i) / RATE
		var s := 0.0
		for k in 2:
			var start := k * 0.18
			if t >= start and t < start + 0.12:
				var env := sin(PI * (t - start) / 0.12)
				s += sin(TAU * (880.0 + k * 440.0) * t) * env * 0.6
		data.encode_s16(i * 2, int(s * 30000.0))
	return _stream(data, samples)


static var _recorded_hums: Array[AudioStreamWAV] = []


## Looping recordings of real engines (CC0, see NOTICE) for passing traffic. Empty if missing.
static func recorded_hums() -> Array[AudioStreamWAV]:
	if _recorded_hums.is_empty():
		for i in 5:
			var path := "res://audio/hum/hum_%d.wav" % i
			if not ResourceLoader.exists(path):
				_recorded_hums.clear()
				break
			var stream := (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = stream.data.size() / 2
			_recorded_hums.append(stream)
	return _recorded_hums


static var _recorded_loops: Array[AudioStreamWAV] = []


## The six recorded engine loops, also used for passing traffic.
static func recorded_loops() -> Array[AudioStreamWAV]:
	if _recorded_loops.is_empty():
		for i in 6:
			var path := "res://audio/engine/loop_%d.wav" % i
			if not ResourceLoader.exists(path):
				break
			var stream := (load(path) as AudioStreamWAV).duplicate() as AudioStreamWAV
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = stream.data.size() / 2
			_recorded_loops.append(stream)
	return _recorded_loops


## A buzzy engine hum at about 110 Hz (whole cycles, so it loops cleanly).
static func car_hum(base_hz: float = 110.0, shape: int = 0) -> AudioStreamWAV:
	var samples := RATE
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in samples:
		var t := TAU * base_hz * i / RATE
		var s := sin(t) * 0.5 + sin(t * 2.0) * (0.3 if shape != 1 else 0.05) + sin(t * 3.0) * (0.22 if shape != 2 else 0.5) + sin(t * 5.0) * 0.1
		s *= 0.6 + 0.4 * sin(TAU * (22.0 + shape * 7.0) * i / RATE)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 24000.0))
	return _stream(data, samples)
