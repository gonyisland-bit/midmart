extends Node2D
## Prototype: hand-scanner aiming ("찍는 맛" test).
## The customer holds each product up and turns it in their hand. Press and hold the lower half
## of the screen to aim the scanner gun (the red scan line sits above your thumb), then let go
## while the line crosses the barcode and it faces you: BEEP. Square-on + centred = PERFECT.
## No tapping to turn things over: you wait for the barcode to come round, then shoot.

const HeldItem := preload("res://scenes/held_item.gd")
const Goods := preload("res://scenes/goods.gd")
const D := preload("res://scenes/shift_data.gd")
const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const Frontend := preload("res://scenes/frontend.gd")

const CUSTOMERS := 8
const HOLD_POS := Vector2(180, 318)
const CUST_HOME := Vector2(180, 200)
const QUEUE_POS := Vector2(292, 214)
const BAG_POS := Vector2(322, 402)
const AIM_OFFSET := Vector2(0, -150)   # scan line sits this far above the thumb
const LINE_HALF := 36.0
const MISS_COOLDOWN := 0.3
const SKINS := [Color(0.98, 0.83, 0.71), Color(0.96, 0.8, 0.68), Color(0.93, 0.76, 0.62), Color(0.98, 0.84, 0.74),
	Color(0.62, 0.42, 0.3), Color(0.92, 0.77, 0.66), Color(0.97, 0.82, 0.7), Color(0.8, 0.6, 0.45)]

var cam: Camera2D
var customer: Sprite2D
var queue_sprite: Sprite2D
var gun: Sprite2D
var laser: Node2D
var bag: Sprite2D
var pos_total: Label
var pos_lines: Label
var hud: Label
var hud_tips: Label
var hint: Label
var bubble: Label
var patience_bg: ColorRect
var patience_fill: ColorRect
var fx: Node2D
var panel: PanelContainer
var overlay: ColorRect

var state: String = "intro"   # intro, serving, result
var cust_no: int = 0
var cust_entry: Dictionary = {}
var next_entry: Dictionary = {}
var items_left: Array = []
var item: Node2D = null
var cust_sum: float = 0.0
var cust_clean: bool = true
var patience: float = 0.0
var patience_max: float = 1.0
var cust_busy: bool = false

var aiming: bool = false
var aim: Vector2 = Vector2(180, 330)
var gun_x: float = 180.0
var recoil: float = 0.0
var laser_flash: float = 0.0
var laser_color: Color = Color(1, 0.15, 0.2)
var cooldown: float = 0.0
var trauma: float = 0.0
var shake_t: float = 0.0

# stats
var tips: int = 0
var tips_shown: float = 0.0
var served: int = 0
var angry: int = 0
var shots: int = 0
var hits: int = 0
var perfects: int = 0
var combo: int = 0
var best_combo: int = 0
var item_t0: float = 0.0
var item_time_sum: float = 0.0

var bot: bool = false
var bot_slow: float = 1.0
var shots_dir: String = ""
var _bot_busy: bool = false


func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			bot = true
		elif a.begins_with("--slow="):
			bot_slow = float(a.substr(7))
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
	_build()
	next_entry = _random_entry()
	_start()


# ---------------------------------------------------------------- scene

