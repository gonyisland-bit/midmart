extends RefCounted
## The toy models on the counter. Origin = middle of the barcode, front = +Z, about 1 unit tall.
## Each mesh is built once and shared.

const Kit := preload("res://scenes/world/kit.gd")
const INK := Color(0.09, 0.06, 0.16)
const WHITE := Color(1, 0.99, 0.96)

static var _mesh := {}
static var _sticker := {}
static var _pupils: ArrayMesh
static var face_at := {}      # id -> [front z, eye height, eye gap]


static func mesh(id: String) -> ArrayMesh:
	if not _mesh.has(id):
		var k := Kit.new()
		face_at[id] = _build(id, k)
		_mesh[id] = k.mesh()
	return _mesh[id]


## A white label with bars; green after the scan.
static func sticker(seed_value: int, scanned: bool) -> ArrayMesh:
	var key := (seed_value % 6) * 2 + int(scanned)
	if not _sticker.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value % 6 + 11
		var k := Kit.new()
		k.plate(0, 0, 0.56, 0.32, 0.0, INK)
		k.plate(0, 0, 0.51, 0.27, 0.004, Color(0.45, 1, 0.62) if scanned else WHITE)
		var x := -0.215
		while x < 0.2:
			var w := rng.randi_range(1, 3) * 0.014
			k.plate(x + w * 0.5, 0, w, 0.21, 0.008, INK)
			x += w + rng.randi_range(1, 2) * 0.014
		_sticker[key] = k.mesh()
	return _sticker[key]


## A black dot with a spark.
static func _eye(k: Kit, at: Vector3, r: float) -> void:
	k.ball(at, Vector3(r, r * 1.32, r * 0.5), INK, 12)
	k.ball(at + Vector3(-0.3, 0.5, 0.42) * r, Vector3(0.33, 0.38, 0.2) * r, WHITE, 6)


static func pupils() -> ArrayMesh:
	if _pupils == null:
		var k := Kit.new()
		_eye(k, Vector3.ZERO, 0.07)
		_pupils = k.mesh()
	return _pupils


