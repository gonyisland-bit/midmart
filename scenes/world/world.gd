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
	{"wash": Color(1, 1, 1), "counter": Color(0.4, 0.35, 0.8), "air": ""},
	{"wash": Color(0.62, 1.0, 1.08), "counter": Color(0.2, 0.42, 0.66), "air": "rain"},
	{"wash": Color(1.5, 0.95, 1.0), "counter": Color(0.76, 0.4, 0.62), "air": "petals"},
	{"wash": Color(0.8, 1.4, 1.15), "counter": Color(0.16, 0.56, 0.62), "air": "bubbles"},
	{"wash": Color(1.0, 1.3, 1.3), "counter": Color(0.42, 0.55, 0.86), "air": "snow"},
	{"wash": Color(1.6, 0.9, 0.55), "counter": Color(0.62, 0.32, 0.24), "air": "leaves"},
]
const TOWER_AT := Vector2(308, 338)   # scanned things pile up here
const TOWER_MOST := 24
const CAT_AT := Vector2(40, 338)
const BAG_AT := Vector2(186, 424)     # where the bag eats: in the middle, for everyone to see

var cam: Camera3D
var customer: Person
var dancers := []
var friends := []             # the other two of the football team
var friends_on := false
var bag: MeshInstance3D
var basket: MeshInstance3D
var cat: Cat
var tower: Node3D
var gun: MeshInstance3D
var beat := 0.0
var party := 0.0              # what you see now, eased towards party_to
var party_to := 0.0
var crowd := 0.0              # 0..1 dancers peek in when you are on a roll
var laser_at := Vector2(180, 700)
var _ball: MeshInstance3D
var _beams := []
var _glow: MeshInstance3D
var _basket_kick := 0.0
var _bag_kick := 0.0
var _bag_size := 1.0
var _belly := 1.0             # how round it has eaten itself
var _carried := false         # the bag is in the customer's hand
var _gulp := -1.0             # seconds into eating the tower
var _eaten := 0
var _tower_kick := 0.0
var _landing := 0             # on their way to the tower
var _shake := Vector2.ZERO
var _shop_mat: ShaderMaterial
var _floor_mat: ShaderMaterial
var _counter_mat: ShaderMaterial
var _air: CPUParticles3D


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.022, 0.09)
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
	bag = _model(Goods.bag(false), Vector3.ZERO, Vector3.ZERO)
	bag.visible = false
	tower = Node3D.new()
	tower.position = at(TOWER_AT)
	add_child(tower)
	cat = Cat.new()
	cat.position = at(CAT_AT)
	cat.scale = Vector3.ONE * 0.66
	add_child(cat)
	basket = _model(Goods.basket(), at(Vector2(96, 338)), Vector3(0.1, 0.25, 0))
	basket.visible = false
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
		f.style = customer.style + i + 1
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
		d.beat = beat + (0.0 if i % 2 == 0 else 1.0)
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
	cat.beat = beat
	cat.party = party
	var c2 := screen(cat.global_position + Vector3(0, 0.45, 0))
	if laser_at.y < 660.0:
		cat.awake = maxf(cat.awake, 2.5)
	cat.look_at_p = ((laser_at - c2) / 160.0).limit_length(1.0) * Vector2(1, -1) if laser_at.y < 660.0 and _gulp < 0.0 else (Vector2(1, 0) if _gulp >= 0.0 else Vector2.ZERO)
	_tower_kick = maxf(0.0, _tower_kick - delta * 5.0)
	var tall := tower.get_child_count() / 2.0
	tower.rotation.z = (sin(beat * PI * 0.5) * 0.012 + sin(_tower_kick * 16.0) * 0.02 * _tower_kick) * minf(tall, 9.0)
	_bag_kick = maxf(0.0, _bag_kick - delta * 6.0)
	if _gulp >= 0.0:
		_eat(delta)
	if _carried:   # dangling from their hand
		bag.position = customer.global_position + Vector3(1.0 * customer.scale.x, 1.28, 1.05)
		bag.rotation.z = 0.25 * sin(beat * PI * 2.0)
	bag.scale = Vector3(_belly + 0.3 * _bag_kick, 1.0 - 0.3 * _bag_kick, _belly + 0.3 * _bag_kick) * _bag_size


func kick_basket() -> void:
	_basket_kick = 1.0


# ---------------------------------------------------------------- the tower and the hungry bag

## Where the next scanned thing goes: two by two, every storey turned a quarter.
func tower_spot() -> Vector3:
	return tower.position + _place(mini(tower.get_child_count() + _landing, TOWER_MOST))


func _place(i: int) -> Vector3:
	var row := i / 2
	var a := row * PI * 0.5 + 0.4
	return Vector3(cos(a), 0, sin(a) * 0.7) * (0.17 if i % 2 == 0 else -0.17) + Vector3(0, 0.12 + row * 0.27, 0)


func reserve() -> void:
	_landing += 1


## Something lands on top.
func stack(id: String) -> void:
	_landing = maxi(0, _landing - 1)
	_tower_kick = 1.0
	if _gulp >= 0.0:
		return   # caught in the air by the bag
	if tower.get_child_count() >= TOWER_MOST:
		return
	var m := MeshInstance3D.new()
	m.mesh = Goods.mesh(id)
	m.material_override = Kit.material()
	m.position = _place(tower.get_child_count())
	m.rotation = Vector3(-0.25, randf_range(-0.5, 0.5), randf_range(-0.2, 0.2))
	m.scale = Vector3.ONE * 0.36
	tower.add_child(m)


