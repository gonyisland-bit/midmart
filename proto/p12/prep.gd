extends SceneTree
# Turns the baked Blender export into small mesh files: godot --headless --path . --script prep.gd -- <out folder>
func _initialize() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	doc.append_from_file(dir + "/store.glb", st)
	var root := doc.generate_scene(st)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var a: Array = n.mesh.surface_get_arrays(0)
		_save(n.name, a, "", -INF, INF)
		if n.name not in ["counter"]:
			_save(n.name, a, "_mid", -7.95 if n.name != "shell" else -INF, -2.65 if n.name != "shell" else INF)
			_save(n.name, a, "_end", -INF, -7.6)
	root.free()
	var im := Image.load_from_file(dir + "/pano.hdr"); im.resize(512, 256, Image.INTERPOLATE_LANCZOS); im.generate_mipmaps(); im.convert(Image.FORMAT_RGBE9995)
	ResourceSaver.save(ImageTexture.create_from_image(im), "res://art/pano.res", ResourceSaver.FLAG_COMPRESS)
	quit()
func _save(nm: String, a: Array, tag: String, lo: float, hi: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var c = a[Mesh.ARRAY_COLOR]; var uv2 = a[Mesh.ARRAY_TEX_UV2]
	var map := {}; var nv := PackedVector3Array(); var nu := PackedVector2Array(); var nc := PackedColorArray(); var n2 := PackedVector2Array(); var ni := PackedInt32Array(); var nn := PackedVector3Array()
	var keep_n := nm in ["shell", "counter"]
	for t in range(0, ix.size(), 3):
		var m := (v[ix[t]].z + v[ix[t + 1]].z + v[ix[t + 2]].z) / 3.0
		if m < lo or m > hi: continue
		for k in 3:
			var i := ix[t + k]
			if not map.has(i):
				map[i] = nv.size(); nv.append(v[i]); nu.append(uv[i])
				if c: nc.append(c[i])
				if uv2: n2.append(uv2[i])
				if keep_n: nn.append(a[Mesh.ARRAY_NORMAL][i])
			ni.append(map[i])
	var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = nv; b[Mesh.ARRAY_TEX_UV] = nu; b[Mesh.ARRAY_INDEX] = ni
	if nc.size(): b[Mesh.ARRAY_COLOR] = nc
	if n2.size(): b[Mesh.ARRAY_TEX_UV2] = n2
	if keep_n: b[Mesh.ARRAY_NORMAL] = nn
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	ResourceSaver.save(am, "res://mesh/%s%s.res" % [nm, tag], ResourceSaver.FLAG_COMPRESS)
	print("MESH ", nm, tag, " ", ni.size() / 3)
