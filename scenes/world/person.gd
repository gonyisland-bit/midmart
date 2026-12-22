extends Node3D
## A customer: low-poly body and face, bendy arms and legs. Moves are made in code from the beat, so
## everyone can dance, shield their eyes or stamp their feet. Origin = floor, about 3 units tall.

const Kit := preload("res://scenes/world/kit.gd")
const Goods := preload("res://scenes/world/goods.gd")
const SHOE := Color(0.16, 0.13, 0.18)
const WHITE := Color(0.97, 0.96, 0.95)
## Same order as the look index in shift_data. shirt, trousers, skin.
const LOOKS := [
	[Color(0.93, 0.94, 0.97), Color(0.26, 0.29, 0.42), Color(0.96, 0.75, 0.62)],
	[Color(0.36, 0.5, 0.86), Color(0.3, 0.24, 0.36), Color(0.99, 0.79, 0.68)],
	[Color(0.95, 0.45, 0.2), Color(0.25, 0.28, 0.4), Color(0.64, 0.41, 0.3)],
	[Color(0.97, 0.72, 0.42), Color(0.24, 0.22, 0.3), Color(0.99, 0.82, 0.71)],
	[Color(0.47, 0.8, 0.75), Color(0.9, 0.93, 0.95), Color(0.86, 0.61, 0.47)],
	[Color(0.55, 0.62, 0.42), Color(0.42, 0.36, 0.34), Color(0.95, 0.74, 0.62)],
	[Color(0.62, 0.5, 0.86), Color(0.25, 0.26, 0.4), Color(0.98, 0.78, 0.67)],
	[Color(0.24, 0.62, 0.48), Color(0.32, 0.32, 0.42), Color(0.45, 0.27, 0.22)],
	[Color(0.7, 0.88, 1), Color(0.55, 0.76, 1), Color(0.82, 0.94, 1)],         # the 4:44 customer
	[Color(0.95, 0.95, 0.92), Color(0.28, 0.27, 0.38), Color(0.97, 0.77, 0.64)],   # you, in the opening
	[Color(1, 0.83, 0.3), Color(0.55, 0.75, 0.98), Color(0.99, 0.81, 0.7)],    # selfie
	[Color(0.98, 0.5, 0.35), Color(0.3, 0.45, 0.8), Color(0.99, 0.8, 0.68)],   # kid
	[Color(0.9, 0.22, 0.3), Color(0.95, 0.95, 0.97), Color(0.78, 0.52, 0.38)],   # football team
]
const SIZE := {11: 0.92}      # everyone else is 1
const GHOST := 8
const CLERK := 9
## Cells of assets/faces.png (tools/make_faces.py).
const CELL := {"soft": 0, "happy": 1, "ouch": 2, "angry": 3, "wow": 4, "calm": 5, "sad": 6, "blink": 7}
const HEAD := Vector3(0, 1.84, 0.02)      # middle of the head, above the hips
const HEAD_R := Vector3(0.56, 0.6, 0.5)
## The torso from the hips up: half width, half depth, height.
const TORSO := [[0.5, 0.34, -0.12], [0.54, 0.36, 0.2], [0.62, 0.4, 0.75], [0.6, 0.36, 1.02], [0.4, 0.3, 1.18], [0.24, 0.24, 1.24]]
const BOXY := 3.4             # 2 = round, more = squarer

static var _bodies := {}
static var _limb_mesh := {}
static var _patch: ArrayMesh

var pose := "idle"            # idle, give, happy, angry, shield, dance, sad, think, selfie
var style := 0                # which dance
var beat := 0.0
var energy := 0.0             # 0..1 how hard an idle customer grooves
var look_at_x := 0.0          # -1..1 where the eyes go
var look_at_y := 0.0
var hips := 0.46              # leg length; short behind the counter, where nobody sees them
var _look := -1
var _mat: ShaderMaterial
var _face_mat: ShaderMaterial
var _root: Node3D
var _body: MeshInstance3D
var _face: MeshInstance3D
var _limbs := []              # left arm, right arm, left leg, right leg
var _phone: MeshInstance3D    # for the selfie
var crown: MeshInstance3D     # the king of customers
var _mood := "soft"
var _hand := [Vector3(-0.9, 1, 0.3), Vector3(0.9, 1, 0.3)]
var _t := randf() * 3.0
var _red := 0.0
var _kick := 0.0


