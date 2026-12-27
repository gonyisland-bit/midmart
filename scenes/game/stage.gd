extends Node2D
## Everything you look at during a shift that is not the pile or the laser: moves the 3D customer,
## and draws the speech bubble, patience, fever gauge, HUD and the power cut. No rules in here.

const Style := preload("res://scenes/style.gd")
const GAUGE := Rect2(12, 388, 16, 168)

signal pause_pressed

var fx: Node2D
var world: Node3D
var hud: Node2D
var tips: int = 0
var heat: float = 0.0            # 0..1 fever gauge
var combo: int = 0
var _bubble: PanelContainer
var _bubble_name: Label
var _bubble_text: Label
var _pat: Node2D
var _pat_r: float = -1.0
var _caption: Label
var _dark: ColorRect
var _dark_to: float = 0.0
var _dark_now: float = 0.0
var _left: Label
var _tips: Label
var _hearts: Label
var _goal: Node2D
var _people: Node2D
var _goals: Array = []
var _line: Array = []           # tonight's customers so far: true = happy
var _of: int = 0                # how many come in all; 0 = nobody knows
var _tips_shown: float = 0.0
var _gauge: Node2D
var _gauge_icon: Sprite2D
var _combo: Label
var _count: Label
var _cat_ui: Node2D
var _fish := []                 # what the cat has eaten so far, as pictures
var _punch: PanelContainer       # "tap me"
var _heat_shown: float = 0.0


func rect(pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func build(pile: Node2D, laser: Node2D) -> void:
	add_child(pile)
	_dark = rect(Vector2(-400, -200), Vector2(1160, 1100), Color.WHITE)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/blackout.gdshader")
	m.set_shader_parameter("origin", _dark.position)
	m.set_shader_parameter("size", _dark.size)
	_dark.material = m
	_dark.visible = false
	add_child(_dark)
	_gauge = Node2D.new()
	_gauge.draw.connect(_draw_gauge)
	add_child(_gauge)
	_gauge_icon = Sprite2D.new()
	_gauge_icon.texture = load("res://assets/ui/disco.png")
	_gauge_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_gauge_icon.position = Vector2(GAUGE.get_center().x + 2, GAUGE.position.y - 14)
	_gauge.add_child(_gauge_icon)
	_combo = fx.label("", Vector2(4, GAUGE.end.y + 4), 13, Color(1, 0.95, 0.7), 60)
	_gauge.add_child(_combo)
	_cat_ui = Node2D.new()
	_cat_ui.draw.connect(_draw_ready)
	add_child(_cat_ui)
	for i in 3:
		var f := Sprite2D.new()
		f.texture = load("res://assets/ui/fish.png")
		f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		f.scale = Vector2.ONE * (23.0 / f.texture.get_height())
		f.rotation = 0.9
		_cat_ui.add_child(f)
		_fish.append(f)
	_punch = PanelContainer.new()
	_punch.add_theme_stylebox_override("panel", Style.box(Style.PINK, 12, 6, 3))
	_punch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_punch.add_child(Style.label("톡! 냥펀치", 14, Style.INK))
	_cat_ui.add_child(_punch)
	add_child(laser)
	add_child(fx)
	_build_bubble()
	_pat = Node2D.new()
	_pat.draw.connect(_draw_patience)
	add_child(_pat)
	_caption = Style.label("", 15, Color.WHITE)
	var pill: StyleBoxFlat = Style.box(Color(0.09, 0.07, 0.21, 0.82), 14, 5, 0).duplicate()
	pill.content_margin_left = 14
	pill.content_margin_right = 14
	_caption.add_theme_stylebox_override("normal", pill)
	_caption.visible = false
	add_child(_caption)
	_count = fx.label("", Vector2(0, 352), 56, Color(1, 1, 1, 0.9), 360, HORIZONTAL_ALIGNMENT_CENTER)
	_count.pivot_offset = Vector2(180, 36)
	add_child(_count)
	_build_hud()


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.add_theme_stylebox_override("panel", Style.box(Style.CREAM, 12, 8, 3))
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	_bubble.draw.connect(func():   # a tail up to whoever is talking
		var x := clampf(180.0 - _bubble.position.x, 20.0, _bubble.size.x - 20.0)
		_bubble.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, 1), Vector2(x + 9, 1), Vector2(x + 1, -10)]), Style.CREAM))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	_bubble.add_child(v)
	_bubble_name = Label.new()
	_bubble_name.add_theme_font_size_override("font_size", 11)
	_bubble_name.add_theme_color_override("font_color", Color(0.86, 0.16, 0.5))
	v.add_child(_bubble_name)
	_bubble_text = Label.new()
	_bubble_text.add_theme_font_size_override("font_size", 13)
	_bubble_text.add_theme_color_override("font_color", Style.INK)
	_bubble_text.custom_minimum_size = Vector2(90, 0)
	v.add_child(_bubble_text)
	add_child(_bubble)


