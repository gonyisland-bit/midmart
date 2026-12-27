extends Node
## Test player: godot --path . -- --bot [--nights=7] [--from=1] [--speed=450] [--delay=0.8]
##   [--wobble=0] [--taps=5.5] [--slip=0.2] [--tap] [--careless] [--nopoke] [--fast=1] [--gun=banana] [--shots=DIR] [--seed=42 --perk=none]
## Draws a nearest-first line at a finger speed (px/s). --tap pokes barcodes one by one instead,
## --careless ignores the phone. --nocat never uses the cat. --fast runs the clock faster. Goes on after a failure.

var main: Node2D
var speed := 450.0
var delay := 0.8
var wobble := 0.0
var slip := 0.0             # chance to lift the finger after each item
var _last_chain := 0
var tap := false
var careless := false
var nocat := false
var nopoke := false          # never taps the basket, just waits for it
var last := 7
var fast := 1.0
var _wait := 0.0
var _cust := -1
var _at := Vector2(180, 600)
var _state := ""
var _idle := 0.0
var _shot := {}
var _t := 0.0
var taps := 5.5             # taps per second when tapping is the way
var _tap_t := 0.0
var _angry := 0
var perk := ""               # always take this special offer


func _poke(p: Vector2) -> void:
	_tap_t = randf_range(0.8, 1.2) / taps
	_at = p
	main.laser.press(p)
	main.laser.release()


func _ready() -> void:
	var first := 1
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--seed": main.test_seed = int(v)
			"--nights": last = int(v)
			"--from": first = int(v)
			"--speed": speed = float(v)
			"--delay": delay = float(v)
			"--wobble": wobble = float(v)
			"--taps": taps = float(v)
			"--slip": slip = float(v)
			"--fast": fast = float(v)
			"--shots": main.shots_dir = v
			"--perk": perk = v
			"--lang": main.save["lang"] = v
			"--tap": tap = true
			"--careless": careless = true
			"--nocat": nocat = true
			"--nopoke": nopoke = true
			"--gun": main.save["gun"] = v
	Engine.time_scale = fast
	main.save["opening_seen"] = true
	main.save["unlocked"] = maxi(9, last)
	main.apply_settings()
	await get_tree().create_timer(0.8).timeout
	if main.shots_dir != "":
		await snap("00_title")
		for n in [1, 3]:   # a half-filled book to look at
			for visit in main.D.STORY[n]:
				main.SaveFile.meet(main.save, main.D.REGULARS[visit[0]]["look"], true, n)
		for m in [["01_menu", main.frontend.show_menu], ["02_shop", main.frontend.show_shop], ["03_settings", main.frontend.show_settings], ["04_book", main.frontend.show_book], ["05_person", main.frontend.show_person.bind(0)]]:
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
		if main.offers.is_empty():
			main.start_night(main.night)
		else:
			main.choose("" if perk == "none" else (perk if perk != "" else main.offers.pick_random()["id"]))
	elif main.state == "result" and _idle > 1.0:
		if _idle - delta <= 1.0:
			print("NIGHT %d %s perk=%s tips=%d served=%d angry=%d lines=%d longest=%d party=%d full_at=%d air=%d items=%d sec=%.0f" % [main.night, "WALK" if main.angry >= main.hearts else "done", main.perk, main.tips, main.served, main.angry, main.lines, main.best_chain, main.fevers, main.party_at, main.air_all, main.sold.size(), _t])
			snap("n%d_9receipt" % main.night)
		elif _idle > 1.6:
			if main.night >= last:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
				set_process(false)
				# Let the mix thread release pending voices before quitting a fast simulation.
				for player in SoundManager.players + main.audio.layers + [main.audio.rain]:
					player.stop()
				var deadline := Time.get_ticks_msec() + 180
				while Time.get_ticks_msec() < deadline:
					await get_tree().process_frame
				get_tree().quit()
			else:
				main.show_night_intro(main.night + 1)
	elif main.state == "serving":
		_t += delta
		if main.angry > _angry:
			print("LEFT night %d: %s, %d things" % [main.night, main.order["style"], main.order["kinds"].size()])
		_angry = main.angry
		_play(delta)


