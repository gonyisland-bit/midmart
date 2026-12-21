extends Node2D
## Title screen, opening comic and the "근무 일지" (night select) menu for the shift prototype.

const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const OPENING := [
	["res://assets/opening_1.png", "자정. 오늘부터 동네 편의점\n야간 알바를 시작했다."],
	["res://assets/opening_2.png", "사장님은 쪽지 한 장만 남기고 퇴근했다.\n\"밤엔 가끔 이상한 손님이 와.\n침착하게 계산만 하면 돼.\""],
	["res://assets/opening_3.png", "그리고... 이 가게엔\n고양이가 한 마리 있었다."],
]

var main: Node2D
var mode: String = ""   # title, opening, menu
var art: Sprite2D
var dim: ColorRect
var rain: Node2D
var logo: Node2D
var tap_label: Label
var opening_root: Node2D
var opening_step: int = 0
var menu_panel: PanelContainer
var theme_ui: Theme
var _t: float = 0.0
var _drops: Array = []


func _ready() -> void:
	theme_ui = make_theme()
	art = Sprite2D.new()
	art.texture = load("res://assets/title_art.png")
	art.position = Vector2(180, 320)
	art.scale = Vector2(0.5, 0.5)
	var m := ShaderMaterial.new()
	m.shader = PIXEL_SHADER
	art.material = m
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(art)
	dim = _rect(Color(0.02, 0.02, 0.06, 0.0))
	add_child(dim)
	rain = Node2D.new()
	rain.draw.connect(_draw_rain)
	add_child(rain)
	for i in 70:
		_drops.append(Vector3(randf_range(-60, 420), randf_range(-80, 720), randf_range(0.6, 1.0)))
	# logo
	logo = Node2D.new()
	add_child(logo)
	_logo_line("MIDNIGHT", Vector2(0, 8), 44, Color(1.0, 0.42, 0.72))
	_logo_line("MART", Vector2(0, 58), 52, Color(0.45, 0.95, 1.0))
	var sub := _label("미드나잇 마트 · 야간 근무 일지", Vector2(0, 124), 14, Color(1, 0.92, 0.75), 360)
	logo.add_child(sub)
	tap_label = _label("탭해서 출근하기", Vector2(0, 600), 18, Color(1, 1, 1), 360)
	add_child(tap_label)
	opening_root = Node2D.new()
	add_child(opening_root)
	hide_all()


