extends Node2D
## Night-shift game: one customer at a time.
## A customer puts goods on the counter -> drag each over the scanner glass at a good speed
## (tap the side where the barcode edge peeks out to turn it) -> heat requests go through the
## microwave -> tap the bag to hand it over -> next customer (already waiting in the queue).
## Patience drains while you work; three angry customers end the night.

const Goods := preload("res://scenes/goods.gd")
const D := preload("res://scenes/shift_data.gd")
const Frontend := preload("res://scenes/frontend.gd")
const ShiftAudio := preload("res://scenes/shift_audio.gd")
const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const NIGHTS: Array = D.NIGHTS

const COUNTER_Y := 268.0
const GLASS := Rect2(60, 455, 238, 60)
const CUST_HOME := Vector2(180, 200)
const QUEUE_POS := Vector2(292, 214)
const BAG_POS := Vector2(322, 402)        # bottom centre
const MICRO_POS := Vector2(286, 596)      # centre
const JAR_POS := Vector2(46, 600)
const CAT_POS := Vector2(150, 628)        # bottom centre
const SLOTS := [Vector2(125, 372), Vector2(182, 368), Vector2(240, 372),
	Vector2(150, 432), Vector2(212, 430), Vector2(268, 434)]
const COUNTER_AREA := Rect2(16, 330, 328, 210)
const SPEED_MIN := [180.0, 140.0, 110.0, 80.0]      # PERFECT band by scanner level
const SPEED_MAX := [950.0, 1150.0, 1350.0, 1550.0]
const TOO_FAST := 1900.0
const CHAIN_WINDOW := 1.1
const HEAT_TIME := 2.4
const BURN_TIME := 3.2
const MAX_ANGRY := 3
const SAVE_FILE := "user://shift_save.json"
const ENDLESS_NIGHT := 8

var night: int = 1
var state: String = "menu"   # menu, intro_card, intro, serving, result
var served: int = 0
var angry: int = 0
var perfect_customers: int = 0
var tips: int = 0
var tips_shown: float = 0.0
var combo: int = 0
var best_combo: int = 0
var scans: int = 0
var perfect_scans: int = 0
var patience_left_sum: float = 0.0
var chain: int = 0
var last_scan_t: float = -10.0
var schedule: Array = []
var cust_index: int = 0
var treat_used: bool = false
var flickered: bool = false

var customer: Sprite2D
var queue_sprite: Sprite2D
var cust_entry: Dictionary = {}
var next_entry: Dictionary = {}
var cust_state: String = "none"   # none, arriving, placing, waiting, leaving
var patience: float = 0.0
var patience_max: float = 1.0
var cust_errors: int = 0
var cust_all_perfect: bool = true
var cust_sum: float = 0.0
var goods: Array = []
var bag_ready: bool = false
var micro_items: Array = []
var micro_t: float = 0.0
var micro_state: String = "idle"   # idle, heating, ready
var hint_scan_done: bool = false
var hint_turn_done: bool = false
var hint_heat_done: bool = false

# pointer
var press_pos: Vector2
var press_time: float = 0.0
var pointer_down: bool = false
var dragging: Node2D = null
var drag_offset: Vector2
var drag_moved: bool = false
var last_pos: Vector2
var speed: float = 0.0
var erred_this_pass: bool = false
var clock: float = 0.0
var run_id: int = 0
var save_path: String = SAVE_FILE
var save := {"unlocked": 1, "stars": {}, "best": {}, "opening_seen": false, "haptics": true, "wallet": 0,
	"upg": {}, "vol_music": 1.0, "vol_sfx": 1.0, "shake": true, "endless_best": 0}
var frontend: Node2D
var audio: Node
var pause_btn: Button
var trauma: float = 0.0
var _shake_t: float = 0.0

# nodes
var cam: Camera2D
var counter: Sprite2D
var glass_flash: ColorRect
var dark_flash: ColorRect
var bag: Sprite2D
var bag_label: Label
var micro: Sprite2D
var micro_label: Label
var jar: Sprite2D
var cat: Sprite2D
var pos_total: Label
var pos_lines: Label
var bubble: PanelContainer
var bubble_name: Label
var bubble_label: Label
var patience_bg: ColorRect
var patience_fill: ColorRect
var hud_night: Label
var hud_clock: Label
var hud_tips: Label
var hud_cust: Label
var hud_angry: Label
var hint: Label
var overlay: ColorRect
var panel: PanelContainer
var panel_box: VBoxContainer
var fx_layer: Node2D
var goods_layer: Node2D

# test bot (run with: -- --bot [--shots=DIR] [--slow=K] [--nights=N])
var bot: bool = false
var shots_dir: String = ""
var bot_slow: float = 1.0
var bot_nights: int = 2
var _bot_busy: bool = false
var _cust_t0: float = 0.0


func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			bot = true
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--slow="):
			bot_slow = float(a.substr(7))
		elif a.begins_with("--nights="):
			bot_nights = int(a.substr(9))
	if bot:   # the test bot never touches the player's save
		save_path = "user://shift_save_bot.json"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	load_game()
	audio = ShiftAudio.new()
	add_child(audio)
	apply_settings()
	_build_scene()
	frontend = Frontend.new()
	frontend.main = self
	frontend.z_index = 80
	add_child(frontend)
	panel.theme = frontend.theme_ui
	audio.start()
	if "--aim" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/aim.tscn")
		return
	if Engine.has_meta("open_menu"):   # back from the hand-scanner prototype
		Engine.remove_meta("open_menu")
		state = "menu"
		_close_panel()
		frontend.show_menu()
		return
	_show_title()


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