## Returns [front z of the barcode and eyes, eye height, half the gap between the eyes].
static func _build(id: String, k: Kit) -> Array:
	match id:
		"milk":
			var y := Color(1, 0.87, 0.36)
			var g := Color(0.3, 0.75, 0.38)
			k.lathe([[0.24, -0.42, y], [0.33, -0.36, y], [0.34, 0.12, y], [0.33, 0.3, y], [0.24, 0.5, y], [0.17, 0.6, y], [0.17, 0.64, g], [0.21, 0.64, g], [0.21, 0.76, g], [0.17, 0.79, g]])
			return [0.33, 0.29, 0.12]
		"onigiri":
			var tri := Kit.rounded(PackedVector2Array([Vector2(-0.52, -0.33), Vector2(0.52, -0.33), Vector2(0, 0.66)]), 0.17)
			k.slab(tri, 0.42, 0.12, Color(0.99, 0.98, 0.95))
			k.box(Vector3(0, -0.14, 0), Vector3(0.66, 0.42, 0.48), 0.05, Color(0.12, 0.2, 0.16))
			return [0.25, 0.23, 0.13]
		"chips":
			var o := Color(1, 0.52, 0.13)
			var rows := []
			var cols := []
			for r in [[-0.56, 0.03, 0.4], [-0.48, 0.03, 0.4], [-0.44, 0.1, 0.37], [-0.2, 0.2, 0.35], [0.15, 0.21, 0.35], [0.45, 0.11, 0.37], [0.5, 0.03, 0.4], [0.58, 0.03, 0.4]]:
				var ring := PackedVector3Array()
				for j in 18:
					var a := TAU * j / 18.0
					ring.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.6) * r[2], r[0], signf(sin(a)) * pow(absf(sin(a)), 0.7) * r[1]))
				rows.append(ring)
				cols.append(Color(1, 0.8, 0.3) if r[1] < 0.05 else o)
			k.loft(rows, cols)
			return [0.215, 0.3, 0.13]
		"ramen":
			var r := Color(0.93, 0.2, 0.2)
			k.lathe([[0.23, -0.4, WHITE], [0.27, -0.38, WHITE], [0.29, -0.24, WHITE], [0.29, -0.24, r], [0.36, 0.38, r], [0.36, 0.38, WHITE], [0.38, 0.46, WHITE], [0.41, 0.47, r.lightened(0.15)], [0.41, 0.52, r.lightened(0.15)], [0.3, 0.55, r.lightened(0.15)]])
			return [0.33, 0.27, 0.13]
		"coffee_can":
			var b := Color(0.16, 0.42, 0.93)
			var s := Color(0.8, 0.83, 0.9)
			k.lathe([[0.25, -0.44, s], [0.3, -0.38, s], [0.31, -0.35, b], [0.31, 0.42, b], [0.3, 0.45, s], [0.25, 0.52, s], [0.25, 0.55, s], [0.21, 0.55, s.darkened(0.2)], [0.21, 0.53, s.darkened(0.2)]])
			return [0.31, 0.27, 0.12]
		"sandwich":
			var bread := Color(0.98, 0.86, 0.62)
			var tri := Kit.rounded(PackedVector2Array([Vector2(-0.5, -0.36), Vector2(0.5, -0.36), Vector2(-0.5, 0.64)]), 0.08)
			for l in [[-0.16, bread, 1.0], [-0.05, Color(0.45, 0.82, 0.32), 1.08], [0.04, Color(0.95, 0.35, 0.3), 1.04], [0.15, bread, 1.0]]:
				k.slab(tri, 0.13, 0.04, l[1], Transform3D(Basis.from_scale(Vector3(l[2], l[2], 1)), Vector3(0, 0, l[0])))
			return [0.22, 0.2, 0.1]
		"bento":
			k.box(Vector3(0, 0.05, 0), Vector3(1.0, 0.86, 0.26), 0.12, Color(0.2, 0.14, 0.22))
			k.box(Vector3(-0.22, 0.28, 0.1), Vector3(0.5, 0.32, 0.12), 0.08, WHITE)
			k.ball(Vector3(0.24, 0.32, 0.12), Vector3(0.15, 0.13, 0.08), Color(1, 0.8, 0.2))
			k.ball(Vector3(-0.38, -0.12, 0.12), Vector3(0.09, 0.16, 0.08), Color(0.95, 0.42, 0.3))
			k.ball(Vector3(0.4, -0.05, 0.12), Vector3(0.09, 0.18, 0.08), Color(0.4, 0.8, 0.35))
			return [0.18, 0.3, 0.2]
		"choco":
			var p := Color(0.56, 0.24, 0.85)
			var br := Color(0.45, 0.24, 0.13)
			k.box(Vector3(0, 0.3, 0), Vector3(0.52, 0.62, 0.16), 0.05, br)
			for q in [Vector2(-0.12, 0.5), Vector2(0.12, 0.5)]:
				k.box(Vector3(q.x, q.y, 0.08), Vector3(0.19, 0.16, 0.06), 0.03, br.lightened(0.12))
			k.box(Vector3(0, -0.02, 0), Vector3(0.6, 0.76, 0.2), 0.05, p)
			k.box(Vector3(0, 0.36, 0), Vector3(0.62, 0.07, 0.21), 0.03, Color(0.85, 0.87, 0.95))
			return [0.105, 0.23, 0.12]
		"water":
			var w := Color(0.55, 0.88, 1)
			var l := Color(0.15, 0.6, 0.95)
			k.lathe([[0.22, -0.46, w], [0.27, -0.42, w], [0.27, -0.2, w], [0.28, -0.2, l], [0.28, 0.14, l], [0.27, 0.14, w], [0.27, 0.36, w], [0.13, 0.58, w], [0.12, 0.64, w], [0.15, 0.64, l], [0.15, 0.76, l], [0.12, 0.78, l]])
			return [0.27, 0.27, 0.11]
		"hot_coffee":
			var cup := Color(0.98, 0.95, 0.9)
			var sl := Color(0.72, 0.45, 0.25)
			k.lathe([[0.21, -0.45, cup], [0.23, -0.43, cup], [0.25, -0.22, cup], [0.27, -0.22, sl], [0.31, 0.18, sl], [0.3, 0.18, cup], [0.33, 0.42, cup], [0.37, 0.43, INK.lightened(0.15)], [0.37, 0.5, INK.lightened(0.15)], [0.31, 0.52, INK.lightened(0.15)], [0.29, 0.6, INK.lightened(0.15)]])
			return [0.3, 0.3, 0.11]
		"gold":
			var gold := Color(1, 0.8, 0.2)
			k.slab(Kit.rounded(PackedVector2Array([Vector2(-0.52, -0.33), Vector2(0.52, -0.33), Vector2(0, 0.66)]), 0.17), 0.42, 0.12, gold)
			k.box(Vector3(0, -0.14, 0), Vector3(0.66, 0.42, 0.48), 0.05, Color(0.93, 0.55, 0.1))
			for s in [Vector3(-0.42, 0.42, 0.16), Vector3(0.44, 0.24, 0.12), Vector3(0.26, 0.7, 0.1)]:   # twinkles
				for q in 2:
					k.slab(PackedVector2Array([Vector2(-0.13, 0), Vector2(0, -0.035), Vector2(0.13, 0), Vector2(0, 0.035)]), 0.04, 0.01, WHITE, Transform3D(Basis(Vector3.BACK, q * PI * 0.5), s))
			return [0.25, 0.23, 0.13]
		"cola":
			var brown := Color(0.36, 0.17, 0.14)
			var red := Color(0.98, 0.3, 0.45)
			k.lathe([[0.22, -0.46, brown], [0.28, -0.42, brown], [0.28, -0.2, brown], [0.3, -0.2, red], [0.3, 0.14, red], [0.28, 0.14, brown], [0.27, 0.36, brown], [0.13, 0.58, brown], [0.12, 0.64, WHITE], [0.17, 0.66, WHITE], [0.17, 0.78, WHITE], [0.12, 0.8, WHITE]])
			for f in [Vector3(-0.2, 0.66, 0.08), Vector3(0.19, 0.72, 0.06), Vector3(0.02, 0.86, 0.04), Vector3(-0.1, 0.8, 0.12)]:   # foam
				k.ball(f, Vector3(0.11, 0.1, 0.1), WHITE)
			return [0.29, 0.27, 0.12]
		"phone":
			k.box(Vector3.ZERO, Vector3(0.56, 1.0, 0.12), 0.09, Color(0.95, 0.3, 0.5))
			k.box(Vector3(0, 0, 0.03), Vector3(0.47, 0.88, 0.1), 0.05, Color(0.1, 0.09, 0.2))
			k.ball(Vector3(0, -0.2, 0.08), Vector3(0.09, 0.12, 0.02), Color(1, 0.42, 0.5))
			return [0.08, 0.12, 0.12]
	return [0.2, 0.2, 0.1]


