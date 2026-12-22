extends SceneTree
## Photographs the customer models for the customer book: assets/ui/face_N.png, one for each look in the book, and the cats.
## Run it again after changing scenes/world/person.gd:
##   godot --path . -s tools/shoot_people.gd


func _initialize() -> void:
	_shoot.call_deferred()


func _shoot() -> void:
	RenderingServer.global_shader_parameter_set("party", 0.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(168, 168)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.5, 7.4)
	cam.rotation.x = deg_to_rad(-3)
	cam.fov = 21
	vp.add_child(cam)
	var p: Node3D = load("res://scenes/world/person.gd").new()
	vp.add_child(p)
	p.rotation.y = 0.28
	for page in load("res://scenes/shift_data.gd").BOOK:
		var look: int = page["look"]
		p.dress(look)
		p.scale = Vector3.ONE
		p._t = 1.0   # between blinks
		for f in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://assets/ui/face_%d.png" % look)
	p.queue_free()
	var cat: Node3D = load("res://scenes/world/cat.gd").new()
	vp.add_child(cat)
	cam.position = Vector3(0.05, 1.35, 6.2)
	cam.rotation.x = deg_to_rad(-5)
	cat.rotation.y = 0.25
	for coat in cat.COATS:
		cat.dress(coat)
		cat.awake = 9.0
		cat._t = 1.0
		for f in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://assets/ui/cat_%s.png" % coat)
	quit()
