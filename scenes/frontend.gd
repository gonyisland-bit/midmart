extends Node2D
## Title screen, opening comic, night select, shop and settings. The 3D shop stays alive behind
## all of it. Everything you can pick is a picture first and words second.

const Style := preload("res://scenes/style.gd")
const Barcode := preload("res://scenes/game/barcode.gd")
const Laser := preload("res://scenes/game/laser.gd")
const OPENING := [
	["res://assets/opening_1.png", "자정. 오늘부터 동네 편의점\n야간 알바를 시작했다."],
	["res://assets/opening_2.png", "사장님은 쪽지 한 장만 남기고 퇴근했다.\n\"밤엔 가끔 이상한 손님이 와. 계산만 잘해.\""],
	["res://assets/opening_3.png", "그리고... 이 가게엔\n고양이가 한 마리 있었다."],
]
const SaveFile := preload("res://scenes/save_file.gd")
const NIGHT_COLORS := [Color(1, 0.92, 0.7), Color(1, 0.85, 0.89), Color(0.82, 0.95, 0.86), Color(0.8, 0.9, 1), Color(0.89, 0.86, 1), Color(1, 0.88, 0.76), Color(0.8, 0.95, 0.96)]

var main: Node2D
var mode: String = ""   # title, opening, menu, back
var dim: ColorRect
var logo: Sprite2D
var tap_label: Label
var opening_root: Node2D
var opening_step: int = 0
var page: Control
var theme_ui: Theme
var _t: float = 0.0
var _dance_t: float = 0.0
var _web_size := Vector2.ZERO
var _web_inset := Vector2.ZERO


func _ready() -> void:
	theme_ui = Style.theme()
	dim = ColorRect.new()
	dim.position = Vector2(-400, -200)
	dim.size = Vector2(1160, 1100)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	logo = Sprite2D.new()
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(logo)
	tap_label = Style.label("", 20, Color.WHITE)
	tap_label.size = Vector2(360, 30)
	tap_label.add_theme_color_override("font_outline_color", Style.INK)
	tap_label.add_theme_constant_override("outline_size", 12)
	add_child(tap_label)
	opening_root = Node2D.new()
	add_child(opening_root)
	hide_all()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if mode == "title":
		_layout_title()
		logo.rotation = 0.03 * sin(_t * PI)
		logo.scale = Vector2.ONE * _logo_k * (1.0 + 0.02 * absf(sin(_t * TAU)))
		tap_label.modulate.a = 0.55 + 0.45 * absf(sin(_t * 2.4))
		_dance_t -= delta
		if _dance_t <= 0.0:   # a new dancer every few bars
			_dance_t = 4.0
			var c: Node3D = main.world.customer
			c.dress([0, 1, 2, 3, 4, 5, 6, 7, 10, 11, 12, c.CLERK].pick_random())
			c.position = main.world.SPOT
			c.visible = true
			c.pose = "dance"
			c.mood("happy")
			c.style = [0, 1, 3, 5].pick_random()


func hide_all() -> void:
	if mode in ["title", "menu", "opening"]:
		main.world.customer.visible = false
		main.world.party_to = 0.0
	visible = false
	mode = ""
	if page:
		page.queue_free()
		page = null
	for c in opening_root.get_children():
		c.queue_free()


## Visible world rect (the stretch mode is "expand": taller phones see more above/below),
## inset by the device safe area (notch / Dynamic Island) on phones.
func visible_rect() -> Rect2:
	var vp := get_viewport_rect().size
	var top_left := get_canvas_transform().affine_inverse() * Vector2.ZERO
	var r := Rect2(top_left, vp / get_canvas_transform().get_scale())
	if OS.has_feature("web"):
		if _web_size != vp:
			_web_size = vp
			var margins = JavaScriptBridge.eval("window.martInsets ? window.martInsets() : '0,0'", true)
			if margins is String:
				var parts := str(margins).split(",")
				_web_inset = Vector2(float(parts[0]), float(parts[1]))
		r.position.y += r.size.y * _web_inset.x
		r.size.y *= 1.0 - _web_inset.x - _web_inset.y
	elif OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var win := Vector2(DisplayServer.window_get_size())
		if win.y > 0 and safe.has_area() and safe.end.y <= win.y:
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
	dim.color = Color(0.06, 0.05, 0.17, dim_a)
	logo.visible = show_logo
	tap_label.visible = false