func make_theme() -> Theme:
	var t := Theme.new()
	var states := {"normal": Color(0.17, 0.15, 0.3), "hover": Color(0.24, 0.21, 0.4), "pressed": Color(0.32, 0.26, 0.5), "disabled": Color(0.12, 0.11, 0.18)}
	for k in states:
		var sb := StyleBoxFlat.new()
		sb.bg_color = states[k]
		sb.set_corner_radius_all(10)
		sb.border_color = Color(1, 0.8, 0.4, 0.75) if k != "disabled" else Color(0.4, 0.38, 0.5, 0.5)
		sb.set_border_width_all(2)
		sb.border_width_bottom = 4
		sb.set_content_margin_all(8)
		t.set_stylebox(k, "Button", sb)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(1, 0.95, 0.85))
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", Color(1, 0.9, 0.6))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.6))
	t.set_font_size("font_size", "Button", 15)
	return t


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = Vector2(-80, -100)
	r.size = Vector2(520, 840)
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _label(text: String, pos: Vector2, fs: int, color: Color, w: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(w, fs + 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _logo_line(text: String, pos: Vector2, fs: int, color: Color) -> void:
	var glow := _label(text, pos, fs, Color(color.r, color.g, color.b, 0.35), 360)
	glow.add_theme_color_override("font_outline_color", Color(color.r, color.g, color.b, 0.3))
	glow.add_theme_constant_override("outline_size", 22)
	logo.add_child(glow)
	var l := _label(text, pos, fs, color.lightened(0.35), 360)
	l.add_theme_color_override("font_outline_color", color.darkened(0.55))
	l.add_theme_constant_override("outline_size", 8)
	logo.add_child(l)


func _draw_rain() -> void:
	for d in _drops:
		rain.draw_line(Vector2(d.x, d.y), Vector2(d.x - 3, d.y + 14 * d.z), Color(0.7, 0.8, 1.0, 0.28 * d.z), 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for i in _drops.size():
		var d: Vector3 = _drops[i]
		d.y += 520.0 * d.z * delta
		d.x -= 90.0 * d.z * delta
		if d.y > 720:
			d = Vector3(randf_range(-60, 440), -90, d.z)
		_drops[i] = d
	rain.queue_redraw()
	if mode == "title":
		# neon flicker
		var f := 1.0
		var ph := fmod(_t, 4.3)
		if ph > 3.9 and ph < 4.05:
			f = 0.35
		elif ph > 4.1 and ph < 4.16:
			f = 0.5
		logo.modulate = Color(f, f, f, 1.0)
		tap_label.modulate.a = 0.45 + 0.55 * absf(sin(_t * 2.4))


func hide_all() -> void:
	visible = false
	mode = ""
	if menu_panel:
		menu_panel.queue_free()
		menu_panel = null
	for c in opening_root.get_children():
		c.queue_free()


## Visible world rect (the stretch mode is "expand": taller phones see more above/below),
## inset by the device safe area (notch / Dynamic Island) on phones.
func visible_rect() -> Rect2:
	var vp := get_viewport_rect().size
	var top_left := get_canvas_transform().affine_inverse() * Vector2.ZERO
	var r := Rect2(top_left, vp / get_canvas_transform().get_scale())
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var win := Vector2(DisplayServer.window_get_size())
		if win.y > 0:
			var k := r.size.y / win.y
			r.position.y += safe.position.y * k
			r.size.y -= (safe.position.y + (win.y - safe.end.y)) * k
	return r


func top_y() -> float:
	return visible_rect().position.y


func bottom_y() -> float:
	return visible_rect().end.y


func _base(dim_a: float, show_logo: bool) -> void:
	hide_all()
	visible = true
	art.visible = true
	dim.color.a = dim_a
	logo.visible = show_logo
	tap_label.visible = false


func show_title() -> void:
	_base(0.0, true)
	mode = "title"
	tap_label.visible = true
	tap_label.text = "탭해서 출근하기" if not bool(main.save["opening_seen"]) else "탭해서 이어하기 · NIGHT %d" % mini(int(main.save["unlocked"]), main.NIGHTS.size())
	tap_label.position.y = minf(600.0, bottom_y() - 44.0)
	logo.position.y = -20
	logo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(logo, "position:y", maxf(0.0, top_y() + 4.0), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(logo, "modulate:a", 1.0, 0.8)
	if main.bot:
		await get_tree().create_timer(1.2).timeout
		await main._snap("00_title")
		_title_tap()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if mode == "title":
			get_viewport().set_input_as_handled()
			_title_tap()
		elif mode == "opening":
			get_viewport().set_input_as_handled()
			_opening_next()


func _title_tap() -> void:
	SoundManager.play_chime()
	if not bool(main.save["opening_seen"]):
		show_opening()
	else:   # continue: straight to the latest night's intro card
		hide_all()
		main.show_night_intro(mini(int(main.save["unlocked"]), main.NIGHTS.size()))


# ---------------------------------------------------------------- opening

var _op_scale: float = 0.5
var _op_y: float = 0.0


func show_opening() -> void:
	_base(0.97, false)
	art.visible = false
	mode = "opening"
	opening_step = 0
	var top := top_y()
	var skip := Button.new()
	skip.text = "건너뛰기 ▶▶"
	skip.theme = theme_ui
	skip.add_theme_font_size_override("font_size", 12)
	skip.position = Vector2(250, top + 4)
	skip.size = Vector2(100, 30)
	skip.pressed.connect(_finish_opening)
	opening_root.add_child(skip)
	# fit all three panels + captions between the skip button and the bottom edge
	var need := 0.0
	for o in OPENING:
		need += (load(o[0]) as Texture2D).get_height() * 0.5 + 58.0
	var avail := bottom_y() - (top + 40.0)
	_op_scale = 0.5 * minf(1.0, (avail - 3 * 58.0) / (need - 3 * 58.0))
	_op_y = top + 40.0
	_show_panel(0)
	if main.bot:
		for i in 3:
			await get_tree().create_timer(0.9).timeout
			if i == 2:
				await main._snap("01_opening")
			_opening_next()


func _show_panel(i: int) -> void:
	var y := _op_y
	var s := Sprite2D.new()
	s.texture = load(OPENING[i][0])
	s.centered = false
	s.scale = Vector2(_op_scale, _op_scale)
	var m := ShaderMaterial.new()
	m.shader = PIXEL_SHADER
	s.material = m
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var w := s.texture.get_width() * _op_scale
	var h := s.texture.get_height() * _op_scale
	_op_y += h + 58.0
	var target := Vector2(180 - w * 0.5, y)
	s.position = target + Vector2(24 if i % 2 == 0 else -24, 0)
	s.modulate.a = 0.0
	opening_root.add_child(s)
	var frame := ColorRect.new()   # thin cream comic border (sprite-local texture px)
	frame.position = Vector2(-8, -8)
	frame.size = s.texture.get_size() + Vector2(16, 16)
	frame.color = Color(0.95, 0.93, 0.88)
	frame.show_behind_parent = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(frame)
	var cap := _label(OPENING[i][1], Vector2(0, y + h + 5), 12, Color(0.95, 0.92, 0.85), 360)
	cap.size.y = 52
	cap.modulate.a = 0.0
	opening_root.add_child(cap)
	var tw := create_tween()
	tw.tween_property(s, "position", target, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 1.0, 0.35)
	tw.tween_property(cap, "modulate:a", 1.0, 0.3)
	SoundManager.play_whoosh()


func _opening_next() -> void:
	opening_step += 1
	if opening_step < OPENING.size():
		_show_panel(opening_step)
	else:
		_finish_opening()


func _finish_opening() -> void:
	if mode != "opening":
		return
	main.save["opening_seen"] = true
	main.save_game()
	show_menu()


# ---------------------------------------------------------------- menu

func _paper_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = theme_ui
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.96, 0.92, 0.82)
	ps.set_corner_radius_all(12)
	ps.set_content_margin_all(12)
	ps.border_color = Color(0.35, 0.22, 0.14)
	ps.set_border_width_all(3)
	ps.shadow_color = Color(0, 0, 0, 0.45)
	ps.shadow_size = 10
	p.add_theme_stylebox_override("panel", ps)
	p.custom_minimum_size = Vector2(320, 0)
	return p


func _ink(text: String, fs: int, color := Color(0.3, 0.18, 0.12)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(290, 0)
	return l


func _open_paper(build: Callable) -> void:
	_base(0.6, false)
	mode = "menu"
	menu_panel = _paper_panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	menu_panel.add_child(box)
	build.call(box)
	add_child(menu_panel)
	var p := menu_panel
	p.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(p) or p != menu_panel:
		return
	p.reset_size()
	var top := top_y() + 6.0
	var avail := bottom_y() - top - 6.0
	menu_panel.position = Vector2(20, top + maxf(0.0, (avail - menu_panel.size.y) * 0.3))
	menu_panel.modulate.a = 0.0
	create_tween().tween_property(menu_panel, "modulate:a", 1.0, 0.2)


func show_menu() -> void:
	var compact := bottom_y() - top_y() < 700.0
	_open_paper(func(box: VBoxContainer):
		box.add_child(_ink("근무 일지", 22))
		var total_stars := 0
		for k in main.save["stars"]:
			total_stars += int(main.save["stars"][k])
		box.add_child(_ink("1챕터 · 첫 번째 주   ★ %d/%d   지갑 $%d" % [total_stars, main.NIGHTS.size() * 3, int(main.save["wallet"])], 12, Color(0.45, 0.32, 0.22)))
		var unlocked := int(main.save["unlocked"])
		for i in main.NIGHTS.size() + 1:
			var n: int = i + 1
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 42 if compact else 48)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 12 if compact else 13)
			if n > main.NIGHTS.size():   # endless
				if unlocked > main.NIGHTS.size():
					b.text = "끝없는 밤 · 보너스\n최고 기록 %d명" % int(main.save["endless_best"])
					b.pressed.connect(func(): _go_night(main.ENDLESS_NIGHT))
				else:
					b.text = "끝없는 밤 · ???\n1챕터를 끝내면 열려요"
					b.disabled = true
			elif n <= unlocked:
				var st := int(main.save["stars"].get(str(n), 0))
				var stars := ""
				for j in 3:
					stars += "★" if j < st else "☆"
				var best := int(main.save["best"].get(str(n), 0))
				b.text = "NIGHT %d · %s\n%s   %s" % [n, main.NIGHTS[i]["title"], stars, ("최고 팁 $%d" % best) if best > 0 else "새로운 밤!"]
				b.pressed.connect(func(): _go_night(n))
			else:
				b.text = "NIGHT %d · ???\n이전 밤을 끝내면 열려요" % n
				b.disabled = true
			box.add_child(b)
		var proto := Button.new()
		proto.text = "새 조작 시제품 · 핸드 스캐너로 조준해서 삑!"
		proto.custom_minimum_size = Vector2(0, 38)
		proto.focus_mode = Control.FOCUS_NONE
		proto.add_theme_font_size_override("font_size", 12)
		proto.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
		proto.pressed.connect(func():
			SoundManager.play_ui_click()
			get_tree().change_scene_to_file("res://scenes/aim.tscn"))
		box.add_child(proto)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		box.add_child(row)
		for pair in [["가게 상점", show_shop], ["설정", show_settings], ["오프닝", show_opening], ["타이틀", show_title]]:
			var sb := _small_button(pair[0])
			sb.pressed.connect(func():
				SoundManager.play_ui_click()
				pair[1].call())
			row.add_child(sb)
	)
	if main.bot:
		await get_tree().create_timer(0.8).timeout
		await main._snap("02_menu")
		hide_all()
		main.show_night_intro(1)


func _go_night(n: int) -> void:
	SoundManager.play_ui_click()
	hide_all()
	main.show_night_intro(n)


func show_shop() -> void:
	_open_paper(func(box: VBoxContainer):
		box.add_child(_ink("가게 상점", 22))
		box.add_child(_ink("받은 팁으로 가게를 바꿔요   지갑 $%d" % int(main.save["wallet"]), 12, Color(0.45, 0.32, 0.22)))
		for u in main.D.UPGRADES:
			var lv: int = main.upg(u["id"])
			var costs: Array = u["cost"]
			var b := Button.new()
			b.custom_minimum_size = Vector2(0, 52)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 12)
			var lv_txt := "Lv %d/%d" % [lv, costs.size()]
			if lv >= costs.size():
				b.text = "%s  %s · 완료\n%s" % [u["name"], lv_txt, u["desc"]]
				b.disabled = true
			else:
				var cost: int = costs[lv]
				b.text = "%s  %s · $%d\n%s" % [u["name"], lv_txt, cost, u["desc"]]
				b.disabled = int(main.save["wallet"]) < cost
				b.pressed.connect(func():
					main.save["wallet"] = int(main.save["wallet"]) - cost
					main.save["upg"][u["id"]] = lv + 1
					main.save_game()
					SoundManager.play_buy()
					show_shop())
			box.add_child(b)
		var back := _small_button("돌아가기")
		back.pressed.connect(show_menu)
		box.add_child(back)
	)


func _pct(v: float) -> String:
	return "끔" if v <= 0.0 else "%d%%" % int(round(v * 100))


func show_settings() -> void:
	_open_paper(func(box: VBoxContainer):
		box.add_child(_ink("설정", 22))
		var steps := [1.0, 0.6, 0.3, 0.0]
		var rows := [
			["음악·빗소리", "vol_music"], ["효과음", "vol_sfx"],
		]
		for r in rows:
			var b := _small_button("%s  %s" % [r[0], _pct(float(main.save[r[1]]))])
			b.custom_minimum_size = Vector2(0, 42)
			b.pressed.connect(func():
				var cur := float(main.save[r[1]])
				var idx := 0
				for i in steps.size():
					if absf(steps[i] - cur) < 0.01:
						idx = i
				main.save[r[1]] = steps[(idx + 1) % steps.size()]
				main.apply_settings()
				main.save_game()
				SoundManager.play_ui_click()
				b.text = "%s  %s" % [r[0], _pct(float(main.save[r[1]]))])
			box.add_child(b)
		var vib := _small_button("진동  " + ("켬" if SoundManager.haptics_enabled else "끔"))
		vib.custom_minimum_size = Vector2(0, 42)
		vib.pressed.connect(func():
			SoundManager.haptics_enabled = not SoundManager.haptics_enabled
			main.save_game()
			vib.text = "진동  " + ("켬" if SoundManager.haptics_enabled else "끔"))
		box.add_child(vib)
		var sh := _small_button("화면 흔들림  " + ("켬" if bool(main.save["shake"]) else "끔"))
		sh.custom_minimum_size = Vector2(0, 42)
		sh.pressed.connect(func():
			main.save["shake"] = not bool(main.save["shake"])
			main.save_game()
			sh.text = "화면 흔들림  " + ("켬" if bool(main.save["shake"]) else "끔"))
		box.add_child(sh)
		var back := _small_button("돌아가기")
		back.pressed.connect(show_menu)
		box.add_child(back)
	)


func _small_button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 12)
	return b