func _init() -> void:
	_mat = Kit.fresh_material()
	_root = Node3D.new()
	add_child(_root)
	_body = MeshInstance3D.new()
	_body.material_override = _mat
	_root.add_child(_body)
	_face_mat = ShaderMaterial.new()
	_face_mat.shader = preload("res://assets/shaders/face.gdshader")
	_face_mat.set_shader_parameter("faces", preload("res://assets/faces.png"))
	if _patch == null:
		_patch = _face_patch()
	_face = MeshInstance3D.new()
	_face.mesh = _patch
	_face.material_override = _face_mat
	_body.add_child(_face)
	for i in 4:
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/noodle.gdshader")
		var mi := MeshInstance3D.new()
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
		_root.add_child(mi)
		_limbs.append(mi)
	_phone = MeshInstance3D.new()
	_phone.mesh = Goods.mesh("phone")
	_phone.material_override = Kit.material()
	_phone.scale = Vector3.ONE * 0.5
	_phone.rotation = Vector3(-0.2, PI - 0.5, 0)
	_root.add_child(_phone)
	crown = MeshInstance3D.new()
	crown.mesh = _crown_mesh()
	crown.material_override = Kit.material()
	crown.position = HEAD + Vector3(0.05, 0.62, 0)
	crown.rotation.z = -0.12
	crown.visible = false
	_body.add_child(crown)


## Black back dancer.
func as_shadow() -> void:
	_face.visible = false
	_mat.set_shader_parameter("silhouette", 1.0)
	for l in _limbs:
		l.material_override.set_shader_parameter("silhouette", 1.0)


func dress(look: int) -> void:
	_look = look
	scale = Vector3.ONE * float(SIZE.get(look, 1.0))
	var c: Array = LOOKS[look]
	if not _bodies.has(look):
		_bodies[look] = _build(look)
	_body.mesh = _bodies[look]
	for i in 4:
		_limbs[i].mesh = _limb(c[0] if i < 2 else c[1], c[2] if i < 2 else SHOE, i >= 2)
		_limbs[i].visible = look != GHOST or i < 2
	mood("soft")
	anger(0.0)


func mood(m: String) -> void:
	_mood = m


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
			l = Vector3(-0.42, 2.27 + 0.03 * sin(_t * 30.0), 1.02)
			r = Vector3(0.42, 2.2 + 0.03 * sin(_t * 33.0), 1.02)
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
		"selfie":   # phone up high, chin down
			r = Vector3(1.05, 2.45, 0.95)
			l = Vector3(-0.62, 2.0, 0.75)
			rot.z = -0.16
			rot.y = 0.25
		"think":   # scratching the head
			l = Vector3(-0.75, 2.75 + 0.05 * sin(_t * 12.0), 0.35)
			r = Vector3(0.55, 1.05, 0.9)
			rot.z = 0.06
		"dance":
			stretch = 0.93 + 0.13 * hop
			match style % 6:
				0:   # arms in the air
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
	if pose != "shield":   # around the head, not through it
		l.x *= 1.25 if l.y > 1.5 else 1.0
		r.x *= 1.25 if r.y > 1.5 else 1.0
	l.y += hips - 0.46
	r.y += hips - 0.46
	if _look == GHOST:
		pos.y += 0.25 + 0.1 * sin(_t * 2.0)
	stretch += _kick * 0.16
	var k := 1.0 - exp(-(26.0 if pose == "dance" else 16.0) * delta)
	_root.position = _root.position.lerp(pos, k)
	_root.rotation = rot if pose == "dance" and style % 6 in [2, 4] else Vector3(lerp_angle(_root.rotation.x, rot.x, k), lerp_angle(_root.rotation.y, 0.0, k), lerp_angle(_root.rotation.z, rot.z, k))
	_body.position.y = hips
	_body.scale = Vector3(2.0 - stretch, stretch, 2.0 - stretch)
	_hand[0] = _hand[0].lerp(l, k)
	_hand[1] = _hand[1].lerp(r, k)
	_phone.visible = pose == "selfie"
	_phone.position = _hand[1] + Vector3(0, 0.22, 0.05)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_bend(i, Vector3(0.55 * s, hips + stretch, 0), _hand[i], Vector3(0.8 * s, -0.3, 0.05), 1.22)
		_bend(i + 2, Vector3(0.32 * s, hips - 0.1, 0), feet[i], Vector3(0.1 * s, 0, 0.3), hips * 0.98)
	_face_mat.set_shader_parameter("cell", float(CELL[_expression()]))
	_face_mat.set_shader_parameter("look", Vector2(look_at_x * 0.05, -look_at_y * 0.06 - 0.02 * hop * energy))
	for m in [_mat, _limbs[0].material_override, _limbs[1].material_override]:
		m.set_shader_parameter("tint", Color(1, 0.05, 0.03))
		m.set_shader_parameter("tint_amount", _red * (0.62 + 0.12 * sin(_t * 18.0)))


