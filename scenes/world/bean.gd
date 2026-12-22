extends Node3D
## A customer: bean body, noodle arms and legs, googly eyes. Moves are made in code from the beat,
## so everyone can dance, shield their eyes or stamp their feet. Origin = floor, about 3 units tall.

const Kit := preload("res://scenes/world/kit.gd")
const SKIN := Color(1, 0.78, 0.6)
const DARK := Color(0.09, 0.06, 0.16)
const WHITE := Color(1, 0.99, 0.96)
const BODY_Y := 0.42
## Same order as the look index in shift_data. shirt, trousers, skin.
const LOOKS := [
	[Color(0.95, 0.96, 1), Color(0.24, 0.27, 0.45), SKIN],
	[Color(0.18, 0.25, 0.5), Color(0.45, 0.2, 0.35), SKIN],
	[Color(1, 0.5, 0.12), Color(0.2, 0.22, 0.32), Color(0.93, 0.65, 0.45)],
	[Color(1, 0.8, 0.25), Color(0.25, 0.5, 0.6), SKIN],
	[Color(0.55, 0.9, 0.8), Color(0.95, 0.97, 1), SKIN],
	[Color(0.55, 0.38, 0.25), Color(0.4, 0.38, 0.35), Color(1, 0.8, 0.66)],
	[Color(0.7, 0.45, 0.95), Color(0.2, 0.2, 0.4), SKIN],
	[Color(0.35, 0.8, 0.35), Color(0.3, 0.3, 0.5), Color(0.75, 0.5, 0.35)],
	[Color(0.72, 0.93, 1), Color(0.6, 0.86, 1), Color(0.78, 0.95, 1)],   # the 4:44 customer
]
const GHOST := 8

static var _arm_mesh := {}
static var _face := {}
static var _bodies := {}

var pose := "idle"            # idle, give, happy, angry, shield, dance, sad
var style := 0                # which dance
var beat := 0.0
var energy := 0.0             # 0..1 how hard an idle customer grooves
var look_at_x := 0.0          # -1..1 where the eyes go
var look_at_y := 0.0
var _look := -1
var _mat: ShaderMaterial
var _body: MeshInstance3D
var _limbs := []              # [fill, outline] materials: left arm, right arm, left leg, right leg
var _legs := []
var _pupils := []
var _mouths := {}
var _brows: MeshInstance3D
var _party_hat: MeshInstance3D
var _hand := [Vector3(-0.9, 1, 0.3), Vector3(0.9, 1, 0.3)]
var _root: Node3D
var _t := 0.0
var _red := 0.0
var _kick := 0.0


func _init() -> void:
	_mat = Kit.fresh_material()
	_root = Node3D.new()
	add_child(_root)
	_body = MeshInstance3D.new()
	_body.material_override = _mat
	_root.add_child(_body)
	for s in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = _part("pupil")
		p.material_override = Kit.material(false)
		_body.add_child(p)
		_pupils.append(p)
	for m in ["smile", "open", "flat", "frown"]:
		var mi := MeshInstance3D.new()
		mi.mesh = _part(m)
		mi.material_override = Kit.material(false)
		mi.position = Vector3(0, 1.86, 0.7)
		_body.add_child(mi)
		_mouths[m] = mi
	_brows = MeshInstance3D.new()
	_brows.mesh = _part("brows")
	_brows.material_override = Kit.material(false)
	_body.add_child(_brows)
	_party_hat = MeshInstance3D.new()
	_party_hat.mesh = _part("headband")
	_party_hat.material_override = Kit.material()
	_body.add_child(_party_hat)
	for i in 4:
		var fill := ShaderMaterial.new()
		fill.shader = preload("res://assets/shaders/noodle.gdshader")
		var line := ShaderMaterial.new()
		line.shader = preload("res://assets/shaders/noodle_outline.gdshader")
		fill.next_pass = line
		var mi := MeshInstance3D.new()
		mi.material_override = fill
		mi.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
		_root.add_child(mi)
		_limbs.append([fill, line, mi])


## Black back dancer.
func as_shadow() -> void:
	_mat.set_shader_parameter("silhouette", 1.0)
	for l in _limbs:
		l[0].set_shader_parameter("silhouette", 1.0)
		l[0].next_pass = null
	_mat.next_pass = null


