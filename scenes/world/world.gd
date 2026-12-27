extends Node3D
## The 3D shop behind the 2D game: store, counter, customer, back dancers, party lights. The game
## keeps thinking in 360x640 screen points; at() turns such a point into a place on the counter.

const Kit := preload("res://scenes/world/kit.gd")
const Goods := preload("res://scenes/world/goods.gd")
const Person := preload("res://scenes/world/person.gd")
const Cat := preload("res://scenes/world/cat.gd")
const HALF := 0.364            # tan of half the view angle over 640 points
const EYE := Vector3(0, 5.4, 8.2)
const PITCH := -32.0
const SPOT := Vector3(0, -1.0, -1.9)
const FLOOR_Y := -1.5
## The look of a week: light on the shop, counter colour, what drifts through the air.
const THEMES := [
	{"wash": Color(1, 1, 1), "counter": Color(0.34, 0.3, 0.68), "air": ""},
	{"wash": Color(0.62, 1.0, 1.08), "counter": Color(0.16, 0.35, 0.58), "air": "rain"},
	{"wash": Color(1.5, 0.95, 1.0), "counter": Color(0.6, 0.32, 0.52), "air": "petals"},
	{"wash": Color(0.8, 1.4, 1.15), "counter": Color(0.12, 0.44, 0.5), "air": "bubbles"},
	{"wash": Color(1.0, 1.3, 1.3), "counter": Color(0.34, 0.45, 0.74), "air": "snow"},
	{"wash": Color(1.6, 0.9, 0.55), "counter": Color(0.52, 0.28, 0.24), "air": "leaves"},
]
const BAG_AT := Vector2(303, 327)     # the paper bag stands here; scanned things drop in
const HAND_AT := Vector2(222, 342)    # ... and is pushed over to the customer
const CAT_AT := Vector2(40, 338)

var cam: Camera3D
var customer: Person
var dancers := []
var friends := []             # the other two of the football team
var friends_on := false
var bag: MeshInstance3D
var basket: MeshInstance3D
var cat: Cat
var gun: MeshInstance3D
var beat := 0.0
const WIDEST := 860.0
var _slow := 0.016            # seconds per frame, smoothed
var _calm := 0.0               # time since the picture last changed size
var _detail := 1.0
var _before := 0.0             # seconds per frame before the last try
var _settled := false
var party := 0.0              # what you see now, eased towards party_to
var party_to := 0.0
var crowd := 0.0              # 0..1 dancers peek in when you are on a roll
var laser_at := Vector2(180, 700)
var _ball: MeshInstance3D
var _beams := []
var _glow: MeshInstance3D
var _basket_kick := 0.0
var _bag_kick := 0.0
var _bag_size := 0.0          # eased towards _bag_size_to
var _bag_size_to := 0.0
var _bag_to := Vector3.ZERO   # where it slides
var _carried := false         # the bag is in the customer's hand
var _shake := Vector2.ZERO
var _shop_mat: ShaderMaterial
var _rim_mat: ShaderMaterial
var _shades := []             # [soft shadow, thing it belongs to, size]
var _floor_mat: ShaderMaterial
var _counter_mat: ShaderMaterial
var _air: CPUParticles3D


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.028, 0.085)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.position = EYE
	cam.rotation_degrees.x = PITCH
	cam.near = 0.5
	cam.far = 40.0
	add_child(cam)
	cam.make_current()
	_build_store()
	_build_party()
	customer = Person.new()
	customer.position = SPOT
	customer.visible = false
	add_child(customer)
	for i in 2:
		var f := Person.new()
		f.dress(12)
		f.visible = false
		add_child(f)
		friends.append(f)
	for i in 5:
		var d := Person.new()
		d.as_shadow()
		d.dress([6, 2, 1, 7, 3][i])
		d.style = [0, 1, 4, 5, 3][i]
		d.scale = Vector3.ONE * 0.62
		d.visible = false
		add_child(d)
		dancers.append(d)
	bag = _model(Goods.bag(), _bag_base(BAG_AT), Vector3.ZERO)
	bag.visible = false
	cat = Cat.new()
	cat.position = at(CAT_AT)
	cat.scale = Vector3.ONE * 0.66
	cat.visible = false   # only on nights when it has work to do
	add_child(cat)
	basket = _model(Goods.basket(), at(Vector2(136, 338)), Vector3(0.1, 0.25, 0))
	basket.visible = false
	for q in [[bag, 0.62], [basket, 0.95], [cat, 0.75]]:
		var sh := MeshInstance3D.new()
		sh.mesh = PlaneMesh.new()
		sh.material_override = Kit.shade()
		add_child(sh)
		_shades.append([sh, q[0], q[1]])
	gun = _model(Goods.scanner("scanner"), Vector3.ZERO, Vector3.ZERO)
	gun.scale = Vector3.ONE * 0.3
	var hand := MeshInstance3D.new()
	hand.mesh = Goods.glove()
	hand.material_override = Kit.material()
	gun.add_child(hand)


