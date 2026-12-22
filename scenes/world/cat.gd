extends Node3D
## The shop cat, your helper. Sits at the end of the counter, eats the fish the customers bring and, when
## it has had enough, raises a paw: tap it and it dashes over the counter punching barcodes.
## Origin = where it sits, facing the camera.

const Kit := preload("res://scenes/world/kit.gd")
const INK := Color(0.12, 0.08, 0.17)
const WHITE := Color(1, 0.98, 0.94)
const PINK := Color(1, 0.55, 0.65)
const GREEN := Color(0.2, 0.68, 0.42)      # the shop's own green, like the clerk's apron
const GOLD := Color(1, 0.8, 0.25)
const NECK := Vector3(0, 1.04, 0.12)
const SHOULDER := Vector3(0.17, 0.5, 0.27)
## fur, second colour (stripes, patches), belly and muzzle, eyes (dark fur needs a light iris)
const COATS := {
	"cheese": [Color(1, 0.68, 0.3), Color(0.92, 0.47, 0.14), WHITE, INK],
	"tuxedo": [Color(0.27, 0.24, 0.38), Color(0.19, 0.16, 0.28), WHITE, Color(1, 0.86, 0.35)],
	"calico": [WHITE, Color(1, 0.62, 0.28), WHITE, INK],
	"space": [Color(0.6, 0.45, 0.98), Color(0.35, 0.92, 0.95), Color(0.93, 0.86, 1), Color(0.5, 1, 0.95)],
}

var beat := 0.0
var energy := 0.0            # 0..1 how hard it grooves
var party := 0.0
var look_at_p := Vector2.ZERO   # -1..1 where it looks
var awake := 0.0             # seconds until it falls asleep again
var happy := 0.0             # seconds of smiling eyes
var ready_up := false        # paw up, waiting for your tap
var _coat := ""
var _body: MeshInstance3D
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _paw: MeshInstance3D
var _eyes := []              # open, happy/closed
var _t := randf() * 5.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hop := 1.0              # 0..1 while in the air
var _hop_time := 0.36
var _hop_high := 1.3
var _squash := 0.0
var _nod := Vector3.ZERO
var _raise := 0.0            # 0..1 paw up


func _init() -> void:
	_body = MeshInstance3D.new()
	_head = MeshInstance3D.new()
	_tail = MeshInstance3D.new()
	_paw = MeshInstance3D.new()
	for m in [_body, _head, _tail, _paw]:
		m.material_override = Kit.material()
		add_child(m)
	for i in 2:
		var e := MeshInstance3D.new()
		e.material_override = Kit.material()
		_head.add_child(e)
		_eyes.append(e)
	_head.position = NECK
	_tail.position = Vector3(0.34, 0.12, -0.2)
	_paw.position = SHOULDER
	dress("cheese")


func dress(coat: String) -> void:
	if coat == _coat or not COATS.has(coat):
		return
	_coat = coat
	var c: Array = COATS[coat]
	_body.mesh = _body_mesh(c)
	_head.mesh = _head_mesh(c)
	_eyes[0].mesh = _eye_mesh(c, false)
	_eyes[1].mesh = _eye_mesh(c, true)
	var k := Kit.new()
	k.pipe([Vector3.ZERO, Vector3(0.24, 0.0, 0.06), Vector3(0.42, 0.14, 0.12), Vector3(0.44, 0.38, 0.14), Vector3(0.36, 0.56, 0.12)], [0.1, 0.11, 0.11, 0.105, 0.1], c[0], Transform3D.IDENTITY, 8)
	k.pipe([Vector3(0.375, 0.53, 0.123), Vector3(0.33, 0.62, 0.11), Vector3(0.28, 0.67, 0.1)], [0.105, 0.09, 0.03], c[1], Transform3D.IDENTITY, 8)
	_tail.mesh = k.mesh()
	k = Kit.new()
	k.pipe([Vector3(0, 0.04, 0), Vector3(0.0, -0.18, 0.06), Vector3(0, -0.38, 0.12)], [0.11, 0.1, 0.1], c[0], Transform3D.IDENTITY, 8)
	k.ball(Vector3(0, -0.42, 0.16), Vector3(0.125, 0.095, 0.15), c[2], 10)
	for x in [-0.055, 0.0, 0.055]:   # toe beans, seen when the paw is up
		k.ball(Vector3(x, -0.505, 0.19), Vector3(0.022, 0.012, 0.026), PINK, 6)
	_paw.mesh = k.mesh()


