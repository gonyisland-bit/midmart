extends RefCounted
## Builds low-poly toy meshes in code: chunky shapes with vertex colours, merged into one mesh so a
## whole product or a shelf is a single draw. Every shape is a "loft": rings of points joined up.

const TOON := preload("res://assets/shaders/toon.gdshader")

static var _toon: ShaderMaterial
static var _shade: StandardMaterial3D

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var idx := PackedInt32Array()


## The material everything shares.
static func material() -> ShaderMaterial:
	if _toon == null:
		_toon = fresh_material()
	return _toon


static func fresh_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	return m


## Soft contact shadow: dark in the middle, gone at the rim.
static func shade() -> StandardMaterial3D:
	if _shade == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.width = 128
		t.height = 128
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.gradient = g
		_shade = StandardMaterial3D.new()
		_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shade.albedo_color = Color(0.05, 0.03, 0.16, 0.62)
		_shade.albedo_texture = t
	return _shade


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func node(mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = mat if mat else material()
	return mi


## rings: Array of PackedVector3Array with the same number of points; cols: one colour per ring.
func loft(rings: Array, cols: Array, xf := Transform3D.IDENTITY) -> void:
	var m: int = rings[0].size()
	var pts := PackedVector3Array()
	var cc := PackedColorArray()
	for i in rings.size():
		for p in rings[i]:
			pts.append(xf * p)
			cc.append(cols[i])
	var tris := PackedInt32Array()
	for i in rings.size() - 1:
		for j in m:
			var a := i * m + j
			var b := i * m + (j + 1) % m
			tris.append_array([a, b, a + m, b, b + m, a + m])
	for e in [0, rings.size() - 1]:   # close both ends
		var mid := Vector3.ZERO
		for j in m:
			mid += pts[e * m + j]
		pts.append(mid / m)
		cc.append(cols[e])
		for j in m:
			var a: int = e * m + j
			var b: int = e * m + (j + 1) % m
			if e == 0:
				tris.append_array([b, a, pts.size() - 1])
			else:
				tris.append_array([a, b, pts.size() - 1])
	var center := Vector3.ZERO
	for p in pts:
		center += p
	center /= pts.size()
	var vol := 0.0
	for t in range(0, tris.size(), 3):
		vol += (pts[tris[t]] - center).dot((pts[tris[t + 1]] - center).cross(pts[tris[t + 2]] - center))
	var out := 1.0 if vol > 0.0 else -1.0
	var sums := {}   # smooth over points in the same place, so colour seams don't show
	for t in range(0, tris.size(), 3):
		var pa := pts[tris[t]]
		var nn := (pts[tris[t + 1]] - pa).cross(pts[tris[t + 2]] - pa) * out
		for k in 3:
			var key := pts[tris[t + k]].snapped(Vector3.ONE * 0.0005)
			sums[key] = sums.get(key, Vector3.ZERO) + nn
	var start := v.size()
	for i in pts.size():
		v.append(pts[i])
		n.append((sums.get(pts[i].snapped(Vector3.ONE * 0.0005), Vector3.UP) as Vector3).normalized())
		c.append(cc[i])
		uv.append(Vector2.ZERO)
	for t in range(0, tris.size(), 3):   # Godot's front side is clockwise
		idx.append(start + tris[t])
		idx.append(start + tris[t + (2 if out > 0.0 else 1)])
		idx.append(start + tris[t + (1 if out > 0.0 else 2)])


## Turned on a lathe around Y. profile = [[radius, y, colour], ...]
func lathe(profile: Array, xf := Transform3D.IDENTITY, seg := 10) -> void:
	var rings := []
	var cols := []
	for p in profile:
		var r := PackedVector3Array()
		for j in seg:
			var a := TAU * j / seg
			r.append(Vector3(cos(a) * p[0], p[1], sin(a) * p[0]))
		rings.append(r)
		cols.append(p[2])
	loft(rings, cols, xf)


func ball(at: Vector3, radius: Vector3, color: Color, seg := 8) -> void:
	var prof := []
	var n := maxi(4, seg / 2)
	for i in n + 1:
		var a := PI * (i + 0.02) / (n + 0.04)
		prof.append([sin(a), -cos(a), color])
	lathe(prof, Transform3D(Basis.from_scale(radius), at), seg)


## A flat shape in XY with rounded edges, thick along Z.
func slab(outline: PackedVector2Array, depth: float, bevel: float, color: Color, xf := Transform3D.IDENTITY) -> void:
	var mid := Vector2.ZERO
	for p in outline:
		mid += p
	mid /= outline.size()
	var size := 0.0
	for p in outline:
		size += p.distance_to(mid) / outline.size()
	var rings := []
	var cols := []
	for side in [-1.0, 1.0]:
		var steps := range(3) if side < 0.0 else range(2, -1, -1)
		for s in steps:
			var a: float = PI * 0.5 * s / 2.0
			var k := 1.0 - bevel * (1.0 - sin(a)) / size
			var r := PackedVector3Array()
			for p in outline:
				var q := mid + (p - mid) * k
				r.append(Vector3(q.x, q.y, side * (depth * 0.5 - bevel * (1.0 - cos(a)))))
			rings.append(r)
			cols.append(color)
	loft(rings, cols, xf)


func box(at: Vector3, size: Vector3, rad: float, color: Color, turn := Vector3.ZERO) -> void:
	slab(rrect(size.x, size.y, rad), size.z, minf(rad, size.z * 0.45), color, Transform3D(Basis.from_euler(turn), at))


## Sharp little box: shelves and other background filling.
func brick(at: Vector3, size: Vector3, color: Color) -> void:
	var h := size * 0.5
	for ax in 3:
		for s in [-1.0, 1.0]:
			var nn := Vector3.ZERO
			nn[ax] = s
			var a := Vector3.ZERO
			var b := Vector3.ZERO
			a[(ax + 1) % 3] = h[(ax + 1) % 3]
			b[(ax + 2) % 3] = h[(ax + 2) % 3] * s
			face(at + nn * h, a, b, nn, color)


## Flat rectangle facing nn: centre, half width, half height.
func face(at: Vector3, a: Vector3, b: Vector3, nn: Vector3, color: Color) -> void:
	var s := v.size()
	for q in [at - a - b, at + a - b, at + a + b, at - a + b]:
		v.append(q)
		n.append(nn)
		c.append(color)
		uv.append(Vector2.ZERO)
	idx.append_array([s, s + 2, s + 1, s, s + 3, s + 2])


## An upright panel that fades from one colour at the top to another at the bottom.
func glow(at: Vector3, size: Vector2, top: Color, low: Color) -> void:
	var s := v.size()
	face(at, Vector3(size.x * 0.5, 0, 0), Vector3(0, size.y * 0.5, 0), Vector3(0, 0, 1), top)
	c[s] = low
	c[s + 1] = low


func plate(x: float, y: float, w: float, h: float, z: float, color: Color) -> void:
	face(Vector3(x, y, z), Vector3(w * 0.5, 0, 0), Vector3(0, h * 0.5, 0), Vector3(0, 0, 1), color)


## A bent pipe through some points (smiles, handles, glasses). r = one radius, or one for each point.
func pipe(pts: Array, r: Variant, color: Color, xf := Transform3D.IDENTITY, seg := 6) -> void:
	var rings := []
	var cols := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := d.cross(Vector3(0.01, 0.02, 1)).normalized()
		var up := side.cross(d)
		var ring := PackedVector3Array()
		var rad: float = r[i] if r is Array else r
		for j in seg:
			var a := TAU * j / seg
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * rad)
		rings.append(ring)
		cols.append(color)
	loft(rings, cols, xf)


## Part of a circle in XY as pipe points.
static func arc(at: Vector3, r: Vector2, from: float, to: float, steps := 9) -> Array:
	var out := []
	for i in steps + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / steps))
		out.append(at + Vector3(cos(a) * r.x, sin(a) * r.y, 0))
	return out


static func rrect(w: float, h: float, rad: float) -> PackedVector2Array:
	return rounded(PackedVector2Array([Vector2(-w, -h) * 0.5, Vector2(w, -h) * 0.5, Vector2(w, h) * 0.5, Vector2(-w, h) * 0.5]), rad)


## Any convex shape with its corners rounded off.
static func rounded(poly: PackedVector2Array, rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var p := poly[i]
		var a := (poly[i - 1] - p).normalized()
		var b := (poly[(i + 1) % poly.size()] - p).normalized()
		var cut := rad / tan(a.angle_to(b) * 0.5 if a.angle_to(b) > 0 else -a.angle_to(b) * 0.5)
		for s in 3:
			var t := s / 2.0
			out.append((p + a * cut).lerp(p, t).lerp(p.lerp(p + b * cut, t), t))
	return out