func dress(look: int) -> void:
	_look = look
	var c: Array = LOOKS[look]
	if not _bodies.has(look):
		_bodies[look] = _build(look)
	_body.mesh = _bodies[look]
	for i in 4:
		_limbs[i][2].mesh = _limb(c[0] if i < 2 else c[1], c[2] if i < 2 else DARK, i >= 2)
		_limbs[i][2].visible = look != GHOST or i < 2
	_party_hat.visible = false
	mood("smile")
	anger(0.0)


func mood(m: String) -> void:
	for k in _mouths:
		_mouths[k].visible = k == m


## 0..1: the customer goes red.
func anger(v: float) -> void:
	_red = v


func kick() -> void:
	_kick = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_kick = maxf(0.0, _kick - delta * 4.0)
	var hop := absf(sin(beat * PI))
	var sway := sin(beat * PI)
	var l := Vector3(-0.98, 0.75, 0.3)
	var r := Vector3(0.98, 0.75, 0.3)
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	var stretch := 1.0 + 0.03 * sin(_t * 3.0)
	var feet := [Vector3(-0.32, 0, 0.1), Vector3(0.32, 0, 0.1)]
	var party := false
	match pose:
		"idle":
			rot.z = sway * 0.05 * energy
			stretch += (0.5 - hop) * 0.07 * energy
			l += Vector3(0, 0.25 * energy * hop, 0)
			r += Vector3(0, 0.25 * energy * (1.0 - hop), 0)
		"give":
			l = Vector3(-0.5, 1.15, 1.15)
			r = Vector3(0.5, 1.15, 1.15)
			rot.x = 0.12
		"happy":
			l = Vector3(-1.15, 2.7 + 0.2 * sin(_t * 14.0), 0.3)
			r = Vector3(1.15, 2.7 - 0.2 * sin(_t * 14.0), 0.3)
			pos.y = 0.18 * absf(sin(_t * 9.0))
		"shield":
			l = Vector3(-0.2, 2.32 + 0.03 * sin(_t * 30.0), 1.0)
			r = Vector3(0.3, 2.2 + 0.03 * sin(_t * 33.0), 1.02)
			rot.x = -0.2
			rot.z = 0.08
		"angry":
			l = Vector3(-1.0, 2.3 + 0.35 * sin(_t * 22.0), 0.5)
			r = Vector3(1.0, 2.3 - 0.35 * sin(_t * 22.0), 0.5)
			pos.x = 0.03 * sin(_t * 50.0)
			stretch = 1.04 + 0.03 * sin(_t * 22.0)
		"sad":
			l = Vector3(-0.8, 0.35, 0.35)
			r = Vector3(0.8, 0.35, 0.35)
			rot.x = 0.2
		"dance":
			party = true
			stretch = 0.93 + 0.13 * hop
			match style % 6:
				0:   # noodle arms in the air
					pos.x = sway * 0.28
					rot.z = -sway * 0.22
					l = Vector3(-0.9 + sway * 0.5, 2.9, 0.2)
					r = Vector3(0.9 + sway * 0.5, 2.9, 0.2)
					feet[0].y = maxf(0.0, sway) * 0.35
					feet[1].y = maxf(0.0, -sway) * 0.35
				1:   # disco point
					var up := sway > 0.0
					rot.z = 0.16 if up else -0.16
					l = Vector3(-1.25, 2.9, 0.2) if not up else Vector3(-0.75, 0.9, 0.5)
					r = Vector3(1.25, 2.9, 0.2) if up else Vector3(0.75, 0.9, 0.5)
					pos.y = hop * 0.12
				2:   # twist and turn around
					rot.y = beat * PI * 0.5
					pos.y = hop * 0.35
					l = Vector3(-1.35, 1.5 + sway * 0.6, 0)
					r = Vector3(1.35, 1.5 - sway * 0.6, 0)
				3:   # chicken
					var f := 0.5 + 0.5 * sin(beat * TAU)
					l = Vector3(-1.0 - f * 0.25, 1.3 + f * 0.6, 0.1)
					r = Vector3(1.0 + f * 0.25, 1.3 + f * 0.6, 0.1)
					rot.x = 0.25 * sin(beat * TAU)
					feet[0].z = 0.1 + 0.3 * sway
					feet[1].z = 0.1 - 0.3 * sway
				4:   # head spin
					rot = Vector3(0, beat * PI, PI)
					pos.y = 3.05
					l = Vector3(-1.2, 2.9, 0.4)
					r = Vector3(1.2, 2.9, -0.4)
					feet = [Vector3(-0.8 - 0.3 * sway, -0.2, 0), Vector3(0.8 - 0.3 * sway, -0.2, 0)]
				5:   # wave
					l = Vector3(-1.35, 1.6 + 0.8 * sin(beat * PI), 0.1)
					r = Vector3(1.35, 1.6 + 0.8 * sin(beat * PI - 1.6), 0.1)
					rot.z = 0.14 * sin(beat * PI - 0.8)
					pos.x = 0.2 * sin(beat * PI * 0.5)
	if _look == GHOST:
		pos.y += 0.25 + 0.1 * sin(_t * 2.0)
	stretch += _kick * 0.16
	var k := 1.0 - exp(-(26.0 if pose == "dance" else 16.0) * delta)
	_root.position = _root.position.lerp(pos, k)
	_root.rotation = rot if pose == "dance" and style % 6 in [2, 4] else Vector3(lerp_angle(_root.rotation.x, rot.x, k), lerp_angle(_root.rotation.y, 0.0, k), lerp_angle(_root.rotation.z, rot.z, k))
	_body.position.y = BODY_Y
	_body.scale = Vector3(2.0 - stretch, stretch, 2.0 - stretch)
	_hand[0] = _hand[0].lerp(l, k)
	_hand[1] = _hand[1].lerp(r, k)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_bend(i, Vector3(0.66 * s, BODY_Y + 1.12 * stretch, 0.1), _hand[i], Vector3(0.75 * s, -0.35, 0.1), 1.75)
		_bend(i + 2, Vector3(0.32 * s, BODY_Y + 0.16, 0), feet[i], Vector3(0.2 * s, 0, 0.4), 0.62)
		_pupils[i].position = Vector3(0.23 * s + look_at_x * 0.07 + 0.012 * sin(_t * 23.0 + i * 2.0) * (1.0 if pose == "dance" else 0.0), 2.2 + look_at_y * 0.07 - 0.03 * hop * energy, 0.83)
	_brows.visible = _red > 0.3 or pose == "angry"
	_party_hat.visible = party and _look == 0
	_mat.set_shader_parameter("tint", Color(1, 0.05, 0.03))
	_mat.set_shader_parameter("tint_amount", _red * (0.62 + 0.12 * sin(_t * 18.0)))