static func _body_mesh(c: Array) -> ArrayMesh:
	var k := Kit.new()
	var fur: Color = c[0]
	var flat := Transform3D(Basis.from_scale(Vector3(1, 1, 0.86)), Vector3.ZERO)
	k.lathe([[0.34, 0.0, fur], [0.47, 0.07, fur], [0.5, 0.22, fur], [0.43, 0.46, fur], [0.31, 0.7, fur], [0.24, 0.8, fur]], flat, 12)
	k.ball(Vector3(0, 0.42, 0.22), Vector3(0.31, 0.3, 0.23), c[2], 10)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(0.37 * s, 0.2, 0.08), Vector3(0.2, 0.22, 0.29), c[1] if fur == WHITE and s > 0.0 else fur, 10)
		k.ball(Vector3(0.37 * s, 0.06, 0.36), Vector3(0.12, 0.075, 0.16), c[2], 8)
	k.pipe([Vector3(-0.17, 0.54, 0.27), Vector3(-0.17, 0.32, 0.33), Vector3(-0.17, 0.12, 0.39)], [0.11, 0.1, 0.1], fur, Transform3D.IDENTITY, 8)
	k.ball(Vector3(-0.17, 0.08, 0.43), Vector3(0.125, 0.095, 0.15), c[2], 10)
	# neckerchief in the shop's green, with a bell
	k.lathe([[0.28, 0.64, GREEN], [0.36, 0.69, GREEN], [0.33, 0.77, GREEN]], flat, 12)
	k.slab(PackedVector2Array([Vector2(-0.22, 0.0), Vector2(0, -0.27), Vector2(0.22, 0.0)]), 0.05, 0.015, GREEN.lightened(0.08), Transform3D(Basis.from_euler(Vector3(-0.22, 0, 0)), Vector3(0, 0.71, 0.35)))
	k.ball(Vector3(0, 0.65, 0.43), Vector3.ONE * 0.075, GOLD, 8)
	return k.mesh()


static func _head_mesh(c: Array) -> ArrayMesh:
	var k := Kit.new()
	var fur: Color = c[0]
	var two: Color = c[1]
	var patchy := fur == WHITE
	k.ball(Vector3.ZERO, Vector3(0.55, 0.45, 0.45), fur, 14)
	for s in [-1.0, 1.0]:
		k.ball(Vector3(0.27 * s, -0.13, 0.08), Vector3(0.29, 0.25, 0.33), fur, 10)
		var tilt := Basis.from_euler(Vector3(-0.1, 0, -0.38 * s))
		var ear: Color = two if patchy and s > 0.0 else fur
		k.lathe([[0.21, 0.0, ear], [0.15, 0.16, ear], [0.03, 0.36, ear]], Transform3D(tilt * Basis.from_scale(Vector3(1, 1, 0.62)), Vector3(0.31 * s, 0.27, 0.02)), 6)
		k.lathe([[0.13, 0.03, PINK], [0.015, 0.25, PINK]], Transform3D(tilt * Basis.from_scale(Vector3(1, 1, 0.45)), Vector3(0.31 * s, 0.28, 0.1)), 6)
		k.ball(Vector3(0.082 * s, -0.15, 0.4), Vector3(0.115, 0.085, 0.08), c[2], 10)
		k.ball(Vector3(0.37 * s, -0.13, 0.335), Vector3(0.075, 0.045, 0.03), Color(1, 0.6, 0.6), 8)
		k.pipe(Kit.arc(Vector3(0.05 * s, -0.135, 0.485), Vector2(0.05, 0.045), 190, 350, 4), 0.014, INK, Transform3D.IDENTITY, 4)
		if not patchy and fur.g > 0.6 or two.b > 0.9:   # cheek stripes
			for w in 2:
				k.pipe([Vector3(0.545 * s, -0.05 - w * 0.11, 0.12), Vector3(0.47 * s, -0.06 - w * 0.1, 0.27)], [0.018, 0.034], two, Transform3D.IDENTITY, 5)
	k.ball(Vector3(0, -0.085, 0.475), Vector3(0.05, 0.034, 0.03), PINK.darkened(0.08), 8)
	if patchy:
		k.ball(Vector3(0.22, 0.13, 0.05), Vector3(0.32, 0.33, 0.41), two, 12)
		k.ball(Vector3(-0.3, 0.17, -0.02), Vector3(0.24, 0.26, 0.36), Color(0.36, 0.3, 0.38), 12)
	elif fur.g > 0.6 or two.b > 0.9:
		for x in [-0.13, 0.0, 0.13]:
			k.pipe([Vector3(x, 0.24, 0.375), Vector3(x * 0.95, 0.35, 0.28), Vector3(x * 0.9, 0.43, 0.1)], [0.022, 0.04, 0.03], two, Transform3D.IDENTITY, 5)
	if two.b > 0.9 and fur.b > 0.9:   # from space: a small antenna
		k.pipe([Vector3(0, 0.42, 0), Vector3(0.03, 0.66, 0)], 0.02, two, Transform3D.IDENTITY, 5)
		k.ball(Vector3(0.03, 0.72, 0), Vector3.ONE * 0.085, two, 8)
	return k.mesh()