## Nothing but the empty shop behind a card.
func backdrop() -> void:
	hide_all()


var _logo_k: float = 0.4


func _layout_title() -> void:
	var bottom := bottom_y()
	tap_label.position.y = bottom - 57.0
	var room := tap_label.position.y - 315.0
	_logo_k = minf(330.0 / logo.texture.get_width(), room / logo.texture.get_height())
	logo.position = Vector2(180, minf(448.0, tap_label.position.y - 24.0 - _logo_k * logo.texture.get_height() * 0.52))


func show_title() -> void:
	_base(0.0, true)
	mode = "title"
	main.world.party_to = 1.0
	_dance_t = 0.0
	tap_label.visible = true
	tap_label.text = "탭해서 출근하기" if not bool(main.save["opening_seen"]) else "탭해서 이어하기"
	logo.texture = load("res://assets/ui/logo_%s.png" % ("ko" if TranslationServer.get_locale().begins_with("ko") else "en"))
	_layout_title()
	logo.modulate.a = 0.0
	create_tween().tween_property(logo, "modulate:a", 1.0, 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if mode == "title":
			get_viewport().set_input_as_handled()
			SoundManager.play_fever()
			if bool(main.save["opening_seen"]):
				show_menu()
			else:
				show_opening()
		elif mode == "opening":
			get_viewport().set_input_as_handled()
			_opening_next()


# ---------------------------------------------------------------- opening

var _op_scale: float = 0.5
var _op_y: float = 0.0


func show_opening() -> void:
	_base(0.97, false)
	mode = "opening"
	opening_step = 0
	var top := top_y()
	var skip := Button.new()
	skip.text = "건너뛰기"
	skip.theme = theme_ui
	skip.add_theme_font_size_override("font_size", 13)
	skip.position = Vector2(262, top + 6)
	skip.size = Vector2(90, 44)
	skip.pressed.connect(_finish_opening)
	opening_root.add_child(skip)
	var tex: Texture2D = load(OPENING[0][0])   # fit three panels and captions under the button
	var avail := bottom_y() - (top + 52.0)
	_op_scale = minf(330.0 / tex.get_width(), (avail / 3.0 - 48.0) / tex.get_height())
	_op_y = top + 52.0
	_show_panel(0)


func _show_panel(i: int) -> void:
	var s := Sprite2D.new()
	s.texture = load(OPENING[i][0])
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.centered = false
	s.scale = Vector2(_op_scale, _op_scale)
	var w := s.texture.get_width() * _op_scale
	var h := s.texture.get_height() * _op_scale
	var target := Vector2(180 - w * 0.5, _op_y)
	s.position = target + Vector2(24 if i % 2 == 0 else -24, 0)
	s.modulate.a = 0.0
	opening_root.add_child(s)
	var frame := ColorRect.new()   # thin cream comic border (sprite-local texture px)
	frame.position = Vector2(-8, -8)
	frame.size = s.texture.get_size() + Vector2(16, 16)
	frame.color = Style.CREAM
	frame.show_behind_parent = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(frame)
	var cap := Style.label(OPENING[i][1], 12, Style.CREAM)
	cap.position = Vector2(0, _op_y + h + 6)
	cap.size = Vector2(360, 40)
	cap.modulate.a = 0.0
	opening_root.add_child(cap)
	_op_y += h + 48.0
	var tw := create_tween()
	tw.tween_property(s, "position", target, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "modulate:a", 1.0, 0.25)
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
	var first := not bool(main.save["opening_seen"])
	main.save["opening_seen"] = true
	main.save_game()
	if first:   # straight to work the first time
		hide_all()
		main.show_night_intro(1)
	else:
		show_menu()


# ---------------------------------------------------------------- pages

## A cream sheet with a title tab and the wallet (or something else in the corner), sized to its content and centred.
func _open_page(title: String, build: Callable, corner := "") -> void:
	_base(0.62, false)
	mode = "menu"
	var p := PanelContainer.new()
	p.theme = theme_ui
	p.add_theme_stylebox_override("panel", Style.box(Style.CREAM, 22, 12, 4, 4))
	page = p
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var t := Style.label(title, 23)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var purse := PanelContainer.new()
	purse.add_theme_stylebox_override("panel", Style.box(Style.INK, 12, 6, 0))
	purse.add_child(Style.label(" $%d " % int(main.save["wallet"]) if corner == "" else " %s " % corner, 15, Style.GOLD))
	head.add_child(purse)
	build.call(box)
	p.modulate.a = 0.0
	add_child(p)
	await get_tree().process_frame
	if not is_instance_valid(p) or p != page:
		return
	p.reset_size()
	var top := top_y() + 6.0
	p.position = Vector2(180 - p.size.x * 0.5, top + maxf(0.0, (bottom_y() - top - 6.0 - p.size.y) * 0.45))
	p.modulate.a = 1.0
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.94, 0.94)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _grid(box: VBoxContainer, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 7 if columns < 4 else 5)
	g.add_theme_constant_override("v_separation", 7)
	box.add_child(g)
	return g


