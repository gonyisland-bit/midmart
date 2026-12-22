extends Node
## Music + ambience, and the bus layout the settings act on.
## Buses: Master <- Music, Ambience, SFX, defined in default_bus_layout.tres (on the web they only
## work because tools/build_web.py repairs the engine's audio driver).
## Four music layers of the same length play in step. heat 0..2 fades in drums, then the arpeggio;
## party swaps everything for the fever track. The dances follow beat.

const BPS := 2.0               # beats per second (120 BPM)
const GAIN := [0.5, 0.5, 0.45, 0.5]   # leaves room for the beeps: louder and they distort together

var layers: Array = []
var rain: AudioStreamPlayer
var heat: float = 0.0
var party: bool = false
var beat: float = 0.0
var _level := [1.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for p in SoundManager.players:
		p.bus = &"SFX"
	for n in ["base", "drive", "lead", "party"]:
		layers.append(_player("res://assets/audio/music_%s.wav" % n, &"Music"))
	rain = _player("res://assets/audio/rain.wav", &"Ambience")
	rain.volume_db = -16.0


func _player(path: String, bus: StringName) -> AudioStreamPlayer:
	var s: AudioStreamWAV = load(path)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = bus
	p.volume_db = -60.0
	add_child(p)
	return p


func start() -> void:
	if layers[0].playing:
		return
	for p in layers:   # same length, started together: they stay in sync
		p.play()
	rain.play()
	beat = 0.0


func _process(delta: float) -> void:
	beat += delta * BPS
	if layers[0].playing:   # follow the music if the clock drifts (tab in the background)
		var length: float = layers[0].stream.get_length() * BPS
		var off := wrapf(layers[0].get_playback_position() * BPS - beat, -length * 0.5, length * 0.5)
		if absf(off) > 0.12:
			beat += off if absf(off) > 1.0 else off * minf(1.0, delta * 4.0)
	var goal := [0.0, 0.0, 0.0, 1.0] if party else [1.0, clampf(heat, 0.0, 1.0), clampf(heat - 1.0, 0.0, 1.0), 0.0]
	for i in 4:
		_level[i] = move_toward(_level[i], goal[i], delta * (6.0 if party or i == 3 else 1.2))
		layers[i].volume_db = linear_to_db(maxf(_level[i] * GAIN[i], 0.001))


## 0..1 setting -> bus gain (squared so the slider steps feel even); 0 = muted.
static func set_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))
