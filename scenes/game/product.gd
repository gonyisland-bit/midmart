extends Node2D
## One thing lying on the counter after the customer spills their basket: a product with a
## barcode, or something that is not for sale (the customer's phone). Origin = its barcode.

const Barcode := preload("res://scenes/game/barcode.gd")
const Pixel := preload("res://scenes/pixel.gd")
const FIT := 80.0
const LAND := 0.38          # seconds from the basket to the counter

var kind: Dictionary        # entry of ITEMS; empty for a phone
var bad: bool = false       # not for sale
var pair: int = -1          # 1+1 deal: both halves share a number
var done: bool = false
var stroke: int = -1        # which stroke scanned it
var inside: bool = false    # the laser is on it right now (must leave before it counts again)
var home: Vector2
var vel: Vector2 = Vector2.ZERO
var ghost: bool = false
var age: float = 0.0

var _from: Vector2
var _turn: float
var _spin: float
var _phase: float
var _pop: float = 0.0
var _body: Node2D
var _glow: Sprite2D
var _code: Node2D


func setup(k: Dictionary, from: Vector2, to: Vector2, delay: float, turn: float, spin: float, phase: float) -> void:
	kind = k
	bad = k.is_empty()
	home = to
	_from = from
	_turn = turn
	_spin = spin
	_phase = phase
	age = -delay


func _ready() -> void:
	var shadow := Node2D.new()
	shadow.draw.connect(func(): shadow.draw_circle(Vector2.ZERO, 30.0, Color(0.04, 0.01, 0.1, 0.4)))
	shadow.scale = Vector2(1, 0.3)
	shadow.position = Vector2(3, 24)
	add_child(shadow)
	_body = Node2D.new()
	add_child(_body)
	_glow = Sprite2D.new()
	_glow.texture = glow_texture()
	_glow.modulate = Color(0.3, 1, 0.6, 0.0)
	_glow.position = Vector2(0, -12)
	_body.add_child(_glow)
	var s := Sprite2D.new()
	s.texture = load("res://assets/gen/phone.png" if bad else kind["tex"])
	var ts := s.texture.get_size()
	var f := (68.0 if bad else FIT) / maxf(ts.y, ts.x * 0.92)
	s.scale = Vector2(f, f)
	s.position = Vector2(0, 0 if bad else -12)
	Pixel.setup(s)
	_body.add_child(s)
	if not bad:
		_code = Barcode.new()
		_code.setup(Vector2(38, 17), hash(kind["id"]) + int(home.x * 7.0))
		_body.add_child(_code)
		if pair >= 0:
			var tag := Label.new()
			tag.text = "1+1"
			tag.add_theme_font_size_override("font_size", 13)
			tag.add_theme_color_override("font_color", Color(0.16, 0.07, 0.2))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 0.83, 0.3)
			sb.set_corner_radius_all(4)
			sb.content_margin_left = 5
			sb.content_margin_right = 5
			tag.add_theme_stylebox_override("normal", sb)
			tag.position = Vector2(8, -58)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_body.add_child(tag)
	_update(0.0)


static var _glow_tex: GradientTexture2D


## Soft round light, shared by every glow in the game.
static func glow_texture() -> GradientTexture2D:
	if _glow_tex == null:
		_glow_tex = GradientTexture2D.new()
		_glow_tex.width = 128
		_glow_tex.height = 128
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_glow_tex.gradient = g
	return _glow_tex


func landed() -> bool:
	return age >= LAND * 0.8


func advance(delta: float, area: Rect2) -> void:
	age += delta
	_pop = maxf(0.0, _pop - delta * 5.0)
	if vel != Vector2.ZERO and landed() and not done:
		home += vel * delta
		_turn += vel.x * delta * 0.03
		if home.x < area.position.x or home.x > area.end.x:
			vel.x = -vel.x
			home.x = clampf(home.x, area.position.x, area.end.x)
		if home.y < area.position.y or home.y > area.end.y:
			vel.y = -vel.y
			home.y = clampf(home.y, area.position.y, area.end.y)
	_update(delta)


func _update(_delta: float) -> void:
	visible = age >= 0.0
	var u := clampf(age / LAND, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 3.0)
	position = _from.lerp(home, e) + Vector2(0, -36.0 * sin(u * PI))
	_body.rotation = lerpf(_spin, sin(_turn) * 0.32, e)
	_body.scale = Vector2.ONE * (1.0 + _pop * 0.24)
	if ghost and not done:
		_body.modulate.a = 0.52 + 0.42 * sin(age * 2.4 + _phase)


func scan(stroke_id: int) -> void:
	done = true
	stroke = stroke_id
	_pop = 1.0
	_body.modulate.a = 1.0
	_glow.modulate.a = 0.75
	_code.set_scanned()


## Hop into the bag after payment.
func fly_to(target: Vector2, delay: float) -> void:
	var start := position
	var tw: Tween = create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float):
		position = start.lerp(target, v) + Vector2(0, -70.0 * sin(v * PI))
		scale = Vector2.ONE * (1.0 - v * 0.65), 0.0, 1.0, 0.26)
	tw.tween_callback(queue_free)
