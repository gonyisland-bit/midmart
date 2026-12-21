extends Node
## Music + ambience for the shift game, and the bus layout the settings act on.
## Buses: Master <- Music, Ambience, SFX (SoundManager's pool is routed here).
## Music is two synced layers: base (always) + drive (faded in as the night gets busy).

const BUSES := ["Music", "Ambience", "SFX"]
const MUSIC_DB := -3.0
const RAIN_DB := -13.0

var base: AudioStreamPlayer
var drive: AudioStreamPlayer
var rain: AudioStreamPlayer
var intensity: float = 0.0   # 0..1, set by the game
var _drive_lin: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, &"Master")
	for p in SoundManager.players:
		p.bus = &"SFX"
	base = _player("res://assets/audio/music_base.wav", &"Music", MUSIC_DB)
	drive = _player("res://assets/audio/music_drive.wav", &"Music", -60.0)
	rain = _player("res://assets/audio/rain.wav", &"Ambience", RAIN_DB)


func _player(path: String, bus: StringName, db: float) -> AudioStreamPlayer:
	var s: AudioStreamWAV = load(path)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = bus
	p.volume_db = db
	add_child(p)
	return p


func start() -> void:
	if not base.playing:
		base.play()
		drive.play()   # same length, started together: stays in sync
	if not rain.playing:
		rain.play()


func _process(delta: float) -> void:
	_drive_lin = move_toward(_drive_lin, clampf(intensity, 0.0, 1.0), delta * 0.5)
	drive.volume_db = linear_to_db(maxf(_drive_lin, 0.001)) + MUSIC_DB


## 0..1 setting -> bus gain (squared so the slider steps feel even); 0 = muted.
static func set_volume(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))
