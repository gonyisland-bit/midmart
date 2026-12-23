extends Control
# Flat layer on top of the 3D picture: laser line, numbers, captions.
var main: Node3D
var font: Font
const INK := Color(0.05, 0.05, 0.12, 0.74)
var pops := []        # {text, pos, t, size, col}
var caption := ""; var cap_t := 0.0; var cap_col := Color.WHITE
var said := ""; var said_t := 0.0
var love := 0.0; var note := ""; var note_t := 0.0
var cover := 0.0      # black while the first frames load; fades once below 1
var flash := 0.0; var flash_col := Color.WHITE
func pop(text: String, pos: Vector2, size := 30, col := Color.WHITE) -> void:
	pops = pops.filter(func(p): return p.size > 50); pos.x = clampf(pos.x, 52.0, size_x() - 52.0)
	pops.append({"text": text, "pos": pos, "t": 0.0, "size": size, "col": col})
func size_x() -> float: return get_viewport().get_visible_rect().size.x
func talk(text: String) -> void: said = text; said_t = 1.9
func stick(text: String) -> void: note = text; note_t = 2.6   # a sticker for the book
func press(p: Vector2) -> bool:   # buttons; true when the tap was for one
	if main.book.open: main.book.press(p); return true
	if main.mode in ["counter", "bye", "close"] and Rect2(8, 14, 66, 60).has_point(p): main.book.toggle(); return true
	if main.mode == "close" and not main.prize.is_empty() and main.prize.t > 1.3:
		if _btn(1).has_point(p): Sound.play_ui_click(); main.next_night()
		elif _btn(0).has_point(p) and main.cash >= 600: Sound.play_ui_click(); main.again()
		return true
	return false
func _btn(i: int) -> Rect2: var w := minf((size.x - 56.0) / 2, 190.0); return Rect2(size.x / 2 + (-w - 6 if i == 0 else 6.0), size.y - 104, w, 56)
func say(text: String, col := Color.WHITE, time := 2.2) -> void: caption = text; cap_t = time; cap_col = col
func _process(dt: float) -> void:
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 0.9)
	said_t -= dt; love -= dt; note_t -= dt
	if cover < 1.0: cover = maxf(0.0, cover - dt * 3.0)
	cap_t -= dt; flash = maxf(0.0, flash - dt * 2.5); queue_redraw()
func _txt(s: String, at: Vector2, size: int, col: Color, outline := 6) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x; var p := at - Vector2(w / 2, -size * 0.35)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.03, 0.03, 0.08, col.a * 0.85)); draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
func _draw() -> void:
	var s := size
	if main.mode == "dance": _dance(s)
	if main.down and main.trail.size() > 0 and not main.mode in ["dance", "close"]:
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
	if main.mode in ["counter", "bye", "close"]: _book_button()
	if main.stop_at > 0 and main.night > 0:   # how far the night is
		var x := s.x - 24.0; for i in main.stops: draw_circle(Vector2(x - (main.stops - 1 - i) * 11.0, 53), 3.4, Color(1, 0.86, 0.36) if i < main.stop_at else Color(1, 1, 1, 0.28))
		_side("%d일째" % main.night, s.x - 20, 40, 14, Color.WHITE, true)
	if main.tip_left > 0 and main.mode == "counter": var bp: Vector2 = main.cam.unproject_position(main.BAG + Vector3(-0.03, 0.02, 0.08)); _pill("팁 $%d" % int(main.tip_left), Vector2(minf(bp.x, s.x - 56), bp.y + 26), 17, Color(1, 0.86, 0.36) if main.tip_left > 35 else Color(1, 0.5, 0.45))
	if main.mode == "close": _receipt(s)
	if main.mode == "dance": cap_y = s.y * (0.625 if main.dance.state == "play" else 0.17)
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
	if love > 0:   # a heart for the guest book
		var hp: Vector2 = main.cam.unproject_position(main.gj.ghead.global_position + Vector3(0.16, 0.3, 0)); var k := 1.6 - love; main.book.heart(self, hp + Vector2(sin(k * 6.0) * 6.0, -40.0 * k), 17.0 * minf(1.0, k * 6.0), Color(1, 0.32, 0.52, minf(1.0, love * 2.5)))
	if note_t > 0 and main.mode != "chase":
		var a := minf(1.0, note_t * 3.0) * minf(1.0, (2.6 - note_t) * 6.0); var w := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 40.0; draw_style_box(_bar(Color(1, 0.86, 0.36, a), 19), Rect2(s.x / 2 - w / 2, s.y * 0.60, w, 38)); draw_string(font, Vector2(s.x / 2 - w / 2 + 20, s.y * 0.60 + 25), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.17, 0.14, 0.25, a))
	if cap_t > 0: _pill(caption, Vector2(s.x / 2, cap_y), 23, cap_col, minf(1.0, cap_t * 3.0))
	if flash > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(flash_col, flash * 0.5))
	if cover > 0: draw_rect(Rect2(Vector2.ZERO, s), Color(0.145, 0.086, 0.302, cover))
	if main.mode in ["warm", "title"] and not main.bot: _title(s)
	if main.show_fps: _txt("%d fps · %d" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)], Vector2(60, 24), 12, Color(1, 1, 1, 0.7), 3)
