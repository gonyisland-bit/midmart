extends Node2D
## The scanner at the bottom of the screen and the laser under your finger. Touch and hold = laser
## on. It only draws and reports the stroke; the owner decides what was scanned.

signal pressed(at: Vector2)
signal swept(from: Vector2, to: Vector2)
signal lifted

const Product := preload("res://scenes/game/product.gd")
const TRAIL := 0.22
const COLORS := {
	"red": [Color(1, 0.18, 0.3), Color(1, 0.35, 0.8), Color(1, 0.85, 0.35)],
	"mint": [Color(0.2, 1, 0.75), Color(0.3, 0.85, 1), Color(0.95, 1, 0.5)],
	"violet": [Color(0.65, 0.35, 1), Color(1, 0.4, 0.9), Color(1, 0.8, 0.5)],
	"rainbow": [],
}

var world: Node3D
var enabled: bool = false
var down: bool = false        # finger on the screen
var cut: bool = false         # this stroke is over until the finger lifts
var at := Vector2(180, 560)
var chain: int = 0            # set by the owner: the beam gets hotter
var style: String = "red"
var bottom: float = 640.0

var _finger := -1
var _marks := PackedVector2Array()
var _path := PackedVector2Array()
var _finish := 0.0
var _trail: Array = []        # [pos, time]
var _t: float = 0.0
var _gun := Vector2(180, 900)
var _gun_down: float = 200.0
var _aim: float = 0.0
var _kick: float = 0.0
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


func live() -> bool:
	return enabled and down and not cut


func color() -> Color:
	if style == "rainbow":
		return Color.from_hsv(fmod(_t * 0.7 + chain * 0.09, 1.0), 0.65, 1.0)
	var c: Array = COLORS[style]
	return c[2] if chain >= 5 else (c[1] if chain >= 3 else c[0])


## Recoil on every beep.
func kick() -> void:
	_kick = 1.0


## Keep the actual stroke, including detours around phones, until the result lands.
func mark_scan(point: Vector2, contact: Vector2) -> void:
	if _marks.is_empty():
		_path = PackedVector2Array([contact])
		if contact != at:
			_path.append(at)
	_marks.append(point)


func finish_line(won: bool) -> void:
	cut = true
	_trail.clear()
	_finish = 0.4 if won else 0.0
	if not won:
		_marks.clear()
		_path.clear()


func _process(delta: float) -> void:
	if _finish > 0.0:
		_finish = maxf(0.0, _finish - delta)
		if _finish == 0.0:
			_marks.clear()
			_path.clear()
	_t += delta
	while not _trail.is_empty() and _t - float(_trail[0][1]) > TRAIL:
		_trail.pop_front()
	_kick = maxf(0.0, _kick - delta * 9.0)
	_gun_down = lerpf(_gun_down, 0.0 if enabled else 200.0, 1.0 - exp(-12.0 * delta))
	var tx := 180.0 + (at.x - 180.0) * (0.5 if live() else 0.0)
	_gun = Vector2(lerpf(_gun.x, tx, 1.0 - exp(-16.0 * delta)), bottom - 86.0 + _gun_down + _kick * 9.0)
	_aim = lerpf(_aim, clampf((at.x - _gun.x) / 260.0, -0.6, 0.6) if live() else 0.0, 1.0 - exp(-16.0 * delta))
	world.gun.position = world.in_front(_gun, 4.0)
	world.gun.rotation = Vector3(deg_to_rad(world.PITCH) - 0.25, 0, -_aim)
	world.laser_at = at if live() else Vector2(180, 700)
	_dot.visible = live()
	_dot.position = at
	var c := color()
	_dot.modulate = Color(c, 0.8)
	_dot.scale = Vector2.ONE * (0.6 + 0.07 * mini(chain, 8) + 0.05 * sin(_t * 30.0))
	queue_redraw()


func _draw() -> void:
	var c := color()
	if not _marks.is_empty():
		var won := _finish > 0.0
		var ink := Color(1, 0.68, 0.06) if won else c
		var strength := minf(1.0, _finish * 4.0) if won else 0.64
		if _path.size() > 1:
			draw_polyline(_path, Color(ink, 0.38 * strength), 8.0, true)
			draw_polyline(_path, Color(ink if won else ink.lightened(0.65), strength), 2.4, true)
		for mark in _marks:
			draw_circle(mark, 8.0 if won else 5.5, Color(ink, strength), true, -1, true)
			draw_circle(mark, 3.0, Color(1, 1, 1, strength))
	for i in range(1, _trail.size()):
		var v := 1.0 - (_t - float(_trail[i][1])) / TRAIL
		draw_line(_trail[i - 1][0], _trail[i][0], Color(c, 0.4 * v), 20.0 * v)
		draw_line(_trail[i - 1][0], _trail[i][0], Color(1, 0.95, 0.95, v), 5.0 * v)
	if live():
		var m := _gun + Vector2(0, -34).rotated(_aim)
		draw_colored_polygon(PackedVector2Array([m + Vector2(-16, 0), m + Vector2(16, 0), at + Vector2(26, 0), at + Vector2(-26, 0)]), Color(c, 0.13))
		draw_line(at + Vector2(-27, 0), at + Vector2(27, 0), Color(c, 0.75), 8.0)
		draw_line(at + Vector2(-27, 0), at + Vector2(27, 0), Color(1, 1, 1, 0.95), 3.0)


func press(w: Vector2) -> void:
	if not enabled or down or _finish > 0.0:
		return
	_marks.clear()
	_path.clear()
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
		if not _marks.is_empty() and _path[-1].distance_squared_to(w) >= 16.0:
			if _path.size() >= 256:
				_path.remove_at(0)
			_path.append(w)
		_trail.append([w, _t])
		swept.emit(from, w)


func release() -> void:
	if not down:
		return
	down = false
	if _finish <= 0.0:
		_marks.clear()
		_path.clear()
	lifted.emit()


func cancel() -> void:
	_finger = -1
	down = false
	finish_line(false)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var xf := get_canvas_transform().affine_inverse()
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and not down and _finish <= 0.0:
			_finger = event.index
			press(xf * event.position)
		elif not event.pressed and event.index == _finger:
			_finger = -1
			if not event.canceled and xf * event.position != at:
				move(xf * event.position)
			release()
	elif event is InputEventScreenDrag and event.index == _finger:
		move(xf * event.position)
	elif _finger == -1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(xf * event.position)
		else:
			if xf * event.position != at:
				move(xf * event.position)
			release()
	elif _finger == -1 and event is InputEventMouseMotion and down:
		move(xf * event.position)