## Nobody pays: the whole tower comes down.
func topple() -> void:
	for m in tower.get_children():
		var tw := m.create_tween().set_parallel(true)
		tw.tween_property(m, "position", m.position + Vector3(randf_range(-1.6, 0.6), -1.6 - m.position.y, randf_range(0.4, 1.6)), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(m, "rotation", Vector3(randf(), randf(), randf()) * 6.0, 0.45)
		tw.chain().tween_callback(m.queue_free)


## Clean counter: no tower, no bag.
func clear_tower() -> void:
	for m in tower.get_children():
		tower.remove_child(m)
		m.queue_free()
	_landing = 0
	_gulp = -1.0
	_carried = false
	bag.visible = false


## The bag hops to the middle, opens wide, sucks the whole tower in, holds it with full cheeks, and gulps.
func gulp() -> void:
	_gulp = 0.0
	_eaten = 0
	_belly = 0.85
	bag.mesh = Goods.bag(false)
	bag.visible = true
	SoundManager.play_whoosh()


const GULP_IN := 0.2
const GULP_EAT := 0.5
const GULP_HOLD := 0.16
const GULP := GULP_IN + GULP_EAT + GULP_HOLD   # when it goes down


func _eat(delta: float) -> void:
	var before := _gulp
	_gulp += delta
	var seat := at(BAG_AT)
	var u := clampf(_gulp / GULP_IN, 0.0, 1.0)
	bag.position = at(Vector2(400, 380)).lerp(seat, u) + Vector3(0, 0.9 * sin(u * PI), 0)
	_bag_size = 1.15
	if u < 1.0:
		return
	var v := clampf((_gulp - GULP_IN) / GULP_EAT, 0.0, 1.0)
	bag.rotation = Vector3(-0.3 * sin(v * PI), 0.3 * (1.0 - v), 0.05 * sin(_gulp * 40.0) * float(v < 1.0))
	var left := tower.get_children()
	var total := _eaten + left.size()
	var due := int(ceil(v * total))
	var mouth := bag.position + Vector3(0, 0.55, 0.45) * _bag_size
	while _eaten < due and not left.is_empty():   # from the top, one long stream
		var m: Node3D = left.pop_back()
		var from := m.global_transform
		tower.remove_child(m)
		add_child(m)
		m.global_transform = from
		var start := m.position
		var tw := m.create_tween().set_parallel(true)
		tw.tween_method(func(q: float): m.position = start.lerp(mouth, q) + Vector3(0, 0.7 * sin(q * PI), 0.25 * sin(q * PI)), 0.0, 1.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(m, "rotation", m.rotation + Vector3(4, 5, 3), 0.2)
		tw.tween_property(m, "scale", Vector3.ONE * 0.14, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
		tw.chain().tween_callback(m.queue_free)
		_eaten += 1
		SoundManager.play_munch(_eaten)
	_belly = lerpf(_belly, 0.95 + 0.4 * v, 1.0 - exp(-14.0 * delta))
	var shut := GULP_IN + GULP_EAT + 0.06
	if before < shut and _gulp >= shut:   # cheeks full
		bag.mesh = Goods.bag(true)
		bag.rotation = Vector3.ZERO
		_belly = 1.4
	if _gulp > GULP:
		_gulp = -1.0
		_belly = 1.0
		_bag_kick = 1.0
		SoundManager.play_burp()


## Off home, bag in hand.
func carry() -> void:
	if bag.visible:
		_carried = true
		_bag_size = 0.8
		_belly = 1.0
		bag.rotation = Vector3.ZERO


func dance_bag() -> void:
	_bag_kick = 1.0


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
	add_child(fl)
	var k := Kit.new()   # back wall with fridges
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	k.brick(Vector3(0, 2.0, -7.3), Vector3(24, 8, 0.2), Color(0.3, 0.22, 0.52))
	k.brick(Vector3(0, 3.35, -7.15), Vector3(24, 0.5, 0.15), Color(0.8, 0.3, 0.62))
	k.brick(Vector3(0, 3.35, -7.1), Vector3(24, 0.16, 0.15), Color(0.45, 0.85, 0.95))
	var goods := [Color(1, 0.85, 0.35), Color(0.95, 0.35, 0.4), Color(0.35, 0.6, 1), Color(1, 0.6, 0.3), Color(0.5, 0.85, 0.6), Color(0.9, 0.9, 0.95), Color(0.75, 0.5, 0.95)]
	var night := Color(0.2, 0.14, 0.42)
	for u in 5:
		var x := (u - 2) * 2.9
		k.brick(Vector3(x, 0.85, -7.1), Vector3(2.7, 4.3, 0.2), Color(0.33, 0.36, 0.78))
		k.brick(Vector3(x, 0.85, -7.04), Vector3(2.5, 4.1, 0.2), Color(0.19, 0.18, 0.5))
		for row in 4:
			var y := -1.05 + row * 1.0
			k.brick(Vector3(x, y, -6.85), Vector3(2.55, 0.07, 0.4), Color(0.33, 0.36, 0.78))
			var px := x - 1.12
			for group in 3:   # the same product stands in threes, like in a real fridge
				var col: Color = (goods[rng.randi() % goods.size()] as Color).lerp(night, 0.55)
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
	k.box(Vector3(0, 0.05, -0.98), Vector3(5.7, 0.26, 0.24), 0.08, Color(0.62, 0.58, 1.0))
	for s in [-1.0, 1.0]:
		k.box(Vector3(2.75 * s, 0.05, 2.2), Vector3(0.24, 0.26, 6.4), 0.08, Color(0.62, 0.58, 1.0))
	add_child(k.node(_shop_mat))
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