## The thing you scan with, seen from above and behind: only the top half shows. Beam leaves at y 0.6.
static func scanner(skin: String) -> ArrayMesh:
	var k := Kit.new()
	match skin:
		"banana":
			var yellow := Color(1, 0.84, 0.25)
			k.pipe([Vector3(0.02, 0.36, 0), Vector3(0.06, 0.1, 0), Vector3(0.12, -0.3, 0), Vector3(0.1, -0.8, 0), Vector3(-0.05, -1.4, 0), Vector3(-0.35, -2.0, 0)],
				[0.2, 0.4, 0.55, 0.58, 0.5, 0.2], yellow)
			k.pipe([Vector3(0.0, 0.68, 0), Vector3(0.0, 0.5, 0), Vector3(0.02, 0.3, 0)], [0.13, 0.13, 0.2], Color(0.42, 0.28, 0.16))
			for s in [-1.0, 1.0]:
				_eye(k, Vector3(0.1 + 0.23 * s, -0.1, 0.5), 0.085)
			k.pipe(Kit.arc(Vector3(0.1, -0.24, 0.54), Vector2(0.14, 0.1), 200, 340, 5), 0.032, Color(0.42, 0.2, 0.12))
		"fish":
			var blue := Color(0.45, 0.62, 0.82)
			k.pipe([Vector3(0, 0.55, 0), Vector3(0, 0.25, 0), Vector3(0, -0.3, 0), Vector3(0, -0.9, 0), Vector3(0, -1.6, 0), Vector3(0, -2.0, 0)],
				[0.32, 0.46, 0.6, 0.55, 0.28, 0.16], blue, Transform3D.IDENTITY, 8)
			k.pipe([Vector3(0, 0.05, 0.12), Vector3(0, -0.4, 0.22), Vector3(0, -1.1, 0.14)], [0.3, 0.46, 0.3], Color(0.86, 0.92, 0.97), Transform3D.IDENTITY, 8)
			k.pipe(Kit.arc(Vector3.ZERO, Vector2(0.33, 0.33), 0, 360, 8), 0.09, Color(0.95, 0.55, 0.6), Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0, 0)), Vector3(0, 0.56, 0)))
			k.ball(Vector3(0, 0.5, 0), Vector3(0.27, 0.08, 0.27), Color(0.35, 0.1, 0.2))
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.4 * s, 0.12, 0.3), Vector3(0.19, 0.2, 0.13), WHITE)
				_eye(k, Vector3(0.43 * s, 0.12, 0.42), 0.08)
				k.slab(PackedVector2Array([Vector2(0.45 * s, -0.4), Vector2(1.05 * s, -0.75), Vector2(0.5 * s, -0.85)]), 0.1, 0.02, blue.darkened(0.2))
		"squirt":
			var orange := Color(1, 0.55, 0.2)
			var cyan := Color(0.3, 0.82, 0.95)
			k.box(Vector3(0, 0.46, 0), Vector3(0.36, 0.34, 0.36), 0.08, Color(1, 0.3, 0.4))
			k.box(Vector3(0, 0.12, 0), Vector3(0.62, 0.5, 0.5), 0.14, orange)
			k.box(Vector3(0, -0.62, 0), Vector3(1.05, 1.15, 0.6), 0.22, orange)
			k.box(Vector3(0, -1.6, -0.1), Vector3(0.7, 1.4, 0.5), 0.2, orange.darkened(0.12))
			for s in [-1.0, 1.0]:
				k.ball(Vector3(0.62 * s, -0.45, 0.02), Vector3(0.32, 0.55, 0.36), cyan)
				_eye(k, Vector3(0.24 * s, -0.3, 0.32), 0.085)
			k.box(Vector3(0, -0.52, 0.32), Vector3(0.3, 0.1, 0.08), 0.04, Color(1, 0.95, 0.6))
		_:
			var shell := Color(0.95, 0.9, 0.84)
			k.box(Vector3(0, 0, 0), Vector3(1.5, 0.95, 0.6), 0.28, shell)
			k.box(Vector3(0, 0.38, 0.0), Vector3(1.62, 0.34, 0.72), 0.14, Color(0.36, 0.45, 0.85))
			k.box(Vector3(0, 0.52, 0.0), Vector3(1.2, 0.16, 0.5), 0.07, Color(0.2, 0.05, 0.12))
			k.box(Vector3(0, -1.2, -0.1), Vector3(0.86, 2.0, 0.55), 0.26, shell)
			k.box(Vector3(0, -0.12, 0.3), Vector3(0.5, 0.2, 0.12), 0.09, Color(1, 0.15, 0.25))
			for s in [-1.0, 1.0]:
				_eye(k, Vector3(0.36 * s, 0.1, 0.31), 0.085)
	return k.mesh()