static func _eye_mesh(c: Array, closed: bool) -> ArrayMesh:
	var k := Kit.new()
	var iris: Color = c[3]
	for s in [-1.0, 1.0]:
		var x: float = 0.225 * s
		if closed:
			k.pipe(Kit.arc(Vector3(x, -0.01, 0.435), Vector2(0.09, 0.08), 15, 165, 5), 0.024, iris, Transform3D.IDENTITY, 5)
			continue
		k.ball(Vector3(x, 0.02, 0.4), Vector3(0.105, 0.13, 0.05), iris, 12)
		if iris != INK:
			k.ball(Vector3(x * 0.97, 0.015, 0.435), Vector3(0.062, 0.1, 0.03), INK, 10)
		k.ball(Vector3(x - 0.03, 0.07, 0.448), Vector3(0.036, 0.042, 0.018), WHITE, 8)
		k.ball(Vector3(x + 0.035, -0.035, 0.45), Vector3(0.018, 0.02, 0.012), WHITE, 6)
	return k.mesh()


func airborne() -> bool:
	return _hop < 1.0


## Jump to a place in the shop.
func leap(to: Vector3, time := 0.36, high := 1.3) -> void:
	_from = position
	_to = to
	_hop = 0.0
	_hop_time = time
	_hop_high = high
	awake = 6.0


func squash() -> void:
	_squash = 1.0


func _process(delta: float) -> void:
	_t += delta
	awake = maxf(0.0, awake - delta)
	happy = maxf(0.0, happy - delta)
	_squash = maxf(0.0, _squash - delta * 5.0)
	var lean := 0.0
	if _hop < 1.0:
		_hop = minf(1.0, _hop + delta / _hop_time)
		position = _from.lerp(_to, _hop) + Vector3(0, _hop_high * sin(_hop * PI), 0)
		lean = clampf(_from.x - _to.x, -1.0, 1.0) * 0.5 * sin(_hop * PI)
		if _hop >= 1.0:
			_squash = 1.0
	rotation.z = lean
	var up := absf(sin(beat * PI))
	var g := maxf(energy, party)
	var bob := 0.07 * absf(sin(_t * 7.0)) if ready_up else 0.0
	var s := 1.0 + 0.02 * sin(_t * 2.2) - 0.2 * sin(_squash * PI) + (0.5 - up) * 0.12 * g + bob
	_body.scale = Vector3(2.0 - s, s, 2.0 - s)
	var asleep := awake <= 0.0 and g < 0.2 and not ready_up
	var want := Vector3(0.3, 0.0, 0.12) if asleep else Vector3(-look_at_p.y * 0.25, look_at_p.x * 0.5, 0.0)
	if party > 0.4:
		want = Vector3(0.0, 0.3 * sin(beat * PI * 0.5), 0.36 * sin(beat * PI))
	elif ready_up:
		want = Vector3(0, 0, -0.1)
	elif g > 0.1:
		want.z += 0.16 * g * sin(beat * PI)
	_nod = _nod.lerp(want, 1.0 - exp(-9.0 * delta))
	_head.rotation = _nod
	_head.position.y = (NECK.y - (0.1 if asleep else 0.0)) * s
	_raise = move_toward(_raise, 1.0 if ready_up or _hop < 1.0 or party > 0.4 else 0.0, delta * 7.0)
	_paw.position.y = SHOULDER.y * s
	_paw.rotation = Vector3(-0.35 * _raise, 0, (2.2 + 0.35 * sin(_t * 9.0)) * _raise)
	_paw.scale = Vector3.ONE * (1.0 + 0.3 * _raise)
	_tail.rotation = Vector3(0, 0.25 * sin(_t * (1.2 if asleep else 3.5)), 0.12 * sin(_t * 2.1 + beat))
	var shut := asleep or happy > 0.0 or party > 0.4 or fmod(_t, 3.4) < 0.12
	_eyes[0].visible = not shut
	_eyes[1].visible = shut