func _build_hud() -> void:
	hud = Node2D.new()
	add_child(hud)
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Style.box(Color(0.09, 0.07, 0.21), 18, 0, 0))
	bar.position = Vector2(-30, -140)
	bar.size = Vector2(420, 186)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bar)
	_left = fx.label("", Vector2(10, 6), 11, Color(0.85, 0.85, 1))
	_left.add_theme_constant_override("line_spacing", 2)
	_tips = fx.label("$0", Vector2(110, 5), 19, Style.GOLD, 140, HORIZONTAL_ALIGNMENT_CENTER)
	_hearts = fx.label("", Vector2(232, 11), 16, Color(1, 0.42, 0.6), 76, HORIZONTAL_ALIGNMENT_RIGHT)
	for l in [_left, _tips, _hearts]:
		hud.add_child(l)
	_goal = Node2D.new()   # tips towards one, two, three stars
	_goal.draw.connect(_draw_goal)
	hud.add_child(_goal)
	_people = Node2D.new()
	_people.draw.connect(_draw_line)
	hud.add_child(_people)
	var b := Button.new()
	b.theme = Style.theme()
	b.text = "II"
	b.position = Vector2(311, 1)
	b.size = Vector2(44, 44)
	b.add_theme_font_size_override("font_size", 13)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): pause_pressed.emit())
	hud.add_child(b)


## One dot for every customer of the night: green went home happy, red walked out, gold is here now.
func _draw_line() -> void:
	var w := minf(8.0, 92.0 / maxf(_of, 1))
	for i in _of:
		var c := Color(0.36, 0.32, 0.56)
		if i < _line.size():
			c = Color(0.42, 0.92, 0.66) if _line[i] else Color(1, 0.38, 0.45)
		elif i == _line.size():
			c = Style.GOLD
		_people.draw_circle(Vector2(14 + i * w, 39), 2.8 if i != _line.size() else 3.6, c, true, -1.0, true)


func customers(done: Array, of: int) -> void:
	_line = done
	_of = of
	_people.queue_redraw()


## After the party the gauge has done its job.
func gauge(on: bool) -> void:
	_gauge.visible = on


func _draw_goal() -> void:
	if _goals.is_empty():
		return
	var full := float(_goals[2])
	var x0 := 124.0
	var w := 112.0
	_goal.draw_style_box(Style.box(Color(0.27, 0.24, 0.44), 3, 0, 0), Rect2(x0, 34, w, 5))
	var got := w * clampf(_tips_shown / full, 0.0, 1.0)
	if got > 3.0:
		_goal.draw_style_box(Style.box(Style.GOLD, 3, 0, 0), Rect2(x0, 34, got, 5))
	for g in _goals:
		var x: float = x0 + w * float(g) / full
		for q in [[9.0, Color(0.09, 0.07, 0.21)], [6.5, Style.GOLD if _tips_shown >= float(g) else Color(0.46, 0.42, 0.66)]]:
			var star := PackedVector2Array()
			for i in 10:
				star.append(Vector2(x, 36.5) + Vector2.UP.rotated(TAU * i / 10.0) * float(q[0]) * (1.0 if i % 2 == 0 else 0.5))
			_goal.draw_colored_polygon(star, q[1])


func _draw_patience() -> void:
	if _pat_r < 0.0:
		return
	var x := sin(Time.get_ticks_msec() * 0.04) * 2.5 if _pat_r < 0.25 else 0.0
	var fever: bool = world.party_to > 0.5
	_pat.draw_style_box(Style.box(Color(0.09, 0.07, 0.21, 0.88), 7, 0, 0), Rect2(86 + x, 0, 188, 13))
	if _pat_r > 0.02:
		var c := Color.from_hsv(fmod(Time.get_ticks_msec() * 0.0008, 1.0), 0.6, 1.0) if fever else (Color(1, 0.36, 0.4).lerp(Color(1, 0.8, 0.35), clampf((_pat_r - 0.2) / 0.2, 0.0, 1.0)).lerp(Color(0.42, 0.92, 0.66), clampf((_pat_r - 0.4) / 0.2, 0.0, 1.0)))
		_pat.draw_style_box(Style.box(c, 5, 0, 0), Rect2(89 + x, 3, maxf(8.0, 182.0 * _pat_r), 7))