func _sprite(path: String, pos: Vector2, sc: float, centered := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = centered
	s.position = pos
	s.scale = Vector2(sc, sc)
	var m := ShaderMaterial.new()
	m.shader = PIXEL_SHADER
	s.material = m
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return s


func _label(text: String, pos: Vector2, fs: int, color: Color, w := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.07, 0.05, 0.09))
	l.add_theme_constant_override("outline_size", 4)
	if w > 0.0:
		l.size = Vector2(w, fs + 6)
		l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build() -> void:
	cam = Camera2D.new()
	cam.position = Vector2(180, 320)
	cam.ignore_rotation = false
	add_child(cam)
	add_child(_sprite("res://assets/bg_store_back.png", Vector2(180, 130), 0.55))
	var tint := ColorRect.new()
	tint.position = Vector2(-60, -80)
	tint.size = Vector2(480, 420)
	tint.color = Color(0.05, 0.04, 0.16, 0.18)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)
	queue_sprite = _sprite("res://assets/gen/customer_6_normal.png", QUEUE_POS, 0.62)
	queue_sprite.modulate = Color(0.55, 0.55, 0.66)
	queue_sprite.visible = false
	add_child(queue_sprite)
	customer = _sprite("res://assets/gen/customer_6_normal.png", Vector2(480, CUST_HOME.y), 1.0)
	add_child(customer)
	add_child(_sprite("res://assets/counter_top.png", Vector2(0, 268), 0.5, false))
	add_child(_sprite("res://assets/gen/pos_terminal.png", Vector2(2, 246), 0.42, false))
	pos_total = _label("$0.00", Vector2(12, 260), 15, Color(0.7, 1, 0.75), 86, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(pos_total)
	pos_lines = _label("", Vector2(14, 282), 10, Color(0.6, 1, 0.66), 84)
	pos_lines.add_theme_constant_override("outline_size", 0)
	add_child(pos_lines)
	bag = _sprite("res://assets/gen/bag_empty.png", BAG_POS, 0.55)
	bag.offset = Vector2(0, -95)
	add_child(bag)
	fx = Node2D.new()
	fx.z_index = 40
	add_child(fx)
	laser = Node2D.new()
	laser.z_index = 30
	laser.draw.connect(_draw_laser)
	add_child(laser)
	gun = _sprite("res://assets/gen/scanner_gun.png", Vector2(180, 700), 0.5)
	gun.offset = Vector2(0, -210)    # origin at the bottom (sleeve), muzzle at the top
	gun.z_index = 35
	add_child(gun)
	bubble = _label("", Vector2(190, 58), 11, Color(0.2, 0.15, 0.2), 160)
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.custom_minimum_size = Vector2(160, 0)
	bubble.add_theme_constant_override("outline_size", 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.93)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(5)
	sb.border_color = Color(0.2, 0.15, 0.2)
	sb.set_border_width_all(2)
	bubble.add_theme_stylebox_override("normal", sb)
	bubble.visible = false
	bubble.z_index = 30
	add_child(bubble)
	patience_bg = ColorRect.new()
	patience_bg.position = Vector2(110, 84)
	patience_bg.size = Vector2(80, 7)
	patience_bg.color = Color(0.1, 0.08, 0.12, 0.85)
	patience_bg.visible = false
	patience_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(patience_bg)
	patience_fill = ColorRect.new()
	patience_fill.position = Vector2(1, 1)
	patience_fill.size = Vector2(78, 5)
	patience_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patience_bg.add_child(patience_fill)
	var hb := ColorRect.new()
	hb.position = Vector2(-60, -80)
	hb.size = Vector2(480, 124)
	hb.color = Color(0.06, 0.05, 0.12, 0.72)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hb)
	hud = _label("", Vector2(10, 8), 13, Color(1, 0.85, 0.45))
	add_child(hud)
	hud_tips = _label("팁 $0", Vector2(196, 8), 14, Color(1, 0.9, 0.5), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	add_child(hud_tips)
	var back := Button.new()
	back.text = "나가기"
	back.position = Vector2(298, 6)
	back.size = Vector2(56, 32)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_exit)
	add_child(back)
	hint = _label("", Vector2(10, 548), 13, Color(1, 0.95, 0.7), 340, HORIZONTAL_ALIGNMENT_CENTER)
	hint.z_index = 45
	add_child(hint)
	overlay = ColorRect.new()
	overlay.position = Vector2(-60, -80)
	overlay.size = Vector2(480, 800)
	overlay.color = Color(0.03, 0.02, 0.08, 0.75)
	overlay.z_index = 85
	overlay.visible = false
	add_child(overlay)
	panel = PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.1, 0.09, 0.18, 0.96)
	ps.set_corner_radius_all(14)
	ps.set_content_margin_all(18)
	ps.border_color = Color(1, 0.8, 0.4, 0.8)
	ps.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", ps)
	panel.z_index = 90
	panel.visible = false
	var fe: Node2D = Frontend.new()
	panel.theme = fe.make_theme()
	back.theme = panel.theme
	fe.free()
	add_child(panel)


