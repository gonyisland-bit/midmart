extends Node
## Test player: godot --path . -- --bot [--nights=7] [--from=1] [--speed=450] [--delay=0.8]
##   [--wobble=0] [--slip=0.2] [--tap] [--careless] [--fast=1] [--shots=DIR]
## Draws a nearest-first line at a finger speed (px/s). --tap pokes barcodes one by one instead,
## --careless ignores the phone and the cat. --fast runs the clock faster. Goes on after a failure.

var main: Node2D
var speed := 450.0
var delay := 0.8
var wobble := 0.0
var slip := 0.0             # chance to lift the finger after each item
var _last_chain := 0
var tap := false
var careless := false
var last := 7
var fast := 1.0
var _wait := 0.0
var _cust := -1
var _at := Vector2(180, 600)
var _state := ""
var _idle := 0.0
var _shot := {}
var _t := 0.0


func _ready() -> void:
	var first := 1
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--nights": last = int(v)
			"--from": first = int(v)
			"--speed": speed = float(v)
			"--delay": delay = float(v)
			"--wobble": wobble = float(v)
			"--slip": slip = float(v)
			"--fast": fast = float(v)
			"--shots": main.shots_dir = v
			"--tap": tap = true
			"--careless": careless = true
	Engine.time_scale = fast
	main.save["opening_seen"] = true
	main.save["unlocked"] = 9
	await get_tree().create_timer(0.8).timeout
	if main.shots_dir != "":
		await snap("00_title")
		for m in [["01_menu", main.frontend.show_menu], ["02_shop", main.frontend.show_shop], ["03_settings", main.frontend.show_settings]]:
			m[1].call()
			await get_tree().create_timer(0.6).timeout
			await snap(m[0])
	main.frontend.hide_all()
	main.show_night_intro(first)


func snap(shot: String) -> void:
	if main.shots_dir == "" or _shot.has(shot):
		return
	_shot[shot] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(main.shots_dir.path_join(shot + ".png"))


func _process(delta: float) -> void:
	if main.state != _state:
		_state = main.state
		_idle = 0.0
	_idle += delta
	if main.state == "card" and _idle > 0.6:
		snap("n%d_0card" % main.night)
		if _idle < 0.9:
			return
		_t = 0.0
		main.start_night(main.night)
	elif main.state == "result" and _idle > 1.0:
		if _idle - delta <= 1.0:
			print("NIGHT %d %s tips=%d served=%d angry=%d lines=%d longest=%d items=%d sec=%.0f" % [main.night, "WALK" if main.angry >= 3 else "done", main.tips, main.served, main.angry, main.lines, main.best_chain, main.sold.size(), _t])
			snap("n%d_9receipt" % main.night)
		elif _idle > 1.6:
			if main.night >= last:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
				get_tree().quit()
				set_process(false)
			else:
				main.show_night_intro(main.night + 1)
	elif main.state == "serving":
		_t += delta
		_play(delta)


func _play(delta: float) -> void:
	var laser: Node2D = main.laser
	if main.phase != "play":
		if main.phase == "leave" and main.strokes == 1:
			snap("n%d_line" % main.night)
		if laser.down:
			laser.release()
		return
	if main.cust_index != _cust:
		_cust = main.cust_index
		_wait = delay * randf_range(0.8, 1.2)
	if laser.down and laser.cut:
		laser.release()
		_wait = 0.35
	if laser.down and main.chain != _last_chain:
		_last_chain = main.chain
		if main.chain > 0 and randf() < slip:
			laser.release()
			_wait = 0.4
	if not main.spill.settled():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var todo: Array = main.spill.items.filter(func(p): return not p.bad and not p.done)
	if todo.is_empty():
		return
	todo.sort_custom(func(a, b): return a.position.distance_to(_at) < b.position.distance_to(_at))
	var p: Node2D = todo[0]
	if tap:
		laser.press(p.position)
		laser.release()
		_wait = 0.35 * randf_range(0.8, 1.2)
		return
	if not laser.down:
		_at = p.position + Vector2(0, 32)
		laser.press(_at)
	var paw: Node2D = main.spill.paw
	if not careless and paw.visible and absf(_at.y - paw.position.y) < 90.0 and _at.x > paw.position.x - 45.0 and p.position.x > paw.position.x - 30.0:
		return   # wait for the cat
	var dir := (p.position - _at).normalized()
	if not careless:
		for o in main.spill.items:
			var away: Vector2 = _at - o.position
			if (o.bad and away.length() < 46.0) or (o.done and not o.inside and away.length() < 34.0):
				dir += away.normalized() * 1.5
	var step := minf(speed * delta, maxf(_at.distance_to(p.position), 3.0))
	_at += dir.normalized() * step + Vector2(randfn(0, wobble), randfn(0, wobble))
	laser.move(_at)
	if main.chain == mini(3, main.order["kinds"].size() - 1) and _wait < -0.25:
		var tag := ""
		for k in ["dark", "cat", "roll", "pair", "phone"]:
			if main.order[k]:
				tag += "_" + k
		snap("n%d_play%s" % [main.night, tag])