func _draw_gauge() -> void:
	_gauge.draw_style_box(Style.box(Color(0.09, 0.07, 0.21, 0.88), 8, 0, 0), GAUGE.grow(2))
	var h := GAUGE.size.y * clampf(_heat_shown, 0.0, 1.0)
	var t := Time.get_ticks_msec() * 0.0004
	var y := 0.0
	while y < h:
		var c := Color.from_hsv(fmod(y / GAUGE.size.y * 0.7 + t, 1.0), 0.6, 1.0) if _heat_shown > 0.98 else Color(1, 0.3, 0.6).lerp(Style.GOLD, y / GAUGE.size.y)
		_gauge.draw_rect(Rect2(GAUGE.position.x + 2, GAUGE.end.y - minf(y + 6.0, h), GAUGE.size.x - 4, minf(5.0, h - y)), c)
		y += 6.0


## Keep the HUD at the top of the visible screen whatever the phone's shape.
func layout(top: float) -> void:
	hud.position.y = top
	_pat.position.y = top + 52.0
	_caption.position.y = top + 72.0


func set_hud(left_text: String, hearts: int, lost: int, goals: Array) -> void:
	_left.text = left_text
	_hearts.text = "♥".repeat(maxi(hearts, 0)) + "♡".repeat(lost)
	_goals = goals
	_goal.queue_redraw()


func reset_tips() -> void:
	tips = 0
	_tips_shown = 0.0
	_tips.text = "$0"


# ---------------------------------------------------------------- customer

func customer_in(look: int, ghost: bool, king := false) -> Tween:
	var c: Node3D = world.customer
	c.dress(8 if ghost else look)
	c.crown.visible = king
	if king:
		c.scale *= 1.04
	c.pose = "idle"
	c.visible = true
	world.new_bag()
	c.position = world.SPOT + Vector3(4.6, 0, 0)
	var tw: Tween = create_tween()
	tw.tween_method(_walk.bind(world.SPOT + Vector3(4.6, 0, 0), world.SPOT), 0.0, 1.0, 0.42)
	tw.tween_callback(func(): c.pose = "give")
	return tw


func _walk(u: float, from: Vector3, to: Vector3) -> void:
	world.customer.position = from.lerp(to, u) + Vector3(0, 0.35 * absf(sin(u * PI * 3.0)), 0)


