extends RefCounted
# Klang-Synthese: alle Geraeusche werden im Code erzeugt (statische Funktionen)

static func loop_wav(daten: PackedByteArray, rate: int, n: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = daten
	return wav


# Rauschen: alpha klein = dumpfes Zischen (Dampf), alpha 1 = Bildrauschen (Schnee)
static func zischen(alpha: float) -> AudioStreamWAV:
	var rate := 22050
	var daten := PackedByteArray()
	daten.resize(rate * 2)
	var y := 0.0
	for i in rate:
		y = lerpf(y, randf_range(-1.0, 1.0), alpha)
		daten.encode_s16(i * 2, int(y * 14000))
	return loop_wav(daten, rate, rate)


# Das Klacken des Rekorders
static func klack() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.25)
	var daten := PackedByteArray()
	daten.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * 70.0 * t) * exp(-t * 25.0) + randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.6
		daten.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 26000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = daten
	return wav


# Dumpfe Schritte, wie von jemandem ueber der Decke
static func schritte() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 2.2)
	var daten := PackedByteArray()
	daten.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		for st in [0.0, 0.55, 1.1, 1.65]:
			if t >= st:
				var d: float = t - st
				s += sin(TAU * 55.0 * d) * exp(-d * 22.0) * 0.9 + randf_range(-1.0, 1.0) * exp(-d * 70.0) * 0.25
		daten.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 24000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = daten
	return wav


# Weicher Ratschenklick: dumpfer Metallkoerper statt hellem Piepen
static func klick(variante: int) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.12)
	var f: float = [380.0, 520.0, 450.0][variante]
	var daten := PackedByteArray()
	daten.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * f * t) * exp(-t * 70.0) * 0.5
		s += sin(TAU * f * 2.3 * t) * exp(-t * 110.0) * 0.25
		s += sin(TAU * 90.0 * t) * exp(-t * 40.0) * 0.4
		s += randf_range(-1.0, 1.0) * exp(-t * 300.0) * 0.5
		daten.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 22000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = daten
	return wav


static func klick_set() -> AudioStreamRandomizer:
	var rz := AudioStreamRandomizer.new()
	for v in 3:
		rz.add_stream(-1, klick(v))
	rz.random_pitch = 1.1
	rz.random_volume_offset_db = 2.0
	return rz


# Schwerer Schlag, einmal je Umdrehung, wenn die Last anzieht
static func klonk() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.25)
	var daten := PackedByteArray()
	daten.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * 120.0 * t) * exp(-t * 18.0) * 0.9
		s += sin(TAU * 210.0 * t) * exp(-t * 30.0) * 0.4
		s += randf_range(-1.0, 1.0) * exp(-t * 80.0) * 0.35
		daten.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 24000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = daten
	return wav


# Dunkles Seilreiben auf der Trommel (nahtlos geloopt)
static func reibung() -> AudioStreamWAV:
	var rate := 22050
	var daten := PackedByteArray()
	daten.resize(rate * 2)
	var y := 0.0
	for i in rate:
		var t := float(i) / rate
		y = lerpf(y, randf_range(-1.0, 1.0), 0.08)
		var s := y * (0.6 + 0.4 * sin(TAU * 4.0 * t)) * 2.5
		daten.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 14000))
	return loop_wav(daten, rate, rate)


static func klopfton(schlaege: Array) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 3.0)
	var daten := PackedByteArray()
	daten.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := 0.0
		for start in schlaege:
			if t >= start:
				var d: float = t - start
				s += sin(TAU * 90.0 * d) * exp(-d * 18.0) + sin(TAU * 210.0 * d) * 0.3 * exp(-d * 30.0) + sin(TAU * 480.0 * d) * 0.25 * exp(-d * 45.0)
		daten.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = daten
	return wav


# Tiefes Dauerbrummen der Anlage, nahtlos geloopt (50 Hz und 75 Hz, genau 2 s)
static func brummen() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 2
	var daten := PackedByteArray()
	daten.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var s := sin(TAU * 50.0 * t) * 0.5 + sin(TAU * 75.0 * t) * 0.3 + randf_range(-0.08, 0.08)
		daten.encode_s16(i * 2, int(clamp(s, -1.0, 1.0) * 12000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = daten
	return wav


# Mechanisches Surren des Videorekorders (Laufwerk zieht das Band ein)
static func surren() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 1.6)
	var daten := PackedByteArray()
	daten.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		ph += TAU * lerpf(110.0, 240.0, minf(t / 1.2, 1.0)) / rate
		var env := minf(t / 0.1, 1.0) * (1.0 if t < 1.3 else (1.6 - t) / 0.3)
		var smp := (sin(ph) * 0.4 + sin(ph * 2.0) * 0.2 + randf_range(-1.0, 1.0) * 0.15) * env
		daten.encode_s16(i * 2, int(clamp(smp, -1.0, 1.0) * 18000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = daten
	return wav
