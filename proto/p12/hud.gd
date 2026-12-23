extends Control
# Flat layer on top of the 3D picture: laser line, numbers, captions.
var main: Node3D
var font: Font
var pops := []        # {text, pos, t, size, col}
var caption := ""; var cap_t := 0.0; var cap_col := Color.WHITE
var flash := 0.0; var flash_col := Color.WHITE
func pop(text: String, pos: Vector2, size := 30, col := Color.WHITE) -> void:
	pops = pops.filter(func(p): return p.size > 50 or p.t < 0.05)
	pops.append({"text": text, "pos": pos, "t": 0.0, "size": size, "col": col})
func say(text: String, col := Color.WHITE, time := 2.2) -> void: caption = text; cap_t = time; cap_col = col
func _process(dt: float) -> void:
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 0.9)
	cap_t -= dt; flash = maxf(0.0, flash - dt * 2.5); queue_redraw()
func _txt(s: String, at: Vector2, size: int, col: Color, outline := 6) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x; var p := at - Vector2(w / 2, -size * 0.35)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.03, 0.03, 0.08, col.a * 0.85)); draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
func _draw() -> void:
	var s := size
	if main.down and main.trail.size() > 0:
		var tip: Vector2 = main.tip
		var tr: PackedVector2Array = main.trail; var end := tr[tr.size() - 1]
		draw_colored_polygon(PackedVector2Array([tip, end + Vector2(-30, 4), end + Vector2(30, -4)]), Color(1, 0.10, 0.16, 0.16))
		for w in [[22.0, 0.10], [11.0, 0.22], [4.0, 0.9]]:
			if tr.size() > 1: draw_polyline(tr, Color(1, 0.12, 0.2, w[1]), w[0], true)
			draw_line(end + Vector2(-34, 4), end + Vector2(34, -4), Color(1, 0.12, 0.2, w[1]), w[0], true)
		draw_line(end + Vector2(-32, 4), end + Vector2(32, -4), Color(1, 0.85, 0.85), 1.6, true)
	for p in pops:
		var k: float = p.t / 0.9; var z := 1.0 + 0.5 * exp(-k * 12.0)
		_txt(p.text, p.pos - Vector2(0, 46 * (1.0 - pow(1.0 - k, 3))), int(p.size * z), Color(p.col, minf(1.0, (1.0 - k) * 3.0)))
	_txt("$%d" % int(main.shown), Vector2(s.x / 2, 44), 27, Color(1, 0.86, 0.36))
	if main.mode == "chase" or main.mode == "final":
		var g: float = clampf(1.0 - (main.gap - 1.15) / 2.6, 0.0, 1.0); var w := s.x - 96.0
		draw_style_box(_bar(Color(0, 0, 0, 0.45)), Rect2(48, 72, w, 14)); draw_style_box(_bar(Color(1, 0.25, 0.35).lerp(Color(0.35, 1, 0.55), g)), Rect2(48, 72, maxf(14, w * g), 14))
		_txt("도둑까지 %.1fm" % maxf(0.0, main.gap - 0.6), Vector2(s.x / 2, 104), 15, Color.WHITE, 5)
	if cap_t > 0:
		var a := minf(1.0, cap_t * 3.0); _txt(caption, Vector2(s.x / 2, 146), 28, Color(cap_col, a), 9)
	if flash > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(flash_col, flash * 0.5))
	if main.show_fps: _txt("%d fps · %d" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)], Vector2(60, 24), 12, Color(1, 1, 1, 0.7), 3)
func _bar(c: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(7); return b