## Point a noodle: shoulder a, hand b, it sags towards out when the hand is close.
func _bend(i: int, a: Vector3, b: Vector3, out: Vector3, length: float) -> void:
	var slack := sqrt(maxf(length * length - a.distance_squared_to(b), 0.02))
	var mid := (a + b) * 0.5 + out.normalized() * slack * 0.75
	for m in [_limbs[i][0], _limbs[i][1]]:
		m.set_shader_parameter("p0", a)
		m.set_shader_parameter("p1", mid)
		m.set_shader_parameter("p2", b)


# ---------------------------------------------------------------- meshes

static func _limb(sleeve: Color, end: Color, leg: bool) -> ArrayMesh:
	var key := [sleeve, end, leg]
	if not _arm_mesh.has(key):
		var k := Kit.new()
		var r := 0.1 if leg else 0.09
		var prof := []     # [t along, radius, extra length past the end, colour]
		for i in 13:
			var t := i / 12.0
			prof.append([t, r * (1.5 if t < 0.4 and not leg else 1.0), 0.0, sleeve if t < 0.42 or leg else end])
		for i in 6:
			var a := PI * i / 5.0
			prof.append([1.0, maxf(0.002, sin(a) * 0.17), -cos(a) * 0.17 + 0.06, end])
		var rings := []
		var cols := []
		for p in prof:
			var ring := PackedVector3Array()
			for j in 9:
				ring.append(Vector3(cos(TAU * j / 9.0) * p[1], p[0] * 2.0 + p[2], sin(TAU * j / 9.0) * p[1]))
			rings.append(ring)
			cols.append(p[3])
		k.loft(rings, cols)
		for i in k.v.size():   # split "along" into curve place (uv) + offset
			var t := clampf(k.v[i].y / 2.0, 0.0, 1.0)
			if i >= 13 * 9 and i != k.v.size() - 2:
				t = 1.0
			k.uv[i] = Vector2(t, 0)
			k.v[i].y -= t * 2.0
		_arm_mesh[key] = k.mesh()
	return _arm_mesh[key]


