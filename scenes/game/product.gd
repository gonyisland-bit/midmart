extends Node2D
## One thing on the counter: a product with a barcode, or something that is not for sale (the
## customer's phone). The game sees a point on the screen (= the barcode); the toy you see is a
## 3D model standing at that point.

signal put(p: Node2D)        # the end of a tour: now it really lies there

const Goods := preload("res://scenes/world/goods.gd")
const Kit := preload("res://scenes/world/kit.gd")
const LAND := 0.38          # seconds from the customer's hands to the counter
const LEAN := -0.62

var world: Node3D
var kind: Dictionary        # entry of ITEMS; empty for a phone
var bad: bool = false       # not for sale
var twin: bool = false      # 1+1 deal: two for one, scan it twice
var second: bool = false    # the half that is left after the first beep
var sale: bool = false      # half-price sticker: a reason to start here
var shy: bool = false       # shaken cola: hops away the first time the laser finds it
var done: bool = false
var inside: bool = false    # the laser is on it right now (must leave before it counts again)
var home: Vector2
var vel: Vector2 = Vector2.ZERO
var ghost: bool = false
var small: float = 1.0
var hop: float = 1.0        # how high it flies in
var age: float = 0.0
var air: bool = false       # thrown: can be scanned while it flies

var _from: Vector2
var _turn: float
var _spin: float
var _phase: float
var _model: MeshInstance3D
var _code: MeshInstance3D
var _pupils: Array = []
var _shadow: MeshInstance3D
var _bag_t: float = -1.0
var _at0: Vector3
var _size0: float
var _code_id: int

var _tour: Array = []       # what the hand (or the throw) still does with it: [seconds, to, height, arc]
var _leg_t: float = 0.0
var _ground: Vector2        # the point on the counter it hangs over
var _height: float = 0.0
var _leg_from := Vector3.ZERO

static var _shadow_mesh: PlaneMesh


func setup(k: Dictionary, from: Vector2, to: Vector2, delay: float, turn: float, spin: float, phase: float) -> void:
	kind = k
	bad = k.is_empty()
	shy = k.has("shy")
	home = to
	_from = from
	_turn = turn
	_spin = spin
	_phase = phase
	age = -delay


func _ready() -> void:
	var id: String = "phone" if bad else kind["id"]
	_model = MeshInstance3D.new()
	_model.mesh = Goods.mesh(id)
	_model.material_override = Kit.material()
	_model.rotation_order = EULER_ORDER_XYZ
	world.add_child(_model)
	var f: Array = Goods.face_at[id]
	for s in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = Goods.pupils()
		p.material_override = Kit.material()
		p.position = Vector3(f[2] * s, f[1], f[0] + 0.02)
		_model.add_child(p)
		_pupils.append(p)
	if not bad:
		_code_id = absi(hash(kind["id"])) + int(home.x)
		_code = MeshInstance3D.new()
		_code.mesh = Goods.sticker(_code_id, false)
		_code.material_override = Kit.material()
		_code.position.z = f[0] + 0.025
		_model.add_child(_code)
	if twin:
		var other := MeshInstance3D.new()
		other.mesh = _model.mesh
		other.material_override = Kit.material()
		other.position = Vector3(0.62, 0.06, -0.22)
		other.rotation.z = -0.14
		_model.add_child(other)
	if twin or second or sale:
		var tag := Label3D.new()
		tag.text = "반값" if sale else ("1+1" if twin else "+1")
		tag.font_size = 72
		tag.outline_size = 34
		tag.modulate = Color.WHITE if sale else Color(0.16, 0.07, 0.2)
		tag.outline_modulate = Color(0.95, 0.15, 0.3) if sale else Color(1, 0.85, 0.25)
		tag.pixel_size = 0.0045
		tag.position = Vector3(0.38, 0.66, 0.35)
		tag.no_depth_test = true
		_model.add_child(tag)
	if _shadow_mesh == null:
		_shadow_mesh = PlaneMesh.new()
	_shadow = MeshInstance3D.new()
	_shadow.mesh = _shadow_mesh
	_shadow.material_override = Kit.shade()
	world.add_child(_shadow)
	_update()


func _exit_tree() -> void:
	_model.queue_free()
	_shadow.queue_free()


static var _glow_tex: GradientTexture2D


## Soft round light, shared by the laser dot and the shadows.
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


## Can the laser read it?
func landed() -> bool:
	return air and age > 0.12 if touring() else age >= LAND * 0.8


func touring() -> bool:
	return not _tour.is_empty()


## A path of its own, always upright: held over the counter and taken back, or thrown.
func tour(legs: Array, start: Vector2, height: float, catch := false) -> void:
	_tour = legs
	_leg_t = 0.0
	_ground = start
	_height = height
	_leg_from = Vector3(start.x, start.y, height)
	air = catch
	inside = false
	if is_inside_tree():
		_update()


