extends Node2D
## A product the customer slides across the counter to you (prototype B). It stays flat (a 2D
## sprite, no turning), slows down with friction and passes over the scanner window on the counter.
## Tap while its barcode is on the red scan line: BEEP. If it slides past and stops, the owner
## counts a miss; tapping the stopped product still scans it (no PERFECT).

signal stopped(item: Node2D)

const BarcodeSticker := preload("res://scenes/barcode_sticker.gd")
const Pixel := preload("res://scenes/pixel.gd")
const HEIGHT := 92.0
const BAR_SIZE := Vector2(30, 17)

var kind: Dictionary
var scanned: bool = false
var flying: bool = false     # still sliding (name shared with the thrown item)
var grounded: bool = false   # came to rest
var ghost: bool = false
var size: Vector2

var _p0: Vector2
var _p1: Vector2
var _drift: float = 0.0       # sideways curve of the slide
var _dur: float = 2.0
var _t: float = 0.0
var _sprite: Sprite2D
var _barcode: Node2D


func setup(k: Dictionary, from: Vector2, to: Vector2, dur: float, drift: float, is_ghost: bool) -> void:
	kind = k
	_p0 = from
	_p1 = to
	_dur = dur
	_drift = drift
	ghost = is_ghost
	position = from
	flying = true


static func _ease(u: float) -> float:   # friction: fast push, slow stop
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 2.0)


func _ready() -> void:
	var tex: Texture2D = load(kind["tex"])
	var sc := HEIGHT / tex.get_height()
	size = tex.get_size() * sc
	var shadow := Node2D.new()
	shadow.draw.connect(func(): shadow.draw_circle(Vector2.ZERO, size.x * 0.5, Color(0, 0, 0, 0.22)))
	shadow.scale = Vector2(1, 0.22)
	shadow.position = Vector2(0, 3)
	add_child(shadow)
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.scale = Vector2(sc, sc)
	_sprite.position = Vector2(0, -size.y * 0.5)
	Pixel.setup(_sprite)
	add_child(_sprite)
	_barcode = BarcodeSticker.new()
	_barcode.setup(BAR_SIZE, randi())
	_barcode.position = Vector2(0, -size.y * 0.28)   # printed low on the front
	add_child(_barcode)
	_update()


func _process(delta: float) -> void:
	if scanned:
		return
	if flying:
		_t += delta
		_update()
		if _t >= _dur:
			flying = false
			grounded = true
			stopped.emit(self)
	if ghost:
		modulate.a = clampf(0.5 + sin(Time.get_ticks_msec() * 0.0034) * 1.3, 0.08, 1.0)


func _update() -> void:
	var e := _ease(_t / _dur)
	position = _p0.lerp(_p1, e) + Vector2(_drift * sin(e * PI), 0)
	scale = Vector2.ONE * lerpf(0.84, 1.05, e)   # closer = bigger


func solid() -> bool:
	return not ghost or modulate.a > 0.55


func barcode_center() -> Vector2:
	return _barcode.global_position


## Generous tap area around the whole product.
func hit_test(world: Vector2) -> bool:
	var r := Rect2(global_position + Vector2(-size.x * 0.5 - 14, -size.y - 16) * scale, Vector2(size.x + 28, size.y + 30) * scale)
	return r.has_point(world)


func set_ready(on: bool) -> void:
	_barcode.set_ready_glow(on)


func mark_scanned() -> void:
	scanned = true
	flying = false
	grounded = false
	modulate.a = 1.0
	_barcode.visible = false