func customer_out(happy: bool, ghost: bool) -> Tween:
	hush()
	if happy:
		world.carry()
	else:
		world.drop_bag()
	var tw: Tween = create_tween()
	if ghost:
		tw.tween_property(world.customer, "position:y", 6.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tw.tween_method(_walk.bind(world.SPOT, world.SPOT + Vector3(-4.8 if happy else 4.8, 0, 0)), 0.0, 1.0, 0.4)
	return tw


func customer_gone() -> void:
	world.hide_bag()
	world.customer.visible = false
	hush()


func mood(m: String) -> void:
	var c: Node3D = world.customer
	match m:
		"normal":
			c.pose = "idle"
			c.mood("soft")
			c.anger(0.0)
		"happy":
			c.pose = "happy"
			c.mood("happy")
			c.anger(0.0)
		"wait":   # running out of patience
			c.pose = "idle"
			c.mood("angry")
		"angry":
			c.pose = "angry"
			c.mood("angry")
			c.anger(1.0)
		"shield":
			c.pose = "shield"
			c.mood("calm")


## The bubble stays until hush(): story lines need time to be read.
func say(who: String, text: String) -> void:
	_bubble_name.text = who
	text = tr(text)
	if _bubble_text.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > 190.0:
		var cut := text.find(" ", text.length() / 2)   # two even lines, broken at a space
		if cut > 0:
			text = text.left(cut) + "\n" + text.substr(cut + 1)
	_bubble_text.text = text
	_bubble.visible = true
	_bubble.reset_size()
	_bubble.position = Vector2(minf(180 - _bubble.size.x * 0.5, 272 - _bubble.size.x), 302 - _bubble.size.y)
	_bubble.pivot_offset = _bubble.size * Vector2(0.5, 1)
	_bubble.scale = Vector2(0.7, 0.7)
	_bubble.create_tween().tween_property(_bubble, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func request(text: String) -> void:
	# A second, compact line keeps the guest's name and dialogue intact.
	_bubble_name.text = _bubble_name.text.get_slice(" · ", 0) + "\n" + text
	_bubble.reset_size()
	_bubble.position = Vector2(minf(180 - _bubble.size.x * 0.5, 272 - _bubble.size.x), 302 - _bubble.size.y)


func hush() -> void:
	_bubble.visible = false


func caption(text: String) -> void:
	_caption.text = text
	_caption.visible = text != ""
	_caption.reset_size()
	_caption.position.x = 180.0 - _caption.size.x * 0.5


func patience(r: float) -> void:   # < 0 hides it
	_pat_r = clampf(r, 0.0, 1.0) if r >= 0.0 else -1.0
	_pat.queue_redraw()


## Big hit counter of the fever; 0 hides it.
func count(n: int) -> void:
	_count.text = str(n) if n > 0 else ""
	_count.scale = Vector2(1.45, 1.45)
	_count.modulate = Color.from_hsv(fmod(n * 0.05, 1.0), 0.35, 1.0)


func set_dark(on: bool) -> void:
	_dark_to = 0.95 if on else 0.0


## lights = Array of Vector4(x, y, radius, strength) holes in the darkness.
func light(lights: Array) -> void:
	if not _dark.visible:
		return
	while lights.size() < 16:
		lights.append(Vector4.ZERO)
	_dark.material.set_shader_parameter("lights", PackedVector4Array(lights.slice(0, 16)))
	_dark.material.set_shader_parameter("count", 16)


## Fish eaten and fish needed for the next punch. need 0 = the cat is not here tonight.
func cat_meter(have: int, need: int) -> void:
	for i in _fish.size():
		_fish[i].visible = i < need
		_fish[i].position = Vector2(48 + i * 19, 366)
		_fish[i].modulate = Color.WHITE if i < have else Color(0.12, 0.08, 0.26, 0.55)
	_punch.visible = need > 0 and have >= need
	world.cat.visible = need > 0
	world.cat.ready_up = _punch.visible


## A fish flies from the customer to the cat.
func feed(then: Callable) -> void:
	var f := Sprite2D.new()
	f.texture = load("res://assets/ui/fish.png")
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var s := 44.0 / f.texture.get_height()
	fx.add_child(f)
	var from := Vector2(150, 230)
	var to := Vector2(44, 296)
	var tw := f.create_tween()
	tw.tween_method(func(u: float):
		f.position = from.lerp(to, u) - Vector2(0, 60.0 * sin(u * PI))
		f.rotation = u * 5.0
		f.scale = Vector2.ONE * s * (1.0 - 0.4 * u), 0.0, 1.0, 0.36)
	tw.tween_callback(func():
		f.queue_free()
		world.cat.squash()
		world.cat.happy = 0.9
		world.cat.awake = 5.0
		then.call())


func _draw_ready() -> void:
	if _punch.visible:
		var u := fmod(Time.get_ticks_msec() * 0.0011, 1.0)
		_cat_ui.draw_arc(Vector2(40, 300), 34.0 + 22.0 * u, 0, TAU, 36, Color(1, 0.85, 0.35, 1.0 - u), 4.0, true)


## playing = the HUD and the gauge are on screen (menus hide them).
func show_play(playing: bool) -> void:
	hud.visible = playing
	_gauge.visible = playing
	_cat_ui.visible = playing


func _process(delta: float) -> void:
	_dark_now = move_toward(_dark_now, _dark_to, delta * 5.0)
	_dark.visible = _dark_now > 0.01
	if _dark.visible:
		_dark.material.set_shader_parameter("dark", _dark_now)
	_count.scale = _count.scale.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))
	if absf(_tips_shown - tips) > 0.5:
		_tips_shown = move_toward(_tips_shown, tips, maxf(80.0, absf(tips - _tips_shown) * 6.0) * delta)
		_tips.text = "$%d" % int(round(_tips_shown))
		_goal.queue_redraw()
	_heat_shown = lerpf(_heat_shown, heat, 1.0 - exp(-10.0 * delta))
	_gauge_icon.modulate = Color.WHITE if heat >= 1.0 else Color(0.75, 0.75, 0.85)
	_combo.text = "x%d" % combo if combo >= 4 else ""
	var bump := 1.0 + (0.12 * (1.0 - fmod(world.beat, 1.0)) if combo >= 4 or heat >= 1.0 else 0.0)
	_gauge_icon.scale = Vector2.ONE * 0.21 * bump
	_gauge_icon.rotation = 0.3 * sin(world.beat * PI) if heat >= 1.0 else 0.0
	_gauge.queue_redraw()
	_cat_ui.queue_redraw()
	if _punch.visible:
		_punch.position = Vector2(6, 218 + 4.0 * sin(Time.get_ticks_msec() * 0.009))
