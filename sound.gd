extends RefCounted
# Sound synthesis: all sounds are generated in code (static functions)

static func loop_wav(data: PackedByteArray, rate: int, n: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav


# Noise: small alpha = dull hiss (steam), alpha 1 = picture noise (snow)
static func hiss(alpha: float) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 2)
	var y := 0.0
	for i in rate:
		y = lerpf(y, randf_range(-1.0, 1.0), alpha)
		data.encode_s16(i * 2, int(y * 14000))
	return loop_wav(data, rate, rate)


# The clack of the recorder
static func clack() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.25)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * 70.0 * t) * exp(-t * 25.0) + randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.6
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 26000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# Dull footsteps, as if someone walked above the ceiling
static func steps() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 2.2)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		for strike in [0.0, 0.55, 1.1, 1.65]:
			if t >= strike:
				var d: float = t - strike
				s += sin(TAU * 55.0 * d) * exp(-d * 22.0) * 0.9 + randf_range(-1.0, 1.0) * exp(-d * 70.0) * 0.25
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 24000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# Soft ratchet click: dull metal body instead of a bright beep
static func click(variant: int) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.12)
	var f: float = [380.0, 520.0, 450.0][variant]
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * f * t) * exp(-t * 70.0) * 0.5
		s += sin(TAU * f * 2.3 * t) * exp(-t * 110.0) * 0.25
		s += sin(TAU * 90.0 * t) * exp(-t * 40.0) * 0.4
		s += randf_range(-1.0, 1.0) * exp(-t * 300.0) * 0.5
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 22000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


static func click_set() -> AudioStreamRandomizer:
	var rz := AudioStreamRandomizer.new()
	for v in 3:
		rz.add_stream(-1, click(v))
	rz.random_pitch = 1.1
	rz.random_volume_offset_db = 2.0
	return rz


# Heavy thud, once per turn, when the load takes up
static func clonk() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.25)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * 120.0 * t) * exp(-t * 18.0) * 0.9
		s += sin(TAU * 210.0 * t) * exp(-t * 30.0) * 0.4
		s += randf_range(-1.0, 1.0) * exp(-t * 80.0) * 0.35
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 24000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# Dark rope friction on the drum (seamlessly looped)
static func friction() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 2)
	var y := 0.0
	for i in rate:
		var t := float(i) / rate
		y = lerpf(y, randf_range(-1.0, 1.0), 0.08)
		var s := y * (0.6 + 0.4 * sin(TAU * 4.0 * t)) * 2.5
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 14000))
	return loop_wav(data, rate, rate)


static func knock_tone(hits: Array) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 3.0)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		for start in hits:
			if t >= start:
				var d: float = t - start
				s += sin(TAU * 90.0 * d) * exp(-d * 18.0) + sin(TAU * 210.0 * d) * 0.3 * exp(-d * 30.0) + sin(TAU * 480.0 * d) * 0.25 * exp(-d * 45.0)
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# Deep constant hum of the machinery, seamlessly looped (50 Hz and 75 Hz, exactly 2 s)
static func hum() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * 50.0 * t) * 0.5 + sin(TAU * 75.0 * t) * 0.3 + randf_range(-0.08, 0.08)
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 12000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav


# Mechanical whirr of the VCR (the drive pulls the tape in)
static func whirr() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 1.6)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		ph += TAU * lerpf(110.0, 240.0, minf(t / 1.2, 1.0)) / rate
		var env := minf(t / 0.1, 1.0) * (1.0 if t < 1.3 else (1.6 - t) / 0.3)
		var smp := (sin(ph) * 0.4 + sin(ph * 2.0) * 0.2 + randf_range(-1.0, 1.0) * 0.15) * env
		data.encode_s16(i * 2, int(clamp(smp, -1.0, 1.0) * 18000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# Studio logo sting: boom when the eyes ignite, rising shimmer, whoosh with the text sweep, soft chime
static func logo_sting() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 6.4)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		if t >= 0.7:
			var d := t - 0.7
			s += sin(TAU * 48.0 * d) * exp(-d * 2.2) * 0.9
			s += sin(TAU * 96.0 * d) * exp(-d * 3.5) * 0.4
			s += randf_range(-1.0, 1.0) * exp(-d * 14.0) * 0.35
		if t >= 0.9 and t < 3.4:
			var u := clampf((t - 0.9) / 2.1, 0.0, 1.0)
			s += sin(TAU * (300.0 + 260.0 * u) * t) * u * (1.0 - clampf((t - 3.0) / 0.4, 0.0, 1.0)) * 0.07
		if t >= 2.0 and t < 3.1:
			var w := sin(PI * (t - 2.0) / 1.1)
			lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25)
			s += lp * w * w * 0.35
		if t >= 3.0:
			var c := t - 3.0
			s += (sin(TAU * 784.0 * c) + sin(TAU * 1175.0 * c) * 0.6 + sin(TAU * 1568.0 * c) * 0.3) * exp(-c * 1.8) * 0.12
		s *= 1.0 - clampf((t - 5.6) / 0.8, 0.0, 1.0)
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 26000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# Door of the locker: slow, creaking sweep
static func creak() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 1.3)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var f := lerpf(90.0, 170.0, t / 1.3) + sin(TAU * 9.0 * t) * 12.0
		ph += TAU * f / rate
		var env := sin(PI * t / 1.3) * 0.5
		var s := (sin(ph) + sin(ph * 2.0) * 0.5 + sin(ph * 3.0) * 0.3) * env * 0.5 + randf_range(-1.0, 1.0) * 0.04 * env
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 20000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


# Unintelligible speech: a buzzing voice through three formant filters, spoken in syllables.
# clarity (0 to 1): how clear the voice is, the rest is hiss. muffled: as if heard through a wall.
static func murmur(clarity: float, duration: float, muffled: bool, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rate := 11025
	var n := int(rate * duration)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var vowels := [
		[730.0, 1090.0, 2440.0], [530.0, 1840.0, 2480.0], [270.0, 2290.0, 3010.0],
		[570.0, 840.0, 2410.0], [300.0, 870.0, 2240.0],
	]
	var bandwidths := [90.0, 110.0, 160.0]
	var gains := [1.0, 0.7, 0.35]
	var pos := int(rate * rng.randf_range(0.05, 0.2))
	var glottal := 0.0
	while pos < n:
		var syllable := int(rate * rng.randf_range(0.11, 0.24))
		var gap_s := rng.randf_range(0.03, 0.1) if rng.randf() > 0.2 else rng.randf_range(0.22, 0.4)
		var f0 := rng.randf_range(95.0, 130.0)
		var formants: Array = vowels[rng.randi_range(0, vowels.size() - 1)]
		var a1 := [0.0, 0.0, 0.0]
		var a2 := [0.0, 0.0, 0.0]
		var scale_in := [0.0, 0.0, 0.0]
		for k in 3:
			var r := exp(-PI * bandwidths[k] / rate)
			a1[k] = 2.0 * r * cos(TAU * formants[k] / rate)
			a2[k] = -r * r
			scale_in[k] = (1.0 - r) * gains[k]
		var y1 := [0.0, 0.0, 0.0]
		var y2 := [0.0, 0.0, 0.0]
		for j in syllable:
			var idx := pos + j
			if idx >= n:
				break
			var env := minf(float(j) / (rate * 0.015), 1.0) * minf(float(syllable - j) / (rate * 0.04), 1.0)
			glottal += f0 * (1.0 + 0.03 * sin(TAU * 5.0 * float(idx) / rate)) / rate
			var exc := fmod(glottal, 1.0) - 0.5
			var voice := 0.0
			for k in 3:
				var yk: float = exc * scale_in[k] + a1[k] * y1[k] + a2[k] * y2[k]
				y2[k] = y1[k]
				y1[k] = yk
				voice += yk
			var burst := rng.randf_range(-1.0, 1.0) * 0.25 * maxf(1.0 - float(j) / (rate * 0.02), 0.0)
			buf[idx] = (voice * 2.0 + burst) * env
		pos += syllable + int(rate * gap_s)
	var data := PackedByteArray()
	data.resize(n * 2)
	var low := 0.0
	var voice_gain := 0.35 + 0.65 * clarity
	var hiss_gain := (1.0 - clarity) * (0.12 if muffled else 0.3)
	for i in n:
		var s := buf[i] * voice_gain + rng.randf_range(-1.0, 1.0) * hiss_gain
		if muffled:
			low = lerpf(low, s, 0.18)
			s = low * 1.6
		data.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 18000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