func _build_scene() -> void:
	cam = Camera2D.new()
	cam.position = Vector2(180, 320)
	cam.ignore_rotation = false
	add_child(cam)
	add_child(_sprite("res://assets/bg_store_back.png", Vector2(180, 130), 0.55))
	var amb := ColorRect.new()   # night tint over the store
	amb.position = Vector2(-60, -80)
	amb.size = Vector2(480, 420)
	amb.color = Color(0.05, 0.04, 0.16, 0.18)
	amb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(amb)
	queue_sprite = Sprite2D.new()
	queue_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	queue_sprite.material = _sprite("res://assets/gen/bag_empty.png", Vector2.ZERO, 1).material
	queue_sprite.position = QUEUE_POS
	queue_sprite.scale = Vector2(0.62, 0.62)
	queue_sprite.modulate = Color(0.5, 0.5, 0.62)
	queue_sprite.visible = false
	add_child(queue_sprite)
	customer = Sprite2D.new()
	customer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	customer.material = queue_sprite.material
	customer.position = Vector2(480, CUST_HOME.y)
	add_child(customer)
	counter = _sprite("res://assets/counter_top.png", Vector2(0, COUNTER_Y), 0.5, false)
	add_child(counter)
	glass_flash = ColorRect.new()
	glass_flash.position = GLASS.position
	glass_flash.size = GLASS.size
	glass_flash.color = Color(1, 1, 1, 0)
	glass_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glass_flash)
	var pos_sprite := _sprite("res://assets/gen/pos_terminal.png", Vector2(2, 246), 0.42, false)
	add_child(pos_sprite)
	pos_total = _label("$0.00", Vector2(12, 260), 15, Color(0.7, 1, 0.75), 86, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(pos_total)
	pos_lines = _label("", Vector2(14, 282), 10, Color(0.6, 1, 0.66), 84)
	pos_lines.size.y = 46
	pos_lines.clip_text = true
	pos_lines.add_theme_constant_override("outline_size", 0)
	pos_lines.add_theme_constant_override("line_spacing", -2)
	add_child(pos_lines)
	bag = _sprite("res://assets/gen/bag_empty.png", BAG_POS, 0.55)
	bag.offset = Vector2(0, -95)
	add_child(bag)
	bag_label = _label("탭해서 건네기!", BAG_POS + Vector2(-50, -128), 12, Color(1, 0.92, 0.45), 100, HORIZONTAL_ALIGNMENT_CENTER)
	bag_label.visible = false
	add_child(bag_label)
	# under-counter shelf: tip jar, cat, microwave
	jar = _sprite("res://assets/gen/tip_jar.png", JAR_POS, 0.5)
	add_child(jar)
	cat = _sprite("res://assets/cat_full.png", CAT_POS, 0.42)
	cat.offset = Vector2(0, -70)
	add_child(cat)
	micro = _sprite("res://assets/gen/microwave.png", MICRO_POS, 0.5)
	add_child(micro)
	micro_label = _label("", MICRO_POS + Vector2(-50, -58), 12, Color(1, 0.75, 0.4), 100, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(micro_label)
	goods_layer = Node2D.new()
	add_child(goods_layer)
	fx_layer = Node2D.new()
	fx_layer.z_index = 40
	add_child(fx_layer)
	dark_flash = ColorRect.new()
	dark_flash.position = Vector2(-60, -80)
	dark_flash.size = Vector2(480, 800)
	dark_flash.color = Color(0.0, 0.0, 0.04, 0.0)
	dark_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark_flash.z_index = 39
	add_child(dark_flash)
	# speech bubble: name + line
	bubble = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.93)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(6)
	sb.border_color = Color(0.2, 0.15, 0.2)
	sb.set_border_width_all(2)
	bubble.add_theme_stylebox_override("panel", sb)
	bubble.position = Vector2(192, 52)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 0)
	bubble.add_child(bv)
	bubble_name = Label.new()
	bubble_name.add_theme_font_size_override("font_size", 10)
	bubble_name.add_theme_color_override("font_color", Color(0.85, 0.42, 0.15))
	bv.add_child(bubble_name)
	bubble_label = Label.new()
	bubble_label.add_theme_font_size_override("font_size", 11)
	bubble_label.add_theme_color_override("font_color", Color(0.2, 0.15, 0.2))
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_label.custom_minimum_size = Vector2(150, 0)
	bv.add_child(bubble_label)
	bubble.visible = false
	bubble.z_index = 30
	add_child(bubble)
	patience_bg = ColorRect.new()
	patience_bg.position = Vector2(110, 84)
	patience_bg.size = Vector2(80, 7)
	patience_bg.color = Color(0.1, 0.08, 0.12, 0.85)
	patience_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patience_bg.visible = false
	add_child(patience_bg)
	patience_fill = ColorRect.new()
	patience_fill.position = Vector2(1, 1)
	patience_fill.size = Vector2(78, 5)
	patience_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patience_bg.add_child(patience_fill)
	# HUD
	var hud := ColorRect.new()
	hud.position = Vector2(-60, -80)
	hud.size = Vector2(480, 124)
	hud.color = Color(0.06, 0.05, 0.12, 0.72)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	hud_night = _label("NIGHT 1", Vector2(10, 8), 15, Color(1, 0.85, 0.45))
	hud_clock = _label("00:00", Vector2(126, 6), 18, Color(0.85, 0.92, 1), 100, HORIZONTAL_ALIGNMENT_CENTER)
	hud_tips = _label("팁 $0", Vector2(204, 8), 14, Color(1, 0.9, 0.5), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	hud_cust = _label("손님 0/6", Vector2(10, 27), 11, Color(0.8, 0.85, 0.95))
	hud_angry = _label("", Vector2(204, 27), 11, Color(1, 0.55, 0.5), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	for l in [hud_night, hud_clock, hud_tips, hud_cust, hud_angry]:
		add_child(l)
	pause_btn = Button.new()
	pause_btn.text = "II"
	pause_btn.position = Vector2(312, 6)
	pause_btn.size = Vector2(38, 34)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.pressed.connect(_toggle_pause)
	add_child(pause_btn)
	hint = _label("", Vector2(10, 524), 13, Color(1, 0.95, 0.7), 340, HORIZONTAL_ALIGNMENT_CENTER)
	hint.z_index = 45
	add_child(hint)
	overlay = ColorRect.new()
	overlay.position = Vector2(-60, -80)
	overlay.size = Vector2(480, 800)
	overlay.color = Color(0.03, 0.02, 0.08, 0.72)
	overlay.z_index = 85
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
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
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	panel_box = VBoxContainer.new()
	panel_box.add_theme_constant_override("separation", 9)
	panel.add_child(panel_box)
	add_child(panel)


# ---------------------------------------------------------------- panels

func _open_panel(lines: Array, buttons: Array) -> void:
	for c in panel_box.get_children():
		c.queue_free()
	for ln in lines:
		var l := Label.new()
		l.text = ln[0]
		l.add_theme_font_size_override("font_size", ln[1])
		l.add_theme_color_override("font_color", ln[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(260, 0)
		panel_box.add_child(l)
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(260, 44)
		btn.add_theme_font_size_override("font_size", 16)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func():
			SoundManager.play_ui_click()
			b[1].call())
		panel_box.add_child(btn)
	overlay.visible = true
	panel.visible = true
	panel.reset_size()
	await get_tree().process_frame
	panel.reset_size()
	panel.position = Vector2(180 - panel.size.x * 0.5, maxf(frontend.top_y() + 6, 310 - panel.size.y * 0.5))
	panel.modulate.a = 0.0
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, 0.2)


func _close_panel() -> void:
	overlay.visible = false
	panel.visible = false


func _show_title() -> void:
	state = "menu"
	_close_panel()
	frontend.show_title()


func _cfg() -> Dictionary:
	if night >= ENDLESS_NIGHT:
		return D.ENDLESS
	return NIGHTS[night - 1]


## Night intro card: title, the boss's note, what is new tonight.
func show_night_intro(n: int) -> void:
	night = n
	state = "intro_card"
	_clear_customer(true)
	served = 0
	angry = 0
	tips = 0
	tips_shown = 0
	clock = 0.0
	hud_clock.text = "00:00"
	_update_hud()
	var c := _cfg()
	var count_txt := "손님 %d명" % c["customers"] if n < ENDLESS_NIGHT else "최고 기록 %d명" % int(save["endless_best"])
	_open_panel([
		["NIGHT %d" % n if n < ENDLESS_NIGHT else "보너스 모드", 13, Color(0.75, 0.8, 0.95)],
		[c["title"], 24, Color(1, 0.82, 0.4)],
		["사장님 쪽지\n\"" + c["note"] + "\"", 12, Color(0.92, 0.88, 0.78)],
		["%s · %s" % [count_txt, c["tag"]], 12, Color(0.7, 0.95, 0.8)],
	], [["출근!", func(): _start_night(n)], ["근무 일지", func(): _to_menu()]])
	if shots_dir != "":
		await get_tree().create_timer(0.5).timeout
		await _snap("03_intro_n%d" % n)
	if bot:
		_bot_after(0.6, func(): _start_night(n))


func _to_menu() -> void:
	run_id += 1
	get_tree().paused = false
	_clear_customer(true)
	_close_panel()
	state = "menu"
	frontend.show_menu()


func _build_schedule() -> void:
	schedule.clear()
	if night >= ENDLESS_NIGHT:
		return
	var total: int = _cfg()["customers"]
	for i in total:
		schedule.append({})
	var used := {}
	for s in D.STORY.get(night, []):
		var idx := clampi(int(round(float(s[1]) * (total - 1))), 0, total - 1)
		while not schedule[idx].is_empty():
			idx = (idx + 1) % total
		schedule[idx] = {"kind": "story", "r": s[0]}
		used[s[0]] = true
	if night == D.GHOST_NIGHT:
		var gi := clampi(int(round(D.GHOST_AT * (total - 1))), 0, total - 1)
		while not schedule[gi].is_empty():
			gi = (gi + 1) % total
		schedule[gi] = {"kind": "ghost"}
	# other regulars drop by once (generic line), the rest are passers-by
	var others := []
	for r in D.REGULARS.size():
		if not used.has(r):
			others.append(r)
	others.shuffle()
	for i in total:
		if schedule[i].is_empty():
			if others.size() > 0 and randf() < 0.5:
				schedule[i] = {"kind": "regular", "r": others.pop_back()}
			else:
				schedule[i] = {"kind": "random", "look": D.RANDOM_LOOKS.pick_random()}


func _entry_at(i: int) -> Dictionary:
	if night >= ENDLESS_NIGHT:
		if randf() < 0.45:
			return {"kind": "regular", "r": randi() % D.REGULARS.size()}
		return {"kind": "random", "look": D.RANDOM_LOOKS.pick_random()}
	if i < schedule.size():
		return schedule[i]
	return {}


func _start_night(n: int) -> void:
	run_id += 1
	var my_run := run_id
	get_tree().paused = false
	night = n
	_clear_customer(true)
	served = 0
	angry = 0
	perfect_customers = 0
	tips = 0
	tips_shown = 0
	combo = 0
	best_combo = 0
	scans = 0
	perfect_scans = 0
	patience_left_sum = 0.0
	chain = 0
	cust_index = 0
	treat_used = false
	flickered = false
	clock = 0.0
	_build_schedule()
	next_entry = _entry_at(0)
	state = "intro"
	_close_panel()
	frontend.hide_all()
	_update_hud()
	var card := _label(("NIGHT %d" % night) if night < ENDLESS_NIGHT else "ENDLESS", Vector2(0, 240), 34, Color(1, 0.85, 0.45), 360, HORIZONTAL_ALIGNMENT_CENTER)
	var sub := _label(str(_cfg()["title"]), Vector2(0, 286), 16, Color(0.95, 0.95, 1), 360, HORIZONTAL_ALIGNMENT_CENTER)
	for l in [card, sub]:
		l.z_index = 62
		fx_layer.add_child(l)
		l.modulate.a = 0.0
		var tw: Tween = l.create_tween()
		tw.tween_property(l, "modulate:a", 1.0, 0.25)
		tw.tween_interval(0.8)
		tw.tween_property(l, "modulate:a", 0.0, 0.25)
		tw.tween_callback(l.queue_free)
	SoundManager.play_chime()
	await get_tree().create_timer(1.1, false).timeout
	if my_run != run_id:
		return
	state = "serving"
	_next_customer()


func _end_night(failed: bool) -> void:
	state = "result"
	_clear_customer(false)
	hint.text = ""
	audio.intensity = 0.0
	var cfg := _cfg()
	save["wallet"] = int(save["wallet"]) + tips
	var endless := night >= ENDLESS_NIGHT
	var lines := []
	var buttons := []
	if endless:
		var best := int(save["endless_best"])
		save["endless_best"] = maxi(best, served)
		save_game()
		lines = [
			["끝없는 밤 · 근무 끝", 22, Color(1, 0.82, 0.4)],
			["손님 %d명%s" % [served, "  (최고 기록!)" if served > best else ""], 20, Color(0.9, 0.95, 1)],
			["받은 팁 $%d · 최고 연속 PERFECT %d\n지갑 $%d" % [tips, best_combo, int(save["wallet"])], 13, Color(0.85, 0.88, 1)],
		]
		buttons = [["다시 도전", func(): _start_night(night)], ["근무 일지", func(): _to_menu()]]
	else:
		var perfect_ratio := float(perfect_scans) / maxf(1.0, float(scans))
		var avg_left := patience_left_sum / maxf(1.0, float(served))
		var stars := 0
		if not failed:
			stars = 1
			if perfect_ratio >= 0.75:
				stars += 1
			if angry == 0 and avg_left >= 0.4:
				stars += 1
		var key := str(night)
		var new_best := tips > int(save["best"].get(key, 0))
		save["stars"][key] = maxi(int(save["stars"].get(key, 0)), stars)
		save["best"][key] = maxi(int(save["best"].get(key, 0)), tips)
		var unlocked_now := false
		if not failed and night >= int(save["unlocked"]):
			save["unlocked"] = night + 1
			unlocked_now = true
		save_game()
		var star_txt := ""
		for i in 3:
			star_txt += "★" if i < stars else "☆"
		var note: String = "오늘은 힘들었지? 바코드 끝이 보이는 쪽을 탭하면 한 번에 돌아가. 내일 다시 해 보자." if failed else str(cfg["after"])
		lines = [
			["근무 일지 · NIGHT %d" % night, 12, Color(0.75, 0.8, 0.95)],
			[("실패..." if failed else "근무 끝!"), 24, Color(1, 0.82, 0.4) if not failed else Color(1, 0.55, 0.5)],
			[star_txt, 30, Color(1, 0.86, 0.35)],
			["받은 팁  $%d%s   (지갑 $%d)\n손님 %d/%d명 · 완벽 계산 %d명 · 화남 %d명\nPERFECT %d%% · 평균 여유 %d%% · 최고 연속 %d" % [tips, "  최고 기록!" if new_best and tips > 0 else "", int(save["wallet"]), served, cfg["customers"], perfect_customers, angry, int(perfect_ratio * 100), int(avg_left * 100), best_combo], 12, Color(0.9, 0.92, 1)],
			["★ 완주   ★ PERFECT 75% 이상   ★ 화남 0명 + 평균 여유 40% 이상", 10, Color(0.65, 0.68, 0.8)],
			["사장님 쪽지: \"" + note + "\"", 11, Color(0.92, 0.88, 0.78)],
		]
		if not failed and night < NIGHTS.size():
			var nx: Dictionary = NIGHTS[night]
			lines.append([("새로 열림! " if unlocked_now else "") + "내일 밤: NIGHT %d · %s" % [night + 1, nx["title"]], 11, Color(0.7, 0.95, 0.8)])
			buttons.append(["다음 밤으로", func(): show_night_intro(night + 1)])
		elif not failed:
			lines.append([("새로 열림! 끝없는 밤 모드 · " if unlocked_now else "") + "1챕터 완주! 고마워요.", 12, Color(0.7, 0.95, 0.8)])
			buttons.append(["끝없는 밤 도전", func(): show_night_intro(ENDLESS_NIGHT)])
		buttons.append(["다시 하기", func(): _start_night(night)])
		buttons.append(["근무 일지", func(): _to_menu()])
	_open_panel(lines, buttons)
	if shots_dir != "":
		await get_tree().create_timer(0.5).timeout
		_snap("night%d_result" % night)
	if bot:
		_bot_after(1.2, func():
			if night >= bot_nights or failed:
				get_tree().quit()
			else:
				show_night_intro(night + 1))


func _toggle_pause() -> void:
	if state != "serving" or get_tree().paused:
		return
	SoundManager.play_ui_click()
	_release_drag()
	pointer_down = false
	get_tree().paused = true
	_open_panel([["일시정지", 22, Color(1, 0.82, 0.4)], [str(_cfg()["title"]), 12, Color(0.75, 0.8, 0.95)]], [
		["계속하기", func():
			_close_panel()
			get_tree().paused = false],
		["처음부터 다시", func(): _start_night(night)],
		["근무 일지", func(): _to_menu()],
	])


# ---------------------------------------------------------------- save / settings

func load_game() -> void:
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				save[k] = d[k]
	SoundManager.muted = false


func save_game() -> void:
	save["haptics"] = SoundManager.haptics_enabled
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save))


