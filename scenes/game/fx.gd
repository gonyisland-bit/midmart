extends Node2D
## Juice helpers: floating text, sparks, hit-stop. The camera only moves a hair, and only for a fist on the
## counter, a mistake or the fever: shaking on every beep made people dizzy.

const Style := preload("res://scenes/style.gd")

var cam: Camera2D
var world: Node3D             # shakes along
var shake_enabled: bool = true
var trauma: float = 0.0
var _shake_t: float = 0.0
var _hs_id: int = 0
var _beep: Label


func label(text: String, pos: Vector2, fs: int, color: Color, w := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.13, 0.07, 0.24))
	l.add_theme_constant_override("outline_size", 6)
	if w > 0.0:
		l.size = Vector2(w, fs + 6)
		l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func float_text(pos: Vector2, text: String, color: Color, fs: int) -> void:
	var l := label(text, pos + Vector2(-130, 0), fs, color, 260, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(l)
	l.pivot_offset = Vector2(130, fs * 0.5)
	l.scale = Vector2(0.7, 0.7)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 34, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


## The running count of a line: one label at a time, so a long line stays readable.
func beep_clear() -> void:
	if is_instance_valid(_beep):
		_beep.queue_free()


func chain_badge(count: int, tint: Color) -> void:
	beep_clear()
	var ink := Style.GOLD if count >= 4 else tint.lightened(0.65)
	_beep = label(tr("삑 x%d") % count, Vector2(137, 306), 17, ink, 86, HORIZONTAL_ALIGNMENT_CENTER)
	_beep.add_theme_stylebox_override("normal", Style.box(Style.INK, 14, 4, 0))
	_beep.add_theme_constant_override("outline_size", 0)
	_beep.pivot_offset = Vector2(43, 14)
	_beep.scale = Vector2.ONE * 1.15
	add_child(_beep)
	var tw := _beep.create_tween()
	tw.tween_property(_beep, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_beep, "modulate:a", 0.0, 0.18).set_delay(0.55)
	tw.tween_callback(_beep.queue_free)


func line_finish(note: String, total: int, y: float) -> void:
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", Style.box(Style.INK, 24, 8, 0, 4))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	badge.add_child(row)
	var title := label(note, Vector2.ZERO, 23, Style.CREAM)
	title.add_theme_constant_override("outline_size", 0)
	row.add_child(title)
	var amount := label("+$%d" % total, Vector2.ZERO, 19, Style.INK)
	amount.add_theme_stylebox_override("normal", Style.box(Style.GOLD, 16, 6, 0))
	amount.add_theme_constant_override("outline_size", 0)
	row.add_child(amount)
	add_child(badge)
	badge.reset_size()
	badge.pivot_offset = badge.size * 0.5
	badge.position = Vector2(180, y) - badge.pivot_offset
	var target := Vector2.ONE * minf(1.0, 316.0 / badge.size.x)
	badge.scale = target * 0.7
	var tw := badge.create_tween()
	tw.tween_property(badge, "scale", target, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(badge, "modulate:a", 0.0, 0.16)
	tw.parallel().tween_property(badge, "position:y", badge.position.y - 15, 0.16)
	tw.tween_callback(badge.queue_free)


func spark(pos: Vector2, color := Color(0.7, 1, 0.75)) -> void:
	for i in 6:
		var r := ColorRect.new()
		r.size = Vector2(3, 3)
		r.color = color
		r.position = pos
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		var a := TAU * i / 6.0
		var tw: Tween = r.create_tween()
		tw.set_parallel(true)
		tw.tween_property(r, "position", pos + Vector2(cos(a), sin(a)) * 30.0, 0.25).set_ease(Tween.EASE_OUT)
		tw.tween_property(r, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(r.queue_free)


## Expanding ring at a point: the "BEEP!" shockwave on a PERFECT scan.
func ring(pos: Vector2, color: Color, radius := 48.0, dur := 0.3) -> void:
	var n := Node2D.new()
	n.position = pos
	add_child(n)
	var st := {"r": 6.0, "a": 1.0}
	n.draw.connect(func(): n.draw_arc(Vector2.ZERO, st["r"], 0.0, TAU, 40, Color(color, st["a"]), 1.0 + 4.0 * st["a"], true))
	var tw: Tween = n.create_tween()
	tw.tween_method(func(v: float):
		st["r"] = lerpf(6.0, radius, v)
		st["a"] = 1.0 - v
		n.queue_redraw(), 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(n.queue_free)


## Big centred callout (night title, one-line bonus): punches in, hangs, fades up.
func big_text(text: String, y: float, color: Color, fs := 30) -> void:
	var l := label(text, Vector2(0, y), fs, color, 360, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("outline_size", 14)
	l.z_index = 5
	l.pivot_offset = Vector2(180, fs * 0.6)
	l.scale = Vector2(1.35, 1.35)
	l.modulate.a = 0.0
	add_child(l)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.1)
	tw.chain().tween_interval(0.45)
	tw.chain().tween_property(l, "position:y", y - 30.0, 0.3)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(l.queue_free)


## Paper bits over the whole counter.
func confetti() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(180, 250)
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 26
	p.lifetime = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.initial_velocity_min = 160.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0, 620)
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	g.colors = PackedColorArray([Color(1, 0.35, 0.75), Color(0.3, 0.92, 0.95), Color(1, 0.86, 0.3), Color(0.6, 1, 0.5)])
	p.color_initial_ramp = g
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func flash(color: Color) -> void:
	var r := ColorRect.new()
	r.position = Vector2(-400, -200)
	r.size = Vector2(1160, 1100)
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	var tw: Tween = r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.35)
	tw.tween_callback(r.queue_free)


func shake(amount: float) -> void:
	if shake_enabled:
		trauma = clampf(trauma + amount, 0.0, 1.0)


func hit_stop(duration: float) -> void:
	_hs_id += 1
	var my := _hs_id
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	if my == _hs_id:
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if cam == null or trauma <= 0.0:
		return
	var dt := delta / maxf(Engine.time_scale, 0.0001)
	trauma = maxf(trauma - 1.6 * dt, 0.0)
	var s := trauma * trauma
	_shake_t += dt * 30.0
	cam.offset = Vector2(3.0 * s * sin(_shake_t * 1.7), 2.0 * s * sin(_shake_t * 2.3))
	if trauma == 0.0:
		cam.offset = Vector2.ZERO
	world.shake(cam.offset)