static func _part(id: String) -> ArrayMesh:
	if not _face.has(id):
		var k := Kit.new()
		match id:
			"pupil": k.ball(Vector3.ZERO, Vector3(0.09, 0.1, 0.05), DARK, 10)
			"smile": k.pipe(Kit.arc(Vector3(0, 0.05, 0), Vector2(0.17, 0.13), 200, 340), 0.03, DARK)
			"frown": k.pipe(Kit.arc(Vector3(0, -0.1, 0), Vector2(0.17, 0.12), 20, 160), 0.03, DARK)
			"flat": k.pipe([Vector3(-0.13, 0, 0), Vector3(-0.04, 0.03, 0), Vector3(0.05, -0.02, 0), Vector3(0.14, 0.02, 0)], 0.03, DARK)
			"open":
				k.ball(Vector3(0, -0.02, -0.02), Vector3(0.2, 0.17, 0.06), Color(0.35, 0.04, 0.1))
				k.ball(Vector3(0, -0.1, 0.02), Vector3(0.12, 0.07, 0.04), Color(1, 0.45, 0.5))
			"brows":
				k.pipe([Vector3(-0.42, 2.52, 0.7), Vector3(-0.1, 2.38, 0.8)], 0.045, DARK)
				k.pipe([Vector3(0.42, 2.52, 0.7), Vector3(0.1, 2.38, 0.8)], 0.045, DARK)
			"headband":   # the office worker's tie, party style
				k.lathe([[0.62, 2.42, Color(0.9, 0.2, 0.35)], [0.69, 2.44, Color(0.9, 0.2, 0.35)], [0.66, 2.56, Color(0.9, 0.2, 0.35)], [0.58, 2.56, Color(0.9, 0.2, 0.35)]])
				k.box(Vector3(0.68, 2.2, 0.1), Vector3(0.18, 0.6, 0.06), 0.03, Color(0.9, 0.2, 0.35), Vector3(0, 0, 0.35))
		_face[id] = k.mesh()
	return _face[id]


