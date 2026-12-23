extends SceneTree
# Draws the small pictures of the collection book: godot --path . --script figs.gd   -> art/figs.webp (5 x 4 cells of 128)
var main; var n := 0; var i := -1; var vp: SubViewport; var sheet: Image; var cur: Node3D; var cam: Camera3D
func _process(_d: float) -> bool:
	n += 1
	if n == 1: main = load("res://main.tscn").instantiate(); root.add_child(main); return false
	if n < 20: return false
	if n == 20:
		main.halt = true; vp = SubViewport.new(); vp.size = Vector2i(256, 256); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.85, 0.88, 1.0); e.ambient_light_energy = 0.75; var w := WorldEnvironment.new(); w.environment = e; vp.add_child(w)
		var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 30, 0); l.light_energy = 1.1; l.light_color = Color(1, 0.94, 0.86); vp.add_child(l); cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; vp.add_child(cam); cam.make_current(); sheet = Image.create(640, 512, false, Image.FORMAT_RGBA8); return false
	if n % 6 == 3:
		if i >= 0: RenderingServer.force_draw(false); var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(128, 128, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(0, 0, 128, 128), Vector2i((i % 5) * 128, int(i / 5.0) * 128)); cur.queue_free()
		i += 1
		if i >= main.book.FIGS.size(): sheet.save_webp("res://art/figs.webp", true, 0.9); print("FIGS ok"); return true
		var id: String = main.book.FIGS[i]; var person: bool = main.cast.has(id) or id == "thief"; var src: Node3D = main.thief if id == "thief" else (main.cast[id].n if main.cast.has(id) else main.props[id]); cur = src.duplicate(); vp.add_child(cur); cur.show(); cur.position = Vector3.ZERO; cur.scale = Vector3.ONE; cur.rotation = Vector3(0, 0.28, 0)
		if main.cast.has(id): for k in ["glaugh", "goh"]: cur.find_child(k, true, false).hide()
		var bb := AABB(); var first := true
		for m in cur.find_children("*", "MeshInstance3D", true, false): var b: AABB = m.global_transform * m.get_aabb(); bb = b if first else bb.merge(b); first = false
		var c := bb.get_center(); cam.size = maxf(bb.size.y, bb.size.x) * 1.06
		if person: c.y = bb.end.y - 0.36; cam.size = 0.80   # head and shoulders
		cam.position = c + Vector3(0, 0, 4)
	return false