func _expression() -> String:
	match pose:
		"shield": return "ouch"
		"dance": return "wow" if fmod(beat, 4.0) < 2.0 else "happy"
		"angry": return "angry"
		"sad": return "sad"
	if _red > 0.45:
		return "angry"
	return "blink" if _mood in ["soft", "calm"] and fmod(_t, 2.7) < 0.12 else _mood


## Bend a limb: shoulder a, hand b, it sags towards out when the hand is close.
func _bend(i: int, a: Vector3, b: Vector3, out: Vector3, length: float) -> void:
	var slack := sqrt(maxf(length * length - a.distance_squared_to(b), 0.02))
	var m: ShaderMaterial = _limbs[i].material_override
	m.set_shader_parameter("p0", a)
	m.set_shader_parameter("p1", (a + b) * 0.5 + out.normalized() * slack * 0.75)
	m.set_shader_parameter("p2", b)


# ---------------------------------------------------------------- meshes

static func _crown_mesh() -> ArrayMesh:
	var k := Kit.new()
	var gold := Color(1, 0.8, 0.2)
	k.lathe([[0.42, 0.0, gold], [0.46, 0.05, gold], [0.44, 0.2, gold]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.9)), Vector3.ZERO), 10)
	for i in 5:
		var a := TAU * i / 5.0 + PI * 0.5
		var at := Vector3(cos(a) * 0.4, 0.18, sin(a) * 0.36)
		k.lathe([[0.15, 0, gold], [0.02, 0.3, gold]], Transform3D(Basis.IDENTITY, at), 4)
		k.ball(at + Vector3(0, 0.32, 0), Vector3.ONE * 0.06, Color(1, 0.35, 0.55), 6)
	return k.mesh()


## A straight tube of six sides; the shader bends it. Sleeve, bare arm and fist, or trouser leg and shoe.
static func _limb(cloth: Color, end: Color, leg: bool) -> ArrayMesh:
	var key := [cloth, end, leg]
	if not _limb_mesh.has(key):
		var r := 0.19 if leg else 0.14
		var prof := [[0.0, r * 0.87, -0.07, cloth]]     # [t along, radius, extra length past the end, colour]
		for t in [0.0, 0.12, 0.25, 0.38, 0.5, 0.62, 0.72, 0.721, 0.85, 1.0]:
			var sleeve: bool = t < 0.7205 or leg
			prof.append([t, r * (lerpf(1.4, 1.3, t / 0.72) if sleeve and not leg else 1.0), 0.0, cloth if sleeve else end])
		for i in 6:
			var a := PI * i / 5.0
			prof.append([1.0, maxf(0.002, sin(a) * 0.2), -cos(a) * 0.2 + 0.05, end])
		var rings := []
		var cols := []
		for p in prof:
			var ring := PackedVector3Array()
			for j in 6:
				ring.append(Vector3(cos(TAU * j / 6.0) * p[1], p[0] * 2.0 + p[2], sin(TAU * j / 6.0) * p[1]))
			rings.append(ring)
			cols.append(p[3])
		var k := Kit.new()
		k.loft(rings, cols)
		for i in k.v.size():   # split "along" into curve place (uv) + offset
			var t := clampf(k.v[i].y / 2.0, 0.0, 1.0)
			if i >= 11 * 6 and i != k.v.size() - 2:
				t = 1.0
			k.uv[i] = Vector2(t, 0)
			k.v[i].y -= t * 2.0
		_limb_mesh[key] = k.mesh()
	return _limb_mesh[key]


