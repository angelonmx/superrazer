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
static func beacon() -> AudioStreamWAV:
	var samples := RATE / 2
	var data := PackedByteArray()
	data.resize(samples * 2)
	var blip := int(RATE * 0.07)
	for i in samples:
		var s := 0.0
		if i < blip:
			var env := sin(PI * float(i) / blip)
			s = sin(TAU * 330.0 * i / RATE) * env * 0.8
		data.encode_s16(i * 2, int(s * 30000.0))
	return _stream(data, samples)


## A buzzy engine hum at about 110 Hz (whole cycles, so it loops cleanly).
static func car_hum() -> AudioStreamWAV:
	var samples := RATE
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in samples:
		var t := TAU * 110.0 * i / RATE
		var s := sin(t) * 0.5 + sin(t * 2.0) * 0.3 + sin(t * 3.0) * 0.22 + sin(t * 5.0) * 0.1
		s *= 0.6 + 0.4 * sin(TAU * 22.0 * i / RATE)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 24000.0))
	return _stream(data, samples)