func _bottom_y() -> float:
	var r := get_canvas_transform().affine_inverse() * get_viewport_rect().size
	return r.y


# ---------------------------------------------------------------- flow

func _start() -> void:
	state = "intro"
	var card := _label("새 조작 시제품", Vector2(0, 230), 30, Color(1, 0.85, 0.45), 360, HORIZONTAL_ALIGNMENT_CENTER)
	var sub := _label("핸드 스캐너로 조준해서 삑!", Vector2(0, 274), 15, Color(0.95, 0.95, 1), 360, HORIZONTAL_ALIGNMENT_CENTER)
	for l in [card, sub]:
		l.z_index = 62
		fx.add_child(l)
		var tw: Tween = l.create_tween()
		tw.tween_interval(1.1)
		tw.tween_property(l, "modulate:a", 0.0, 0.3)
		tw.tween_callback(l.queue_free)
	await get_tree().create_timer(1.2).timeout
	state = "serving"
	_next_customer()


func _random_entry() -> Dictionary:
	if randf() < 0.55:
		var r := randi() % D.REGULARS.size()
		return {"r": r, "look": int(D.REGULARS[r]["look"]), "name": D.REGULARS[r]["name"]}
	return {"look": D.RANDOM_LOOKS.pick_random(), "name": "손님"}