## A flat patch in front of the head; the expression is a texture on it.
static func _face_patch() -> ArrayMesh:
	var k := Kit.new()
	for j in 3:
		for i in 9:
			var u := Vector2(i / 8.0, j / 2.0)
			var x := lerpf(-0.5, 0.5, u.x)
			k.v.append(Vector3(x, lerpf(2.1, 1.6, u.y), HEAD.z + HEAD_R.z * minf(1.0, 1.25 - pow(absf(x / HEAD_R.x), 3.0) * 0.45) + 0.02))
			k.n.append(Vector3(0, 0, 1))
			k.c.append(Color.WHITE)
			k.uv.append(u)
	for j in 2:
		for i in 8:
			var a := j * 9 + i
			k.idx.append_array([a, a + 1, a + 9, a + 1, a + 10, a + 9])
	return k.mesh()


## Darker and a little redder towards the bottom of the part added since vertex s.
static func _fade(k: Kit, s: int) -> void:
	var lo := INF
	var hi := -INF
	for i in range(s, k.v.size()):
		lo = minf(lo, k.v[i].y)
		hi = maxf(hi, k.v[i].y)
	for i in range(s, k.v.size()):
		var t := 1.0 - (k.v[i].y - lo) / maxf(0.01, hi - lo)
		k.c[i] *= Color(1.0 - 0.15 * t, 1.0 - 0.27 * t, 1.0 - 0.2 * t)


static func _orb(k: Kit, at: Vector3, r: Vector3, col: Color, seg := 6) -> void:
	var s := k.v.size()
	k.ball(at, r, col, seg)
	_fade(k, s)


## Same, placed and sized in units of the head.
static func _lock(k: Kit, u: Vector3, r: Vector3, col: Color) -> void:
	_orb(k, HEAD + u * HEAD_R * 1.06, r * HEAD_R * 1.12, col)


## Eight-sided tube through rows of [half width, half depth, height].
static func _tube(k: Kit, rows: Array, col: Color, at := Vector3.ZERO, boxy := BOXY) -> void:
	var s := k.v.size()
	var rings := []
	var cols := []
	for r in rows:
		var ring := PackedVector3Array()
		for j in 8:
			var a := TAU * (j + 0.5) / 8.0
			ring.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 2.0 / boxy) * r[0], r[2], signf(sin(a)) * pow(absf(sin(a)), 2.0 / boxy) * r[1]))
		rings.append(ring)
		cols.append(col)
	k.loft(rings, cols, Transform3D(Basis.IDENTITY, at))
	_fade(k, s)


## A flat piece lying on the chest from height y0 to y1: ties, stripes, open jackets, badges.
static func _strip(k: Kit, x0: float, y0: float, w0: float, x1: float, y1: float, w1: float, col: Color, off := 0.02, steps := 5) -> void:
	var nx := 2 if maxf(w0, w1) < 0.15 else 8
	var s := k.v.size()
	for i in steps + 1:
		var t := float(i) / steps
		var y := lerpf(y0, y1, t)
		var g := Vector2(TORSO[-1][0], TORSO[-1][1])
		for q in range(1, TORSO.size()):
			if y <= TORSO[q][2]:
				var u := clampf((y - TORSO[q - 1][2]) / (TORSO[q][2] - TORSO[q - 1][2]), 0.0, 1.0)
				g = Vector2(lerpf(TORSO[q - 1][0], TORSO[q][0], u), lerpf(TORSO[q - 1][1], TORSO[q][1], u))
				break
		for j in nx + 1:
			var x := lerpf(x0, x1, t) + (2.0 * j / nx - 1.0) * lerpf(w0, w1, t)
			var bulge := minf(1.0, pow(maxf(0.0, 1.0 - pow(minf(1.0, absf(x) / g.x), BOXY)), 1.0 / BOXY) + 0.03)
			k.v.append(Vector3(x, y, g.y * bulge + off))
			k.n.append(Vector3(0, 0, 1))
			k.c.append(col)
			k.uv.append(Vector2.ZERO)
	for i in steps:
		for j in nx:
			var a := s + i * (nx + 1) + j
			k.idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])


