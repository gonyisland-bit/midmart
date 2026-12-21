extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var players: Array[AudioStreamPlayer] = []
var pool_idx: int = 0
var muted: bool = false
var haptics_enabled: bool = true

var sfx_beep: AudioStreamWAV
var sfx_perfect: AudioStreamWAV
var sfx_bundle_hit: AudioStreamWAV
var sfx_miss: AudioStreamWAV
var sfx_meow: AudioStreamWAV
var sfx_fever: AudioStreamWAV
var sfx_rush: AudioStreamWAV
var sfx_shield: AudioStreamWAV
var sfx_heal: AudioStreamWAV
var sfx_buy: AudioStreamWAV
var sfx_click: AudioStreamWAV
var sfx_misread: AudioStreamWAV
var sfx_chime: AudioStreamWAV
var sfx_coin: AudioStreamWAV
var sfx_whoosh: AudioStreamWAV
var sfx_flip: AudioStreamWAV
var sfx_power: AudioStreamWAV
var sfx_meow_soft: AudioStreamWAV
var sfx_thunder: AudioStreamWAV
var sfx_power_down: AudioStreamWAV
var sfx_power_up: AudioStreamWAV
var sfx_alarm: AudioStreamWAV
var sfx_caught: AudioStreamWAV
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
	sfx_bundle_hit = _make_tone(0.075, 420.0, 260.0, "square", 0.22)
	sfx_miss = _make_sequence([
		{"freq": 240.0, "dur": 0.10, "wave": "saw", "vol": 0.22},
		{"freq": 155.0, "dur": 0.16, "wave": "saw", "vol": 0.22},
	])
	sfx_meow = _make_meow(0.24, 0.24)
	sfx_fever = _make_sequence([
		{"freq": 523.25, "dur": 0.07, "wave": "square", "vol": 0.19},
		{"freq": 659.25, "dur": 0.07, "wave": "square", "vol": 0.19},
		{"freq": 783.99, "dur": 0.07, "wave": "square", "vol": 0.20},
		{"freq": 1046.5, "dur": 0.16, "wave": "square", "vol": 0.22},
	])
	sfx_rush = _make_sequence([
		{"freq": 880.0, "dur": 0.08, "wave": "square", "vol": 0.18},
		{"freq": 0.0, "dur": 0.04, "wave": "sine", "vol": 0.0},
		{"freq": 1174.6, "dur": 0.12, "wave": "square", "vol": 0.20},
	])
	sfx_shield = _make_sequence([
		{"freq": 520.0, "dur": 0.06, "wave": "triangle", "vol": 0.24},
		{"freq": 880.0, "dur": 0.12, "wave": "triangle", "vol": 0.24},
	])
	sfx_heal = _make_sequence([
		{"freq": 523.25, "dur": 0.06, "wave": "triangle", "vol": 0.22},
		{"freq": 659.25, "dur": 0.06, "wave": "triangle", "vol": 0.22},
		{"freq": 783.99, "dur": 0.11, "wave": "triangle", "vol": 0.24},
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
	sfx_thunder = _make_noise(0.9, 0.42, 0.06)
	sfx_power_down = _make_tone(0.55, 420.0, 60.0, "square", 0.16)
	sfx_power_up = _make_tone(0.35, 90.0, 520.0, "square", 0.13)
	sfx_alarm = _make_sequence([
		{"freq": 880.0, "dur": 0.12, "wave": "square", "vol": 0.16}, {"freq": 660.0, "dur": 0.12, "wave": "square", "vol": 0.16},
		{"freq": 880.0, "dur": 0.12, "wave": "square", "vol": 0.16}, {"freq": 660.0, "dur": 0.14, "wave": "square", "vol": 0.16}])
	sfx_caught = _make_sequence([
		{"freq": 523.0, "dur": 0.07, "wave": "square", "vol": 0.18}, {"freq": 659.0, "dur": 0.07, "wave": "square", "vol": 0.18},
		{"freq": 784.0, "dur": 0.07, "wave": "square", "vol": 0.18}, {"freq": 1047.0, "dur": 0.16, "wave": "square", "vol": 0.18}])
	sfx_ghost = _make_ghost(1.1, 0.16)
	sfx_flip = _make_tone(0.07, 500.0, 900.0, "triangle", 0.18)
	sfx_power = _make_sequence([
		{"freq": 659.25, "dur": 0.05, "wave": "square", "vol": 0.17},
		{"freq": 987.77, "dur": 0.05, "wave": "square", "vol": 0.17},
		{"freq": 1318.5, "dur": 0.05, "wave": "square", "vol": 0.18},
		{"freq": 1975.5, "dur": 0.14, "wave": "triangle", "vol": 0.22},
	])
	sfx_meow_soft = _make_meow(0.18, 0.12)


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
	# Phone vibration (iOS/Android). Does nothing on desktop.
	if haptics_enabled and OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


func play_beep(combo: int = 0) -> void:
	var pitch := 1.0 + minf(float(combo) * 0.028, 0.55)
	_play(sfx_beep, pitch, -4.0)


func play_perfect(combo: int = 0) -> void:
	var pitch := 1.0 + minf(float(combo) * 0.025, 0.50)
	_play(sfx_perfect, pitch, -3.0)


func play_bundle_hit() -> void:
	_play(sfx_bundle_hit, 1.0, -3.0)


func play_miss() -> void:
	_play(sfx_miss, 1.0, -2.0)


func play_meow() -> void:
	_play(sfx_meow, randf_range(0.95, 1.12), -2.0)


func play_fever() -> void:
	_play(sfx_fever, 1.0, -2.0)


func play_rush() -> void:
	_play(sfx_rush, 1.0, -3.0)


func play_shield() -> void:
	_play(sfx_shield, 1.0, -2.0)


func play_heal() -> void:
	_play(sfx_heal, 1.0, -2.0)


func play_buy() -> void:
	_play(sfx_buy, 1.0, -3.0)


func play_ui_click() -> void:
	_play(sfx_click, 1.0, -5.0)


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
		var freq := lerpf(start_freq, end_freq, t)
		phase += freq / float(SAMPLE_RATE)
		var env := minf(t * 25.0, 1.0) * (1.0 - t * 0.85)
		var sample := _sample_wave(phase, wave) * volume * env
		var s16 := clampi(int(sample * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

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
				var env := minf(t * 22.0, 1.0) * (1.0 - t * 0.75)
				sample = _sample_wave(phase, wave) * vol * env
			var s16 := clampi(int(sample * 32767.0), -32768, 32767)
			var idx := (cursor + i) * 2
			data[idx] = s16 & 0xFF
			data[idx + 1] = (s16 >> 8) & 0xFF
		cursor += count

	return _wrap_wav(data)


func _make_meow(duration: float, volume: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0

	for i in range(total):
		var t := float(i) / maxf(float(total - 1), 1.0)
		var freq: float
		if t < 0.35:
			freq = lerpf(580.0, 960.0, t / 0.35)
		else:
			freq = lerpf(960.0, 460.0, (t - 0.35) / 0.65)
		phase += freq / float(SAMPLE_RATE)
		var env := minf(t * 14.0, 1.0) * pow(1.0 - t, 0.75)
		var sample := (_sample_wave(phase, "triangle") * 0.7 + sin(phase * TAU * 2.0) * 0.3) * volume * env
		var s16 := clampi(int(sample * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	return _wrap_wav(data)


## Low rumbling noise (thunder). smooth: 0..1, lower = darker.
func _make_noise(duration: float, volume: float, smooth: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var v := 0.0
	for i in range(total):
		var t := float(i) / maxf(float(total - 1), 1.0)
		v = lerpf(v, randf_range(-1.0, 1.0), smooth)
		var env := minf(t * 40.0, 1.0) * pow(1.0 - t, 1.6)
		var s16 := clampi(int(clampf(v * 3.0, -1.0, 1.0) * volume * env * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	return _wrap_wav(data)


## Wobbly "ooOOoo" for the 04:44 ghost.
func _make_ghost(duration: float, volume: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for i in range(total):
		var t := float(i) / maxf(float(total - 1), 1.0)
		var freq := 330.0 + sin(t * TAU * 1.5) * 60.0 + sin(t * TAU * 9.0) * 8.0
		phase += freq / float(SAMPLE_RATE)
		var env := sin(t * PI)
		var s16 := clampi(int(sin(phase * TAU) * volume * env * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	return _wrap_wav(data)


func _wrap_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav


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


func play_power() -> void:
	_play(sfx_power, 1.0, -2.0)


func play_meow_soft() -> void:
	_play(sfx_meow_soft, randf_range(1.05, 1.25), -7.0)


func play_thunder() -> void:
	_play(sfx_thunder, randf_range(0.8, 1.1), -2.0)


func play_power_down() -> void:
	_play(sfx_power_down, 1.0, -3.0)


func play_power_up() -> void:
	_play(sfx_power_up, 1.0, -4.0)


func play_alarm() -> void:
	_play(sfx_alarm, 1.0, -4.0)


func play_caught() -> void:
	_play(sfx_caught, 1.0, -3.0)


func play_ghost() -> void:
	_play(sfx_ghost, 1.0, -4.0)
