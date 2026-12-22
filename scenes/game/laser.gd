extends Node2D
## The scanner at the bottom of the screen and the laser under your finger. Touch and hold = laser
## on. It only draws and reports the stroke; the owner decides what was scanned.

signal pressed(at: Vector2)
signal swept(from: Vector2, to: Vector2)
signal lifted

const Product := preload("res://scenes/game/product.gd")
const Pixel := preload("res://scenes/pixel.gd")
const TRAIL := 0.22
const COLORS := {
	"red": [Color(1, 0.18, 0.3), Color(1, 0.35, 0.8), Color(1, 0.85, 0.35)],
	"mint": [Color(0.2, 1, 0.75), Color(0.3, 0.85, 1), Color(0.95, 1, 0.5)],
	"violet": [Color(0.65, 0.35, 1), Color(1, 0.4, 0.9), Color(1, 0.8, 0.5)],
	"rainbow": [],
}

var enabled: bool = false
var down: bool = false        # finger on the screen
var cut: bool = false         # this stroke is over until the finger lifts
var at := Vector2(180, 560)
var chain: int = 0            # set by the owner: the beam gets hotter
var style: String = "red"
var bottom: float = 640.0

var _trail: Array = []        # [pos, time]
var _t: float = 0.0
var _gun: Sprite2D
var _gun_down: float = 200.0
var _dot: Sprite2D


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	_dot = Sprite2D.new()
	_dot.texture = Product.glow_texture()
	_dot.material = add
	_dot.visible = false
	add_child(_dot)
	_gun = Sprite2D.new()
	_gun.texture = load("res://assets/gen/scanner.png")
	_gun.scale = Vector2(0.5, 0.5)
	_gun.offset = Vector2(0, -_gun.texture.get_height() * 0.5)
	Pixel.setup(_gun)
	add_child(_gun)


func live() -> bool:
	return enabled and down and not cut


func color() -> Color:
	if style == "rainbow":
		return Color.from_hsv(fmod(_t * 0.7 + chain * 0.09, 1.0), 0.65, 1.0)
	var c: Array = COLORS[style]
	return c[2] if chain >= 5 else (c[1] if chain >= 3 else c[0])


func _process(delta: float) -> void:
	_t += delta
	while not _trail.is_empty() and _t - float(_trail[0][1]) > TRAIL:
		_trail.pop_front()
	_gun_down = lerpf(_gun_down, 0.0 if enabled else 200.0, 1.0 - exp(-12.0 * delta))
	var tx := 180.0 + (at.x - 180.0) * (0.35 if live() else 0.0)
	_gun.position = Vector2(lerpf(_gun.position.x, tx, 1.0 - exp(-16.0 * delta)), bottom + 26.0 + _gun_down)
	var aim := clampf((at.x - _gun.position.x) / 420.0, -0.5, 0.5) if live() else 0.0
	_gun.rotation = lerp_angle(_gun.rotation, aim, 1.0 - exp(-16.0 * delta))
	_dot.visible = live()
	_dot.position = at
	var c := color()
	_dot.modulate = Color(c, 0.8)
	_dot.scale = Vector2.ONE * (0.55 + 0.07 * chain + 0.05 * sin(_t * 30.0))
	queue_redraw()


func _draw() -> void:
	var c := color()
	for i in range(1, _trail.size()):
		var v := 1.0 - (_t - float(_trail[i][1])) / TRAIL
		draw_line(_trail[i - 1][0], _trail[i][0], Color(c, 0.4 * v), 18.0 * v)
		draw_line(_trail[i - 1][0], _trail[i][0], Color(1, 0.95, 0.95, v), 4.0 * v)
	if live():
		var m := _gun.position + Vector2(0, -_gun.texture.get_height() * 0.5 + 10.0).rotated(_gun.rotation)
		draw_colored_polygon(PackedVector2Array([m + Vector2(-9, 0), m + Vector2(9, 0), at + Vector2(24, 0), at + Vector2(-24, 0)]), Color(c, 0.2))
		draw_line(at + Vector2(-25, 0), at + Vector2(25, 0), Color(c, 0.7), 7.0)
		draw_line(at + Vector2(-25, 0), at + Vector2(25, 0), Color(1, 1, 1, 0.95), 2.5)


func press(w: Vector2) -> void:
	if not enabled:
		return
	down = true
	cut = false
	at = w
	_trail = [[w, _t]]
	pressed.emit(w)
	swept.emit(w, w)


func move(w: Vector2) -> void:
	if not down:
		return
	var from := at
	at = w
	if not cut:
		_trail.append([w, _t])
		swept.emit(from, w)


func release() -> void:
	if not down:
		return
	down = false
	lifted.emit()


func cancel() -> void:
	down = false
	cut = true
	_trail.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var w: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if event.pressed:
			press(w)
		else:
			release()
	elif event is InputEventMouseMotion and down:
		move(get_canvas_transform().affine_inverse() * event.position)
