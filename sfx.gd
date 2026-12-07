extends Node
## Efectos de sonido sintetizados por código (sin archivos de audio).

const RATE := 22050

var enabled := true
var _streams := {}
var _players: Array = []
var _next := 0


func _ready() -> void:
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_streams["tap"] = _tone([[880.0, 0.04]], 0.35, "sine")
	_streams["start"] = _tone([[523.25, 0.07], [783.99, 0.12]], 0.3, "triangle")
	_streams["turn"] = _tone([[760.0, 0.02]], 0.12, "triangle", 0.5)
	_streams["eat"] = _sweep(420.0, 900.0, 0.1, 0.45, true)
	_streams["bonus"] = _tone([[783.99, 0.06], [1046.5, 0.06], [1318.5, 0.06], [1568.0, 0.2]], 0.32, "square", 0.45)
	_streams["die"] = _sweep(420.0, 90.0, 0.5, 0.5)
	_streams["record"] = _tone([[523.25, 0.09], [659.25, 0.09], [783.99, 0.09], [1046.5, 0.25]], 0.35, "triangle")
	_streams["tick"] = _tone([[1100.0, 0.03]], 0.25, "square", 0.3)


func play(name: String, pitch: float = 1.0) -> void:
	if not enabled or not _streams.has(name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.play()


func has_sound(name: String) -> bool:
	return _streams.has(name)


func _wave(kind: String, phase: float) -> float:
	match kind:
		"square":
			return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
	return sin(phase * TAU)


func _tone(notes: Array, vol: float, kind: String, extra_vol: float = 1.0) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for n in notes:
		var freq: float = n[0]
		var count := int(RATE * float(n[1]))
		var phase := 0.0
		for i in count:
			var env := minf(1.0, i / (RATE * 0.005)) * pow(1.0 - float(i) / count, 2.0)
			phase += freq / RATE
			samples.append(_wave(kind, phase) * env * vol * extra_vol)
	return _to_wav(samples)


func _sweep(f0: float, f1: float, dur: float, vol: float, sparkle: bool = false) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(RATE * dur)
	var phase := 0.0
	var phase2 := 0.0
	for i in count:
		var k := float(i) / count
		var env := minf(1.0, i / (RATE * 0.004)) * pow(1.0 - k, 1.5)
		phase += lerpf(f0, f1, k * k) / RATE
		var v := sin(phase * TAU)
		if sparkle:
			phase2 += lerpf(f0, f1, k) * 2.0 / RATE
			v = v * 0.7 + sin(phase2 * TAU) * 0.3
		samples.append(v * env * vol)
	return _to_wav(samples)


func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