## The carrier bag is alive. Hungry: mouth wide open. Full: tied, fat and pleased.
static func bag(full: bool) -> ArrayMesh:
	var k := Kit.new()
	var film := Color(0.8, 0.95, 1.0)
	var dark := Color(0.42, 0.1, 0.24)
	var w := 0.62 if full else 0.5
	k.lathe([[w * 0.75, -0.02, film], [w * 1.02, 0.14, film], [w * 1.12, 0.45, film], [w * 0.95, 0.8, film], [w * 0.62, 1.0, film]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.72)), Vector3.ZERO), 10)
	for s in [-1.0, 1.0]:   # handles, like two ears
		if full:
			k.pipe([Vector3(0.05 * s, 0.98, 0), Vector3(0.26 * s, 1.2, 0), Vector3(0.42 * s, 1.42, 0)], [0.12, 0.15, 0.03], film.darkened(0.06))
		else:
			k.pipe(Kit.arc(Vector3(0.25 * s, 1.0, 0), Vector2(0.13, 0.3), 0, 180, 6), 0.055, film.darkened(0.06))
	k.lathe([[0.2, 0.96, Color(1, 0.36, 0.6)], [0.23, 1.02, Color(1, 0.36, 0.6)], [0.19, 1.08, Color(1, 0.36, 0.6)]], Transform3D.IDENTITY, 8)
	var z := w * 0.8
	if full:
		for q in [[-0.4, 0.3, Color(1, 0.87, 0.36)], [0.38, 0.26, Color(1, 0.52, 0.2)], [0.02, 0.16, Color(0.93, 0.35, 0.4)], [-0.16, 0.72, Color(0.45, 0.65, 1)], [0.24, 0.7, Color(0.6, 0.85, 0.5)]]:   # shopping shows through the film
			k.ball(Vector3(q[0], q[1], z * (1.0 - absf(q[0]) * 0.75) - 0.06), Vector3(0.15, 0.13, 0.07), (q[2] as Color).lerp(film, 0.45), 6)
		k.pipe(Kit.arc(Vector3(0, 0.44, z + 0.03), Vector2(0.13, 0.11), 200, 340, 5), 0.03, INK)
		for s in [-1.0, 1.0]:
			k.pipe(Kit.arc(Vector3(0.21 * s, 0.53, z), Vector2(0.075, 0.07), 20, 160, 4), 0.026, INK)
	else:
		k.ball(Vector3(0, 0.4, z - 0.07), Vector3(0.39, 0.34, 0.11), Color(1, 0.36, 0.6), 12)
		k.ball(Vector3(0, 0.4, z - 0.02), Vector3(0.34, 0.29, 0.1), dark, 12)
		k.ball(Vector3(0, 0.22, z + 0.05), Vector3(0.2, 0.1, 0.06), Color(1, 0.5, 0.6), 8)
		for s in [-1.0, 1.0]:
			_eye(k, Vector3(0.23 * s, 0.84, z - 0.09), 0.09)
	return k.mesh()


