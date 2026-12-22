extends Node
## Retro sound effects, synthesised at start-up (no audio files to download), played from a
## small pool of players. Only the sounds the game uses are built, so the first frame comes fast.

const SAMPLE_RATE := 22050
const POOL_SIZE := 12

var players: Array[AudioStreamPlayer] = []
var pool_idx: int = 0
var muted: bool = false
var haptics_enabled: bool = true

var voices := {}              # beep voice id -> one note at C5, pitched to play tunes
var sfx_line: AudioStreamWAV
var sfx_miss: AudioStreamWAV
var sfx_buy: AudioStreamWAV
var sfx_click: AudioStreamWAV
var sfx_misread: AudioStreamWAV
var sfx_chime: AudioStreamWAV
var sfx_coin: AudioStreamWAV
var sfx_whoosh: AudioStreamWAV
var sfx_meow: AudioStreamWAV
var sfx_ghost: AudioStreamWAV
var sfx_pop: AudioStreamWAV
var sfx_thud: AudioStreamWAV
var sfx_boing: AudioStreamWAV
var sfx_fever: AudioStreamWAV
var sfx_fizz: AudioStreamWAV
var sfx_shutter: AudioStreamWAV
var sfx_burp: AudioStreamWAV
var sfx_purr: AudioStreamWAV


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)
	_build_sounds()


