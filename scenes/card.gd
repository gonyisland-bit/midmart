extends Node2D
## A card in the middle of a dimmed screen: night intro, pause, and the paper receipt.

const Barcode := preload("res://scenes/game/barcode.gd")
const INK := Color(0.13, 0.1, 0.18)
const FADED := Color(0.5, 0.45, 0.55)

var theme_ui: Theme
var frontend: Node2D
var _dim: ColorRect
var _panel: PanelContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.position = Vector2(-400, -200)
	_dim.size = Vector2(1160, 1100)
	_dim.color = Color(0.027, 0.02, 0.07, 0.74)
	add_child(_dim)
	visible = false


func close() -> void:
	visible = false
	if _panel:
		_panel.queue_free()
		_panel = null


## lines = [[text, size, color], ...], buttons = [[text, callable], ...]
func open(lines: Array, buttons: Array) -> void:
	var box := _fresh(Color(0.09, 0.07, 0.17, 0.97), Color(1, 0.82, 0.42, 0.85), 14)
	for ln in lines:
		box.add_child(_text(ln[0], ln[1], ln[2]))
	_buttons(box, buttons)
	_show(false)


## The night as a paper receipt. d: title, rows [[name, price]], more, stats [[left, right]],
## score_name, score, best, stars (-1 = none), stamp, note, code
func receipt(d: Dictionary, buttons: Array) -> void:
	var box := _fresh(Color(0.965, 0.945, 0.895), Color(0.78, 0.74, 0.72), 2)
	box.add_theme_constant_override("separation", 2)
	box.add_child(_text("MIDNIGHT MART", 20, INK))
	box.add_child(_text(d["title"], 12, FADED))
	for r in d["rows"]:
		box.add_child(_row(r[0], "%.2f" % r[1], 12, INK, INK))
	if int(d["more"]) > 0:
		box.add_child(_row("외 %d개" % d["more"], "", 11, FADED, FADED))
	box.add_child(_text("- - - - - - - - - - - - - - - - - - -", 11, FADED))
	for r in d["stats"]:
		box.add_child(_row(r[0], r[1], 12, INK, INK))
	box.add_child(_row(d["score_name"], d["score"], 24, INK, Color(0.82, 0.14, 0.3)))
	if int(d["stars"]) >= 0:
		box.add_child(_text("★".repeat(d["stars"]) + "☆".repeat(3 - int(d["stars"])), 28, Color(0.88, 0.56, 0.08)))
	if d["best"] != "":
		box.add_child(_text(d["best"], 11, FADED))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 38)
	var code: Node2D = Barcode.new()
	code.setup(Vector2(190, 28), int(d["code"]))
	code.position = Vector2(132, 19)
	holder.add_child(code)
	box.add_child(holder)
	if d["note"] != "":
		box.add_child(_text(d["note"], 12, INK))
	_buttons(box, buttons)
	_show(true)


func _fresh(bg: Color, border: Color, radius: int) -> VBoxContainer:
	close()
	_panel = PanelContainer.new()
	_panel.theme = theme_ui
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(14)
	sb.border_color = border
	sb.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	add_child(_panel)
	return box


func _text(t: String, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(264, 0)
	return l


func _row(a: String, b: String, fs: int, ca: Color, cb: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	for p in [[a, ca, mini(fs, 15)], [b, cb, fs]]:
		var l := Label.new()
		l.text = p[0]
		l.add_theme_font_size_override("font_size", p[2])
		l.add_theme_color_override("font_color", p[1])
		h.add_child(l)
	h.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


func _buttons(box: VBoxContainer, buttons: Array) -> void:
	var row: Container = box
	for i in buttons.size():
		if i == 1 and buttons.size() > 2:   # the first button is the big one, the rest share a line
			row = HBoxContainer.new()
			box.add_child(row)
		var b := Button.new()
		b.text = buttons[i][0]
		b.custom_minimum_size = Vector2(0, 44 if i == 0 else 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16 if i == 0 else 13)
		b.focus_mode = Control.FOCUS_NONE
		var act: Callable = buttons[i][1]
		b.pressed.connect(func():
			SoundManager.play_ui_click()
			act.call())
		row.add_child(b)


func _show(slide: bool) -> void:
	visible = true
	var p := _panel
	p.modulate.a = 0.0
	await get_tree().process_frame
	if p != _panel or not is_instance_valid(p):
		return
	p.reset_size()
	var top: float = frontend.top_y()
	var y := top + maxf(6.0, (frontend.bottom_y() - top - p.size.y) * 0.45)
	p.position = Vector2(180 - p.size.x * 0.5, y + (90.0 if slide else 0.0))
	var tw: Tween = p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_property(p, "position:y", y, 0.35 if slide else 0.01).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
