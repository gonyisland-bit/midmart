extends Node2D
## The hand scanner. Press and hold the screen: the gun comes up and a red scan line sits above
## your thumb. Let go to fire. The owner decides what was hit (fired signal) and calls flash().

signal fired(aim: Vector2)

const Pixel := preload("res://scenes/pixel.gd")
const AIM_OFFSET := Vector2(0, -150)
const MUZZLE := 198.0

var enabled: bool = false
var aiming: bool = false
var aim: Vector2 = Vector2(180, 330)
var line_half: float = 38.0
var ready_color: bool = false     # the owner sets this: line is on a readable barcode
var bottom: float = 640.0
var fever: bool = false            # combo FEVER: the idle line glows neon pink
var tap_only: bool = false         # slide mode: no aiming, the gun only fires its beam at scans

var _gun: Sprite2D
var _beam: Node2D
var _gun_x: float = 180.0
var _recoil: float = 0.0
var _flash: float = 0.0
var _flash_color: Color = Color.RED


func _ready() -> void:
	_beam = Node2D.new()
	_beam.draw.connect(_draw_beam)
	add_child(_beam)
	_gun = Sprite2D.new()
	_gun.texture = load("res://assets/gen/scanner_gun.png")
	_gun.offset = Vector2(0, -210)   # origin at the sleeve, muzzle at the top
	_gun.scale = Vector2(0.5, 0.5)
	Pixel.setup(_gun)
	add_child(_gun)


func _process(delta: float) -> void:
	var target_x := aim.x if aiming or (tap_only and _flash > 0.3) else 180.0
	_gun_x = lerpf(_gun_x, target_x, 1.0 - exp(-14.0 * delta))
	_recoil = lerpf(_recoil, 0.0, 1.0 - exp(-16.0 * delta))
	var down := 0.0 if aiming else 46.0
	if not enabled:
		down = 260.0
	_gun.position = _gun.position.lerp(Vector2(_gun_x, bottom + 34.0 + down + _recoil), 1.0 - exp(-18.0 * delta))
	var muzzle := _gun.position + Vector2(0, -MUZZLE)
	var rot := clampf((aim - muzzle).angle() + PI * 0.5, -0.6, 0.6) * 0.6 if aiming or (tap_only and _flash > 0.3) else 0.0
	_gun.rotation = lerp_angle(_gun.rotation, rot, 1.0 - exp(-12.0 * delta))
	_flash = maxf(0.0, _flash - delta * 4.0)
	_beam.queue_redraw()


func _draw_beam() -> void:
	if not aiming and _flash <= 0.0:
		return
	var muzzle := _gun.position + Vector2(0, -MUZZLE).rotated(_gun.rotation)
	var col := _flash_color
	var a := _flash
	if aiming:
		if ready_color:
			col = Color(1, 0.9, 0.35) if fever else Color(1, 0.75, 0.2)
		else:
			col = Color(1, 0.3, 0.85) if fever else Color(1, 0.15, 0.2)
		a = 1.0
	var l := aim + Vector2(-line_half, 0)
	var r := aim + Vector2(line_half, 0)
	_beam.draw_colored_polygon(PackedVector2Array([muzzle + Vector2(-6, 0), muzzle + Vector2(6, 0), r, l]), Color(col.r, col.g, col.b, 0.12 * a))
	_beam.draw_line(l, r, Color(col.r, col.g, col.b, 0.35 * a), 7.0)
	_beam.draw_line(l, r, Color(1, 1, 1, 0.9 * a).lerp(col, 0.4), 2.0)


func flash(c: Color, kick := false) -> void:
	_flash_color = c
	_flash = 1.0
	if kick:
		_recoil = 22.0


func press(w: Vector2) -> void:
	if not enabled or w.y < 60.0:
		return
	aiming = true
	move(w)


func move(w: Vector2) -> void:
	aim = w + AIM_OFFSET
	aim.x = clampf(aim.x, 20, 340)
	aim.y = clampf(aim.y, 120, 520)


func release() -> void:
	if not aiming:
		return
	aiming = false
	ready_color = false
	if enabled:
		fired.emit(aim)


func cancel() -> void:
	aiming = false
	ready_color = false


func _unhandled_input(event: InputEvent) -> void:
	if tap_only:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var w: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if event.pressed:
			press(w)
		else:
			release()
	elif event is InputEventMouseMotion and aiming:
		move(get_canvas_transform().affine_inverse() * event.position)