func _build_sounds() -> void:
	voices = {
		"beep": _make_note(0.16, "square", 0.3, 0.35, 3.0),
		"box": _make_note(0.42, "sine", 0.44, 0.5, 5.0),
		"chip": _make_note(0.14, "triangle", 0.6, 0.0, 2.0),
		"meow": _make_meow(0.2, 0.42),
	}
	sfx_meow = _make_meow(0.42, 0.45)
	sfx_line = _make_sequence([
		{"freq": 1046.5, "dur": 0.07, "wave": "square", "vol": 0.26},
		{"freq": 1318.5, "dur": 0.07, "wave": "square", "vol": 0.26},
		{"freq": 1568.0, "dur": 0.07, "wave": "square", "vol": 0.27},
		{"freq": 2093.0, "dur": 0.24, "wave": "triangle", "vol": 0.48},
	])
	sfx_miss = _make_sequence([
		{"freq": 240.0, "dur": 0.10, "wave": "saw", "vol": 0.22},
		{"freq": 155.0, "dur": 0.16, "wave": "saw", "vol": 0.22},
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
	sfx_ghost = _make_ghost(1.1, 0.3)
	sfx_pop = _make_tone(0.07, 520.0, 1500.0, "sine", 0.5)
	sfx_thud = _make_tone(0.24, 190.0, 45.0, "saw", 0.6)
	sfx_boing = _make_wobble(0.4, 0.42)
	sfx_fizz = _make_fizz(0.45, 0.4)
	sfx_burp = _make_purr(0.42, 74.0, 0.6)
	sfx_purr = _make_purr(0.7, 27.0, 0.75)
	sfx_shutter = _make_sequence([
		{"freq": 2600.0, "dur": 0.03, "wave": "square", "vol": 0.2},
		{"freq": 90.0, "dur": 0.03, "wave": "sine", "vol": 0.02},
		{"freq": 1500.0, "dur": 0.045, "wave": "square", "vol": 0.22},
	])
	sfx_fever = _make_sequence([
		{"freq": 523.3, "dur": 0.06, "wave": "square", "vol": 0.24},
		{"freq": 659.3, "dur": 0.06, "wave": "square", "vol": 0.25},
		{"freq": 784.0, "dur": 0.06, "wave": "square", "vol": 0.26},
		{"freq": 1046.5, "dur": 0.06, "wave": "square", "vol": 0.27},
		{"freq": 1318.5, "dur": 0.06, "wave": "square", "vol": 0.28},
		{"freq": 1568.0, "dur": 0.06, "wave": "square", "vol": 0.29},
		{"freq": 2093.0, "dur": 0.5, "wave": "square", "vol": 0.3},
	])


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


## One scan of a stroke: semitones above C5, so a stroke plays a little tune.
func play_note(semitone: int, voice: String) -> void:
	if muted:
		return
	var p := players[pool_idx]
	pool_idx = (pool_idx + 1) % POOL_SIZE
	p.stream = voices.get(voice, voices["beep"])
	p.pitch_scale = pow(2.0, semitone / 12.0)
	p.volume_db = -3.0
	p.play()


func play_line() -> void:
	_play(sfx_line, 1.0, -2.0)


func play_meow() -> void:
	_play(sfx_meow, 1.0, -2.0)


## Extra smack under a fever beep.
func play_pop() -> void:
	_play(sfx_pop, randf_range(0.9, 1.25), -6.0)


## A fist on the counter.
func play_thud() -> void:
	_play(sfx_thud, 1.0, 0.0)


func play_boing() -> void:
	_play(sfx_boing, randf_range(0.9, 1.1), -4.0)


## The bag eats: one gulp higher than the last.
func play_munch(n: int) -> void:
	_play(sfx_pop, 0.7 + 0.06 * mini(n, 20), -7.0)


func play_burp() -> void:
	_play(sfx_burp, 1.0, -1.0)


func play_purr() -> void:
	_play(sfx_purr, 1.0, 0.0)


## The shaken cola.
func play_fizz() -> void:
	_play(sfx_fizz, 1.0, -3.0)


func play_shutter() -> void:
	_play(sfx_shutter, 1.0, -4.0)


func play_fever() -> void:
	_play(sfx_fever, 1.0, 0.0)


func play_miss() -> void:
	_play(sfx_miss, 1.0, -2.0)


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


## A plucked C5. octave = level of the note an octave up, decay = how fast it dies.
func _make_note(duration: float, wave: String, volume: float, octave: float, decay: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	for i in range(total):
		var t := float(i) / SAMPLE_RATE
		var u := float(i) / total
		var v := _sample_wave(t * 523.25, wave) + octave * _sample_wave(t * 1046.5, wave)
		v *= volume * minf(u * 40.0, 1.0) * exp(-decay * u) * (1.0 - u)
		data.encode_s16(i * 2, clampi(int(v * 32767.0), -32768, 32767))
	return _wrap_wav(data)


func _make_meow(duration: float, volume: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for i in range(total):
		var u := float(i) / total
		phase += 523.25 * (0.82 + 0.34 * sin(minf(u * 1.35, 1.0) * PI)) / SAMPLE_RATE
		var v := sin(phase * TAU) + 0.5 * sin(phase * 2.0 * TAU) * (1.0 - u) + 0.3 * sin(phase * 3.0 * TAU)
		data.encode_s16(i * 2, clampi(int(v * 0.6 * volume * sin(u * PI) * 32767.0), -32768, 32767))
	return _wrap_wav(data)


## Ruler-on-a-desk "boing".
## A low rattle: a cat's purr, or a carrier bag's burp when it is faster.
func _make_purr(duration: float, rate: float, volume: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var n := int(duration * SAMPLE_RATE)
	data.resize(n * 2)
	var ph := 0.0
	var body := 0.0
	for i in n:
		var t := float(i) / n
		ph += rate * (1.15 - 0.35 * t) / SAMPLE_RATE
		var pulse := exp(-fmod(ph, 1.0) * 5.0)
		body += TAU * (190.0 - 60.0 * t) / SAMPLE_RATE
		var x := pulse * (sin(body) * 0.8 + sin(body * 2.1) * 0.35 + randf_range(-0.12, 0.12))
		data.encode_s16(i * 2, int(clampf(x * volume * sin(PI * minf(1.0, t * 0.96 + 0.04)), -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


## Pssst: noise that opens fast and dies away.
func _make_fizz(duration: float, volume: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var n := int(duration * SAMPLE_RATE)
	data.resize(n * 2)
	var last := 0.0
	for i in n:
		var t := float(i) / n
		var white := randf_range(-1.0, 1.0)
		var hiss := (white - last) * 0.5   # keep the highs only
		last = white
		data.encode_s16(i * 2, int(clampf(hiss * volume * minf(1.0, t * 20.0) * pow(1.0 - t, 1.5), -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _make_wobble(duration: float, volume: float) -> AudioStreamWAV:
	var total := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for i in range(total):
		var u := float(i) / total
		phase += (260.0 + 240.0 * u + 130.0 * sin(u * TAU * 7.0) * (1.0 - u)) / SAMPLE_RATE
		data.encode_s16(i * 2, clampi(int(_sample_wave(phase, "triangle") * volume * (1.0 - u) * minf(u * 60.0, 1.0) * 32767.0), -32768, 32767))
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
