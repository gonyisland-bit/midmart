extends Node2D
## Juice helpers: floating text, sparks, camera trauma shake, hit-stop.

var cam: Camera2D
var shake_enabled: bool = true
var trauma: float = 0.0
var _shake_t: float = 0.0
var _hs_id: int = 0


func label(text: String, pos: Vector2, fs: int, color: Color, w := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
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


func spark(pos: Vector2, color := Color(0.7, 1, 0.75)) -> void:
	for i in 10:
		var r := ColorRect.new()
		r.size = Vector2(3, 3)
		r.color = color
		r.position = pos
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		var a := TAU * i / 10.0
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
	l.add_theme_constant_override("outline_size", 8)
	l.z_index = 5
	l.pivot_offset = Vector2(180, fs * 0.6)
	l.scale = Vector2(2.2, 2.2)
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
	cam.offset = Vector2(7.0 * s * sin(_shake_t * 1.7), 5.0 * s * sin(_shake_t * 2.3))
	cam.rotation = 0.02 * s * sin(_shake_t * 1.1)
	if trauma == 0.0:
		cam.offset = Vector2.ZERO
		cam.rotation = 0.0
