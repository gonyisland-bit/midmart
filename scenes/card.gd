extends Node2D
## A card in the middle of a dimmed screen: night intro, pause, and the paper receipt.

const Barcode := preload("res://scenes/game/barcode.gd")
const Style := preload("res://scenes/style.gd")
const INK := Style.INK
const FADED := Color(0.5, 0.45, 0.55)

var theme_ui: Theme
var frontend: Node2D
var _dim: ColorRect
var _panel: PanelContainer
var _foot := 0.0               # height of the buttons


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.position = Vector2(-400, -200)
	_dim.size = Vector2(1160, 1100)
	_dim.color = Color(0.06, 0.05, 0.17, 0.6)
	add_child(_dim)
	visible = false


func close() -> void:
	visible = false
	if _panel:
		_panel.queue_free()
		_panel = null


## lines = [[text, size, color], ...], buttons = [[text, callable], ...]
## offers = special offers to pick from as picture tiles, pick(id) starts the night with it
func open(lines: Array, buttons: Array, icon := "", offers := [], pick := Callable()) -> void:
	var box := _fresh(Style.box(Style.CREAM, 20, 16, 4, 4))
	if icon != "":
		box.add_child(Style.icon(icon, 116 if offers.is_empty() else 78))
	for ln in lines:
		box.add_child(_text(ln[0], ln[1], ln[2]))
	if not offers.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(row)
		for i in offers.size():
			var o: Dictionary = offers[i]
			var b := Style.tile(o["id"], o["name"], o["desc"], [Color(1, 0.91, 0.66), Color(1, 0.86, 0.9), Color(0.82, 0.92, 1)][i], Vector2(98, 142), 62)
			b.pressed.connect(func(): pick.call(o["id"]))
			row.add_child(b)
	_buttons(box, buttons, not offers.is_empty())
	_show(false)


## The receipt without its buttons, for a picture to share.
func paper() -> Rect2:
	var r := _panel.get_global_rect()
	r.size.y -= _foot
	return r


## The night as a paper receipt. d: title, rows [[name, price]], more, stats [[left, right]],
## score_name, score, best, stars (-1 = none), stamp, note, code
func receipt(d: Dictionary, buttons: Array) -> void:
	var box := _fresh(Style.box(Color(1, 0.99, 0.96), 4, 14, 4))
	box.add_theme_constant_override("separation", 2)
	box.add_child(_text("MIDNIGHT MART", 20, INK))
	box.add_child(_text(d["title"], 12, FADED))
	for r in d["rows"]:
		box.add_child(_row(r[0], "%.2f" % r[1], 12, INK, INK))
	if int(d["more"]) > 0:
		box.add_child(_row(tr("외 %d개") % d["more"], "", 11, FADED, FADED))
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
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	box.add_child(gap)
	_buttons(box, buttons)
	_show(true)


func _fresh(sb: StyleBox) -> VBoxContainer:
	close()
	_panel = PanelContainer.new()
	_panel.theme = theme_ui
	_panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	add_child(_panel)
	return box


func _text(t: String, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.text = Style.wrap(tr(t), fs, 262.0)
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


func _buttons(box: VBoxContainer, buttons: Array, small := false) -> void:
	var row: Container = box
	_foot = 60.0 + (48.0 if buttons.size() > 1 else 0.0) + 10.0
	if small:
		row = HBoxContainer.new()
		box.add_child(row)
	for i in buttons.size():
		if i == 1 and buttons.size() > 2 and not small:   # the first button is the big one, the rest share a line
			row = HBoxContainer.new()
			box.add_child(row)
		var b := Button.new()
		b.text = buttons[i][0]
		b.custom_minimum_size = Vector2(0, 54 if i == 0 and not small else 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 19 if i == 0 and not small else 14)
		b.focus_mode = Control.FOCUS_NONE
		Style.paint(b, ([Style.LILAC, Style.LILAC] if small else [Style.PINK, Style.LILAC, Style.LILAC, Style.LILAC])[mini(i, 3)])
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