func apply_settings() -> void:
	SoundManager.haptics_enabled = bool(save["haptics"])
	ShiftAudio.set_volume("Music", float(save["vol_music"]))
	ShiftAudio.set_volume("Ambience", float(save["vol_music"]))
	ShiftAudio.set_volume("SFX", float(save["vol_sfx"]))


func upg(id: String) -> int:
	return int(save["upg"].get(id, 0))


# ---------------------------------------------------------------- customers

func _entry_look(e: Dictionary) -> int:
	match str(e.get("kind", "")):
		"story", "regular":
			return int(D.REGULARS[e["r"]]["look"])
		"ghost":
			return 6
	return int(e.get("look", 6))


func _next_customer() -> void:
	if state != "serving":
		return
	if night < ENDLESS_NIGHT and cust_index >= _cfg()["customers"]:
		_end_night(false)
		return
	cust_entry = next_entry
	cust_index += 1
	next_entry = _entry_at(cust_index)
	_set_mood("normal")
	customer.modulate = Color(0.72, 0.9, 1.0, 0.62) if cust_entry.get("kind") == "ghost" else Color.WHITE
	# the one waiting in the queue steps up
	var from_queue := queue_sprite.visible
	customer.position = QUEUE_POS if from_queue else Vector2(480, CUST_HOME.y)
	customer.scale = Vector2(0.62, 0.62) if from_queue else Vector2.ONE
	_update_queue()
	cust_state = "arriving"
	cust_errors = 0
	cust_all_perfect = true
	cust_sum = 0.0
	bag_ready = false
	bag.texture = load("res://assets/gen/bag_empty.png")
	bag_label.visible = false
	pos_total.text = "$0.00"
	pos_lines.text = "손님 %d" % cust_index
	var tw: Tween = create_tween()
	tw.tween_property(customer, "position", CUST_HOME, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(customer, "scale", Vector2.ONE, 0.32)
	tw.tween_callback(_place_goods)


func _update_queue() -> void:
	var more := night >= ENDLESS_NIGHT or cust_index < int(_cfg()["customers"])
	if more and not next_entry.is_empty() and next_entry.get("kind") != "ghost":
		queue_sprite.texture = load("res://assets/gen/customer_%d_normal.png" % _entry_look(next_entry))
		if not queue_sprite.visible:
			queue_sprite.visible = true
			queue_sprite.modulate.a = 0.0
			queue_sprite.create_tween().tween_property(queue_sprite, "modulate:a", 1.0, 0.3)
	else:
		queue_sprite.visible = false


func _set_mood(m: String) -> void:
	customer.texture = load("res://assets/gen/customer_%d_%s.png" % [_entry_look(cust_entry), m])


func _cust_name() -> String:
	match str(cust_entry.get("kind", "")):
		"story", "regular":
			return str(D.REGULARS[cust_entry["r"]]["name"])
		"ghost":
			return "???"
	return "손님"


func _say(text: String, dur := 1.8) -> void:
	bubble_name.text = _cust_name()
	bubble_label.text = text
	bubble.visible = true
	bubble.reset_size()
	bubble.scale = Vector2(0.6, 0.6)
	bubble.pivot_offset = Vector2(0, bubble.size.y)
	var tw: Tween = bubble.create_tween()
	tw.tween_property(bubble, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(dur)
	tw.tween_callback(func(): bubble.visible = false)


func _arrive_line() -> String:
	var k := str(cust_entry.get("kind", ""))
	if k == "story":
		return str(D.REGULARS[cust_entry["r"]]["story"][night][0])
	if k == "regular":
		return str(D.REGULARS[cust_entry["r"]]["lines"].pick_random())
	if k == "ghost":
		return D.GHOST_LINES[0]
	return str(D.RANDOM_ARRIVE.pick_random())


func _leave_line(happy: bool) -> String:
	var k := str(cust_entry.get("kind", ""))
	if not happy:
		return str(D.LINES_ANGRY.pick_random())
	if k == "story":
		return str(D.REGULARS[cust_entry["r"]]["story"][night][1])
	if k == "ghost":
		return D.GHOST_LINES[1]
	return str(D.LINES_HAPPY.pick_random())


func _difficulty() -> Dictionary:
	var c := _cfg().duplicate()
	if night >= ENDLESS_NIGHT:   # ramps with every customer served
		var k := float(served)
		c["items"] = Vector2i(2 + mini(served / 12, 1), 4 + mini(served / 8, 2))
		c["patience"] = maxf(4.6, 7.0 - k * 0.06)
		c["per_item"] = maxf(1.45, 1.9 - k * 0.01)
	return c


func _place_goods() -> void:
	cust_state = "placing"
	_cust_t0 = Time.get_ticks_msec() / 1000.0
	var cfg := _difficulty()
	var n := randi_range(cfg["items"].x, cfg["items"].y)
	var slots := range(SLOTS.size())
	slots.shuffle()
	_say(_arrive_line(), 2.2 if cust_entry.get("kind") == "story" else 1.6)
	var likes: Array = []
	if cust_entry.has("r"):
		likes = D.REGULARS[cust_entry["r"]]["likes"]
	var ghost: bool = cust_entry.get("kind") == "ghost"
	var heats := 0
	for i in n:
		var kind: Dictionary = Goods.KINDS.pick_random()
		if likes.size() > 0 and randf() < 0.6:
			var want: String = likes.pick_random()
			for k in Goods.KINDS:
				if k["id"] == want:
					kind = k
		var g: Node2D = Goods.new()
		g.setup(kind, randf() < float(cfg["hidden"]))
		g.heat = kind["id"] in D.HEATABLE and randf() < float(cfg["heat"]) and not ghost
		g.is_ghost = ghost
		if g.heat:
			heats += 1
		var target: Vector2 = SLOTS[slots[i]] + Vector2(randf_range(-6, 6), 0)
		g.position = Vector2(target.x, COUNTER_Y + 30)
		g.modulate.a = 0.0
		goods_layer.add_child(g)
		goods.append(g)
		var tw: Tween = g.create_tween()
		tw.tween_interval(0.11 * i)
		tw.tween_property(g, "modulate:a", 1.0, 0.07)
		tw.parallel().tween_property(g, "position", target + Vector2(0, -14), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(g, "position", target, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			g.settled = true
			g.land()
			SoundManager.play_flip())
	_sort_goods()
	patience_max = (float(cfg["patience"]) + float(cfg["per_item"]) * n + D.HEAT_PATIENCE * heats) * (1.0 + 0.08 * upg("chair"))
	if ghost:
		patience_max *= 1.6
	patience = patience_max
	await get_tree().create_timer(0.11 * n + 0.12, false).timeout
	if cust_state == "placing":
		cust_state = "waiting"
		patience_bg.visible = true


func _sort_goods() -> void:
	var arr := goods.duplicate()
	arr.sort_custom(func(a, b): return a.position.y < b.position.y)
	for i in arr.size():
		goods_layer.move_child(arr[i], i)


func _customer_done(happy: bool) -> void:
	cust_state = "leaving"
	patience_bg.visible = false
	bag_label.visible = false
	var was_ghost: bool = cust_entry.get("kind") == "ghost"
	if bot:
		print("CUST n=%d happy=%s items=%d dur=%.1f left=%.2f errs=%d perfect=%s" % [night, happy, goods.size(), Time.get_ticks_msec() / 1000.0 - _cust_t0, patience / patience_max, cust_errors, cust_all_perfect])
	if happy:
		served += 1
		var ratio := clampf(patience / patience_max, 0.0, 1.0)
		patience_left_sum += ratio
		var clean := cust_errors == 0 and cust_all_perfect
		var tip := int(round(cust_sum * 10.0)) + int(round(ratio * 150.0))
		if clean:
			tip = int(tip * 1.5)
			perfect_customers += 1
		tip = int(tip * (1.0 + 0.1 * upg("jar")))
		tips += tip
		_set_mood("happy")
		_say(_leave_line(true), 1.2 if cust_entry.get("kind") == "story" else 0.8)
		_float(Vector2(180, 150), ("완벽 계산! " if clean else "") + "팁 +$%d" % tip, Color(1, 0.9, 0.45) if clean else Color(0.9, 0.95, 1), 16)
		_coins(clampi(tip / 60, 3, 9))
		if clean:
			add_trauma(0.3)
		var fly := _sprite("res://assets/gen/bag_full.png", bag.position, 0.55)
		fly.offset = bag.offset
		fly.z_index = 35
		fx_layer.add_child(fly)
		var ft: Tween = fly.create_tween()
		ft.tween_property(fly, "position", customer.position + Vector2(30, 90), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ft.parallel().tween_property(fly, "scale", Vector2(0.35, 0.35), 0.22)
		ft.tween_property(fly, "modulate:a", 0.0, 0.1)
		ft.tween_callback(fly.queue_free)
	else:
		angry += 1
		combo = 0
		_set_mood("angry")
		_say(_leave_line(false), 0.8)
		_float(Vector2(180, 150), "손님이 화났어요!", Color(1, 0.5, 0.45), 16)
		SoundManager.play_miss()
		add_trauma(0.45)
		for g in goods:
			if not g.scanned:
				var t: Tween = g.create_tween()
				t.tween_property(g, "position:y", COUNTER_Y + 20, 0.2)
				t.parallel().tween_property(g, "modulate:a", 0.0, 0.2)
	_clear_micro()
	bag.texture = load("res://assets/gen/bag_empty.png")
	_update_hud()
	var my_run := run_id
	await get_tree().create_timer(0.45 if not was_ghost else 1.0, false).timeout
	if my_run != run_id:
		return
	var leaving := customer
	var tw: Tween = create_tween()
	if was_ghost:
		tw.tween_property(leaving, "modulate:a", 0.0, 0.6)
	else:
		tw.tween_property(leaving, "position:x", -140.0 if happy else 500.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if my_run != run_id:
		return
	for g in goods:
		if is_instance_valid(g):
			g.queue_free()
	goods.clear()
	cust_state = "none"
	if state != "serving":
		return
	if angry >= MAX_ANGRY:
		_end_night(true)
		return
	_next_customer()


func _clear_customer(instant: bool) -> void:
	for g in goods:
		if is_instance_valid(g):
			g.queue_free()
	goods.clear()
	_clear_micro()
	dragging = null
	cust_state = "none"
	bubble.visible = false
	patience_bg.visible = false
	bag_label.visible = false
	bag_ready = false
	if instant:
		customer.position.x = 480
		queue_sprite.visible = false


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if state == "serving" and cust_state in ["placing", "waiting"]:
		patience -= delta * (0.5 if cust_state == "placing" else 1.0)
		var r := clampf(patience / patience_max, 0.0, 1.0)
		if r < 0.15 and upg("treat") > 0 and not treat_used:
			_cat_soothe()
			r = clampf(patience / patience_max, 0.0, 1.0)
		patience_fill.size.x = 78.0 * r
		patience_fill.color = Color(0.45, 0.9, 0.5).lerp(Color(1, 0.35, 0.3), 1.0 - r)
		patience_bg.position.x = 110 + (sin(Time.get_ticks_msec() * 0.04) * 1.5 if r < 0.3 else 0.0)
		if r < 0.45 and customer.texture.resource_path.ends_with("normal.png"):
			_set_mood("angry")
		if patience <= 0.0:
			_release_drag()
			_customer_done(false)
		audio.intensity = clampf((1.0 - r) * 0.8 + float(night) * 0.06, 0.0, 1.0)
	if state == "serving":
		if night >= ENDLESS_NIGHT:
			hud_clock.text = "%d명째" % (served + angry + 1)
		else:
			var total: int = _cfg()["customers"]
			clock = lerpf(clock, float(cust_index - 1) / float(total) * 360.0, delta * 2.0)
			hud_clock.text = "%02d:%02d" % [int(clock) / 60, int(clock) % 60]
			if (night == 5 or night == 6) and not flickered and clock >= 284.0:
				flickered = true
				_flicker()
		_update_micro(delta)
	if bag_ready:
		bag_label.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)
		bag.scale = Vector2.ONE * 0.55 * (1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.012))
	glass_flash.color.a = maxf(0.0, glass_flash.color.a - delta * 3.0)
	# tips counter ticks up
	if absf(tips_shown - tips) > 0.5:
		tips_shown = move_toward(tips_shown, tips, maxf(60.0, absf(tips - tips_shown) * 4.0) * delta)
		hud_tips.text = "팁 $%d" % int(tips_shown)
	_update_shake(delta)
	_update_hint()
	if bot and not _bot_busy and state == "serving":
		_bot_step()


func _update_hud() -> void:
	hud_night.text = ("NIGHT %d" % night) if night < ENDLESS_NIGHT else "ENDLESS"
	hud_tips.text = "팁 $%d" % int(tips_shown)
	hud_cust.text = ("손님 %d/%d" % [served + angry, _cfg()["customers"]]) if night < ENDLESS_NIGHT else ("최고 %d명" % int(save["endless_best"]))
	var s := ""
	for i in MAX_ANGRY:
		s += "✖" if i < angry else "·"
	hud_angry.text = "화남 " + s


func _update_hint() -> void:
	if state != "serving" or night > 2:
		hint.text = ""
		return
	if not hint_turn_done:
		for g in goods:
			if g.settled and not g.scanned and not g.barcode_visible():
				hint.text = "바코드 끝이 살짝 보이는 쪽을 탭하면 돌아가요"
				return
	if not hint_scan_done and goods.size() > 0:
		hint.text = "↑ 상품을 끌어서 스캐너 위로 슥! (너무 빠르면 실패)"
		return
	if micro_state == "ready":
		hint.text = "띵! 전자레인지를 탭해서 꺼내요"
		return
	if not hint_heat_done and micro_state == "heating":
		hint.text = "데우는 중... 그 사이 다른 물건을 찍어요"
		return
	if bag_ready:
		hint.text = "봉투를 탭해서 건네요!"
		return
	hint.text = ""


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var w := _to_world(event.position)
		if event.pressed:
			pointer_press(w)
		else:
			pointer_release(w)
	elif event is InputEventMouseMotion and pointer_down:
		pointer_move(_to_world(event.position))


func _to_world(p: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * p


func pointer_press(w: Vector2) -> void:
	if state != "serving":
		return
	if Rect2(CAT_POS + Vector2(-34, -62), Vector2(68, 62)).has_point(w):
		SoundManager.play_meow_soft()
		var ct: Tween = cat.create_tween()
		ct.tween_property(cat, "scale", Vector2(0.46, 0.38), 0.06)
		ct.tween_property(cat, "scale", Vector2(0.42, 0.42), 0.12)
		return
	if micro_state == "ready" and Rect2(MICRO_POS - Vector2(52, 40), Vector2(104, 80)).has_point(w):
		_take_from_micro()
		return
	pointer_down = true
	press_pos = w
	last_pos = w
	press_time = Time.get_ticks_msec() / 1000.0
	speed = 0.0
	drag_moved = false
	erred_this_pass = false
	if bag_ready and Rect2(BAG_POS + Vector2(-40, -110), Vector2(80, 115)).has_point(w):
		_hand_bag()
		pointer_down = false
		return
	if cust_state != "waiting" and cust_state != "placing":
		return
	for i in range(goods.size() - 1, -1, -1):
		var g: Node2D = goods[i]
		if g.settled and not g.scanned and g.hit(w):
			dragging = g
			drag_offset = g.position - w
			g.set_held(true)
			return


func pointer_move(w: Vector2) -> void:
	var dt := maxf(get_process_delta_time(), 0.001)
	var inst := (w - last_pos).length() / dt
	speed = lerpf(speed, inst, 0.5)
	last_pos = w
	if dragging == null:
		return
	if (w - press_pos).length() > 9.0:
		drag_moved = true
	var p := w + drag_offset
	p.x = clampf(p.x, COUNTER_AREA.position.x, COUNTER_AREA.end.x)
	p.y = clampf(p.y, COUNTER_AREA.position.y, COUNTER_AREA.end.y)
	dragging.position = p
	_check_scan(dragging)


func pointer_release(_w: Vector2) -> void:
	if not pointer_down:
		return
	pointer_down = false
	if dragging == null:
		return
	var g := dragging
	var quick := Time.get_ticks_msec() / 1000.0 - press_time < 0.35
	_release_drag()
	if not drag_moved and quick and not g.scanned:
		# tap the side where the barcode peeks out -> turn towards it
		var dir := 1 if press_pos.x >= g.global_position.x else -1
		g.turn(dir)
		SoundManager.play_flip()
		if not hint_turn_done and g.barcode_visible():
			hint_turn_done = true


func _release_drag() -> void:
	if dragging and is_instance_valid(dragging):
		dragging.set_held(false)
		dragging.set_glow(false)
		_sort_goods()
	dragging = null


func _check_scan(g: Node2D) -> void:
	var over := GLASS.grow(-2).has_point(g.barcode_world()) if g.barcode_visible() else GLASS.has_point(g.position + Vector2(0, -g.size.y * 0.4))
	g.set_glow(GLASS.grow(30).has_point(g.barcode_world()))
	if not over:
		erred_this_pass = false
		return
	if erred_this_pass:
		return
	if not g.barcode_visible():
		erred_this_pass = true
		_scan_error(g)
		return
	if not g.ghost_solid():
		erred_this_pass = true
		_float(GLASS.get_center() + Vector2(0, -30), "스르륵... 손에 안 잡혀요", Color(0.75, 0.9, 1), 12)
		return
	if speed > TOO_FAST:
		erred_this_pass = true
		combo = 0
		SoundManager.play_misread()
		_float(GLASS.get_center() + Vector2(0, -30), "휙! 너무 빨라서 인식 실패", Color(1, 0.7, 0.5), 12)
		return
	var lv := mini(upg("scanner"), 3)
	_scan(g, speed >= SPEED_MIN[lv] and speed <= SPEED_MAX[lv])


func _scan(g: Node2D, perfect: bool) -> void:
	g.mark_scanned()
	_release_drag()
	hint_scan_done = true
	scans += 1
	cust_sum += float(g.kind["price"])
	var now := Time.get_ticks_msec() / 1000.0
	chain = chain + 1 if now - last_scan_t <= CHAIN_WINDOW else 1
	last_scan_t = now
	var chain_bonus := 15 * (chain - 1)
	if perfect:
		perfect_scans += 1
		combo += 1
		best_combo = maxi(best_combo, combo)
		SoundManager.play_perfect(combo)
		glass_flash.color = Color(1, 1, 1, 0.75)
		_float(GLASS.get_center() + Vector2(0, -30), "BEEP! PERFECT" + (" x%d" % combo if combo > 1 else ""), Color(1, 0.95, 0.5), 15)
		add_trauma(0.18 if chain < 3 else 0.32)
		_hit_stop(0.04)
	else:
		combo = 0
		cust_all_perfect = false
		SoundManager.play_beep(0)
		glass_flash.color = Color(0.7, 1, 0.8, 0.5)
		_float(GLASS.get_center() + Vector2(0, -30), "삑" + (" (천천히 했어요)" if speed < 200 else " (조금 빨랐어요)"), Color(0.8, 0.95, 1), 12)
	if chain >= 2:
		tips += chain_bonus
		_float(GLASS.get_center() + Vector2(0, -52), "연속 x%d  +$%d" % [chain, chain_bonus], Color(0.6, 1, 0.8), 13)
	SoundManager.haptic(12)
	_spark(g.barcode_world())
	pos_total.text = "$%.2f" % cust_sum
	var names := []
	for x in goods:
		if x.scanned:
			names.append("%s %.2f" % [x.kind["name"], x.kind["price"]])
	pos_lines.text = "\n".join(names.slice(maxi(0, names.size() - 3)))
	if g.heat:
		_to_micro(g)
	else:
		_to_bag(g)


func _to_bag(g: Node2D) -> void:
	var tw: Tween = g.create_tween()
	var mid := (g.position + BAG_POS) * 0.5 + Vector2(0, -70)
	tw.tween_property(g, "position", mid, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "position", BAG_POS + Vector2(0, -50), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(g, "scale", Vector2(0.5, 0.5), 0.13)
	tw.tween_callback(func():
		g.visible = false
		g.set_meta("bagged", true)
		bag.texture = load("res://assets/gen/bag_full.png")
		var bt: Tween = bag.create_tween()
		bt.tween_property(bag, "scale", Vector2(0.62, 0.5), 0.05)
		bt.tween_property(bag, "scale", Vector2(0.55, 0.55), 0.1)
		_check_all_scanned())


func _scan_error(g: Node2D) -> void:
	cust_errors += 1
	combo = 0
	patience -= 1.5
	g.shake()
	SoundManager.play_misread()
	add_trauma(0.2)
	glass_flash.color = Color(1, 0.2, 0.2, 0.6)
	_float(GLASS.get_center() + Vector2(0, -30), "삐빅! 바코드가 반대쪽이에요", Color(1, 0.55, 0.5), 13)


func _check_all_scanned() -> void:
	if cust_state != "waiting" and cust_state != "placing":
		return
	for g in goods:
		if not g.has_meta("bagged"):
			return
	bag_ready = true
	bag_label.visible = true
	SoundManager.play_chime()


func _hand_bag() -> void:
	bag_ready = false
	bag.scale = Vector2(0.55, 0.55)
	_customer_done(true)


func _cat_soothe() -> void:
	treat_used = true
	patience = patience_max * 0.5
	SoundManager.play_meow()
	var ct: Tween = cat.create_tween()
	ct.tween_property(cat, "position:y", CAT_POS.y - 16, 0.12)
	ct.tween_property(cat, "position:y", CAT_POS.y, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_float(Vector2(180, 170), "냐옹~ 고양이가 손님을 달랬어요", Color(1, 0.8, 0.9), 13)


func _flicker() -> void:
	SoundManager.play_ghost()
	var tw: Tween = dark_flash.create_tween()
	for i in 3:
		tw.tween_property(dark_flash, "color:a", 0.75, 0.05)
		tw.tween_property(dark_flash, "color:a", 0.0, 0.09)
	tw.tween_interval(0.25)
	tw.tween_property(dark_flash, "color:a", 0.6, 0.04)
	tw.tween_property(dark_flash, "color:a", 0.0, 0.3)


# ---------------------------------------------------------------- microwave

func _to_micro(g: Node2D) -> void:
	micro_items.append(g)
	if micro_state == "idle":
		micro_state = "heating"
		micro_t = HEAT_TIME
		micro.texture = load("res://assets/gen/microwave_on.png")
	else:
		micro_t += 1.0
		micro_state = "heating"
	var tw: Tween = g.create_tween()
	tw.tween_property(g, "position", MICRO_POS + Vector2(-14, 10), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(g, "scale", Vector2(0.4, 0.4), 0.22)
	tw.tween_callback(func(): g.visible = false)


func _update_micro(delta: float) -> void:
	if micro_state == "heating":
		micro_t -= delta
		micro_label.text = "%.1f" % maxf(micro_t, 0.0)
		micro.position.x = MICRO_POS.x + sin(Time.get_ticks_msec() * 0.06) * 0.6
		if micro_t <= 0.0:
			micro_state = "ready"
			micro_t = BURN_TIME
			micro.position.x = MICRO_POS.x
			SoundManager.play_chime()
			_float(MICRO_POS + Vector2(0, -60), "띵!", Color(1, 0.9, 0.5), 16)
	elif micro_state == "ready":
		micro_t -= delta
		micro_label.text = "띵! 탭!"
		micro_label.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.015)
		if micro_t <= 0.0:   # left too long: burnt
			cust_all_perfect = false
			cust_errors += 1
			patience -= 2.5
			_float(MICRO_POS + Vector2(0, -60), "앗, 탔어요! 손님 짜증 +", Color(1, 0.5, 0.4), 13)
			SoundManager.play_misread()
			_take_from_micro()


func _take_from_micro() -> void:
	hint_heat_done = true
	var items := micro_items.duplicate()
	_clear_micro()
	SoundManager.play_flip()
	for g in items:
		if is_instance_valid(g):
			g.visible = true
			g.scale = Vector2.ONE
			g.position = MICRO_POS + Vector2(0, -20)
			_to_bag(g)


func _clear_micro() -> void:
	micro_items.clear()
	micro_state = "idle"
	if micro_label:
		micro_label.text = ""
		micro_label.modulate.a = 1.0
	if micro:
		micro.texture = load("res://assets/gen/microwave.png")
		micro.position = MICRO_POS


# ---------------------------------------------------------------- fx

func add_trauma(a: float) -> void:
	if bool(save["shake"]):
		trauma = clampf(trauma + a, 0.0, 1.0)


func _update_shake(delta: float) -> void:
	if trauma <= 0.0:
		return
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	trauma = maxf(trauma - 1.6 * real_dt, 0.0)
	var s := trauma * trauma
	_shake_t += real_dt * 30.0
	cam.offset = Vector2(7.0 * s * sin(_shake_t * 1.7), 5.0 * s * sin(_shake_t * 2.3))
	cam.rotation = 0.02 * s * sin(_shake_t * 1.1)
	if trauma == 0.0:
		cam.offset = Vector2.ZERO
		cam.rotation = 0.0


var _hit_stop_id := 0
func _hit_stop(duration: float) -> void:
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0


func _float(pos: Vector2, text: String, color: Color, fs: int) -> void:
	var l := _label(text, pos + Vector2(-130, 0), fs, color, 260, HORIZONTAL_ALIGNMENT_CENTER)
	fx_layer.add_child(l)
	l.pivot_offset = Vector2(130, fs * 0.5)
	l.scale = Vector2(0.7, 0.7)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 34, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


func _spark(pos: Vector2) -> void:
	for i in 8:
		var r := ColorRect.new()
		r.size = Vector2(3, 3)
		r.color = Color(1, 0.95, 0.6)
		r.position = pos
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx_layer.add_child(r)
		var a := TAU * i / 8.0
		var tw: Tween = r.create_tween()
		tw.set_parallel(true)
		tw.tween_property(r, "position", pos + Vector2(cos(a), sin(a)) * 26.0, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(r.queue_free)


## Coins fly from the customer into the tip jar.
func _coins(n: int) -> void:
	for i in n:
		var c := _label("●", customer.position + Vector2(randf_range(-30, 30), 80), 12, Color(1, 0.84, 0.3))
		c.add_theme_color_override("font_outline_color", Color(0.5, 0.32, 0.05))
		c.add_theme_constant_override("outline_size", 3)
		fx_layer.add_child(c)
		var tw: Tween = c.create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(c, "position", (c.position + JAR_POS) * 0.5 + Vector2(0, -60), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position", JAR_POS + Vector2(-6, -14), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			c.queue_free()
			SoundManager.play_coin()
			var jt: Tween = jar.create_tween()
			jt.tween_property(jar, "scale", Vector2(0.56, 0.46), 0.04)
			jt.tween_property(jar, "scale", Vector2(0.5, 0.5), 0.1))


# ---------------------------------------------------------------- test bot

func _bot_after(t: float, f: Callable) -> void:
	await get_tree().create_timer(t).timeout
	f.call()


func _snap(name: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))
	print("SNAP ", name, " night=", night, " served=", served, " angry=", angry, " tips=", tips)


func _bot_tap(w: Vector2) -> void:
	pointer_press(w)
	await get_tree().process_frame
	pointer_release(w)


func _bot_step() -> void:
	if micro_state == "ready":
		_bot_busy = true
		await get_tree().create_timer(randf_range(0.2, 0.6) * bot_slow).timeout
		if micro_state == "ready":
			pointer_press(MICRO_POS)
		_bot_busy = false
		return
	if bag_ready:
		_bot_busy = true
		await get_tree().create_timer(randf_range(0.3, 0.7) * bot_slow).timeout
		if bag_ready:
			pointer_press(BAG_POS + Vector2(0, -50))
		_bot_busy = false
		return
	if cust_state != "waiting":
		return
	for g in goods:
		if g.settled and not g.scanned:
			_bot_busy = true
			await get_tree().create_timer(randf_range(0.2, 0.45) * bot_slow).timeout
			if not is_instance_valid(g) or g.scanned or cust_state != "waiting":
				_bot_busy = false
				return
			var start: Vector2 = g.position + Vector2(0, -g.size.y * 0.5)
			if not g.barcode_visible() and randf() < 0.92:
				# reads the peeking edge (slow bot sometimes taps the wrong side)
				var side: int = g.barcode_side()
				if bot_slow > 1.5 and randf() < 0.25:
					side = -side
				await _bot_tap(start + Vector2(side * g.size.x * 0.3, 0))
				await get_tree().create_timer(0.2 * bot_slow).timeout
			else:
				if g.is_ghost:
					while is_instance_valid(g) and not g.ghost_solid():
						await get_tree().process_frame
				if not is_instance_valid(g):
					_bot_busy = false
					return
				pointer_press(start)
				var bar_off: Vector2 = g.barcode_world() - g.position
				var goal: Vector2 = GLASS.get_center() - bar_off - g.position + start
				var steps := 14
				var spd := randf_range(0.35, 1.5) / sqrt(bot_slow)
				for k in steps + 4:
					if not pointer_down:
						break
					var t := float(k + 1) / steps
					pointer_move(start.lerp(goal + Vector2(0, 30), t))
					if shots_dir != "" and served == 1 and k == 9 and not has_meta("snap_drag"):
						set_meta("snap_drag", true)
						_snap("02_drag")
					await get_tree().create_timer(0.016 / spd).timeout
				pointer_release(last_pos)
			_bot_busy = false
			if shots_dir != "" and night == 2 and micro_state == "heating" and not has_meta("snap_micro"):
				set_meta("snap_micro", true)
				_snap("05_micro")
			if shots_dir != "" and night == 2 and served == 3 and not has_meta("snap_n2"):
				set_meta("snap_n2", true)
				_snap("03_night2")
			return