func _pill(t: String, at: Vector2, fs: int, col: Color, a := 1.0) -> void:   # text on a dark rounded plate: readable over any picture
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var h := fs + 18.0
	draw_style_box(_bar(Color(INK, INK.a * a), int(h / 2)), Rect2(at.x - w / 2 - 18, at.y - h / 2, w + 36, h)); draw_string(font, at + Vector2(-w / 2, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))
func _side(t: String, x: float, y: float, fs: int, col: Color, right := false) -> void:
	draw_string(font, Vector2(x - (font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if right else 0.0), y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
func _bar(c: Color, r := 4) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(r); return b
func _book_button() -> void:
	draw_style_box(_bar(INK, 15), Rect2(16, 22, 46, 44)); var c := Vector2(39, 44)
	for x in [-1.0, 1.0]: draw_colored_polygon(PackedVector2Array([c + Vector2(x * 1.2, -8), c + Vector2(x * 13, -11), c + Vector2(x * 13, 8), c + Vector2(x * 1.2, 11)]), Color(1, 0.98, 0.93) if x < 0 else Color(1, 0.86, 0.36))
	if not main.book.fresh.is_empty(): draw_circle(Vector2(58, 27), 7, Color(0.93, 0.27, 0.48))
func _dance(s: Vector2) -> void:   # the light to follow, the line ahead of it, and a bead on every beat
	var d = main.dance; var sd: Dictionary = d.SONGS[d.song]; var w := s.x - 64.0
	if d.photo and d.state == "pose":   # the stage photo drops in
		var k := smoothstep(0.55, 0.95, d.clock); var pw := 212.0; var ph: float = pw * d.photo.get_height() / d.photo.get_width(); draw_set_transform(Vector2(s.x / 2, lerpf(s.y + 200, s.y * 0.755, k)), -0.06 * k)
		draw_style_box(_bar(Color(1, 1, 1), 5), Rect2(-pw / 2 - 10, -ph / 2 - 14, pw + 20, ph + 48)); draw_texture_rect(d.photo, Rect2(-pw / 2, -ph / 2 - 4, pw, ph), false); _side("미드나잇 무대", -44, ph / 2 + 22, 15, Color(0.17, 0.14, 0.25)); draw_set_transform(Vector2.ZERO, 0.0)
	if d.state != "play": return
	var pts := PackedVector2Array(); var cols := PackedColorArray(); var b0: float = d.beat - 0.35
	for i in 46:
		var b: float = b0 + i * 0.075; if b > d.ROUND + 0.1: break
		pts.append(d.spot(d.song, b)); var fade := clampf(1.0 - (b - d.beat) / 3.0, 0.0, 1.0) * (1.0 if b >= d.beat else 0.35); cols.append(Color(sd.a.lerp(sd.b, clampf((b - d.beat) / 3.0, 0, 1)), 0.85 * fade))
	for i in pts.size(): draw_circle(pts[i], 11.0, Color(0.03, 0.02, 0.10, cols[i].a * 0.40))
	for i in pts.size(): draw_circle(pts[i], 5.0, Color(cols[i].lerp(Color.WHITE, 0.25), cols[i].a))
	for i in range(d.beads.size() - 1, -1, -1):
		var e: Dictionary = d.beads[i]; var ahead: float = e.b - d.beat; if ahead > 3.0 or ahead < -0.5 or e.s == "ok": continue
		var p: Vector2 = d.spot(d.song, e.b); var a := clampf(1.3 - ahead / 2.6, 0.0, 1.0)
		if e.s == "miss": draw_circle(p, 12, Color(0.4, 0.4, 0.5, 0.5)); continue
		draw_circle(p, 17, Color(0.03, 0.02, 0.10, 0.6 * a)); draw_circle(p, 13, Color(1, 1, 1, a)); draw_circle(p, 8, Color(sd.b, a))
		if ahead > 0 and ahead < 1.2: draw_arc(p, 17 + 34 * ahead, 0, TAU, 40, Color(1, 1, 1, 0.75 * (1.0 - ahead / 1.2)), 3.0, true)
	var on: bool = main.down and main.aim.distance_to(d.guide) < 70.0; draw_circle(d.guide, 30 + 8 * d.pulse, Color(sd.a, 0.30 if on else 0.16)); draw_circle(d.guide, 15, Color(1, 1, 1, 0.95)); draw_arc(d.guide, 23 + 6 * d.pulse, 0, TAU, 40, Color(1, 1, 1, 0.9 if on else 0.5), 3.0, true)
	if not main.down and d.beat > 1.0: _txt("빛을 따라 그어요", Vector2(s.x / 2, s.y - 40), 17, Color.WHITE)
	draw_style_box(_bar(INK, 16), Rect2(32, 74, w, 54)); _side(sd.name, 48, 99, 17, Color(sd.a.lerp(Color.WHITE, 0.35))); _side("박자 x%d" % main.combo, s.x - 48, 99, 16, Color(0.55, 1, 0.65) if main.combo >= 8 else Color.WHITE, true)
	var n: int = d.set_list.size(); var gw := (w - 32 - 6.0 * (n - 1)) / n
	for i in n: var r := Rect2(48 + i * (gw + 6), 110, gw, 7); draw_style_box(_bar(Color(1, 1, 1, 0.16)), r); var f: float = 1.0 if i < d.turn else (clampf(d.beat / d.ROUND, 0.0, 1.0) if i == d.turn else 0.0); if f > 0.04: r.size.x *= f; draw_style_box(_bar(d.SONGS[d.set_list[i]].a), r)
func _receipt(s: Vector2) -> void:   # closing time: what the night brought, then the capsule machine
	var w := minf(s.x - 64.0, 360.0); var x := (s.x - w) / 2; var a := minf(1.0, main.clock * 4.0) if main.prize.is_empty() else 1.0; draw_style_box(_bar(Color(1, 0.98, 0.93, a), 20), Rect2(x, 78, w, 128)); var ink := Color(0.17, 0.14, 0.25, a); var soft := Color(ink, 0.6 * a)
	_side("%d일째 밤, 수고했어요!" % main.night, x + 20, 110, 19, ink); var rows := [["번 돈", "$%d" % int(main.cash - main.night_cash)], ["가장 긴 한 줄", "x%d" % main.line_best], ["도감", "%d / %d" % [main.book.found(), main.book.all()]]]
	for i in 3: _side(rows[i][0], x + 20, 138 + i * 23, 15, soft); _side(rows[i][1], x + w - 20, 138 + i * 23, 16, ink, true)
	if main.prize.is_empty():
		var c: Vector2 = main.cam.unproject_position(main.knob.global_position); var r := 62.0; var t: float = main.clock * 2.6; draw_arc(c, r, 0, TAU, 60, Color(0.03, 0.02, 0.10, 0.45), 13.0, true); draw_arc(c, r, -PI / 2, -PI / 2 + TAU * clampf(main.twist, 0, 1), 60, Color(1, 0.86, 0.36), 9.0, true)
		if main.twist < 0.05: for i in 7: draw_circle(c + Vector2(r, 0).rotated(t - i * 0.13), 9.0 - i, Color(1, 1, 1, 0.95 - i * 0.13))
		_pill("손잡이를 빙 돌려요", Vector2(s.x / 2, minf(c.y + 118, s.y - 60)), 20, Color.WHITE)
	elif main.prize.t > 1.1:
		var nm: String = main.book.label(main.prize.id); _pill(nm, Vector2(s.x / 2, _btn(0).position.y - 44), 22, Color(1, 0.86, 0.36) if main.prize.new else Color.WHITE)
		if main.prize.t > 1.3:
			var can: bool = main.cash >= 600; draw_style_box(_bar(Color(INK, 0.9), 20), _btn(0)); draw_style_box(_bar(Color(1, 0.36, 0.54), 20), _btn(1)); _mid("한 번 더 $600", _btn(0), 17, Color.WHITE if can else Color(1, 1, 1, 0.4)); _mid("다음 밤", _btn(1), 19, Color.WHITE)
var logo: Texture2D = load("res://art/logo.png")
func _title(s: Vector2) -> void:
	var w := minf(s.x - 40.0, 420.0); var lh := w * logo.get_height() / logo.get_width(); var top := s.y * 0.55; var a := 1.0 if main.mode == "warm" else 0.94
	draw_style_box(_bar(Color(0.29, 0.22, 0.60, a), 0), Rect2(0, top - 14, s.x, s.y - top + 14)); draw_rect(Rect2(0, top - 26, s.x, 14), Color(0.62, 0.58, 0.92))
	draw_texture_rect(logo, Rect2((s.x - w) / 2, top + 8 + sin(main.age * 1.6) * 3.0, w, lh), false)
	var y := minf(top + lh + 52, s.y - 56)
	if main.mode == "warm":
		var bw := minf(220.0, s.x * 0.56); var k := float(main.step_n) / maxf(1.0, main.steps.size()); draw_style_box(_bar(Color(1, 1, 1, 0.18), 5), Rect2(s.x / 2 - bw / 2, y, bw, 10)); draw_style_box(_bar(Color(1, 0.86, 0.36), 5), Rect2(s.x / 2 - bw / 2, y, maxf(10, bw * k), 10)); _txt("가게 문 여는 중", Vector2(s.x / 2, y - 14), 16, Color.WHITE)
	else: _txt("탭해서 출근하기", Vector2(s.x / 2, y + 6), 22, Color(1, 1, 1, 0.75 + 0.25 * sin(main.age * 4.0)))
func _mid(t: String, r: Rect2, fs: int, col: Color) -> void: _side(t, r.get_center().x - font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2, r.get_center().y + fs * 0.36, fs, col)
