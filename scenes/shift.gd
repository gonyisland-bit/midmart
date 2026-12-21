extends Node2D
## Midnight Mart: Beep! — main game scene.
## A customer steps up and tosses their goods over the counter one by one. Each product turns
## over in the air; hold the screen to aim the hand scanner and let go while the barcode faces
## you: BEEP. Anything that lands unscanned gets thrown again (and the customer gets annoyed).
## Three angry customers end the night. Seven nights, then an endless mode.

const D := preload("res://scenes/shift_data.gd")
const Frontend := preload("res://scenes/frontend.gd")
const ShiftAudio := preload("res://scenes/shift_audio.gd")
const ThrownItem := preload("res://scenes/game/thrown_item.gd")
const SlidItem := preload("res://scenes/game/slid_item.gd")
const Scanner := preload("res://scenes/game/scanner.gd")
const Fx := preload("res://scenes/game/fx.gd")
const BotPlayer := preload("res://scenes/game/bot.gd")
const Pixel := preload("res://scenes/pixel.gd")
const NIGHTS: Array = D.NIGHTS

const CUST_HOME := Vector2(180, 200)
const QUEUE_POS := Vector2(292, 214)
const BAG_POS := Vector2(322, 402)        # bottom centre of the bag
const MAX_ANGRY := 3
const SCAN_Y := 392.0        # slide mode: red line of the scanner window on the counter
const SCAN_GOOD := 16.0      # barcode within this many px of the line = BEEP
const SCAN_PERFECT := 6.5
const MISS_COOLDOWN := 0.25
const SAVE_FILE := "user://shift_save.json"
const ENDLESS_NIGHT := 8
const FEVER_COMBO := 5      # PERFECTs in a row that start FEVER (double combo tips)

var night: int = 1
var state: String = "menu"   # menu, intro_card, intro, serving, result
var served: int = 0
var angry: int = 0
var perfect_customers: int = 0
var tips: int = 0
var tips_shown: float = 0.0
var combo: int = 0
var best_combo: int = 0
var shots: int = 0
var hits: int = 0
var perfects: int = 0
var drops: int = 0
var patience_left_sum: float = 0.0
var schedule: Array = []
var cust_index: int = 0
var flickered: bool = false
var clock: float = 0.0
var run_id: int = 0
var cust_id: int = 0

var cust_entry: Dictionary = {}
var next_entry: Dictionary = {}
var cust_busy: bool = false
var patience: float = 0.0
var patience_max: float = 1.0
var cust_clean: bool = true
var cust_sum: float = 0.0
var to_throw: Array = []
var airborne: Array = []
var cooldown: float = 0.0
var hint_done: bool = false
var fever: bool = false
var style: String = "slide"   # "slide" (prototype B: tap as the barcode crosses the scan line) or "throw"
var scan_win: Node2D
var scan_ready: bool = false
var scan_flash: float = 0.0
var scan_flash_col: Color = Color.GREEN
var fever_glow: TextureRect
var _tex_cache: Array = []   # textures decoded up front so no customer pops in with a hitch

var save_path: String = SAVE_FILE
var save := {"unlocked": 1, "stars": {}, "best": {}, "opening_seen": false, "haptics": true, "wallet": 0,
	"upg": {}, "vol_music": 1.0, "vol_sfx": 1.0, "shake": true, "endless_best": 0, "style": "slide"}

# nodes
var cam: Camera2D
var frontend: Node2D
var audio: Node
var scanner: Node2D
var fx: Node2D
var customer: Sprite2D
var queue_sprite: Sprite2D
var items_layer: Node2D
var bag: Sprite2D
var pos_total: Label
var pos_lines: Label
var bubble: PanelContainer
var bubble_name: Label
var bubble_label: Label
var patience_bg: ColorRect
var patience_fill: ColorRect
var dark_flash: ColorRect
var hud_night: Label
var hud_clock: Label
var hud_tips: Label
var hud_cust: Label
var hud_angry: Label
var hint: Label
var overlay: ColorRect
var panel: PanelContainer
var panel_box: VBoxContainer

# test bot: -- --bot [--shots=DIR] [--slow=K] [--nights=N]
var bot: bool = false
var shots_dir: String = ""
var bot_slow: float = 1.0
var bot_nights: int = 2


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
	_warm_textures()
	audio = ShiftAudio.new()
	add_child(audio)
	apply_settings()
	_build_scene()
	frontend = Frontend.new()
	frontend.main = self
	frontend.z_index = 80
	add_child(frontend)
	panel.theme = frontend.theme_ui
	if bot:
		var b: Node = BotPlayer.new()
		b.main = self
		add_child(b)
	audio.start()
	_show_title()


# ---------------------------------------------------------------- scene