## Swap the thing you scan with.
func hold(skin: String) -> void:
	gun.mesh = Goods.scanner(skin)


func _model(m: Mesh, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Kit.material()
	mi.position = pos
	mi.rotation = rot
	add_child(mi)
	return mi


# ---------------------------------------------------------------- screen <-> shop

func _ray(p: Vector2) -> Vector3:
	var k := HALF / 320.0
	return Basis.from_euler(Vector3(deg_to_rad(PITCH), 0, 0)) * Vector3((p.x - 180.0) * k, -(p.y - 320.0) * k, -1.0)


## The place on the counter under a game point, lifted by h.
func at(p: Vector2, h := 0.0) -> Vector3:
	var d := _ray(p)
	var pos := EYE + d * ((EYE.y - 0.45) / -d.y)
	return pos + Vector3(0, h, 0) - Vector3(0, 0.45, 0) if h < 0.0 else pos + Vector3(0, h, 0)


## A place at a fixed distance in front of the camera (the scanner in your hand).
func in_front(p: Vector2, dist: float) -> Vector3:
	return EYE + _ray(p) * dist


func screen(p: Vector3) -> Vector2:
	var q := cam.global_transform.affine_inverse() * p
	return Vector2(180, 320) + Vector2(q.x, -q.y) / -q.z * 320.0 / HALF


func face_point() -> Vector2:
	return screen(customer.global_position + Vector3(0, 2.5, 0.5) * customer.scale.y)


func shake(px: Vector2) -> void:
	_shake = px


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	cam.fov = rad_to_deg(2.0 * atan(HALF * vp.y / 640.0))   # taller phones see more, same scale
	cam.h_offset = _shake.x * 0.0115
	cam.v_offset = -_shake.y * 0.0115
	_keep_light(delta)
	party = move_toward(party, party_to, delta * 3.0)
	RenderingServer.global_shader_parameter_set("party", party)
	RenderingServer.global_shader_parameter_set("beat", beat)
	customer.beat = beat
	var eye := face_point()
	customer.look_at_x = clampf((laser_at.x - eye.x) / 160.0, -1.0, 1.0)
	customer.look_at_y = clampf((eye.y - laser_at.y) / 200.0, -1.0, 1.0)
	for i in 2:   # they do whatever the captain does, half a beat late
		var f: Person = friends[i]
		f.visible = friends_on and customer.visible
		f.position = customer.position + Vector3(1.5 * (i * 2 - 1), 0.12 * absf(sin((beat + i) * PI * 0.5)), -0.85)
		f.scale = Vector3.ONE * 0.86
		f.pose = customer.pose
		f.style = customer.style   # one dance, together
		f.beat = beat + 0.5 * i
		f.energy = 1.0
		f.mood(customer._mood)
		f.anger(customer._red)
	var show := maxf(party, crowd)
	for i in dancers.size():
		var d: Person = dancers[i]
		d.visible = show > 0.02
		d.pose = "dance" if party > 0.3 or crowd > 0.75 else "idle"
		d.energy = 1.0
		if party > 0.3 and party_to > 0.5:   # everybody does the guest's dance
			d.style = customer.style
		d.beat = beat
		var x: float = [-1.75, 1.75, -2.75, 2.75, 0.0][i]
		d.position = Vector3(x * (2.6 - 1.6 * smoothstep(0.0, 0.6, show)), FLOOR_Y, -4.3 - (i / 2) * 0.55)
		if i == 4:
			d.visible = false   # hidden behind the customer anyway
	_ball.position.y = lerpf(6.0, 3.05, smoothstep(0.0, 1.0, party))
	_ball.rotation.y += delta * 1.5
	for i in _beams.size():
		_beams[i].rotation.z = 0.5 * sin(beat * PI * 0.5 + i * 1.7) + (i - 1.5) * 0.2
	_basket_kick = maxf(0.0, _basket_kick - delta * 5.0)
	basket.rotation.z = sin(_basket_kick * 14.0) * 0.35 * _basket_kick
	basket.scale = Vector3.ONE * (0.62 + 0.14 * _basket_kick)
	for q in _shades:
		var on: Node3D = q[1]
		q[0].visible = on.visible and not (on == bag and _carried)
		q[0].position = Vector3(on.position.x, 0.034, on.position.z + 0.06)
		q[0].scale = Vector3.ONE * float(q[2]) * (_bag_size if on == bag else 1.0)
	cat.beat = beat
	cat.party = party
	var c2 := screen(cat.global_position + Vector3(0, 0.45, 0))
	if laser_at.y < 660.0:
		cat.awake = maxf(cat.awake, 2.5)
	cat.look_at_p = ((laser_at - c2) / 160.0).limit_length(1.0) * Vector2(1, -1) if laser_at.y < 660.0 else Vector2.ZERO
	_bag_kick = maxf(0.0, _bag_kick - delta * 6.0)
	var ease := 1.0 - exp(-16.0 * delta)
	_bag_size = lerpf(_bag_size, _bag_size_to, ease)
	if _carried:   # dangling from their hand
		_bag_to = customer.global_position + Vector3(1.0 * customer.scale.x, 1.28, 1.05)
	bag.position = _bag_to if _carried and bag.position.distance_to(_bag_to) < 0.4 else bag.position.lerp(_bag_to, ease)
	bag.rotation.z = 0.12 * sin(beat * PI * 2.0) if _carried else 0.0
	bag.scale = Vector3(1.0 + 0.025 * _bag_kick, 1.0 - 0.04 * _bag_kick, 1.0 + 0.025 * _bag_kick) * maxf(_bag_size, 0.01)


## Sharp phones have far more pixels than these soft shapes need: the 3D picture is drawn at most
## WIDEST pixels wide (text and buttons stay sharp). Where frames come late it tries smaller ones, and
## goes back if that does not help (a phone saving power shows 30 frames whatever we draw).
func _keep_light(delta: float) -> void:
	if delta < 0.12:   # longer gaps: the page was in the background
		_slow = lerpf(_slow, delta, 0.02)
		_calm += delta
	if _calm > 4.0 and not _settled:
		_calm = 0.0
		if _before > 0.0 and _slow > _before * 0.88:   # no gain
			_detail += 0.2
			_settled = true
		elif _slow > 1.0 / 45.0 and _detail > 0.65:
			_before = _slow
			_detail -= 0.2
		else:
			_before = 0.0
	var win := get_window()
	var want := clampf(WIDEST * _detail / maxf(float(win.size.x), 1.0), 0.3, 1.0)
	if absf(want - win.scaling_3d_scale) > 0.01:
		win.scaling_3d_scale = want


func kick_basket() -> void:
	_basket_kick = 1.0


# ---------------------------------------------------------------- the paper bag

## Product origins sit at the barcode. The bag mesh starts at its bottom seam.
func _bag_base(point: Vector2) -> Vector3:
	var ray := _ray(point)
	return EYE + ray * ((0.035 - EYE.y) / ray.y)


## A fresh empty bag for the next customer.
func new_bag() -> void:
	_carried = false
	_bag_to = _bag_base(BAG_AT)
	bag.position = _bag_to
	_bag_size = 0.0
	_bag_size_to = 0.86
	bag.visible = true


func hide_bag() -> void:
	_carried = false
	bag.visible = false


## Just above the opening, and down inside: the way a scanned thing goes.
func bag_mouth() -> Vector3:
	return bag.position + Vector3(0, 0.94, 0)


func bag_floor() -> Vector3:
	return bag.position + Vector3(0, 0.2, 0)


## Something landed in the bag: it settles a little.
func packed() -> void:
	_bag_kick = 1.0


## Paid: the bag is pushed over to the customer.
func hand_over() -> void:
	_bag_to = _bag_base(HAND_AT)
	SoundManager.play_whoosh()


## Off home, bag in hand.
func carry() -> void:
	_carried = bag.visible
	_bag_size_to = 0.85


## Nobody pays: the bag is put away.
func drop_bag() -> void:
	_bag_size_to = 0.0


# ---------------------------------------------------------------- building

func _build_store() -> void:
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(24, 14)
	fl.mesh = pm
	fl.position = Vector3(0, FLOOR_Y, -3)
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://assets/shaders/floor.gdshader")
	fl.material_override = fm
	_floor_mat = fm
	_shop_mat = Kit.fresh_material()
	_shop_mat.set_shader_parameter("haze", Color(0.1, 0.12, 0.3, 0.34))
	_rim_mat = Kit.fresh_material()
	_rim_mat.set_shader_parameter("haze", Color(0.1, 0.12, 0.3, 0.12))
	add_child(fl)
	var k := Kit.new()   # back wall with fridges
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	k.brick(Vector3(0, 2.0, -7.3), Vector3(24, 8, 0.2), Color(0.16, 0.14, 0.34))
	k.brick(Vector3(0, 3.35, -7.15), Vector3(24, 0.5, 0.15), Color(0.8, 0.3, 0.62))
	k.brick(Vector3(0, 3.35, -7.1), Vector3(24, 0.16, 0.15), Color(0.45, 0.85, 0.95))
	var goods := [Color(1, 0.85, 0.35), Color(0.95, 0.35, 0.4), Color(0.35, 0.6, 1), Color(1, 0.6, 0.3), Color(0.5, 0.85, 0.6), Color(0.9, 0.9, 0.95), Color(0.75, 0.5, 0.95)]
	var night := Color(0.16, 0.2, 0.42)
	var frame := Color(0.2, 0.24, 0.5)
	for u in 5:
		var x := (u - 2) * 2.9
		k.brick(Vector3(x, 0.85, -7.1), Vector3(2.7, 4.3, 0.2), frame)
		for row in 4:
			var y := -1.05 + row * 1.0
			k.brick(Vector3(x, y, -6.85), Vector3(2.55, 0.07, 0.4), frame.lightened(0.12))
			k.glow(Vector3(x, y + 0.5, -6.97), Vector2(2.5, 0.94), Color(0.4, 0.66, 0.86), Color(0.13, 0.18, 0.42))   # lit from the strip above
			k.brick(Vector3(x, y + 0.95, -6.7), Vector3(2.4, 0.03, 0.05), Color(0.8, 0.95, 1.0))
			var px := x - 1.12
			for group in 3:   # the same product stands in threes, like in a real fridge
				var col: Color = (goods[rng.randi() % goods.size()] as Color).lerp(night, 0.5)
				var h := rng.randf_range(0.42, 0.66)
				var can := rng.randf() < 0.5
				for q in 3:
					var at_x := px + 0.12
					if can:
						k.lathe([[0.1, 0, col], [0.105, h * 0.62, col], [0.045, h * 0.85, col], [0.05, h, col.lightened(0.3)]], Transform3D(Basis.IDENTITY, Vector3(at_x, y + 0.04, -6.8)), 7)
					else:
						k.brick(Vector3(at_x, y + 0.04 + h * 0.4, -6.85), Vector3(0.2, h * 0.8, 0.25), col)
						k.brick(Vector3(at_x, y + 0.04 + h * 0.45, -6.72), Vector3(0.12, h * 0.3, 0.02), col.lightened(0.35))
					px += 0.245
				px += 0.04
	add_child(k.node(_shop_mat))
	k = Kit.new()   # the counter: a tray with a rim
	k.box(Vector3(0, -1.2, 2.2), Vector3(5.6, 2.4, 6.4), 0.12, Color(0.4, 0.3, 0.72))
	k.box(Vector3(0, 0.05, -0.98), Vector3(5.7, 0.26, 0.24), 0.08, Color(0.62, 0.6, 0.94))
	for s in [-1.0, 1.0]:
		k.box(Vector3(2.75 * s, 0.05, 2.2), Vector3(0.24, 0.26, 6.4), 0.08, Color(0.62, 0.6, 0.94))
	add_child(k.node(_rim_mat))
	k = Kit.new()
	k.brick(Vector3(0, 0.012, 2.1), Vector3(5.2, 0.02, 5.6), Color(0.33, 0.25, 0.6))
	var cm := ShaderMaterial.new()
	cm.shader = preload("res://assets/shaders/counter.gdshader")
	add_child(k.node(cm))
	_counter_mat = cm
	_air = CPUParticles3D.new()
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(5, 0.2, 1.6)
	_air.position = Vector3(0, 4.2, -3.6)
	_air.lifetime = 4.0
	_air.preprocess = 4.0
	_air.amount = 34
	_air.emitting = false
	_air.visible = false
	add_child(_air)


## Dress the whole shop for a week.
func theme(i: int) -> void:
	var t: Dictionary = THEMES[i % THEMES.size()]
	var w: Color = t["wash"]
	_shop_mat.set_shader_parameter("wash", Vector3(w.r, w.g, w.b))
	_rim_mat.set_shader_parameter("wash", Vector3(w.r, w.g, w.b))
	_floor_mat.set_shader_parameter("wash", Vector3(w.r, w.g, w.b))
	var c: Color = t["counter"]
	_counter_mat.set_shader_parameter("top", Vector3(c.r, c.g, c.b))
	var air: String = t["air"]
	_air.visible = air != ""
	_air.emitting = air != ""
	if air == "":
		return
	#               colour, size, fall, sideways, spin
	var d: Array = {"rain": [Color(0.7, 0.95, 1, 0.55), Vector2(0.018, 0.5), 9.0, 0.6, 0.0], "petals": [Color(1, 0.78, 0.88), Vector2(0.13, 0.1), 1.1, 0.7, 160.0],
		"bubbles": [Color(0.75, 1, 1, 0.5), Vector2(0.14, 0.14), -0.9, 0.3, 40.0], "snow": [Color(1, 1, 1), Vector2(0.09, 0.09), 1.0, 0.35, 60.0],
		"leaves": [Color(1, 0.62, 0.2), Vector2(0.16, 0.12), 1.3, 0.8, 200.0]}[air]
	var q := QuadMesh.new()
	q.size = d[1]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = d[0]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	_air.mesh = q
	_air.position.y = 4.2 if d[2] > 0.0 else -1.4
	_air.gravity = Vector3.ZERO
	_air.direction = Vector3(d[3], -d[2], 0).normalized()
	_air.spread = 0.0 if air == "rain" else 14.0
	_air.initial_velocity_min = absf(d[2]) * 0.8
	_air.initial_velocity_max = absf(d[2]) * 1.3
	_air.lifetime = clampf(6.0 / absf(d[2]), 0.7, 5.0)
	_air.angular_velocity_min = -d[4]
	_air.angular_velocity_max = d[4]
	_air.restart()


func _build_party() -> void:
	var k := Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 9:   # mirror ball: a faceted globe
		for j in 16:
			var a0 := PI * i / 9.0
			var a1 := PI * (i + 0.9) / 9.0
			var b0 := TAU * j / 16.0
			var b1 := TAU * (j + 0.9) / 16.0
			var p := func(a: float, b: float) -> Vector3: return Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * 0.62
			var mid: Vector3 = p.call((a0 + a1) * 0.5, (b0 + b1) * 0.5)
			var col := Color.from_hsv(rng.randf_range(0.5, 0.95), rng.randf_range(0.1, 0.6), rng.randf_range(0.55, 1.0))
			var s := k.v.size()
			for q in [p.call(a0, b0), p.call(a0, b1), p.call(a1, b1), p.call(a1, b0)]:
				k.v.append(q)
				k.n.append(mid.normalized())
				k.c.append(col)
				k.uv.append(Vector2.ZERO)
			k.idx.append_array([s, s + 1, s + 2, s, s + 2, s + 3])
	k.brick(Vector3(0, 3.4, 0), Vector3(0.05, 5.6, 0.05), Color(0.7, 0.7, 0.8))
	_ball = k.node(Kit.material())
	_ball.position = Vector3(0, 6, -3.2)
	add_child(_ball)
	_glow = MeshInstance3D.new()
	var gm := QuadMesh.new()
	gm.size = Vector2(13, 6.5)
	_glow.mesh = gm
	_glow.material_override = ShaderMaterial.new()
	_glow.material_override.shader = preload("res://assets/shaders/backlight.gdshader")
	_glow.position = Vector3(0, 0.6, -6.2)
	add_child(_glow)
	for i in 4:
		var q := MeshInstance3D.new()
		var m := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.08, 0, 0), Vector3(0.08, 0, 0), Vector3(1.0, -7, 0), Vector3(-1.0, -7, 0)])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		q.mesh = m
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/beam.gdshader")
		mat.set_shader_parameter("color", [Color(1, 0.1, 0.65), Color(0.1, 0.9, 1), Color(1, 0.75, 0.15), Color(0.65, 0.25, 1)][i])
		q.material_override = mat
		q.position = Vector3([-2.8, 2.8, -1.1, 1.1][i], 4.6, -5.6)
		add_child(q)
		_beams.append(q)
