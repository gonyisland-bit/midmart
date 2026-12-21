extends Node
## Test player (-- --bot). Follows a flying product's barcode with a human-ish lag and lets go
## when it looks square-on. --slow=K makes it slower and sloppier.

var main: Node2D
var _busy: bool = false


func _process(_delta: float) -> void:
	if _busy or main == null or main.state != "serving":
		return
	if main.style == "slide":
		_slide_step()
		return
	for it in main.airborne:
		if is_instance_valid(it) and (it.flying or it.grounded) and not it.scanned:
			_track(it)
			return


func _track(it: Node2D) -> void:
	_busy = true
	var slow: float = main.bot_slow
	var sc: Node2D = main.scanner
	await get_tree().create_timer(randf_range(0.1, 0.3) * slow).timeout
	if not is_instance_valid(it) or it.scanned:
		_busy = false
		return
	sc.press(it.barcode_center() - sc.AIM_OFFSET + Vector2(randf_range(-30, 30), 40))
	var thr := randf_range(0.82, 0.98) if slow <= 1.5 else randf_range(0.45, 0.95)
	var snapped := false
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(it) and not it.scanned and sc.aiming and Time.get_ticks_msec() - t0 < 6000:
		var target: Vector2 = it.barcode_center() - sc.AIM_OFFSET
		var cur: Vector2 = sc.aim - sc.AIM_OFFSET
		var err := 3.0 * slow
		sc.move(cur.lerp(target, clampf(0.22 / slow, 0.05, 0.4)) + Vector2(randf_range(-err, err), randf_range(-err, err)))
		if main.shots_dir != "" and not snapped and main.night == 1 and main.served == 1:
			snapped = true
			main.set_meta("snap_play", true)
			main._snap("04_play")
		if it.solid() and it.facing() > thr and (sc.aim - it.barcode_center()).length() < 6.0 + slow * 3.0:
			await get_tree().create_timer(randf_range(0.0, 0.1) * slow).timeout
			sc.release()
			break
		await get_tree().process_frame
	if sc.aiming:
		sc.cancel()
	_busy = false


## Slide mode: tap when a barcode reaches the scan line (slower bots are sloppier);
## tap a product that slid past and stopped.
func _slide_step() -> void:
	var tol := 4.0 if main.bot_slow <= 1.5 else 12.0
	for it in main.airborne:
		if not is_instance_valid(it) or it.scanned or not it.solid():
			continue
		if it.grounded:
			_tap_later(it, it.global_position + Vector2(0, -it.size.y * 0.5) * it.scale)
			return
		var dy: float = it.barcode_center().y - main.SCAN_Y
		if it.flying and dy > -tol and dy < tol:
			_tap_later(it, Vector2(180, 560))
			return


func _tap_later(it: Node2D, at: Vector2) -> void:
	_busy = true
	await get_tree().create_timer(randf_range(0.0, 0.03) * main.bot_slow).timeout
	if is_instance_valid(it) and not it.scanned:
		main._tap(at)
	await get_tree().create_timer(0.2).timeout
	_busy = false