func _sprite(path: String, pos: Vector2, sc: float, centered := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = centered
	s.position = pos
	s.scale = Vector2(sc, sc)
	Pixel.setup(s)
	return s


func _rect(pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _build_scene() -> void:
	cam = Camera2D.new()
	cam.position = Vector2(180, 320)
	cam.ignore_rotation = false
	add_child(cam)
	fx = Fx.new()
	fx.cam = cam
	fx.z_index = 40
	fx.shake_enabled = bool(save["shake"])
	add_child(_sprite("res://assets/bg_store_back.png", Vector2(180, 130), 0.55))
	add_child(_rect(Vector2(-60, -80), Vector2(480, 420), Color(0.05, 0.04, 0.16, 0.18)))
	queue_sprite = _sprite("res://assets/gen/customer_6_normal.png", QUEUE_POS, 0.62)
	queue_sprite.modulate = Color(0.55, 0.55, 0.66)
	queue_sprite.visible = false
	add_child(queue_sprite)
	customer = _sprite("res://assets/gen/customer_6_normal.png", Vector2(480, CUST_HOME.y), 1.0)
	customer.visible = false   # wide screens would show it waiting off to the right
	add_child(customer)
	add_child(_sprite("res://assets/counter_plain.png", Vector2(0, 268), 0.5, false))
	add_child(_sprite("res://assets/gen/pos_terminal.png", Vector2(2, 246), 0.42, false))
	pos_total = fx.label("$0.00", Vector2(12, 260), 15, Color(0.7, 1, 0.75), 86, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(pos_total)
	pos_lines = fx.label("", Vector2(14, 282), 10, Color(0.6, 1, 0.66), 84)
	pos_lines.size.y = 46
	pos_lines.clip_text = true
	pos_lines.add_theme_constant_override("outline_size", 0)
	pos_lines.add_theme_constant_override("line_spacing", -2)
	add_child(pos_lines)
	bag = _sprite("res://assets/gen/bag_empty.png", BAG_POS, 0.55)
	bag.offset = Vector2(0, -95)
	add_child(bag)
	scan_win = Node2D.new()   # flatbed scanner window set into the counter (slide mode)
	scan_win.draw.connect(_draw_scan_win)
	scan_win.visible = false
	add_child(scan_win)
	items_layer = Node2D.new()
	add_child(items_layer)
	add_child(fx)
	dark_flash = _rect(Vector2(-60, -80), Vector2(480, 800), Color(0, 0, 0.04, 0))
	dark_flash.z_index = 33
	add_child(dark_flash)
	fever_glow = TextureRect.new()   # neon edge glow while FEVER is on
	var gt := GradientTexture2D.new()
	gt.width = 120
	gt.height = 200
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.25, 0.8, 0.0))
	g.set_color(1, Color(1, 0.25, 0.8, 0.9))
	g.add_point(0.6, Color(1, 0.25, 0.8, 0.0))
	gt.gradient = g
	fever_glow.texture = gt
	fever_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fever_glow.stretch_mode = TextureRect.STRETCH_SCALE
	fever_glow.position = Vector2(-60, -80)
	fever_glow.size = Vector2(480, 800)
	fever_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fever_glow.modulate.a = 0.0
	fever_glow.z_index = 34
	add_child(fever_glow)
	scanner = Scanner.new()
	scanner.z_index = 35
	scanner.fired.connect(_on_fired)
	add_child(scanner)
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
	bubble.z_index = 30
	bubble.visible = false
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 0)
	bubble.add_child(bv)
	bubble_name = Label.new()
	bubble_name.add_theme_font_size_override("font_size", 11)
	bubble_name.add_theme_color_override("font_color", Color(0.85, 0.42, 0.15))
	bv.add_child(bubble_name)
	bubble_label = Label.new()
	bubble_label.add_theme_font_size_override("font_size", 12)
	bubble_label.add_theme_color_override("font_color", Color(0.2, 0.15, 0.2))
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_label.custom_minimum_size = Vector2(150, 0)
	bv.add_child(bubble_label)
	add_child(bubble)
	patience_bg = _rect(Vector2(110, 84), Vector2(80, 7), Color(0.1, 0.08, 0.12, 0.85))
	patience_bg.visible = false
	add_child(patience_bg)
	patience_fill = _rect(Vector2(1, 1), Vector2(78, 5), Color.GREEN)
	patience_bg.add_child(patience_fill)
	# HUD
	add_child(_rect(Vector2(-60, -80), Vector2(480, 124), Color(0.06, 0.05, 0.12, 0.72)))
	hud_night = fx.label("NIGHT 1", Vector2(10, 8), 15, Color(1, 0.85, 0.45))
	hud_clock = fx.label("00:00", Vector2(126, 6), 18, Color(0.85, 0.92, 1), 100, HORIZONTAL_ALIGNMENT_CENTER)
	hud_tips = fx.label("팁 $0", Vector2(204, 8), 14, Color(1, 0.9, 0.5), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	hud_cust = fx.label("", Vector2(10, 27), 11, Color(0.8, 0.85, 0.95))
	hud_angry = fx.label("", Vector2(204, 27), 11, Color(1, 0.55, 0.5), 100, HORIZONTAL_ALIGNMENT_RIGHT)
	for l in [hud_night, hud_clock, hud_tips, hud_cust, hud_angry]:
		add_child(l)
	var pause_btn := Button.new()
	pause_btn.text = "II"
	pause_btn.position = Vector2(312, 6)
	pause_btn.size = Vector2(38, 34)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.pressed.connect(_toggle_pause)
	add_child(pause_btn)
	hint = fx.label("", Vector2(10, 548), 13, Color(1, 0.95, 0.7), 340, HORIZONTAL_ALIGNMENT_CENTER)
	hint.z_index = 45
	add_child(hint)
	overlay = _rect(Vector2(-60, -80), Vector2(480, 800), Color(0.03, 0.02, 0.08, 0.72))
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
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
	panel.modulate.a = 0.0
	await get_tree().process_frame
	panel.reset_size()
	panel.position = Vector2(180 - panel.size.x * 0.5, maxf(frontend.top_y() + 6, 310 - panel.size.y * 0.5))
	panel.create_tween().tween_property(panel, "modulate:a", 1.0, 0.2)


func _close_panel() -> void:
	overlay.visible = false
	panel.visible = false


func _show_title() -> void:
	state = "menu"
	scanner.enabled = false
	_close_panel()
	frontend.show_title()


func _cfg() -> Dictionary:
	return D.ENDLESS if night >= ENDLESS_NIGHT else NIGHTS[night - 1]


func _reset_counts() -> void:
	served = 0
	angry = 0
	perfect_customers = 0
	tips = 0
	tips_shown = 0
	_set_fever(false)
	combo = 0
	best_combo = 0
	shots = 0
	hits = 0
	perfects = 0
	drops = 0
	patience_left_sum = 0.0
	cust_index = 0
	flickered = false
	clock = 0.0


## Night intro card: title, the boss's note, what is new tonight.
func show_night_intro(n: int) -> void:
	night = n
	state = "intro_card"
	scanner.enabled = false
	_clear_customer(true)
	_reset_counts()
	hud_clock.text = "00:00"
	_update_hud()
	var c := _cfg()
	var count_txt: String = ("손님 %d명" % c["customers"]) if n < ENDLESS_NIGHT else ("최고 기록 %d명" % int(save["endless_best"]))
	_open_panel([
		[("NIGHT %d" % n) if n < ENDLESS_NIGHT else "보너스 모드", 13, Color(0.75, 0.8, 0.95)],
		[c["title"], 24, Color(1, 0.82, 0.4)],
		["사장님 쪽지\n\"" + _note(n, c) + "\"", 12, Color(0.92, 0.88, 0.78)],
		["%s · %s" % [count_txt, c["tag"]], 12, Color(0.7, 0.95, 0.8)],
	], [["출근!", func(): _start_night(n)], ["근무 일지", func(): _to_menu()]])
	if shots_dir != "":
		await get_tree().create_timer(0.5).timeout
		await _snap("03_intro_n%d" % n)
	if bot:
		await get_tree().create_timer(0.6).timeout
		if state == "intro_card":
			_start_night(n)


func _note(n: int, c: Dictionary) -> String:
	if n == 1 and str(save["style"]) == "slide":
		return "손님이 물건을 계산대 위로 슥 밀어 줄 거야. 바코드가 스캐너 빨간 줄을 지날 때 탭하면 삑!"
	return str(c["note"])


func _to_menu() -> void:
	run_id += 1
	get_tree().paused = false
	scanner.enabled = false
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
	return schedule[i] if i < schedule.size() else {}


func _start_night(n: int) -> void:
	run_id += 1
	var my_run := run_id
	get_tree().paused = false
	night = n
	_clear_customer(true)
	_reset_counts()
	_build_schedule()
	next_entry = _entry_at(0)
	state = "intro"
	_close_panel()
	frontend.hide_all()
	fx.shake_enabled = bool(save["shake"])
	scanner.line_half = 38.0 + 7.0 * upg("scanner")
	style = str(save["style"])
	scanner.tap_only = style == "slide"
	_update_hud()
	var card: Label = fx.label(("NIGHT %d" % night) if night < ENDLESS_NIGHT else "ENDLESS", Vector2(0, 240), 34, Color(1, 0.85, 0.45), 360, HORIZONTAL_ALIGNMENT_CENTER)
	var sub: Label = fx.label(str(_cfg()["title"]), Vector2(0, 286), 16, Color(0.95, 0.95, 1), 360, HORIZONTAL_ALIGNMENT_CENTER)
	for l in [card, sub]:
		l.z_index = 62
		fx.add_child(l)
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
	scanner.enabled = true
	_next_customer()


func _end_night(failed: bool) -> void:
	state = "result"
	scanner.enabled = false
	scanner.cancel()
	_clear_customer(false)
	hint.text = ""
	audio.intensity = 0.0
	var cfg := _cfg()
	save["wallet"] = int(save["wallet"]) + tips
	var lines := []
	var buttons := []
	var perfect_ratio := float(perfects) / maxf(1.0, float(hits))
	var accuracy := float(hits) / maxf(1.0, float(shots))
	if night >= ENDLESS_NIGHT:
		var best := int(save["endless_best"])
		save["endless_best"] = maxi(best, served)
		save_game()
		lines = [
			["끝없는 밤 · 근무 끝", 22, Color(1, 0.82, 0.4)],
			["손님 %d명%s" % [served, "  (최고 기록!)" if served > best else ""], 20, Color(0.9, 0.95, 1)],
			["받은 팁 $%d · 최고 연속 %d · 명중률 %d%%\n지갑 $%d" % [tips, best_combo, int(accuracy * 100), int(save["wallet"])], 13, Color(0.85, 0.88, 1)],
		]
		buttons = [["다시 도전", func(): _start_night(night)], ["근무 일지", func(): _to_menu()]]
	else:
		var avg_left := patience_left_sum / maxf(1.0, float(served))
		var stars := 0
		if not failed:
			stars = 1
			if perfect_ratio >= 0.7:
				stars += 1
			if angry == 0 and avg_left >= 0.35:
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
		var note: String = "오늘은 힘들었지? 바코드가 정면을 볼 때까지 기다렸다가 쏘면 돼. 내일 다시 해 보자." if failed else str(cfg["after"])
		lines = [
			["근무 일지 · NIGHT %d" % night, 12, Color(0.75, 0.8, 0.95)],
			[("실패..." if failed else "근무 끝!"), 24, Color(1, 0.82, 0.4) if not failed else Color(1, 0.55, 0.5)],
			[star_txt, 30, Color(1, 0.86, 0.35)],
			["받은 팁  $%d%s   (지갑 $%d)\n손님 %d/%d명 · 완벽 계산 %d명 · 화남 %d명\nPERFECT %d%% · 명중률 %d%% · 최고 연속 %d" % [tips, "  최고 기록!" if new_best and tips > 0 else "", int(save["wallet"]), served, cfg["customers"], perfect_customers, angry, int(perfect_ratio * 100), int(accuracy * 100), best_combo], 12, Color(0.9, 0.92, 1)],
			["★ 완주   ★ PERFECT 70% 이상   ★ 화남 0명 + 손님 여유 35% 이상", 10, Color(0.65, 0.68, 0.8)],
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
	if bot:
		print("NIGHT %d %s served=%d angry=%d drops=%d shots=%d hits=%d perfect=%d tips=%d" % [night, "FAIL" if failed else "CLEAR", served, angry, drops, shots, hits, perfects, tips])
	if shots_dir != "":
		await get_tree().create_timer(0.5).timeout
		await _snap("night%d_result" % night)
	if bot:
		await get_tree().create_timer(1.0).timeout
		if night >= bot_nights or failed:
			get_tree().quit()
		else:
			show_night_intro(night + 1)


func _toggle_pause() -> void:
	if state != "serving" or get_tree().paused:
		return
	SoundManager.play_ui_click()
	scanner.cancel()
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
	if fx:
		fx.shake_enabled = bool(save["shake"])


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


func _cust_name() -> String:
	match str(cust_entry.get("kind", "")):
		"story", "regular":
			return str(D.REGULARS[cust_entry["r"]]["name"])
		"ghost":
			return "???"
	return "손님"


func _set_mood(m: String) -> void:
	customer.texture = load("res://assets/gen/customer_%d_%s.png" % [_entry_look(cust_entry), m])


func _next_customer() -> void:
	if state != "serving":
		return
	if night < ENDLESS_NIGHT and cust_index >= int(_cfg()["customers"]):
		_end_night(false)
		return
	cust_id += 1
	cust_entry = next_entry
	cust_index += 1
	next_entry = _entry_at(cust_index)
	_set_mood("normal")
	customer.visible = true
	var ghost: bool = cust_entry.get("kind") == "ghost"
	customer.modulate = Color(0.72, 0.9, 1.0, 0.62) if ghost else Color.WHITE
	var from_queue := queue_sprite.visible
	customer.position = QUEUE_POS if from_queue else Vector2(480, CUST_HOME.y)
	customer.scale = Vector2(0.62, 0.62) if from_queue else Vector2.ONE
	_update_queue()
	cust_clean = true
	cust_sum = 0.0
	bag.texture = load("res://assets/gen/bag_empty.png")
	pos_total.text = "$0.00"
	pos_lines.text = "손님 %d" % cust_index
	# what they are buying
	var cfg := _difficulty()
	var n := randi_range(cfg["items"].x, cfg["items"].y)
	var likes: Array = D.REGULARS[cust_entry["r"]]["likes"] if cust_entry.has("r") else []
	to_throw.clear()
	for i in n:
		var k: Dictionary = D.ITEMS.pick_random()
		if likes.size() > 0 and randf() < 0.55:
			var want: String = likes.pick_random()
			for it in D.ITEMS:
				if it["id"] == want:
					k = it
		to_throw.append(k)
	var air: Vector2 = cfg["air"]
	patience_max = (3.0 + n * ((air.x + air.y) * 0.5 * 0.8 + 1.3)) * float(cfg["patience"]) * (1.0 + 0.1 * upg("chair"))
	if ghost:
		patience_max *= 1.4
	patience = patience_max
	_update_hud()
	var my_cust := cust_id
	var tw: Tween = create_tween()
	tw.tween_property(customer, "position", CUST_HOME, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(customer, "scale", Vector2.ONE, 0.3)
	await tw.finished
	if my_cust != cust_id or state != "serving":
		return
	_say(_arrive_line(), 2.6 if cust_entry.get("kind") == "story" else 1.8)
	patience_bg.visible = true
	cust_busy = true
	await get_tree().create_timer(0.35, false).timeout
	if my_cust == cust_id:
		_throw_next()


func _update_queue() -> void:
	var more := night >= ENDLESS_NIGHT or cust_index < int(_cfg()["customers"])
	if more and not next_entry.is_empty() and next_entry.get("kind") != "ghost":
		queue_sprite.texture = load("res://assets/gen/customer_%d_normal.png" % _entry_look(next_entry))
		queue_sprite.visible = true
	else:
		queue_sprite.visible = false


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
	match str(cust_entry.get("kind", "")):
		"story":
			return str(D.REGULARS[cust_entry["r"]]["story"][night][0])
		"regular":
			return str(D.REGULARS[cust_entry["r"]]["lines"].pick_random())
		"ghost":
			return D.GHOST_LINES[0]
	return str(D.RANDOM_ARRIVE.pick_random())


func _leave_line(happy: bool) -> String:
	if not happy:
		return str(D.LINES_ANGRY.pick_random())
	match str(cust_entry.get("kind", "")):
		"story":
			return str(D.REGULARS[cust_entry["r"]]["story"][night][1])
		"ghost":
			return D.GHOST_LINES[1]
	return str(D.LINES_HAPPY.pick_random())


func _difficulty() -> Dictionary:
	var c := _cfg().duplicate()
	if night >= ENDLESS_NIGHT:   # ramps with every customer served
		var k := float(served)
		c["air"] = c["air"] * maxf(0.7, 1.0 - k * 0.012)
		c["double"] = minf(0.7, float(c["double"]) + k * 0.012)
		c["items"] = Vector2i(2, 4 + mini(served / 10, 1))
		c["patience"] = maxf(0.82, 1.0 - k * 0.006)
	return c


## Toss the next product over the counter.
func _throw_next() -> void:
	if state != "serving" or not cust_busy:
		return
	if to_throw.is_empty():
		if airborne.is_empty():
			_customer_done(true)
		return
	var cfg := _difficulty()
	var k: Dictionary = to_throw.pop_front()
	var air: Vector2 = cfg["air"]
	var dur := randf_range(air.x, air.y)
	var flips: int = randi_range(cfg["flips"].x, cfg["flips"].y) + int(k["flips"])
	var apex := randf_range(110, 160)
	match int(cust_entry.get("r", -1)):
		0:   # 김 대리: in a hurry
			dur *= 0.82
			flips += 1
		2:   # 택배 준호: flat, strong throw
			dur *= 0.9
			apex *= 0.7
		5:   # 박 할아버지: slow and gentle
			dur *= 1.2
			flips = mini(flips, 2)
	var spin := 0.0
	if randf() < float(cfg["spin"]) or float(k["spin"]) > 0.0:
		spin = (randf_range(1.5, 3.2) + float(k["spin"]) * 2.0) * (1 if randf() < 0.5 else -1)
	var ghost: bool = cust_entry.get("kind") == "ghost"
	if ghost:
		dur *= 1.25
	var it: Node2D
	if style == "slide":   # pushed across the counter, over the scanner window
		it = SlidItem.new()
		var sx := randf_range(110, 250)
		for o in airborne:   # don't stop on top of the one already waiting
			if is_instance_valid(o) and not o.scanned:
				sx = 255.0 if o.position.x < 180.0 else 105.0
		var from := Vector2(customer.position.x + randf_range(-40, 40), 300)
		var drift := randf_range(-25, 25) + (randf_range(30, 55) * signf(spin) if spin != 0.0 else 0.0)
		it.setup(k, from, Vector2(sx, randf_range(500, 522)), dur * 0.8, drift, ghost)
		it.stopped.connect(_on_landed)
	else:
		it = ThrownItem.new()
		var from := customer.position + Vector2(randf_range(-30, 30), 62)
		var to := Vector2(randf_range(105, 255), randf_range(436, 470))
		it.setup(k, from, to, apex, dur, maxi(flips, 1), spin, ghost)
		it.landed.connect(_on_landed)
	items_layer.add_child(it)
	airborne.append(it)
	SoundManager.play_whoosh()
	# busy customers sometimes throw the next one straight after
	if not to_throw.is_empty() and randf() < float(cfg["double"]):
		var my_cust := cust_id
		await get_tree().create_timer(randf_range(0.45, 0.7), false).timeout
		if my_cust == cust_id and _flying_count() < 2:
			_throw_next()


func _on_landed(it: Node2D) -> void:
	if it.scanned or not airborne.has(it):
		return
	drops += 1
	_break_combo()
	cust_clean = false
	patience -= 0.8
	SoundManager.play_flip()
	var miss_txt := "지나갔어요! 물건을 탭해서 찍어요" if style == "slide" else "툭! 떨어진 건 그냥 찍어요"
	fx.float_text(it.position + Vector2(0, -110), miss_txt, Color(1, 0.75, 0.5), 12)
	_update_hud()
	var my_cust := cust_id
	await get_tree().create_timer(0.3, false).timeout
	if my_cust == cust_id and _flying_count() == 0:
		_throw_next()


func _flying_count() -> int:
	var n := 0
	for it in airborne:
		if is_instance_valid(it) and it.flying:
			n += 1
	return n


func _customer_done(happy: bool) -> void:
	if not cust_busy:
		return
	cust_busy = false
	patience_bg.visible = false
	var was_ghost: bool = cust_entry.get("kind") == "ghost"
	for it in airborne:
		if is_instance_valid(it):
			it.create_tween().tween_property(it, "modulate:a", 0.0, 0.2)
	airborne.clear()
	to_throw.clear()
	if happy:
		served += 1
		var ratio := clampf(patience / patience_max, 0.0, 1.0)
		patience_left_sum += ratio
		var tip := int(round(cust_sum * 10.0)) + int(round(ratio * 150.0))
		if cust_clean:
			tip = int(tip * 1.5)
			perfect_customers += 1
		tip = int(tip * (1.0 + 0.1 * upg("jar")))
		tips += tip
		_set_mood("happy")
		_say(_leave_line(true), 1.3 if cust_entry.get("kind") == "story" else 0.8)
		fx.float_text(Vector2(180, 150), ("완벽 계산! " if cust_clean else "") + "팁 +$%d" % tip, Color(1, 0.9, 0.45) if cust_clean else Color(0.9, 0.95, 1), 16)
		SoundManager.play_chime()
		SoundManager.play_coin()
		if cust_clean:
			fx.shake(0.25)
		var fly := _sprite("res://assets/gen/bag_full.png", bag.position, 0.55)
		fly.offset = bag.offset
		fly.z_index = 35
		fx.add_child(fly)
		var ft: Tween = fly.create_tween()
		ft.tween_property(fly, "position", customer.position + Vector2(30, 90), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ft.parallel().tween_property(fly, "scale", Vector2(0.35, 0.35), 0.24)
		ft.tween_property(fly, "modulate:a", 0.0, 0.1)
		ft.tween_callback(fly.queue_free)
		bag.texture = load("res://assets/gen/bag_empty.png")
	else:
		angry += 1
		_break_combo()
		_set_mood("angry")
		_say(_leave_line(false), 0.8)
		fx.float_text(Vector2(180, 150), "손님이 화났어요!", Color(1, 0.5, 0.45), 16)
		SoundManager.play_miss()
		fx.shake(0.45)
	_update_hud()
	var my_run := run_id
	var my_cust := cust_id
	await get_tree().create_timer(0.5 if not was_ghost else 1.0, false).timeout
	if my_run != run_id or my_cust != cust_id:
		return
	var tw: Tween = create_tween()
	if was_ghost:
		tw.tween_property(customer, "modulate:a", 0.0, 0.6)
	else:
		tw.tween_property(customer, "position:x", -140.0 if happy else 500.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if my_run != run_id or state != "serving":
		return
	if angry >= MAX_ANGRY:
		_end_night(true)
		return
	_next_customer()


func _clear_customer(instant: bool) -> void:
	cust_id += 1
	cust_busy = false
	for c in items_layer.get_children():
		c.queue_free()
	airborne.clear()
	to_throw.clear()
	bubble.visible = false
	patience_bg.visible = false
	if instant:
		customer.position.x = 480
		customer.visible = false
		queue_sprite.visible = false


# ---------------------------------------------------------------- scanning

## [level, item]: 2 = PERFECT, 1 = good, 0 = on target but turned away / not solid, -1 = nothing.
func _judge(aim: Vector2) -> Array:
	var best: Node2D = null
	var best_dy := 999.0
	for it in airborne:
		if not is_instance_valid(it) or it.scanned or not (it.flying or it.grounded):
			continue
		var c: Vector2 = it.barcode_center()
		var dx := absf(aim.x - c.x)
		var dy := absf(aim.y - c.y)
		if dx <= scanner.line_half + 4.0 and dy <= 13.0 and dy < best_dy:
			best = it
			best_dy = dy
	if best == null:
		return [-1, null]
	var f: float = best.facing()
	if f < 0.35 or not best.solid():
		return [0, best]
	var dx2 := absf(aim.x - best.barcode_center().x)
	if best.grounded:
		return [1, best]
	if f > 0.8 and best_dy < 6.5 and dx2 < scanner.line_half - 6.0:
		return [2, best]
	return [1, best]


func _on_fired(aim: Vector2) -> void:
	if state != "serving" or cooldown > 0.0:
		return
	var j := _judge(aim)
	var level: int = j[0]
	shots += 1
	if level >= 1:
		_scan(j[1], level == 2)
		return
	_break_combo()
	cust_clean = false
	cooldown = MISS_COOLDOWN
	patience -= 0.5
	scanner.flash(Color(1, 0.15, 0.2))
	SoundManager.play_misread()
	var msg := "빗나갔어요"
	if level == 0:
		msg = "스르륵... 손에 안 잡혀요" if not j[1].solid() else "삐빅! 바코드가 반대쪽이에요"
	fx.float_text(aim + Vector2(0, -30), msg, Color(1, 0.55, 0.5), 12)
	_update_hud()


## Prototype B: tap anywhere while a sliding product's barcode is on the red scan line = BEEP
## (PERFECT dead on the line). A product that slid past and stopped: tap it to scan (no PERFECT).
func _tap(w: Vector2) -> void:
	if state != "serving" or cooldown > 0.0:
		return
	for it in airborne:   # tapping a stopped product scans it
		if is_instance_valid(it) and not it.scanned and it.grounded and it.solid() and it.hit_test(w):
			shots += 1
			_scan(it, false)
			return
	var best: Node2D = null
	var best_d := INF
	var moving := false
	for it in airborne:
		if is_instance_valid(it) and not it.scanned and it.flying:
			moving = true
			var d: float = absf(it.barcode_center().y - SCAN_Y)
			if d < best_d:
				best = it
				best_d = d
	if not moving:
		return
	shots += 1
	if best_d <= SCAN_GOOD and best.solid():
		_scan(best, best_d <= SCAN_PERFECT)
		return
	_break_combo()
	cust_clean = false
	cooldown = MISS_COOLDOWN
	patience -= 0.5
	scan_flash = 1.0
	scan_flash_col = Color(1, 0.15, 0.2)
	SoundManager.play_misread()
	var msg := "삐빅! 바코드가 줄에 오면 탭!"
	if best_d <= SCAN_GOOD:
		msg = "스르륵... 손에 안 잡혀요"
	elif best.barcode_center().y < SCAN_Y:
		msg = "삐빅! 조금 일러요"
	else:
		msg = "삐빅! 조금 늦었어요"
	fx.float_text(Vector2(180, SCAN_Y - 44), msg, Color(1, 0.55, 0.5), 12)
	_update_hud()


func _draw_scan_win() -> void:
	var r := Rect2(34, SCAN_Y - 13, 292, 26)
	scan_win.draw_rect(r.grow(3), Color(0.2, 0.2, 0.24))
	scan_win.draw_rect(r, Color(0.06, 0.08, 0.12, 0.92))
	scan_win.draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(r.size.x - 8, 4)), Color(1, 1, 1, 0.08))
	var col := Color(1, 0.8, 0.25) if scan_ready else Color(1, 0.15, 0.2)
	if scan_flash > 0.0:
		col = col.lerp(scan_flash_col, scan_flash)
	scan_win.draw_rect(Rect2(r.position.x + 6, SCAN_Y - 9, r.size.x - 12, 18), Color(col, 0.12 + 0.25 * scan_flash))
	scan_win.draw_line(Vector2(r.position.x + 6, SCAN_Y), Vector2(r.end.x - 6, SCAN_Y), Color(col, 0.45), 6.0)
	scan_win.draw_line(Vector2(r.position.x + 6, SCAN_Y), Vector2(r.end.x - 6, SCAN_Y), Color(1, 1, 1, 0.9).lerp(col, 0.35), 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if style != "slide" or state != "serving" or get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(get_canvas_transform().affine_inverse() * event.position)


func _scan(it: Node2D, perfect: bool) -> void:
	hits += 1
	it.mark_scanned()
	airborne.erase(it)
	cust_sum += float(it.kind["price"])
	var c: Vector2 = it.barcode_center()
	scan_flash = 1.0
	scan_flash_col = Color(0.3, 1, 0.45)
	scanner.aim = c   # the gun swings over and the beam sweeps the barcode
	scanner.flash(Color(0.3, 1, 0.45), true)
	if perfect:
		perfects += 1
		combo += 1
		best_combo = maxi(best_combo, combo)
		tips += 5 * mini(combo, 10) * (2 if fever else 1)
		fx.ring(c, Color(1, 0.4, 0.9) if fever else Color(1, 0.95, 0.55), 56.0 if fever else 44.0)
		if combo == FEVER_COMBO:
			_set_fever(true)
		elif combo >= 10 and combo % 5 == 0:
			fx.big_text("%d 연속!" % combo, 520, Color(1, 0.9, 0.4), 28)
			SoundManager.play_fever()
		SoundManager.play_perfect(combo)
		fx.float_text(c + Vector2(0, -34), "BEEP! PERFECT" + (" x%d" % combo if combo > 1 else ""), Color(1, 0.95, 0.5), 15)
		fx.shake(0.18 if combo < 5 else 0.3)
		fx.hit_stop(0.05)
	else:
		_break_combo()
		cust_clean = false
		SoundManager.play_beep(0)
		fx.float_text(c + Vector2(0, -34), "삑", Color(0.8, 0.95, 1), 14)
		fx.shake(0.08)
	SoundManager.haptic(14)
	fx.spark(c)
	pos_total.text = "$%.2f" % cust_sum
	var txt: String = pos_lines.text + "\n%s %.2f" % [it.kind["name"], it.kind["price"]]
	var rows := txt.split("\n")
	pos_lines.text = "\n".join(rows.slice(maxi(0, rows.size() - 3)))
	_update_hud()
	# into the bag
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
	var my_cust := cust_id
	await get_tree().create_timer(0.22, false).timeout
	if my_cust == cust_id and _flying_count() == 0:
		_throw_next()


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	scanner.bottom = frontend.bottom_y() if frontend else 640.0
	if state == "serving" and cust_busy:
		patience -= delta
		var r := clampf(patience / patience_max, 0.0, 1.0)
		patience_fill.size.x = 78.0 * r
		patience_fill.color = Color(0.45, 0.9, 0.5).lerp(Color(1, 0.35, 0.3), 1.0 - r)
		patience_bg.position.x = 110 + (sin(Time.get_ticks_msec() * 0.04) * 1.5 if r < 0.3 else 0.0)
		if r < 0.4 and customer.texture.resource_path.ends_with("normal.png"):
			_set_mood("angry")
		if patience <= 0.0:
			_customer_done(false)
		audio.intensity = clampf((1.0 - r) * 0.8 + float(mini(night, 7)) * 0.06 + (0.35 if fever else 0.0), 0.0, 1.0)
	scan_win.visible = style == "slide" and state in ["intro", "serving"]
	if scan_win.visible:
		scan_flash = maxf(0.0, scan_flash - delta * 4.0)
		scan_ready = false
		for it in airborne:
			if is_instance_valid(it) and not it.scanned and it.flying:
				var on: bool = absf(it.barcode_center().y - SCAN_Y) <= SCAN_GOOD and it.solid()
				it.set_ready(on)
				scan_ready = scan_ready or on
		scan_win.queue_redraw()
	if state == "serving":
		if scanner.aiming:
			scanner.ready_color = _judge(scanner.aim)[0] >= 1
		if night >= ENDLESS_NIGHT:
			hud_clock.text = "%d명째" % (served + angry + 1)
		else:
			var total: int = _cfg()["customers"]
			clock = lerpf(clock, float(cust_index - 1) / float(total) * 360.0, delta * 2.0)
			hud_clock.text = "%02d:%02d" % [int(clock) / 60, int(clock) % 60]
			if (night == 5 or night == 6) and not flickered and clock >= 284.0:
				flickered = true
				_flicker()
	var glow_to := (0.6 + 0.25 * sin(Time.get_ticks_msec() * 0.008)) if fever and state == "serving" else 0.0
	fever_glow.modulate.a = move_toward(fever_glow.modulate.a, glow_to, delta * 3.0)
	if absf(tips_shown - tips) > 0.5:
		tips_shown = move_toward(tips_shown, tips, maxf(60.0, absf(tips - tips_shown) * 4.0) * delta)
		hud_tips.text = "팁 $%d" % int(tips_shown)
	_update_hint()


func _break_combo() -> void:
	if fever and state == "serving":
		fx.float_text(Vector2(180, 214), "FEVER 끝", Color(1, 0.6, 0.85), 13)
	_set_fever(false)
	combo = 0


func _set_fever(on: bool) -> void:
	if on and not fever:
		fx.big_text("FEVER!  팁 x2", 520, Color(1, 0.45, 0.85), 30)
		SoundManager.play_fever()
		fx.shake(0.35)
		if shots_dir != "":
			get_tree().create_timer(0.12).timeout.connect(func(): _snap("05_fever"))
	fever = on
	if scanner:
		scanner.fever = on


## Decode every texture a night can show, during the loading screen, not mid-play.
func _warm_textures() -> void:
	for i in 8:
		for m in ["normal", "happy", "angry"]:
			_tex_cache.append(load("res://assets/gen/customer_%d_%s.png" % [i, m]))
	for k in D.ITEMS:
		_tex_cache.append(load(k["tex"]))
	for path in ["res://assets/gen/bag_full.png", "res://assets/gen/bag_empty.png"]:
		_tex_cache.append(load(path))


## Leaving the tab / app mid-night pauses it, so customers don't get angry while you're away.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state == "serving" and not get_tree().paused and not bot:
			_toggle_pause()


func _update_hud() -> void:
	hud_night.text = ("NIGHT %d" % night) if night < ENDLESS_NIGHT else "ENDLESS"
	hud_tips.text = "팁 $%d" % int(tips_shown)
	hud_cust.text = ("손님 %d/%d" % [served + angry, _cfg()["customers"]]) if night < ENDLESS_NIGHT else ("최고 %d명" % int(save["endless_best"]))
	if combo > 1:
		hud_cust.text += "   연속 %d" % combo
	var s := ""
	for i in MAX_ANGRY:
		s += "✖" if i < angry else "·"
	hud_angry.text = "화남 " + s


func _update_hint() -> void:
	if state != "serving" or night > 1 or hint_done:
		hint.text = ""
		return
	if hits >= 4:
		hint_done = true
	if style == "slide":
		hint.text = "바코드가 빨간 줄 위에 올 때 화면을 탭하면 삑!"
		return
	hint.text = "바코드가 보일 때 손을 떼면 삑!" if scanner.aiming else "화면 아래를 누른 채 빨간 줄을 물건에 맞춰요"


func _flicker() -> void:
	SoundManager.play_ghost()
	var tw: Tween = dark_flash.create_tween()
	for i in 3:
		tw.tween_property(dark_flash, "color:a", 0.75, 0.05)
		tw.tween_property(dark_flash, "color:a", 0.0, 0.09)
	tw.tween_interval(0.25)
	tw.tween_property(dark_flash, "color:a", 0.6, 0.04)
	tw.tween_property(dark_flash, "color:a", 0.0, 0.3)


func _snap(name: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))
	print("SNAP ", name, " night=", night, " served=", served, " angry=", angry, " tips=", tips)
