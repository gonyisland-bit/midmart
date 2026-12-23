extends Control
# Flat layer on top of the 3D picture: laser line, numbers, captions.
var main: Node3D
var font: Font
const INK := Color(0.05, 0.05, 0.12, 0.74)
var pops := []        # {text, pos, t, size, col}
var caption := ""; var cap_t := 0.0; var cap_col := Color.WHITE
var said := ""; var said_t := 0.0
var cover := 0.0      # black while the first frames load; fades once below 1
var flash := 0.0; var flash_col := Color.WHITE
func pop(text: String, pos: Vector2, size := 30, col := Color.WHITE) -> void:
	pops = pops.filter(func(p): return p.size > 50); pos.x = clampf(pos.x, 52.0, size_x() - 52.0)
	pops.append({"text": text, "pos": pos, "t": 0.0, "size": size, "col": col})
func size_x() -> float: return get_viewport().get_visible_rect().size.x
func talk(text: String) -> void: said = text; said_t = 1.9
func say(text: String, col := Color.WHITE, time := 2.2) -> void: caption = text; cap_t = time; cap_col = col
func _process(dt: float) -> void:
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 0.9)
	said_t -= dt
	if cover < 1.0: cover = maxf(0.0, cover - dt * 3.0)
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
	_pill("$%d" % int(main.shown), Vector2(s.x / 2, 44), 24, Color(1, 0.86, 0.36))
	var cap_y := 104.0
	if main.mode == "truck" and main.clock > 1.8:
		var left := maxf(0.0, main.TRUCK_TIME + 1.8 - main.clock); var w := s.x - 64.0
		draw_style_box(_bar(INK, 16), Rect2(32, 74, w, 54)); _side("한 줄 x%d" % main.combo, 48, 99, 16, Color(0.55, 1, 0.65) if main.combo >= 10 else Color.WHITE); _side("최고 x%d" % main.best, s.x - 48, 99, 16, Color(1, 0.86, 0.36), true)
		draw_style_box(_bar(Color(1, 1, 1, 0.16)), Rect2(48, 109, w - 32, 8)); draw_style_box(_bar(Color(1, 0.72, 0.35)), Rect2(48, 109, maxf(8, (w - 32) * left / main.TRUCK_TIME), 8)); cap_y = 160.0
	if main.mode == "chase" or main.mode == "final":
		var g: float = clampf(1.0 - (main.gap - 1.15) / 2.6, 0.0, 1.0); var w := s.x - 64.0; var left: int = maxi(0, ceili(main.LIMIT - main.clock)) if main.mode == "chase" else 0
		draw_style_box(_bar(INK, 16), Rect2(32, 74, w, 54))
		_side("도둑까지 %.1fm" % maxf(0.0, main.gap - 0.6), 48, 99, 16, Color.WHITE)
		if main.mode == "chase": _side("%d초" % left, s.x - 48, 99, 16, Color.WHITE if left > 8 else Color(1, 0.5, 0.45), true)
		draw_style_box(_bar(Color(1, 1, 1, 0.16)), Rect2(48, 109, w - 32, 8)); draw_style_box(_bar(Color(1, 0.38, 0.45).lerp(Color(0.35, 1, 0.55), g)), Rect2(48, 109, maxf(8, (w - 32) * g), 8))
		cap_y = 160.0
	if said_t > 0 and main.mode in ["counter", "bye"]:   # what the guest says, with a tail to the head
		var a := minf(1.0, said_t * 4.0); var hp: Vector2 = main.cam.unproject_position(main.gj.ghead.global_position + Vector3(0, 0.52 * main.guest.scale.y, 0)); var w := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 32.0
		var c := Vector2(clampf(hp.x, w / 2 + 12, s.x - w / 2 - 12), maxf(hp.y - 30.0, 156.0)); var paper := Color(1, 0.98, 0.93, a)
		draw_style_box(_bar(paper, 16), Rect2(c.x - w / 2, c.y - 19, w, 38)); draw_colored_polygon(PackedVector2Array([Vector2(clampf(hp.x, c.x - w / 2 + 20, c.x + w / 2 - 20) - 8, c.y + 18), Vector2(clampf(hp.x, c.x - w / 2 + 20, c.x + w / 2 - 20) + 8, c.y + 18), Vector2(clampf(hp.x, c.x - w / 2 + 20, c.x + w / 2 - 20), c.y + 29)]), paper)
		draw_string(font, c + Vector2(16 - w / 2, 6.5), said, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.14, 0.12, 0.22, a))
	if cap_t > 0: _pill(caption, Vector2(s.x / 2, cap_y), 23, cap_col, minf(1.0, cap_t * 3.0))
	if flash > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(flash_col, flash * 0.5))
	if cover > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.03, 0.06, cover))
	if main.show_fps: _txt("%d fps · %d" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)], Vector2(60, 24), 12, Color(1, 1, 1, 0.7), 3)
func _pill(t: String, at: Vector2, fs: int, col: Color, a := 1.0) -> void:   # text on a dark rounded plate: readable over any picture
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var h := fs + 18.0
	draw_style_box(_bar(Color(INK, INK.a * a), int(h / 2)), Rect2(at.x - w / 2 - 18, at.y - h / 2, w + 36, h)); draw_string(font, at + Vector2(-w / 2, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))
func _side(t: String, x: float, y: float, fs: int, col: Color, right := false) -> void:
	draw_string(font, Vector2(x - (font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if right else 0.0), y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
func _bar(c: Color, r := 4) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(r); return b
