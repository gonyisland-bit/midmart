extends Node2D
## Everything you look at during a shift except the pile and the laser: store, customer, counter,
## bag, speech bubble, patience, HUD, power cut. No rules in here.

const Pixel := preload("res://scenes/pixel.gd")
const Product := preload("res://scenes/game/product.gd")
const HOME := Vector2(180, 192)
const BAG := Vector2(322, 336)          # bottom centre of the bag
const GOLD := Color(1, 0.85, 0.42)

signal pause_pressed

var fx: Node2D
var customer: Sprite2D
var bag: Sprite2D
var hud: Node2D
var _look: int = 0
var _bubble: PanelContainer
var _bubble_name: Label
var _bubble_text: Label
var _pat_bg: ColorRect
var _pat_fill: ColorRect
var _caption: Label
var _dark: ColorRect
var _dark_to: float = 0.0
var _dark_now: float = 0.0
var _left: Label
var _tips: Label
var _hearts: Label
var _goal: Node2D
var _goals: Array = []
var _tips_shown: float = 0.0
var tips: int = 0


func sprite(path: String, pos: Vector2, sc: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.position = pos
	s.scale = Vector2(sc, sc)
	Pixel.setup(s)
	return s


func rect(pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## layers = [node, node...] drawn between the counter and the HUD (pile, laser).
func build(pile: Node2D, laser: Node2D) -> void:
	add_child(rect(Vector2(-400, -200), Vector2(1160, 1100), Color(0.027, 0.024, 0.06)))
	add_child(sprite("res://assets/bg_store_back.png", Vector2(180, 118), 0.6))
	add_child(rect(Vector2(-36, -100), Vector2(432, 400), Color(0.05, 0.03, 0.18, 0.4)))
	customer = sprite("res://assets/gen/customer_6_normal.png", HOME, 1.0)
	customer.visible = false
	add_child(customer)
	var counter := sprite("res://assets/counter_night.png", Vector2(-140, 278), 1.0)
	counter.centered = false
	add_child(counter)
	bag = sprite("res://assets/gen/bag_empty.png", BAG, 0.52)
	bag.offset = Vector2(0, -95)
	add_child(bag)
	add_child(pile)
	_dark = rect(Vector2(-400, -200), Vector2(1160, 1100), Color.WHITE)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/blackout.gdshader")
	m.set_shader_parameter("origin", _dark.position)
	m.set_shader_parameter("size", _dark.size)
	_dark.material = m
	_dark.visible = false
	add_child(_dark)
	add_child(laser)
	add_child(fx)
	_build_bubble()
	_pat_bg = rect(Vector2(88, 0), Vector2(184, 10), Color(0.04, 0.03, 0.09, 0.9))
	_pat_bg.visible = false
	add_child(_pat_bg)
	_pat_fill = rect(Vector2(2, 2), Vector2(180, 6), Color.GREEN)
	_pat_bg.add_child(_pat_fill)
	_caption = fx.label("", Vector2(0, 0), 15, Color(1, 1, 1), 360, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(_caption)
	_build_hud()


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.93)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(7)
	sb.border_color = Color(0.16, 0.1, 0.24)
	sb.set_border_width_all(2)
	_bubble.add_theme_stylebox_override("panel", sb)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	_bubble.add_child(v)
	_bubble_name = Label.new()
	_bubble_name.add_theme_font_size_override("font_size", 11)
	_bubble_name.add_theme_color_override("font_color", Color(0.72, 0.25, 0.42))
	v.add_child(_bubble_name)
	_bubble_text = Label.new()
	_bubble_text.add_theme_font_size_override("font_size", 13)
	_bubble_text.add_theme_color_override("font_color", Color(0.16, 0.1, 0.22))
	_bubble_text.custom_minimum_size = Vector2(90, 0)
	v.add_child(_bubble_text)
	add_child(_bubble)


func _build_hud() -> void:
	hud = Node2D.new()
	add_child(hud)
	hud.add_child(rect(Vector2(-400, -120), Vector2(1160, 166), Color(0.035, 0.027, 0.095, 0.86)))
	_left = fx.label("", Vector2(10, 5), 12, Color(0.8, 0.83, 0.95))
	_left.add_theme_constant_override("line_spacing", 1)
	_tips = fx.label("$0", Vector2(110, 2), 21, GOLD, 140, HORIZONTAL_ALIGNMENT_CENTER)
	_hearts = fx.label("", Vector2(236, 11), 15, Color(1, 0.42, 0.55), 72, HORIZONTAL_ALIGNMENT_RIGHT)
	for l in [_left, _tips, _hearts]:
		hud.add_child(l)
	_goal = Node2D.new()   # tips towards one, two, three stars
	_goal.draw.connect(_draw_goal)
	hud.add_child(_goal)
	var b := Button.new()
	b.text = "II"
	b.position = Vector2(314, 5)
	b.size = Vector2(38, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): pause_pressed.emit())
	hud.add_child(b)


func _draw_goal() -> void:
	if _goals.is_empty():
		return
	var full := float(_goals[2])
	var x0 := 124.0
	var w := 112.0
	_goal.draw_rect(Rect2(x0 - 1, 34, w + 2, 6), Color(0.02, 0.01, 0.06))
	_goal.draw_rect(Rect2(x0, 35, w * clampf(_tips_shown / full, 0.0, 1.0), 4), GOLD if _tips_shown >= float(_goals[0]) else Color(1, 0.45, 0.4))
	for g in _goals:
		var x: float = x0 + w * float(g) / full
		_goal.draw_circle(Vector2(x, 37), 4.5, Color(0.02, 0.01, 0.06))
		_goal.draw_circle(Vector2(x, 37), 3.2, GOLD if _tips_shown >= float(g) else Color(0.42, 0.38, 0.6))


## Keep the HUD at the top of the visible screen whatever the phone's shape.
func layout(top: float) -> void:
	hud.position.y = top
	_pat_bg.position.y = top + 54.0
	_caption.position.y = top + 68.0


func set_hud(left_text: String, hearts: int, goals: Array) -> void:
	_left.text = left_text
	_hearts.text = "♥".repeat(maxi(hearts, 0))
	_goals = goals
	_goal.queue_redraw()


func reset_tips() -> void:
	tips = 0
	_tips_shown = 0.0
	_tips.text = "$0"


func customer_in(look: int, ghost: bool) -> Tween:
	_look = look
	mood("normal")
	customer.visible = true
	customer.modulate = Color(0.72, 0.9, 1.0, 0.62) if ghost else Color.WHITE
	customer.position = Vector2(500, HOME.y)
	bag.texture = load("res://assets/gen/bag_empty.png")
	var tw: Tween = create_tween()
	tw.tween_property(customer, "position", HOME, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


func customer_out(happy: bool, ghost: bool) -> Tween:
	hush()
	var tw: Tween = create_tween()
	if ghost:
		tw.tween_property(customer, "modulate:a", 0.0, 0.8)
	else:
		tw.tween_property(customer, "position:x", -160.0 if happy else 520.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return tw


func customer_gone() -> void:
	customer.visible = false
	hush()


func mood(m: String) -> void:
	customer.texture = load("res://assets/gen/customer_%d_%s.png" % [_look, m])


## The bubble stays until hush(): story lines need time to be read.
func say(who: String, text: String) -> void:
	_bubble_name.text = who
	if _bubble_text.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > 316.0:
		var cut := text.find(" ", text.length() / 2)   # two even lines, broken at a space
		if cut > 0:
			text = text.left(cut) + "\n" + text.substr(cut + 1)
	_bubble_text.text = text
	_bubble.visible = true
	_bubble.reset_size()
	_bubble.position = Vector2(180 - _bubble.size.x * 0.5, 282 - _bubble.size.y)
	_bubble.pivot_offset = _bubble.size * Vector2(0.5, 1)
	_bubble.scale = Vector2(0.7, 0.7)
	_bubble.create_tween().tween_property(_bubble, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hush() -> void:
	_bubble.visible = false


func caption(text: String) -> void:
	_caption.text = text


func patience(r: float) -> void:   # < 0 hides it
	_pat_bg.visible = r >= 0.0
	_pat_fill.size.x = 180.0 * clampf(r, 0.0, 1.0)
	_pat_fill.color = Color(0.49, 1.0, 0.69) if r > 0.4 else Color(1, 0.42, 0.37)
	_pat_bg.position.x = 88.0 + (sin(Time.get_ticks_msec() * 0.04) * 2.0 if r < 0.25 else 0.0)


func bag_full() -> void:
	bag.texture = load("res://assets/gen/bag_full.png")
	var tw: Tween = bag.create_tween()
	tw.tween_property(bag, "scale", Vector2(0.6, 0.46), 0.06)
	tw.tween_property(bag, "scale", Vector2(0.52, 0.52), 0.12)


func set_dark(on: bool) -> void:
	_dark_to = 0.95 if on else 0.0


## lights = Array of Vector4(x, y, radius, strength) holes in the darkness.
func light(lights: Array) -> void:
	if not _dark.visible:
		return
	while lights.size() < 16:
		lights.append(Vector4.ZERO)
	_dark.material.set_shader_parameter("lights", PackedVector4Array(lights))
	_dark.material.set_shader_parameter("count", 16)


func _process(delta: float) -> void:
	_dark_now = move_toward(_dark_now, _dark_to, delta * 5.0)
	_dark.visible = _dark_now > 0.01
	if _dark.visible:
		_dark.material.set_shader_parameter("dark", _dark_now)
	if absf(_tips_shown - tips) > 0.5:
		_tips_shown = move_toward(_tips_shown, tips, maxf(80.0, absf(tips - _tips_shown) * 6.0) * delta)
		_tips.text = "$%d" % int(round(_tips_shown))
		_goal.queue_redraw()
