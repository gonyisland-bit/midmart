extends Node2D
## A product the customer tosses over the counter. It turns over in the air like a card
## (front with the barcode / plain back) and may tumble; it grows a little as it comes closer.
## Scan it while the barcode faces you. If it lands unscanned it settles barcode-up on the counter
## (landed signal) and can still be scanned there, just without the PERFECT bonus.

signal landed(item: Node2D)

const BarcodeSticker := preload("res://scenes/barcode_sticker.gd")
const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const HEIGHT := 92.0
const BAR_SIZE := Vector2(28, 16)

var kind: Dictionary
var scanned: bool = false
var flying: bool = false
var grounded: bool = false
var ghost: bool = false
var size: Vector2

var _p0: Vector2
var _p1: Vector2
var _apex: float = 140.0
var _dur: float = 2.0
var _t: float = 0.0
var _phase0: float = 0.0
var _sweep: float = PI
var _spin: float = 0.0
var _body: Node2D
var _sprite: Sprite2D
var _barcode: Node2D
var _shadow: Node2D


## flips = half-turns over the whole flight; spin = tumble in radians over the flight.
func setup(k: Dictionary, from: Vector2, to: Vector2, apex: float, dur: float, flips: int, spin: float, is_ghost: bool) -> void:
	kind = k
	_p0 = from
	_p1 = to
	_apex = apex
	_dur = dur
	_sweep = PI * maxi(flips, 1)
	_spin = spin
	ghost = is_ghost
	# the barcode faces you squarely at a random moment in the middle of the flight
	var u_peak := randf_range(0.35, 0.75)
	_phase0 = -_sweep * u_peak + TAU * float(randi() % 2)
	position = from
	flying = true


func _ready() -> void:
	var tex: Texture2D = load(kind["tex"])
	var sc := HEIGHT / tex.get_height()
	size = tex.get_size() * sc
	_shadow = Node2D.new()
	_shadow.draw.connect(func(): _shadow.draw_circle(Vector2.ZERO, size.x * 0.42, Color(0, 0, 0, 0.18)))
	_shadow.scale = Vector2(1, 0.32)
	add_child(_shadow)
	_body = Node2D.new()
	add_child(_body)
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.scale = Vector2(sc, sc)
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_SHADER
	_sprite.material = mat
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_body.add_child(_sprite)
	_barcode = BarcodeSticker.new()
	_barcode.setup(BAR_SIZE, randi())
	_barcode.position = Vector2(randf_range(-0.12, 0.12) * size.x, randf_range(0.05, 0.25) * size.y)
	_body.add_child(_barcode)
	_update(0.0)


func _process(delta: float) -> void:
	if scanned:
		return
	if flying:
		_t += delta
		var u := clampf(_t / _dur, 0.0, 1.0)
		_update(u)
		if u >= 1.0:
			flying = false
			_land()
	if ghost:
		modulate.a = clampf(0.5 + sin(Time.get_ticks_msec() * 0.0034) * 1.3, 0.08, 1.0)


func _update(u: float) -> void:
	var ground := _p0.lerp(_p1, u)
	var lift := 4.0 * _apex * u * (1.0 - u)
	position = ground
	_body.position = Vector2(0, -lift)
	_shadow.position = Vector2(0, size.y * 0.5)
	_shadow.modulate.a = 1.0 - lift / (_apex + 1.0) * 0.7
	scale = Vector2.ONE * lerpf(0.78, 1.08, u)   # comes closer
	var ph := _phase0 + _sweep * u
	var f := cos(ph)
	_body.scale = Vector2(maxf(absf(f), 0.1), 1.0)
	_sprite.flip_h = f < 0.0
	_sprite.modulate = Color(1, 1, 1) if f >= 0.0 else Color(0.78, 0.76, 0.85)
	_barcode.visible = f > 0.05
	_body.rotation = _spin * u


func _land() -> void:
	grounded = true
	# flops over onto its back, barcode up, with a little bounce
	_sprite.flip_h = false
	_sprite.modulate = Color.WHITE
	_barcode.visible = true
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_body, "scale", Vector2.ONE, 0.12)
	tw.tween_property(_body, "rotation", 0.0, 0.12)
	tw.tween_property(_body, "position:y", -10.0, 0.08).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(_body, "position:y", 0.0, 0.1).set_ease(Tween.EASE_IN)
	landed.emit(self)


## 1 = barcode square-on, 0 = edge-on, < 0 = round the back.
func facing() -> float:
	if grounded:
		return 1.0
	return cos(_phase0 + _sweep * clampf(_t / _dur, 0.0, 1.0))


func solid() -> bool:
	return not ghost or modulate.a > 0.55


func barcode_center() -> Vector2:
	return _barcode.global_position


func mark_scanned() -> void:
	scanned = true
	flying = false
	grounded = false
	modulate.a = 1.0
	_barcode.visible = false