func _play(delta: float) -> void:
	var laser: Node2D = main.laser
	if main.phase == "fever":   # hammer away
		_tap_t -= delta
		if main.fever.hits >= 14:
			snap("n%d_fever" % main.night)
		if _tap_t <= 0.0 and not main.spill.items.is_empty():
			var q: Node2D = main.spill.items.pick_random()
			if q.landed():
				_poke(q.position)
		return
	if main.punching:
		if main.chain >= 3:
			snap("n%d_punch" % main.night)
		return
	if main.phase != "play":
		if main.phase == "leave" and main.world.bag.position.x < 0.4:
			snap("n%d_line" % main.night)
		if main.world._carried and main.world.bag.position.x < -0.3:
			snap("n%d_carry" % main.night)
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
	if main.glare_t > 0.3 and main.glare_t < 0.7:
		snap("n%d_glare" % main.night)
	if main.rage_t > 0.8 and main.rage_t < 1.4:
		snap("n%d_rage" % main.night)
	if careless and main.glare_t <= 0.0 and main.rage_t <= 0.0 and (main.goofs > 0.0 or randf() < 0.004):
		_poke(main.world.face_point())   # and again, until they bang on the counter
		return
	if not main.spill.settled() and not main.tappy:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var todo: Array = main.spill.items.filter(func(p): return not p.bad and p.landed())
	if main._cat_ready() and not nocat and not laser.down and todo.size() >= 3:
		_poke(Vector2(40, 300))
		return
	if main.tappy:
		_tap_t -= delta
		if main.order["flood"] and todo.size() == 6:
			snap("n%d_flood" % main.night)
		if main.order["crowd"] and main.chain == 6:
			snap("n%d_crowd" % main.night)
		if main.order["basket"] and main.chain == 2:
			snap("n%d_basket" % main.night)
		if _tap_t <= 0.0:
			if main.order["basket"] and not nopoke and not main.spill.waiting.is_empty() and todo.size() < 2:
				_poke(main.spill.BASKET)
			elif not todo.is_empty():
				todo.sort_custom(func(a, b): return a.position.distance_to(_at) < b.position.distance_to(_at))
				_poke(todo[0].position + Vector2(randfn(0, wobble * 4), randfn(0, wobble * 4)))
		return
	if todo.is_empty():
		return
	todo.sort_custom(func(a, b): return a.position.distance_to(_at) < b.position.distance_to(_at))
	var p: Node2D = todo[0]
	if main.sold_now == 0:   # start with the half-price sticker
		for q in todo:
			if q.sale:
				p = q
	for k in ["drip", "tease", "toss", "whim"]:
		if main.order[k] and main.chain == 2:
			snap("n%d_%s" % [main.night, k])
	for k in ["selfie", "sneak", "gold", "sale", "cola"]:
		if main.order[k] and main.chain == 2:
			snap("n%d_%s" % [main.night, k])
	if tap:
		laser.press(p.position)
		laser.release()
		_wait = 0.35 * randf_range(0.8, 1.2)
		return
	if not laser.down:
		_at = p.position + Vector2(0, 32)
		laser.press(_at)
	var dir := (p.position - _at).normalized()
	if not careless:
		for o in main.spill.items:
			var away: Vector2 = _at - o.position
			if o.bad and away.length() < 46.0:
				dir += away.normalized() * 1.5
	var step := minf(speed * delta, maxf(_at.distance_to(p.position), 3.0))
	_at += dir.normalized() * step + Vector2(randfn(0, wobble), randfn(0, wobble))
	laser.move(_at)
	if main.chain == mini(2, main.order["kinds"].size() - 1) and _wait < -0.25:
		var tag := ""
		for k in ["dark", "roll", "pair", "phone"]:
			if main.order[k]:
				tag += "_" + k
		snap("n%d_play%s%s" % [main.night, tag, "" if main.order["style"] == "spill" else "_" + main.order["style"]])
