extends Node
## Retro sound effects, synthesised at start-up (no audio files to download), played from a
## small pool of players. Only the sounds the game uses are built, so the first frame comes fast.

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var players: Array[AudioStreamPlayer] = []
var pool_idx: int = 0
var muted: bool = false
var haptics_enabled: bool = true

var sfx_beep: AudioStreamWAV
var sfx_perfect: AudioStreamWAV
var sfx_miss: AudioStreamWAV
var sfx_fever: AudioStreamWAV
var sfx_buy: AudioStreamWAV
var sfx_click: AudioStreamWAV
var sfx_misread: AudioStreamWAV
var sfx_chime: AudioStreamWAV
var sfx_coin: AudioStreamWAV
var sfx_whoosh: AudioStreamWAV
var sfx_flip: AudioStreamWAV
var sfx_ghost: AudioStreamWAV


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)
	_build_sounds()


func _build_sounds() -> void:
	sfx_beep = _make_tone(0.085, 1380.0, 1480.0, "square", 0.20)
	sfx_perfect = _make_sequence([
		{"freq": 1046.5, "dur": 0.055, "wave": "square", "vol": 0.19},
		{"freq": 1568.0, "dur": 0.11, "wave": "triangle", "vol": 0.24},
	])
	sfx_miss = _make_sequence([
		{"freq": 240.0, "dur": 0.10, "wave": "saw", "vol": 0.22},
		{"freq": 155.0, "dur": 0.16, "wave": "saw", "vol": 0.22},
	])
	sfx_fever = _make_sequence([
		{"freq": 523.25, "dur": 0.07, "wave": "square", "vol": 0.19},
		{"freq": 659.25, "dur": 0.07, "wave": "square", "vol": 0.19},
		{"freq": 783.99, "dur": 0.07, "wave": "square", "vol": 0.20},
		{"freq": 1046.5, "dur": 0.16, "wave": "square", "vol": 0.22},
	])
	sfx_buy = _make_sequence([
		{"freq": 1318.5, "dur": 0.06, "wave": "square", "vol": 0.18},
		{"freq": 1975.5, "dur": 0.13, "wave": "triangle", "vol": 0.22},
	])
	sfx_click = _make_tone(0.035, 920.0, 740.0, "triangle", 0.18)
	sfx_misread = _make_sequence([
		{"freq": 330.0, "dur": 0.06, "wave": "square", "vol": 0.16},
		{"freq": 300.0, "dur": 0.09, "wave": "square", "vol": 0.16},
	])
	sfx_chime = _make_sequence([
		{"freq": 1318.5, "dur": 0.14, "wave": "sine", "vol": 0.16},
		{"freq": 1046.5, "dur": 0.26, "wave": "sine", "vol": 0.15},
	])
	sfx_coin = _make_sequence([
		{"freq": 1975.5, "dur": 0.05, "wave": "square", "vol": 0.14},
		{"freq": 2637.0, "dur": 0.16, "wave": "triangle", "vol": 0.18},
	])
	sfx_whoosh = _make_tone(0.16, 900.0, 260.0, "triangle", 0.14)
	sfx_flip = _make_tone(0.07, 500.0, 900.0, "triangle", 0.18)
	sfx_ghost = _make_ghost(1.1, 0.16)


func _play(stream: AudioStreamWAV, pitch: float = 1.0, vol_db: float = -3.0) -> void:
	if muted or stream == null:
		return
	var p := players[pool_idx]
	pool_idx = (pool_idx + 1) % POOL_SIZE
	p.stream = stream
	p.pitch_scale = pitch * randf_range(0.97, 1.03)   # small variation: no machine-gun repeats
	p.volume_db = vol_db
	p.play()


func haptic(duration_ms: int) -> void:
	# Phone vibration (iOS/Android apps, Android browsers). Does nothing on desktop.
	if haptics_enabled and (OS.has_feature("mobile") or OS.has_feature("web_android")):
		Input.vibrate_handheld(duration_ms)


func play_beep(combo: int = 0) -> void:
	_play(sfx_beep, 1.0 + minf(float(combo) * 0.028, 0.55), -4.0)


func play_perfect(combo: int = 0) -> void:
	_play(sfx_perfect, 1.0 + minf(float(combo) * 0.025, 0.50), -3.0)


func play_miss() -> void:
	_play(sfx_miss, 1.0, -2.0)


func play_fever() -> void:
	_play(sfx_fever, 1.0, -2.0)


func play_buy() -> void:
	_play(sfx_buy, 1.0, -3.0)


func play_ui_click() -> void:
	_play(sfx_click, 1.0, -5.0)


func play_misread() -> void:
	_play(sfx_misread, 1.0, -5.0)


func play_chime() -> void:
	_play(sfx_chime, 1.0, -9.0)


func play_coin() -> void:
	_play(sfx_coin, randf_range(0.97, 1.04), -4.0)


func play_whoosh() -> void:
	_play(sfx_whoosh, randf_range(0.9, 1.1), -5.0)


func play_flip() -> void:
	_play(sfx_flip, 1.0, -4.0)


func play_ghost() -> void:
	_play(sfx_ghost, 1.0, -4.0)


# ---------------------------------------------------------------- synthesis

func _sample_wave(phase: float, wave: String) -> float:
	var frac: float = phase - floorf(phase)
	match wave:
		"square":
			return 1.0 if frac < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(frac - 0.5) - 1.0
		"saw":
			return 2.0 * frac - 1.0
		_:
			return sin(phase * TAU)


func _make_tone(duration: float, start_freq: float, end_freq: float, wave: String, volume: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for i in range(total):
		var t := float(i) / maxf(float(total - 1), 1.0)
		phase += lerpf(start_freq, end_freq, t) / float(SAMPLE_RATE)
		var env := minf(t * 25.0, 1.0) * (1.0 - t * 0.85)
		data.encode_s16(i * 2, clampi(int(_sample_wave(phase, wave) * volume * env * 32767.0), -32768, 32767))
	return _wrap_wav(data)


func _make_sequence(notes: Array) -> AudioStreamWAV:
	var total_samples := 0
	for n in notes:
		total_samples += int(float(n["dur"]) * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var cursor := 0
	for n in notes:
		var count := int(float(n["dur"]) * SAMPLE_RATE)
		var freq := float(n["freq"])
		var wave := str(n["wave"])
		var vol := float(n["vol"])
		var phase := 0.0
		for i in range(count):
			var t := float(i) / maxf(float(count - 1), 1.0)
			var sample := 0.0
			if freq > 0.0:
				phase += freq / float(SAMPLE_RATE)
				sample = _sample_wave(phase, wave) * vol * minf(t * 22.0, 1.0) * (1.0 - t * 0.75)
			data.encode_s16((cursor + i) * 2, clampi(int(sample * 32767.0), -32768, 32767))
		cursor += count
	return _wrap_wav(data)


## Wobbly "ooOOoo" for the 04:44 ghost.
func _make_ghost(duration: float, volume: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for i in range(total):
		var t := float(i) / maxf(float(total - 1), 1.0)
		phase += (330.0 + sin(t * TAU * 1.5) * 60.0 + sin(t * TAU * 9.0) * 8.0) / float(SAMPLE_RATE)
		data.encode_s16(i * 2, clampi(int(sin(phase * TAU) * volume * sin(t * PI) * 32767.0), -32768, 32767))
	return _wrap_wav(data)


func _wrap_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