## Square hair for a square head: a lid, and a back that hangs down to low.
static func _hair(k: Kit, col: Color, low := -0.12) -> void:
	_tube(k, [[0.6, 0.55, 0.33], [0.62, 0.57, 0.46], [0.5, 0.46, 0.68]], col, HEAD)
	_tube(k, [[0.56, 0.32, low], [0.61, 0.38, 0.05], [0.61, 0.38, 0.45]], col, HEAD + Vector3(0, 0, -0.19))


static func _cap(k: Kit, col: Color) -> void:
	_tube(k, [[0.62, 0.57, 0.24], [0.64, 0.59, 0.42], [0.56, 0.5, 0.66], [0.3, 0.28, 0.78]], col, HEAD, 3.2)


static func _build(look: int) -> ArrayMesh:
	var k := Kit.new()
	var shirt: Color = LOOKS[look][0]
	var pants: Color = LOOKS[look][1]
	var skin: Color = LOOKS[look][2]
	if look == GHOST:   # no legs, just a hem
		_tube(k, [[0.66, 0.46, -0.42], [0.6, 0.42, -0.1], [0.56, 0.38, 0.2]], pants)
	else:
		_tube(k, [[0.4, 0.29, -0.32], [0.45, 0.31, -0.09]], pants)
	_tube(k, TORSO, shirt)
	_tube(k, [[0.15, 0.14, 1.1], [0.14, 0.13, 1.5]], skin.darkened(0.1), Vector3.ZERO, 2.0)
	_tube(k, [[0.3, 0.28, -0.6], [0.44, 0.42, -0.5], [0.53, 0.5, -0.2], [0.56, 0.5, 0.25], [0.5, 0.44, 0.52], [0.3, 0.28, 0.6]], skin, HEAD, 3.6)
	k.slab(PackedVector2Array([Vector2(-0.075, -0.17), Vector2(0.075, -0.17), Vector2(0.05, 0.12), Vector2(-0.05, 0.12)]), 0.26, 0.03, skin.lerp(Color(0.95, 0.3, 0.2), 0.35), Transform3D(Basis.from_euler(Vector3(-0.2, 0, 0)), HEAD + Vector3(0, 0, 0.52)))
	for s in [-1.0, 1.0]:
		_orb(k, HEAD + Vector3(0.605 * s, -0.06, -0.04), Vector3(0.095, 0.16, 0.11), skin)
	match look:
		0:   # office worker: quiff, tie, badge
			var h := Color(0.17, 0.15, 0.2)
			var tie := Color(0.8, 0.25, 0.28)
			_hair(k, h)
			k.slab(PackedVector2Array([Vector2(-0.5, 0.4), Vector2(0.56, 0.36), Vector2(0.72, 0.64), Vector2(0.4, 0.86), Vector2(-0.4, 0.7)]), 0.55, 0.09, h.lightened(0.05), Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), HEAD + Vector3(0, 0, 0.33)))
			_strip(k, 0, 1.12, 0.055, 0, 1.0, 0.045, tie, 0.05)
			_strip(k, 0, 1.0, 0.05, 0, 0.42, 0.09, tie, 0.03)
			_strip(k, 0, 0.42, 0.09, 0, 0.32, 0.01, tie, 0.03, 2)
			for s in [-1.0, 1.0]:
				_strip(k, 0.12 * s, 1.2, 0.09, 0.16 * s, 1.06, 0.05, WHITE.darkened(0.08), 0.05, 2)
			_strip(k, 0.29, 0.86, 0.09, 0.29, 0.74, 0.09, Color(0.35, 0.55, 0.85), 0.03, 2)
		1:   # student: two buns, hoodie
			var h := Color(0.36, 0.2, 0.16)
			_hair(k, h, -0.3)
			for s in [-1.0, 1.0]:
				_lock(k, Vector3(0.72 * s, 1.0, -0.1), Vector3(0.42, 0.44, 0.46), h)
			_tube(k, [[0.3, 0.3, 1.02], [0.4, 0.38, 1.12], [0.27, 0.28, 1.24]], shirt.lightened(0.12))
			for s in [-1.0, 1.0]:
				_strip(k, 0.1 * s, 1.0, 0.02, 0.12 * s, 0.68, 0.02, WHITE, 0.06, 3)
			_strip(k, 0, 0.42, 0.26, 0, 0.12, 0.32, shirt.darkened(0.12), 0.02, 2)
		2:   # courier: cap, reflective vest
			var c := Color(1, 0.78, 0.2)
			_hair(k, Color(0.15, 0.11, 0.12), -0.2)
			_cap(k, c)
			k.slab(Kit.rrect(0.95, 0.5, 0.2), 0.07, 0.03, c.darkened(0.12), Transform3D(Basis.from_euler(Vector3(PI * 0.5 + 0.15, 0, 0)), HEAD + Vector3(0, 0.26, 0.56)))
			_strip(k, 0, 1.18, 0.12, 0, -0.1, 0.12, WHITE)
			for s in [-1.0, 1.0]:
				_strip(k, 0.28 * s, 1.1, 0.05, 0.3 * s, -0.08, 0.05, Color(1, 0.95, 0.6), 0.03)
		3:   # painter: bob, beret, glasses, cardigan
			var h := Color(0.93, 0.66, 0.3)
			var red := Color(0.82, 0.22, 0.28)
			_hair(k, h, -0.5)
			for s in [-1.0, 1.0]:
				_lock(k, Vector3(0.92 * s, -0.35, -0.1), Vector3(0.26, 0.7, 0.55), h)
			_lock(k, Vector3(0.16, 1.02, -0.06), Vector3(1.05, 0.3, 1.0), red)
			_lock(k, Vector3(0.16, 1.32, -0.06), Vector3(0.08, 0.12, 0.08), red)
			_strip(k, 0, 1.2, 0.1, 0, -0.1, 0.2, Color(0.3, 0.78, 0.72))
			for i in 3:
				_strip(k, 0.27, 0.86 - i * 0.3, 0.025, 0.28, 0.81 - i * 0.3, 0.025, WHITE, 0.035, 1)
			var g := Color(0.3, 0.35, 0.6)
			for s in [-1.0, 1.0]:
				k.pipe(Kit.arc(Vector3(0.25 * s, 1.895, 0.59), Vector2(0.2, 0.2), 0, 360, 8), 0.026, g)
				k.pipe([Vector3(0.45 * s, 1.895, 0.59), Vector3(0.58 * s, 1.91, 0)], 0.02, g)
			k.pipe([Vector3(-0.05, 1.895, 0.6), Vector3(0.05, 1.895, 0.6)], 0.022, g)
		4:   # nurse: cap, pen pocket
			_hair(k, Color(0.2, 0.13, 0.15), -0.42)
			_lock(k, Vector3(0, 0.75, -0.95), Vector3(0.5, 0.5, 0.5), Color(0.2, 0.13, 0.15))
			var cap := Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0)), HEAD + Vector3(0, 0.67, 0.16))
			var cross := Color(0.88, 0.25, 0.3)
			k.slab(PackedVector2Array([Vector2(-0.3, -0.13), Vector2(0.3, -0.13), Vector2(0.36, 0.16), Vector2(-0.36, 0.16)]), 0.2, 0.04, WHITE, cap)
			k.slab(Kit.rrect(0.16, 0.05, 0.01), 0.04, 0.01, cross, cap * Transform3D(Basis.IDENTITY, Vector3(0, 0.01, 0.11)))
			k.slab(Kit.rrect(0.05, 0.16, 0.01), 0.04, 0.01, cross, cap * Transform3D(Basis.IDENTITY, Vector3(0, 0.01, 0.11)))
			for s in [-1.0, 1.0]:
				_strip(k, 0.16 * s, 1.2, 0.05, 0.02 * s, 0.86, 0.05, WHITE, 0.03, 3)
			_strip(k, 0.28, 0.74, 0.1, 0.28, 0.55, 0.1, shirt.darkened(0.12), 0.025, 2)
			_strip(k, 0.24, 0.8, 0.015, 0.24, 0.62, 0.015, cross, 0.04, 1)
		5:   # grandpa: white sides, moustache, scarf
			var w := Color(0.9, 0.89, 0.88)
			var scarf := Color(0.75, 0.25, 0.25)
			for s in [-1.0, 1.0]:
				_lock(k, Vector3(0.94 * s, 0.22, -0.2), Vector3(0.26, 0.46, 0.6), w)
				_orb(k, HEAD + Vector3(0.12 * s, -0.22, 0.5), Vector3(0.17, 0.075, 0.09), w)
			_lock(k, Vector3(0, 0.45, -0.62), Vector3(0.9, 0.6, 0.5), w)
			_strip(k, 0, 1.22, 0.07, 0, 0.66, 0.015, WHITE)
			_tube(k, [[0.24, 0.24, 1.06], [0.36, 0.35, 1.15], [0.24, 0.24, 1.27]], scarf)
			_strip(k, 0.16, 1.1, 0.09, 0.2, 0.62, 0.1, scarf, 0.05, 3)
		6:   # long hair, beanie, backpack
			var h := Color(0.5, 0.2, 0.26)
			_hair(k, h, -0.68)
			for s in [-1.0, 1.0]:
				_lock(k, Vector3(0.88 * s, -0.75, -0.15), Vector3(0.26, 1.0, 0.5), h)
				_strip(k, 0.3 * s, 1.16, 0.05, 0.36 * s, 0.35, 0.05, Color(0.35, 0.25, 0.3), 0.04)
			_cap(k, Color(0.95, 0.5, 0.45))
			_tube(k, [[0.65, 0.6, 0.22], [0.67, 0.62, 0.3], [0.65, 0.6, 0.38]], Color(0.99, 0.66, 0.6), HEAD, 3.2)
			_orb(k, HEAD + Vector3(0, 0.84, -0.06), Vector3(0.17, 0.17, 0.17), WHITE)
		7:   # curls, headphones
			var h := Color(0.13, 0.1, 0.12)
			_hair(k, h, 0.0)
			_lock(k, Vector3(0, 0.95, -0.1), Vector3(0.75, 0.42, 0.75), h)
			k.pipe(Kit.arc(HEAD + Vector3(0, 0, -0.05), Vector2(0.68, 0.86), 0, 180, 8), 0.05, Color(0.92, 0.9, 0.95))
			for s in [-1.0, 1.0]:
				_orb(k, HEAD + Vector3(0.66 * s, -0.02, -0.03), Vector3(0.13, 0.21, 0.2), Color(0.92, 0.36, 0.4), 8)
			_strip(k, 0, 0.92, 0.42, 0, 0.72, 0.42, WHITE, 0.015, 2)
		GHOST:   # an old shopkeeper: flat cap, apron
			var c := Color(0.45, 0.66, 0.92)
			_hair(k, Color(0.9, 0.97, 1), -0.2)
			_cap(k, c)
			k.slab(Kit.rrect(0.9, 0.4, 0.18), 0.07, 0.03, c.darkened(0.12), Transform3D(Basis.from_euler(Vector3(PI * 0.5 + 0.2, 0, 0)), HEAD + Vector3(0, 0.25, 0.5)))
			_strip(k, 0, 0.82, 0.3, 0, -0.1, 0.42, Color(0.95, 0.99, 1))
		CLERK:   # that's you: green apron, name tag
			var h := Color(0.33, 0.2, 0.15)
			var green := Color(0.2, 0.62, 0.4)
			_hair(k, h, -0.1)
			for i in 3:
				k.box(HEAD + Vector3(-0.3 + i * 0.3, 0.52 - 0.05 * absf(i - 1.0), 0.42), Vector3(0.36, 0.26, 0.26), 0.08, h.lightened(0.04), Vector3(0.1, 0, 0.35 - i * 0.3))
			_strip(k, 0, 0.88, 0.3, 0, -0.1, 0.44, green)
			for s in [-1.0, 1.0]:
				_strip(k, 0.24 * s, 1.17, 0.04, 0.27 * s, 0.86, 0.04, green, 0.03, 3)
			_strip(k, 0.2, 0.72, 0.09, 0.2, 0.62, 0.09, WHITE, 0.04, 1)
			_strip(k, 0, 0.36, 0.24, 0, 0.1, 0.24, green.darkened(0.12), 0.035, 2)
		10:   # selfie: pink bob, cat ears, overalls
			var h := Color(1, 0.5, 0.68)
			var ink := Color(0.2, 0.15, 0.25)
			_hair(k, h, -0.42)
			for s in [-1.0, 1.0]:
				_lock(k, Vector3(0.93 * s, -0.3, 0.0), Vector3(0.27, 0.62, 0.62), h)
				k.slab(PackedVector2Array([Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0.05 * s, 0.34)]), 0.14, 0.03, ink, Transform3D(Basis.IDENTITY, HEAD + Vector3(0.36 * s, 0.62, 0.0)))
				k.slab(PackedVector2Array([Vector2(-0.09, 0.03), Vector2(0.09, 0.03), Vector2(0.03 * s, 0.22)]), 0.05, 0.01, h.lightened(0.35), Transform3D(Basis.IDENTITY, HEAD + Vector3(0.36 * s, 0.62, 0.07)))
				_strip(k, 0.27 * s, 1.14, 0.05, 0.27 * s, 0.8, 0.05, pants, 0.03, 3)
			k.box(HEAD + Vector3(0, 0.45, 0.5), Vector3(1.0, 0.26, 0.2), 0.08, h.lightened(0.05))
			_strip(k, 0, 0.84, 0.34, 0, -0.1, 0.46, pants, 0.025)
			_strip(k, 0, 0.6, 0.13, 0, 0.4, 0.13, pants.darkened(0.14), 0.04, 2)
		11:   # kid: frog hat, overalls
			var frog := Color(0.45, 0.8, 0.4)
			_hair(k, Color(0.3, 0.19, 0.14), -0.15)
			_cap(k, frog)
			for s in [-1.0, 1.0]:
				_orb(k, HEAD + Vector3(0.32 * s, 0.76, 0.28), Vector3(0.2, 0.2, 0.18), frog, 8)
				k.ball(HEAD + Vector3(0.32 * s, 0.79, 0.42), Vector3(0.13, 0.13, 0.07), WHITE, 8)
				k.ball(HEAD + Vector3(0.32 * s, 0.79, 0.48), Vector3(0.06, 0.07, 0.04), Color(0.1, 0.07, 0.15), 8)
				_strip(k, 0.27 * s, 1.14, 0.06, 0.27 * s, 0.76, 0.06, pants, 0.03, 3)
			_strip(k, 0, 0.8, 0.34, 0, -0.1, 0.46, pants, 0.025)
			_strip(k, 0, 0.58, 0.16, 0, 0.34, 0.16, Color(1, 0.85, 0.35), 0.04, 2)
		12:   # football: buzz cut, headband, number 7
			_tube(k, [[0.575, 0.52, 0.3], [0.585, 0.53, 0.46], [0.42, 0.38, 0.65]], Color(0.2, 0.14, 0.13), HEAD, 3.4)
			_tube(k, [[0.6, 0.545, 0.26], [0.61, 0.555, 0.32], [0.6, 0.545, 0.4]], WHITE, HEAD, 3.4)
			_strip(k, 0, 0.88, 0.2, 0, 0.77, 0.2, WHITE, 0.03, 1)
			_strip(k, 0.13, 0.78, 0.065, -0.04, 0.32, 0.065, WHITE, 0.03, 3)
			for s in [-1.0, 1.0]:
				_strip(k, 0.12 * s, 1.21, 0.07, 0.02 * s, 1.03, 0.05, WHITE, 0.04, 2)
	return k.mesh()