var _week := -1        # the week on the home screen
var _pick := 0         # the night picked there


## Home: this week's seven nights, the big button for tonight, and everything else as pictures.
func show_menu() -> void:
	_week = -1
	_pick = int(main.save["unlocked"])
	_home()


func _home() -> void:
	var unlocked := int(main.save["unlocked"])
	if _week < 0:
		_week = main.week_of(_pick)
	main.night = _pick
	main.perk = ""
	main.world.theme(_week)
	var tall := bottom_y() - top_y() >= 700.0
	_open_page(tr("%d주차") % (_week + 1) + " · " + tr(main.D.WEEKS[_week % main.D.WEEKS.size()]), func(box: VBoxContainer):
		var strip := HBoxContainer.new()
		strip.add_theme_constant_override("separation", 3)
		box.add_child(strip)
		if unlocked > 7:
			strip.add_child(_arrow("◀", _week > 0, -1))
		for d in 7:
			var n: int = _week * 7 + d + 1
			var open := n <= unlocked
			var st := int(main.save["stars"].get(str(n), 0))
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(36 if unlocked > 7 else 44, 54)
			b.disabled = not open
			Style.paint(b, Style.PINK if n == _pick else (Color(1, 0.91, 0.64) if st > 0 else Style.LILAC), 10)
			var v := VBoxContainer.new()
			v.set_anchors_preset(Control.PRESET_FULL_RECT)
			v.offset_bottom = -5
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_theme_constant_override("separation", -2)
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(Style.label(["월", "화", "수", "목", "금", "토", "일"][d], 15, (Color.WHITE if n == _pick else Style.INK) if open else Color(0.62, 0.58, 0.71)))
			v.add_child(Style.label("★".repeat(st) if st > 0 else ("KING" if d == 6 else "·"), 9, Color(1, 0.88, 0.5) if n == _pick else (Color(0.72, 0.36, 0.02) if st > 0 else (Style.SOFT if open else Color(0.66, 0.62, 0.74)))))
			b.add_child(v)
			b.pressed.connect(func():
				SoundManager.play_ui_click()
				_pick = n
				_home())
			strip.add_child(b)
		if unlocked > 7:
			strip.add_child(_arrow("▶", main.week_of(unlocked) > _week, 1))
		var c: Dictionary = main.D.night(_pick)
		var big := PanelContainer.new()
		big.add_theme_stylebox_override("panel", Style.box(NIGHT_COLORS[(_pick - 1) % 7], 16, 8, 0))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		big.add_child(h)
		h.add_child(Style.icon(c["icon"], 112.0 if tall else 92.0))
		var side := VBoxContainer.new()
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(side)
		var got := int(main.save["stars"].get(str(_pick), 0))
		var best := int(main.save["best"].get(str(_pick), 0))
		for r in [["NIGHT %d" % _pick, 14, Style.SOFT.darkened(0.2)], [c["title"], 21, Style.INK], [c["tag"], 13, Color(0.8, 0.08, 0.42)],
				["★".repeat(got) + "☆".repeat(3 - got) + ("  $%d" % best if best > 0 else ""), 16, Color(0.7, 0.38, 0.02) if got > 0 else Color(Style.SOFT, 0.55)]]:
			var l := Style.label(Style.wrap(tr(r[0]), r[1], 188.0), r[1], r[2])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 190
			side.add_child(l)
		box.add_child(big)
		var go := Button.new()
		go.text = "출근하기"
		go.custom_minimum_size = Vector2(0, 62)
		go.focus_mode = Control.FOCUS_NONE
		go.add_theme_font_size_override("font_size", 24)
		Style.paint(go, Style.PINK)
		go.pressed.connect(func(): _go_night(_pick))
		box.add_child(go)
		var two := _grid(box, 2)
		var daily: bool = unlocked > main.DAILY_UNLOCK
		var endless: bool = unlocked > main.D.NIGHTS.size()
		for q in [[daily, "receipt", "오늘의 영수증", (tr("최고 $%d") % main.daily_best() if main.daily_best() > 0 else tr("매일 새 손님")) if daily else tr("%d번째 밤 뒤") % main.DAILY_UNLOCK, Color(1, 0.92, 0.76), main.DAILY_NIGHT],
				[endless, "moon", "끝없는 밤", tr("최고 %d명") % int(main.save["endless_best"]) if endless else tr("%d번째 밤 뒤") % main.D.NIGHTS.size(), Color(0.84, 0.81, 1), main.ENDLESS_NIGHT]]:
			var b := Style.tile(q[1] if q[0] else "lock", q[2], q[3], q[4], Vector2(158, 104 if tall else 92), 54.0 if tall else 44.0)
			b.disabled = not q[0]
			b.pressed.connect(func(): _go_night(q[5]))
			two.add_child(b)
		var row := _grid(box, 4)
		for q in [["bag", "상점", show_shop, Style.LILAC], ["book", "손님 도감", show_book, Style.LILAC], ["gear", "설정", show_settings, Style.LILAC], ["disco", "타이틀", show_title, Style.LILAC]]:
			var b := Style.tile(q[0], q[1], "", q[3], Vector2(77, 78 if tall else 70), 40.0 if tall else 34.0)
			b.pressed.connect(func():
				SoundManager.play_ui_click()
				q[2].call())
			if q[0] == "book" and bool(main.save["book_new"]):
				_badge(b, "NEW", 40)
			row.add_child(b)
	)