func _travel(delta: float) -> void:
	_leg_t += delta
	var leg: Array = _tour[0]
	var u := clampf(_leg_t / float(leg[0]), 0.0, 1.0)
	var e := u if air else smoothstep(0.0, 1.0, u)
	_ground = Vector2(_leg_from.x, _leg_from.y).lerp(leg[1], e)
	_height = lerpf(_leg_from.z, float(leg[2]), e) + float(leg[3]) * 4.0 * u * (1.0 - u)
	if u < 1.0:
		return
	_leg_t = 0.0
	_leg_from = Vector3(leg[1].x, leg[1].y, float(leg[2]))
	_tour.pop_front()
	if _tour.is_empty():   # it stays
		home = leg[1]
		_from = home
		_spin = 0.0
		age = LAND
		air = false
		put.emit(self)


func advance(delta: float, area: Rect2) -> void:
	age += delta
	if touring() and age >= 0.0:
		_travel(delta)
	if vel != Vector2.ZERO and landed() and not done:
		home += vel * delta
		_turn += vel.x * delta * 0.035
		if home.x < area.position.x or home.x > area.end.x:
			vel.x = -vel.x
			home.x = clampf(home.x, area.position.x, area.end.x)
		if home.y < area.position.y or home.y > area.end.y:
			vel.y = -vel.y
			home.y = clampf(home.y, area.position.y, area.end.y)
	_update()


## Pop up where it lies and come down again.
func bounce() -> void:
	_from = home
	_spin = sin(_turn) * 0.2
	hop = 0.5
	age = 0.0
	inside = false


## Jump to another spot (the customer banged on the counter).
func leap(to: Vector2) -> void:
	_from = position
	home = to
	inside = false
	_tour = []
	air = false
	_spin = sin(_turn) * 0.2
	age = 0.0


func _update() -> void:
	var shown := age >= 0.0
	_model.visible = shown
	_shadow.visible = shown
	if not shown:
		return
	var u := clampf(age / LAND, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 2.0)
	position = _from.lerp(home, e)
	var lift := 1.5 * hop * sin(u * PI)
	if ghost:
		lift += 0.12 + 0.1 * sin(age * 2.4 + _phase)
	if touring():
		lift = _height + (0.12 if ghost else 0.0)
		e = 1.0
	var ground: Vector3 = world.at(_ground if touring() else position)
	var depth: float = (ground - world.EYE).length()
	var size := 0.72 * small * pow(depth / 9.3, 0.8)
	var squash := 1.0 + 0.3 * sin(clampf((age - LAND) / 0.22, 0.0, 1.0) * PI) if age < LAND + 0.22 and not touring() else 1.0
	var groove: float = world.party * 0.16 * sin(world.beat * PI + _phase)
	_model.position = ground + Vector3(0, lift, 0)
	if touring():   # the barcode is where you see it
		position = world.screen(_model.position)
	var fizz := 0.09 * sin(age * 45.0) if shy else 0.0
	_model.rotation = Vector3(LEAN, 0, fizz - lerpf(_spin, sin(_turn) * 0.24 + groove, e))
	_model.scale = Vector3(size * squash, size * (2.0 - squash), size * squash)
	_shadow.position = ground + Vector3(0, 0.04 - size * 0.42, size * 0.2)   # right under its foot
	_shadow.scale = Vector3(size, 1.0, size * 0.72) * (0.74 - 0.3 * minf(lift, 1.0))
	var look := (world.laser_at as Vector2) - position
	look = look.limit_length(60.0) / 60.0
	for i in 2:
		var f: Array = Goods.face_at["phone" if bad else kind["id"]]
		_pupils[i].position = Vector3(f[2] * (i * 2 - 1) + look.x * 0.045, f[1] - look.y * 0.045, f[0] + 0.02)


## Beep! It hops up and drops into the paper bag.
func scan() -> void:
	done = true
	vel = Vector2.ZERO
	_at0 = _model.position
	_size0 = _model.scale.z
	_bag_t = 0.0
	_shadow.visible = false
	if _code:
		_code.mesh = Goods.sticker(_code_id, true)
	for p in _pupils:
		p.scale = Vector3(1.5, 1.5, 1.0)


func _process(delta: float) -> void:
	if _bag_t < 0.0:
		return
	_bag_t += delta
	var up := clampf(_bag_t / 0.14, 0.0, 1.0)
	var go := clampf((_bag_t - 0.14) / 0.3, 0.0, 1.0)
	var top := _at0 + Vector3(0, 0.6, 0.1)
	var over := clampf(go / 0.7, 0.0, 1.0)   # first above the opening, then straight down
	var down := clampf((go - 0.7) / 0.3, 0.0, 1.0)
	if go <= 0.0:
		_model.position = _at0.lerp(top, 1.0 - pow(1.0 - up, 2.0))
	else:
		_model.position = top.lerp(world.bag_mouth(), smoothstep(0.0, 1.0, over)).lerp(world.bag_floor(), down * down) + Vector3(0, 0.35 * sin(over * PI), 0)
	_model.rotation = Vector3(LEAN * (1.0 - over), 0, _model.rotation.z)
	var s := _size0 * (1.0 + 0.2 * sin(up * PI * 0.8)) * lerpf(1.0, 0.36 / _size0, go)
	_model.scale = Vector3.ONE * s
	if go >= 1.0:
		world.packed()
		queue_free()