func _next_customer() -> void:
	if cust_no >= CUSTOMERS:
		_finish()
		return
	cust_no += 1
	cust_entry = next_entry
	next_entry = _random_entry()
	var look: int = cust_entry["look"]
	customer.texture = load("res://assets/gen/customer_%d_normal.png" % look)
	var from_queue := queue_sprite.visible
	customer.position = QUEUE_POS if from_queue else Vector2(480, CUST_HOME.y)
	customer.scale = Vector2(0.62, 0.62) if from_queue else Vector2.ONE
	if cust_no < CUSTOMERS:
		queue_sprite.texture = load("res://assets/gen/customer_%d_normal.png" % int(next_entry["look"]))
		queue_sprite.visible = true
	else:
		queue_sprite.visible = false
	cust_sum = 0.0
	cust_clean = true
	bag.texture = load("res://assets/gen/bag_empty.png")
	pos_total.text = "$0.00"
	pos_lines.text = "손님 %d" % cust_no
	var n := randi_range(2, 3 + mini(cust_no / 3, 2))
	items_left.clear()
	for i in n:
		items_left.append(Goods.KINDS.pick_random())
	if cust_entry.has("r"):   # regulars bring what they like
		var likes: Array = D.REGULARS[cust_entry["r"]]["likes"]
		for i in n:
			if randf() < 0.5:
				for k in Goods.KINDS:
					if k["id"] == likes.pick_random():
						items_left[i] = k
	patience_max = 5.0 + 3.1 * n
	patience = patience_max
	_update_hud()
	var tw: Tween = create_tween()
	tw.tween_property(customer, "position", CUST_HOME, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(customer, "scale", Vector2.ONE, 0.3)
	await tw.finished
	if state != "serving":
		return
	var line: String = D.RANDOM_ARRIVE.pick_random()
	if cust_entry.has("r"):
		line = D.REGULARS[cust_entry["r"]]["lines"].pick_random()
	_say(cust_entry["name"] + ": " + line)
	patience_bg.visible = true
	cust_busy = true
	_raise_item()


func _raise_item() -> void:
	if items_left.is_empty():
		_customer_done(true)
		return
	var k: Dictionary = items_left.pop_back()
	var it: Node2D = HeldItem.new()
	var spd := 1.0 + cust_no * 0.04
	var trem := 0.0
	if cust_entry.has("r"):
		match int(cust_entry["r"]):
			0: spd *= 1.45          # 김 대리 is in a hurry: turns things fast
			5: trem = 3.5           # 박 할아버지's hand shakes
	it.setup(k, spd, trem, SKINS[int(cust_entry["look"]) % SKINS.size()])
	it.position = HOLD_POS + Vector2(randf_range(-30, 30), 90)
	it.modulate.a = 0.0
	add_child(it)
	item = it
	var tw: Tween = it.create_tween()
	tw.tween_property(it, "position", HOLD_POS + Vector2(randf_range(-36, 36), randf_range(-8, 8)), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(it, "modulate:a", 1.0, 0.12)
	item_t0 = Time.get_ticks_msec() / 1000.0


func _customer_done(happy: bool) -> void:
	cust_busy = false
	patience_bg.visible = false
	if item:
		item.queue_free()
		item = null
	if happy:
		served += 1
		var ratio := clampf(patience / patience_max, 0.0, 1.0)
		var tip := int(round(cust_sum * 10.0 + ratio * 150.0) * (1.5 if cust_clean else 1.0))
		tips += tip
		customer.texture = load("res://assets/gen/customer_%d_happy.png" % int(cust_entry["look"]))
		_say(D.LINES_HAPPY.pick_random())
		_float(Vector2(180, 150), ("완벽 계산! " if cust_clean else "") + "팁 +$%d" % tip, Color(1, 0.9, 0.45), 16)
		SoundManager.play_chime()
		SoundManager.play_coin()
		var fly := _sprite("res://assets/gen/bag_full.png", bag.position, 0.55)
		fly.offset = bag.offset
		fly.z_index = 35
		fx.add_child(fly)
		var ft: Tween = fly.create_tween()
		ft.tween_property(fly, "position", customer.position + Vector2(30, 90), 0.22)
		ft.parallel().tween_property(fly, "scale", Vector2(0.35, 0.35), 0.22)
		ft.tween_callback(fly.queue_free)
		bag.texture = load("res://assets/gen/bag_empty.png")
	else:
		angry += 1
		combo = 0
		customer.texture = load("res://assets/gen/customer_%d_angry.png" % int(cust_entry["look"]))
		_say(D.LINES_ANGRY.pick_random())
		_float(Vector2(180, 150), "손님이 화났어요!", Color(1, 0.5, 0.45), 16)
		SoundManager.play_miss()
		trauma = minf(1.0, trauma + 0.45)
	_update_hud()
	await get_tree().create_timer(0.5).timeout
	var tw: Tween = create_tween()
	tw.tween_property(customer, "position:x", -140.0 if happy else 500.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	_next_customer()


func _finish() -> void:
	state = "result"
	queue_sprite.visible = false
	var acc := float(hits) / maxf(1.0, float(shots))
	var pr := float(perfects) / maxf(1.0, float(hits))
	var avg := item_time_sum / maxf(1.0, float(hits))
	print("AIM result served=%d angry=%d shots=%d hits=%d perfect=%d avg_item=%.2f best_combo=%d" % [served, angry, shots, hits, perfects, avg, best_combo])
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	for ln in [
		["시제품 결과", 24, Color(1, 0.82, 0.4)],
		["손님 %d/%d · 화남 %d · 팁 $%d" % [served, CUSTOMERS, angry, tips], 14, Color(0.9, 0.95, 1)],
		["명중률 %d%% · PERFECT %d%% · 최고 연속 %d\n상품 하나 평균 %.1f초" % [int(acc * 100), int(pr * 100), best_combo, avg], 13, Color(0.85, 0.88, 1)],
		["지금 방식(탭해서 돌리고 끌기)보다\n찍는 맛이 있었나요?", 12, Color(0.92, 0.88, 0.78)],
	]:
		var l := Label.new()
		l.text = ln[0]
		l.add_theme_font_size_override("font_size", ln[1])
		l.add_theme_color_override("font_color", ln[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(260, 0)
		box.add_child(l)
	for b in [["다시 하기", func(): get_tree().reload_current_scene()], ["근무 일지로", _exit]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(260, 44)
		btn.add_theme_font_size_override("font_size", 16)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(b[1])
		box.add_child(btn)
	overlay.visible = true
	panel.visible = true
	await get_tree().process_frame
	panel.reset_size()
	panel.position = Vector2(180 - panel.size.x * 0.5, 320 - panel.size.y * 0.5)
	if shots_dir != "":
		await get_tree().create_timer(0.3).timeout
		await _snap("aim_result")
	if bot:
		get_tree().quit()


func _exit() -> void:
	Engine.set_meta("open_menu", true)
	get_tree().change_scene_to_file("res://scenes/shift.tscn")


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if state == "serving" and cust_busy:
		patience -= delta
		var r := clampf(patience / patience_max, 0.0, 1.0)
		patience_fill.size.x = 78.0 * r
		patience_fill.color = Color(0.45, 0.9, 0.5).lerp(Color(1, 0.35, 0.3), 1.0 - r)
		if r < 0.4:
			customer.texture = load("res://assets/gen/customer_%d_angry.png" % int(cust_entry["look"]))
		if patience <= 0.0:
			aiming = false
			_customer_done(false)
	# gun follows the aim, kicks back on a shot
	var bottom := _bottom_y()
	var target_x := aim.x if aiming else 180.0
	gun_x = lerpf(gun_x, target_x, 1.0 - exp(-14.0 * delta))
	recoil = lerpf(recoil, 0.0, 1.0 - exp(-16.0 * delta))
	gun.position = Vector2(gun_x, bottom + 34 + recoil + (0.0 if aiming else 40.0))
	var muzzle := gun.position + Vector2(0, -198)
	var target_rot := clampf((aim - muzzle).angle() + PI * 0.5, -0.6, 0.6) * 0.6 if aiming else 0.0
	gun.rotation = lerp_angle(gun.rotation, target_rot, 1.0 - exp(-12.0 * delta))
	laser_flash = maxf(0.0, laser_flash - delta * 4.0)
	laser.queue_redraw()
	if absf(tips_shown - tips) > 0.5:
		tips_shown = move_toward(tips_shown, tips, maxf(60.0, absf(tips - tips_shown) * 4.0) * delta)
		hud_tips.text = "팁 $%d" % int(tips_shown)
	_update_shake(delta)
	_update_hint()
	if bot and not _bot_busy and state == "serving":
		_bot_step()


func _update_hud() -> void:
	hud.text = "시제품 · 핸드 스캐너   손님 %d/%d" % [cust_no, CUSTOMERS] + ("   연속 %d" % combo if combo > 1 else "")


func _update_hint() -> void:
	if state != "serving" or cust_no > 2:
		hint.text = ""
	elif not aiming:
		hint.text = "아래쪽을 누른 채 움직여 빨간 줄을 바코드에 맞춰요"
	else:
		hint.text = "바코드가 정면을 볼 때 손을 떼면 삑!"


func _would_hit() -> int:
	## 2 = perfect, 1 = good, 0 = on the barcode but turned away, -1 = off target
	if item == null or item.scanned:
		return -1
	var c: Vector2 = item.barcode_center()
	var half: Vector2 = item.barcode_half()
	var f: float = item.facing()
	var dx := absf(aim.x - c.x)
	var dy := absf(aim.y - c.y)
	if dy > 9.5 + 3.0 or dx > LINE_HALF + 4.0:
		return -1
	if f < 0.35 or half.x < 4.0:
		return 0
	if f > 0.8 and dy < 5.0 and dx < LINE_HALF - 8.0:
		return 2
	return 1


func _draw_laser() -> void:
	if not aiming and laser_flash <= 0.0:
		return
	var muzzle := gun.position + Vector2(0, -198).rotated(gun.rotation)
	var col := laser_color
	if aiming:
		var h := _would_hit()
		col = Color(1, 0.15, 0.2) if h < 1 else Color(1, 0.75, 0.2)
	var a := 1.0 if aiming else laser_flash
	# beam cone from the window to the scan line
	var l := aim + Vector2(-LINE_HALF, 0)
	var r := aim + Vector2(LINE_HALF, 0)
	laser.draw_colored_polygon(PackedVector2Array([muzzle + Vector2(-6, 0), muzzle + Vector2(6, 0), r, l]), Color(col.r, col.g, col.b, 0.13 * a))
	laser.draw_line(l, r, Color(col.r, col.g, col.b, 0.35 * a), 7.0)
	laser.draw_line(l, r, Color(1, 1, 1, 0.9 * a).lerp(col, 0.4), 2.0)


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if state != "serving":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var w: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if event.pressed:
			press(w)
		else:
			release()
	elif event is InputEventMouseMotion and aiming:
		move(get_canvas_transform().affine_inverse() * event.position)


func press(w: Vector2) -> void:
	if w.y < 60:
		return
	aiming = true
	move(w)


func move(w: Vector2) -> void:
	aim = w + AIM_OFFSET
	aim.x = clampf(aim.x, 20, 340)
	aim.y = clampf(aim.y, 120, 520)


func release() -> void:
	if not aiming:
		return
	aiming = false
	if cooldown > 0.0 or item == null or item.scanned:
		laser_flash = 0.5
		laser_color = Color(1, 0.15, 0.2)
		return
	shots += 1
	var h := _would_hit()
	if h >= 1:
		_hit(h == 2)
	else:
		_miss(h == 0)


func _hit(perfect: bool) -> void:
	hits += 1
	item_time_sum += Time.get_ticks_msec() / 1000.0 - item_t0
	var it := item
	it.scanned = true
	item = null
	cust_sum += float(it.kind["price"])
	laser_color = Color(0.3, 1, 0.45)
	laser_flash = 1.0
	recoil = 22.0
	var c: Vector2 = it.barcode_center()
	if perfect:
		perfects += 1
		combo += 1
		best_combo = maxi(best_combo, combo)
		SoundManager.play_perfect(combo)
		_float(c + Vector2(0, -34), "BEEP! PERFECT" + (" x%d" % combo if combo > 1 else ""), Color(1, 0.95, 0.5), 15)
		trauma = minf(1.0, trauma + (0.2 if combo < 4 else 0.32))
		_hit_stop(0.05)
	else:
		combo = 0
		cust_clean = false
		SoundManager.play_beep(0)
		_float(c + Vector2(0, -34), "삑", Color(0.8, 0.95, 1), 14)
		trauma = minf(1.0, trauma + 0.1)
	SoundManager.haptic(14)
	_spark(c)
	pos_total.text = "$%.2f" % cust_sum
	pos_lines.text = "%s %.2f" % [it.kind["name"], it.kind["price"]]
	_update_hud()
	it.hand.visible = false
	var tw: Tween = it.create_tween()
	tw.tween_property(it, "position", (it.position + BAG_POS) * 0.5 + Vector2(0, -60), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(it, "rotation", 0.6, 0.14)
	tw.tween_property(it, "position", BAG_POS + Vector2(0, -45), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(it, "scale", Vector2(0.45, 0.45), 0.13)
	tw.tween_callback(func():
		it.queue_free()
		bag.texture = load("res://assets/gen/bag_full.png")
		var bt: Tween = bag.create_tween()
		bt.tween_property(bag, "scale", Vector2(0.62, 0.5), 0.05)
		bt.tween_property(bag, "scale", Vector2(0.55, 0.55), 0.1))
	await get_tree().create_timer(0.2).timeout
	if state == "serving" and cust_busy:
		_raise_item()


func _miss(turned_away: bool) -> void:
	combo = 0
	cust_clean = false
	cooldown = MISS_COOLDOWN
	patience -= 0.8
	laser_color = Color(1, 0.15, 0.2)
	laser_flash = 0.8
	SoundManager.play_misread()
	_float(aim + Vector2(0, -30), "삐빅! 바코드가 돌아가 있어요" if turned_away else "빗나갔어요", Color(1, 0.55, 0.5), 12)
	if item:
		var tw: Tween = item.create_tween()
		tw.tween_property(item, "position:x", item.position.x + 5, 0.04)
		tw.tween_property(item, "position:x", item.position.x - 5, 0.06)
		tw.tween_property(item, "position:x", item.position.x, 0.04)
	_update_hud()


# ---------------------------------------------------------------- fx

func _say(text: String) -> void:
	bubble.text = text
	bubble.visible = true
	bubble.reset_size()
	var tw: Tween = bubble.create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func(): bubble.visible = false)


func _float(pos: Vector2, text: String, color: Color, fs: int) -> void:
	var l := _label(text, pos + Vector2(-130, 0), fs, color, 260, HORIZONTAL_ALIGNMENT_CENTER)
	fx.add_child(l)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 32, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


func _spark(pos: Vector2) -> void:
	for i in 10:
		var r := ColorRect.new()
		r.size = Vector2(3, 3)
		r.color = Color(0.7, 1, 0.75)
		r.position = pos
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx.add_child(r)
		var a := TAU * i / 10.0
		var tw: Tween = r.create_tween()
		tw.set_parallel(true)
		tw.tween_property(r, "position", pos + Vector2(cos(a), sin(a)) * 30.0, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(r.queue_free)


func _update_shake(delta: float) -> void:
	if trauma <= 0.0:
		return
	var dt := delta / maxf(Engine.time_scale, 0.0001)
	trauma = maxf(trauma - 1.6 * dt, 0.0)
	var s := trauma * trauma
	shake_t += dt * 30.0
	cam.offset = Vector2(7.0 * s * sin(shake_t * 1.7), 5.0 * s * sin(shake_t * 2.3))
	cam.rotation = 0.02 * s * sin(shake_t * 1.1)


var _hs_id := 0
func _hit_stop(d: float) -> void:
	_hs_id += 1
	var my := _hs_id
	Engine.time_scale = 0.08
	await get_tree().create_timer(d, true, false, true).timeout
	if my == _hs_id:
		Engine.time_scale = 1.0


# ---------------------------------------------------------------- bot

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))
	print("SNAP ", name)


## Aims at the barcode with a human-ish lag and lets go when it looks square-on.
func _bot_step() -> void:
	if item == null or item.scanned or not is_instance_valid(item):
		return
	_bot_busy = true
	var it := item
	await get_tree().create_timer(randf_range(0.15, 0.35) * bot_slow).timeout
	if not is_instance_valid(it) or it.scanned:
		_bot_busy = false
		return
	press(it.barcode_center() - AIM_OFFSET + Vector2(randf_range(-30, 30), 30))
	var waited := 0.0
	var snapped := false
	var thr := randf_range(0.75, 0.97) if bot_slow <= 1.5 else randf_range(0.4, 0.95)
	while is_instance_valid(it) and not it.scanned and aiming:
		var target: Vector2 = it.barcode_center() - AIM_OFFSET
		var cur := aim - AIM_OFFSET
		var err := 4.0 * bot_slow
		move(cur.lerp(target, 0.18 / bot_slow) + Vector2(randf_range(-err, err), randf_range(-err, err)) * 0.3)
		waited += get_process_delta_time()
		if shots_dir != "" and not snapped and cust_no == 2 and waited > 0.25:
			snapped = true
			_snap("aim_play")
		if it.facing() > thr and (aim - it.barcode_center()).length() < 10.0 + bot_slow * 3.0:
			await get_tree().create_timer(randf_range(0.0, 0.12) * bot_slow).timeout
			release()
			break
		if waited > 6.0:
			release()
			break
		await get_tree().process_frame
	_bot_busy = false