func _arrow(text: String, on: bool, step: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(26, 54)
	b.add_theme_font_size_override("font_size", 12)
	b.disabled = not on
	Style.paint(b, Style.LILAC, 8)
	b.pressed.connect(func():
		SoundManager.play_ui_click()
		_week += step
		_pick = mini(int(main.save["unlocked"]), _week * 7 + 1)
		_home())
	return b


func _badge(b: Control, text: String, x := 62.0) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color(1, 0.25, 0.4), 9, 4, 0))
	p.add_child(Style.label(text, 11, Color.WHITE))
	p.position = Vector2(x, -7)
	p.rotation = 0.14
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(p)


func _go_night(n: int) -> void:
	SoundManager.play_ui_click()
	hide_all()
	main.show_night_intro(n)


## A barcode with the laser across it, in the colours you would get.
func _beam_art(id: String, h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(70, h)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var code: Node2D = Barcode.new()
	code.setup(Vector2(44, h * 0.62), 5)
	code.position = Vector2(35, h * 0.5)
	c.add_child(code)
	var beam := Node2D.new()
	beam.position = Vector2(35, h * 0.5)
	beam.rotation = -0.18
	beam.draw.connect(func():
		for i in 12:
			var col: Color = Color.from_hsv(i / 12.0, 0.65, 1.0) if id == "rainbow" else (Laser.COLORS[id][mini(i / 5, 2)] as Color)
			beam.draw_rect(Rect2(-36 + i * 6, -7, 6.5, 14), Color(col, 0.45))
			beam.draw_rect(Rect2(-36 + i * 6, -3.5, 6.5, 7), col)
		beam.draw_rect(Rect2(-36, -1, 72, 2), Color.WHITE))
	c.add_child(beam)
	return c


var _tab := "gun"


## Scanners, laser colours, beeps and cats, one shelf at a time. Tap to buy (you hear it at once), tap again to use.
func show_shop() -> void:
	_open_page("상점", func(box: VBoxContainer):
		var tabs := _grid(box, 4)
		for sl in main.D.SLOTS:
			var b := Button.new()
			b.text = sl[1]
			b.custom_minimum_size = Vector2(76, 42)
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 13)
			Style.paint(b, Style.PINK if sl[0] == _tab else Style.LILAC, 10)
			b.pressed.connect(func():
				SoundManager.play_ui_click()
				_tab = sl[0]
				show_shop())
			tabs.add_child(b)
		var g := _grid(box, 2)
		for u in main.D.SHOP.filter(func(x): return x["slot"] == _tab):
			var id: String = u["id"]
			var owned: bool = main.save["owned"].has(id)
			var used: bool = str(main.save[_tab]) == id
			var poor: bool = not owned and int(main.save["wallet"]) < int(u["cost"])
			var b := Style.tile(_beam_art(id, 96.0) if _tab == "laser" else u["icon"], u["name"], "쓰는 중" if used else ("쓰기" if owned else "$%d" % u["cost"]),
				Color(1, 0.89, 0.58) if used else (Color(0.84, 0.95, 0.88) if owned else (Style.LILAC if poor else Color(1, 0.86, 0.9))), Vector2(158, 158), 96.0)
			b.pressed.connect(func(): _shop_tap(u, owned, poor))
			g.add_child(b)
		_back(box, show_menu)
	)