static func _build(look: int) -> ArrayMesh:
	var k := Kit.new()
	var shirt: Color = LOOKS[look][0]
	var pants: Color = LOOKS[look][1]
	var skin: Color = LOOKS[look][2]
	var R := 0.72
	var top := 2.75
	var prof := []
	if look == GHOST:
		prof = [[0.55, 0.05, pants], [0.8, 0.0, pants], [0.74, 0.4, shirt], [R, 0.9, shirt], [R, 1.4, skin]]
	else:
		prof = [[0.3, 0.0, pants], [0.55, 0.08, pants], [R, 0.35, pants], [R, 0.55, pants], [R + 0.01, 0.55, shirt], [R + 0.01, 1.5, shirt], [R - 0.01, 1.5, skin]]
	for i in 8:
		var a := PI * 0.5 * i / 7.0
		prof.append([maxf(0.01, cos(a) * R), top - R + sin(a) * R, skin])
	k.lathe(prof, Transform3D.IDENTITY, 24)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(0.23 * s, 2.2, 0.64), Vector3(0.2, 0.22, 0.17), WHITE)
	match look:
		0:   # office worker: tie, side parting
			k.box(Vector3(0, 1.38, 0.72), Vector3(0.18, 0.14, 0.1), 0.05, Color(0.9, 0.2, 0.35))
			k.slab(PackedVector2Array([Vector2(-0.07, 1.32), Vector2(-0.15, 0.85), Vector2(0, 0.7), Vector2(0.15, 0.85), Vector2(0.07, 1.32)]), 0.08, 0.02, Color(0.9, 0.2, 0.35), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.74)))
			k.ball(Vector3(0, 2.42, -0.16), Vector3(0.78, 0.44, 0.66), DARK, 20)
			k.ball(Vector3(0.24, 2.62, 0.26), Vector3(0.44, 0.17, 0.36), DARK)
			k.ball(Vector3(-0.42, 2.58, 0.22), Vector3(0.24, 0.14, 0.32), DARK)
		1:   # student: bob with a pony tail, ribbon
			_hair(k, Color(0.3, 0.15, 0.12), 2.45, 0.28)
			k.ball(Vector3(0.72, 2.6, -0.3), Vector3(0.24, 0.24, 0.24), Color(0.3, 0.15, 0.12))
			k.ball(Vector3(-0.72, 2.6, -0.3), Vector3(0.24, 0.24, 0.24), Color(0.3, 0.15, 0.12))
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.14 * s, 1.32, 0.74), Vector3(0.15, 0.1, 0.06), Color(1, 0.3, 0.5))
			k.ball(Vector3(0, 1.32, 0.78), Vector3(0.06, 0.06, 0.05), Color(1, 0.3, 0.5))
		2:   # courier: cap and strap
			k.lathe([[0.74, 2.38, Color(0.15, 0.55, 0.95)], [0.75, 2.5, Color(0.15, 0.55, 0.95)], [0.62, 2.78, Color(0.15, 0.55, 0.95)], [0.1, 2.92, Color(0.15, 0.55, 0.95)]])
			k.box(Vector3(0, 2.46, 0.78), Vector3(0.95, 0.1, 0.55), 0.05, Color(0.1, 0.4, 0.8), Vector3(0.12, 0, 0))
			k.box(Vector3(0, 1.05, 0.71), Vector3(0.16, 1.15, 0.08), 0.03, DARK, Vector3(0, 0, 0.6))
		3:   # painter: beret, paint on the shirt
			k.ball(Vector3(0.12, 2.72, -0.02), Vector3(0.82, 0.24, 0.72), Color(0.92, 0.25, 0.35))
			k.ball(Vector3(0.12, 2.98, -0.02), Vector3(0.07, 0.09, 0.07), Color(0.92, 0.25, 0.35))
			for b in [[-0.25, 1.1, Color(0.2, 0.75, 0.95)], [0.2, 0.85, Color(0.95, 0.35, 0.6)], [0.05, 1.28, Color(0.35, 0.8, 0.4)]]:
				k.ball(Vector3(b[0], b[1], 0.69), Vector3(0.1, 0.09, 0.05), b[2])
			k.ball(Vector3(-0.66, 2.1, 0), Vector3(0.18, 0.5, 0.3), Color(0.95, 0.6, 0.25))
			k.ball(Vector3(0.66, 2.1, 0), Vector3(0.18, 0.5, 0.3), Color(0.95, 0.6, 0.25))
		4:   # nurse: cap with a cross
			_hair(k, Color(0.45, 0.25, 0.2), 2.45, 0.2)
			k.box(Vector3(0, 2.86, 0.42), Vector3(0.8, 0.36, 0.3), 0.08, WHITE, Vector3(-0.25, 0, 0))
			k.box(Vector3(0, 2.88, 0.6), Vector3(0.22, 0.07, 0.05), 0.02, Color(1, 0.25, 0.4), Vector3(-0.25, 0, 0))
			k.box(Vector3(0, 2.88, 0.6), Vector3(0.07, 0.22, 0.05), 0.02, Color(1, 0.25, 0.4), Vector3(-0.25, 0, 0))
		5:   # grandpa: bald, glasses, big moustache
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.68 * s, 2.3, -0.05), Vector3(0.17, 0.26, 0.3), WHITE)
				k.pipe(Kit.arc(Vector3(0.27 * s, 2.2, 0.8), Vector2(0.285, 0.285), 0, 360, 14), 0.008, DARK)
				k.ball(Vector3(0.17 * s, 1.95, 0.76), Vector3(0.21, 0.09, 0.09), WHITE, 10)
			k.box(Vector3(0, 1.1, 0.72), Vector3(0.12, 0.9, 0.05), 0.02, Color(0.95, 0.9, 0.75))
		6:   # hoodie
			_hair(k, Color(0.95, 0.5, 0.65), 2.45, 0.2)
			k.ball(Vector3(0, 2.95, -0.05), Vector3(0.3, 0.26, 0.3), Color(0.95, 0.5, 0.65))
			k.box(Vector3(0, 0.85, 0.7), Vector3(0.62, 0.32, 0.1), 0.08, Color(0.55, 0.32, 0.8))
		7:   # headphones
			k.pipe(Kit.arc(Vector3(0, 2.2, 0), Vector2(0.78, 0.68), 0, 180, 12), 0.07, DARK)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.76 * s, 2.2, 0), Vector3(0.14, 0.26, 0.24), Color(1, 0.3, 0.45))
			k.box(Vector3(0, 1.0, 0.71), Vector3(0.5, 0.16, 0.06), 0.03, WHITE)
	return k.mesh()


## Hair shell over the head, from the hairline up; drop = how far it hangs at the back.
static func _hair(k: Kit, col: Color, line: float, drop: float) -> void:
	k.lathe([[0.7, line - drop, col], [0.78, line - drop + 0.03, col], [0.76, line, col], [0.66, line + 0.2, col], [0.42, line + 0.36, col], [0.02, line + 0.44, col]],
		Transform3D(Basis.IDENTITY, Vector3(0, line, -0.05)) * Transform3D(Basis.from_euler(Vector3(-0.36, 0, 0)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -line, 0)))