## The hand that holds the scanner: your fist round the handle, uniform cuff below.
static func glove() -> ArrayMesh:
	var k := Kit.new()
	var g := Color(1.0, 0.76, 0.6)
	var cuff := Color(1, 0.36, 0.6)
	k.box(Vector3(0.3, -0.86, -0.12), Vector3(0.86, 1.0, 0.8), 0.3, g.darkened(0.06))
	for i in 3:
		var y := -0.5 - i * 0.31
		k.pipe([Vector3(0.72, y, 0.06), Vector3(0.6, y + 0.01, 0.36), Vector3(0.2, y + 0.02, 0.5), Vector3(-0.22, y + 0.03, 0.46), Vector3(-0.42, y + 0.03, 0.36)], [0.16, 0.18, 0.18, 0.17, 0.1], g if i != 1 else g.lightened(0.12), Transform3D.IDENTITY, 7)
	k.pipe([Vector3(-0.44, -1.0, -0.05), Vector3(-0.68, -0.66, 0.1), Vector3(-0.64, -0.3, 0.2)], [0.22, 0.2, 0.12], g, Transform3D.IDENTITY, 7)
	k.lathe([[0.56, -1.7, cuff], [0.64, -1.5, cuff], [0.6, -1.34, cuff]], Transform3D(Basis.from_scale(Vector3(1, 1, 0.8)), Vector3(0.12, 0, -0.05)), 8)
	return k.mesh()


static func basket() -> ArrayMesh:
	var k := Kit.new()
	var r := Color(0.95, 0.25, 0.3)
	var hole := Color(0.35, 0.06, 0.14)
	var rings := []
	var cols := []
	for l in [[0.8, 0.52, 0.0, r], [1.0, 0.66, 0.62, r], [1.08, 0.74, 0.62, r.lightened(0.15)], [1.08, 0.74, 0.74, r.lightened(0.15)], [0.96, 0.62, 0.74, r], [0.94, 0.6, 0.6, hole], [0.7, 0.42, 0.5, hole]]:
		var ring := PackedVector3Array()
		for p in Kit.rrect(l[0] * 1.5, l[1] * 1.5, 0.16):
			ring.append(Vector3(p.x, l[2], p.y))
		rings.append(ring)
		cols.append(l[3])
	k.loft(rings, cols)
	k.pipe(Kit.arc(Vector3(0, 0.7, 0), Vector2(0.74, 0.6), 0, 180, 8), 0.05, WHITE)
	for s in [-1.0, 1.0]:
		_eye(k, Vector3(0.24 * s, 0.38, 0.47), 0.08)
	k.ball(Vector3(0, 0.2, 0.44), Vector3(0.08, 0.06, 0.05), INK)
	return k.mesh()