func _shop_tap(u: Dictionary, owned: bool, poor: bool) -> void:
	var slot: String = u["slot"]
	var id: String = u["id"]
	if slot == "voice":   # always let them hear it
		for k in [9, 12, 16, 21]:
			get_tree().create_timer((k - 9) * 0.03).timeout.connect(SoundManager.play_note.bind(k, id))
	if poor:
		if slot != "voice":
			SoundManager.play_misread()
		return
	if not owned:
		main.save["wallet"] = int(main.save["wallet"]) - int(u["cost"])
		main.save["owned"].append(id)
		SoundManager.play_buy()
	elif slot != "voice":
		SoundManager.play_ui_click()
	main.save[slot] = id
	if slot == "cat":
		main.world.cat.dress(id)
		main.world.cat.squash()
		SoundManager.play_meow()
	main.save_game()
	show_shop()


## Everyone who has been to the shop. Strangers are shadows until you have served them once.
func show_book() -> void:
	main.save["book_new"] = false
	var met: Dictionary = main.save["met"]
	_open_page("손님 도감", func(box: VBoxContainer):
		var g := _grid(box, 4)
		for p in main.D.BOOK:
			var look: int = p["look"]
			var known := met.has(str(look))
			var one: int = int(met[str(look)]["one"]) if known else 0
			var art := Style.icon("face_%d" % look, 68)
			if not known:
				art.modulate = Color(0.16, 0.1, 0.3, 0.55)
			var b := Style.tile(art, main.D.person(look)["name"] if known else "???", "♥ %d" % one if known else "아직",
				(Color(1, 0.89, 0.58) if one >= SaveFile.need(look) else Color(0.82, 0.92, 1)) if known else Style.OFF, Vector2(78, 116), 68)
			b.pressed.connect(func():
				if known:
					SoundManager.play_ui_click()
					show_person(look)
				else:
					SoundManager.play_misread())
			g.add_child(b)
		_back(box, show_menu)
	, "%d / %d" % [met.size(), main.D.BOOK.size()])


## One customer: picture, hearts towards the secret, and what they have told you so far.
func show_person(look: int) -> void:
	var m: Dictionary = main.save["met"][str(look)]
	var need: int = SaveFile.need(look)
	var one := int(m["one"])
	var who: Dictionary = main.D.person(look)
	_open_page(who["name"], func(box: VBoxContainer):
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		box.add_child(top)
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", Style.box(Color(0.82, 0.92, 1), 14, 4, 0))
		frame.add_child(Style.icon("face_%d" % look, 118))
		top.add_child(frame)
		var side := VBoxContainer.new()
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(side)
		side.add_child(Style.label(who["habit"], 14, Color(0.88, 0.14, 0.5)))
		side.add_child(Style.label(tr("만남 %d번") % int(m["n"]), 13))
		side.add_child(Style.label(tr("한 줄 삑 %d번") % one, 13))
		var hearts := HBoxContainer.new()
		hearts.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_child(hearts)
		for i in need:
			hearts.add_child(Style.label("♥", 22, Style.PINK if i < one else Color(0.8, 0.76, 0.86)))
		if main.D.FAVORS.has(look):
			var count := int(main.save["stamps"].get(str(look), 0))
			var stamps := tr("도장 %d/3") % (count % main.D.STAMP_GOAL)
			side.add_child(Style.label(stamps + "  ·  ★ %d" % (count / main.D.STAMP_GOAL), 13, Style.VIOLET))
			side.add_child(Style.label("도장 3개 · 지갑 +$200", 11, Style.SOFT))
		var tale: Dictionary = who.get("story", {main.D.GHOST_NIGHT: main.D.GHOST_LINES} if look == 8 else {})
		for n in tale:
			var heard: bool = m["story"].any(func(x): return int(x) == n)
			box.add_child(_note(tr("%d번째 밤") % n, tr(tale[n][0]) + "\n" + tr(tale[n][1]) if heard else "이 밤에 만나면 들을 수 있어요", Color(0.95, 0.94, 1) if heard else Style.OFF, heard))
		if one >= need:
			box.add_child(_note("♥ 숨은 이야기", main.D.page(look)["secret"], Color(1, 0.91, 0.64), true))
		else:
			box.add_child(_note("♥ 숨은 이야기", tr("한 줄 삑 %d번 더!") % (need - one), Style.OFF, false))
		_back(box, show_book)
	, "♥ %d" % one)


## A slip of paper with a small heading.
func _note(head: String, text: String, col: Color, open: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(col, 10, 7, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)
	for r in [[head, 11, Style.SOFT], [text, 13, Style.INK if open else Style.SOFT]]:
		var l := Style.label(Style.wrap(tr(r[0]), r[1], 304.0), r[1], r[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 306
		v.add_child(l)
	return p


func _back(box: VBoxContainer, where: Callable) -> void:
	var b := Button.new()
	b.text = "돌아가기"
	b.custom_minimum_size = Vector2(0, 46)
	b.focus_mode = Control.FOCUS_NONE
	Style.paint(b, Style.LILAC)
	b.pressed.connect(func():
		SoundManager.play_ui_click()
		where.call())
	box.add_child(b)


func show_settings() -> void:
	_open_page("설정", func(box: VBoxContainer):
		for r in [["음악", "vol_music"], ["효과음", "vol_sfx"]]:
			box.add_child(_steps(r[0], r[1]))
		var row := _row("언어")
		for l in [["ko", "한국어"], ["en", "English"]]:
			var lb := Button.new()
			lb.text = l[1]
			lb.custom_minimum_size = Vector2(88, 44)
			lb.focus_mode = Control.FOCUS_NONE
			lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			Style.paint(lb, Style.PINK if TranslationServer.get_locale().begins_with(l[0]) else Style.LILAC)
			lb.pressed.connect(func():
				main.save["lang"] = l[0]
				main.apply_settings()
				main.save_game()
				SoundManager.play_ui_click()
				show_settings())
			row.add_child(lb)
		box.add_child(row)
		box.add_child(_switch("진동", func(): return SoundManager.haptics_enabled, func(v): SoundManager.haptics_enabled = v))
		box.add_child(_switch("화면 흔들림", func(): return bool(main.save["shake"]), func(v): main.save["shake"] = v))
		var b := Button.new()
		b.text = "오프닝 다시 보기"
		b.custom_minimum_size = Vector2(0, 46)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(show_opening)
		box.add_child(b)
		_back(box, show_menu)
	)


## Name on the left, four volume blocks on the right.
func _steps(text: String, key: String) -> Control:
	var row := _row(text)
	var blocks := []
	var values := [0.0, 0.3, 0.6, 1.0]
	var show := func():
		for i in 4:
			Style.paint(blocks[i], Style.PINK if i > 0 and float(main.save[key]) >= values[i] - 0.01 else (Style.OFF if i == 0 else Style.LILAC), 10)
	for i in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.text = "끔" if i == 0 else ""
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func():
			main.save[key] = values[i]
			main.apply_settings()
			main.save_game()
			SoundManager.play_note(12, main.save["voice"])
			show.call())
		blocks.append(b)
		row.add_child(b)
	show.call()
	return row


func _switch(text: String, read: Callable, write: Callable) -> Control:
	var row := _row(text)
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 44)
	b.focus_mode = Control.FOCUS_NONE
	var show := func():
		b.text = "켬" if read.call() else "끔"
		Style.paint(b, Style.PINK if read.call() else Style.LILAC)
	b.pressed.connect(func():
		write.call(not read.call())
		main.apply_settings()
		main.save_game()
		SoundManager.play_ui_click()
		show.call())
	show.call()
	row.add_child(b)
	return row


func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(316, 0)
	row.add_theme_constant_override("separation", 5)
	var l := Style.label(text, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row
