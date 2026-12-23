extends Control
# The collection book: guests and their hearts, dances learned, capsule figures. Keeps itself in user://p12.cfg.
var main: Node3D; var font: Font; var atlas: Texture2D
var hearts := {}; var dances := {}; var figs := {}; var nights := 0; var tab := 0; var open := false; var t := 0.0; var fresh := {}; var photo: ImageTexture; var keep := true
const FIGS := ["can_a", "can_b", "tea", "juice", "chips_a", "chips_b", "chips_c", "noodle", "milk", "onigiri", "choco", "boy", "grandpa", "kid", "yuna", "kim", "sunja", "mina", "thief", "ghost"]
const FNAMES := {"can_a": "탄산이", "can_b": "톡톡이", "tea": "녹차군", "juice": "오렌지양", "chips_a": "바삭이", "chips_b": "파삭이", "chips_c": "와삭이", "noodle": "후루룩", "milk": "우유곽", "onigiri": "삼각이", "choco": "초코바", "thief": "밤도둑", "ghost": "4시 유령"}
const HABIT := {"boy": "언제나 한 곡 듣는 중", "grandpa": "바구니에서 천천히", "kid": "하나만 더요!", "yuna": "찰칵! 자리가 바뀜", "kim": "막차 시간, 팁은 후함", "sunja": "음악 틀면 물건도 춤춤", "mina": "반듯하게 두 줄"}
const TABS := ["손님", "춤", "피규어"]
const PAPER := Color(0.99, 0.96, 0.90); const TEXT := Color(0.17, 0.14, 0.25); const SOFT := Color(0.17, 0.14, 0.25, 0.55); const PINK := Color(0.93, 0.27, 0.48)
func _ready() -> void:
	hide(); atlas = load("res://art/figs.webp") if ResourceLoader.exists("res://art/figs.webp") else null
	keep = not main.bot and main.shot_dir == ""; var c := ConfigFile.new()
	if keep and c.load("user://p12.cfg") == OK: hearts = c.get_value("b", "hearts", {}); dances = c.get_value("b", "dances", {}); figs = c.get_value("b", "figs", {}); nights = c.get_value("b", "nights", 0)
	if keep and FileAccess.file_exists("user://stage.jpg"): photo = ImageTexture.create_from_image(Image.load_from_file("user://stage.jpg"))
func save() -> void:
	if not keep: return
	var c := ConfigFile.new(); c.set_value("b", "hearts", hearts); c.set_value("b", "dances", dances); c.set_value("b", "figs", figs); c.set_value("b", "nights", nights); c.save("user://p12.cfg")
func meet(id: String, good: bool) -> bool:   # true when a heart fills up
	var had: int = hearts.get(id, -1); var now := clampi(maxi(had, 0) + (1 if good else 0), 0, 3); hearts[id] = now
	if had < 0: fresh[id] = 1
	save(); return now > maxi(had, 0)
func learn(id: String) -> bool:
	if dances.has(id): dances[id] += 1; save(); return false
	dances[id] = 1; fresh[id] = 1; save(); return true
func win(id: String) -> bool:
	var n: int = figs.get(id, 0); figs[id] = n + 1
	if n == 0: fresh["f_" + id] = 1
	save(); return n == 0
func keep_photo(im: Image) -> void:
	photo = ImageTexture.create_from_image(im)
	if keep: im.save_jpg("user://stage.jpg", 0.85)
func draw_fig() -> String:   # a capsule: guests and special ones are rarer, missing ones a little likelier
	var bag := []
	for i in FIGS.size():
		for k in (5 if i < 11 else (3 if i < 18 else 2)) * (1 if figs.has(FIGS[i]) else 2): bag.append(FIGS[i])
	return bag.pick_random()
func label(id: String) -> String: return main.NAMES.get(id, FNAMES.get(id, id)) if not FNAMES.has(id) else FNAMES[id]
func found() -> int: return hearts.size() + dances.size() + figs.size()
func all() -> int: return main.cast.size() + main.dance.SONGS.size() + FIGS.size()
func toggle() -> void:
	open = not open; visible = open; t = 0; Sound.play_ui_click(); main.halt = open
	if not open: fresh.clear()
func _process(dt: float) -> void: if open: t += dt; queue_redraw()
func _box() -> Rect2: var w := minf(size.x - 28.0, 420.0); var h := minf(size.y - 90.0, 690.0); return Rect2((size.x - w) / 2, (size.y - h) / 2 + 6, w, h)
func press(p: Vector2) -> void:
	var b := _box()
	if not b.grow(8).has_point(p) or Rect2(b.end.x - 58, b.position.y, 58, 58).has_point(p): toggle(); return
	for i in 3: if Rect2(b.position.x + 16 + i * (b.size.x - 32) / 3, b.position.y + 62, (b.size.x - 32) / 3, 44).has_point(p): tab = i; t = 0; Sound.play_ui_click()
func _sb(c: Color, r := 14) -> StyleBoxFlat: var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(r); b.anti_aliasing = true; return b
func _t(s: String, x: float, y: float, fs: int, c: Color, mid := false) -> void: draw_string(font, Vector2(x - (font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2 if mid else 0.0), y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
func fig(ci: CanvasItem, id: String, r: Rect2, lit := true) -> void:
	var i := FIGS.find(id); if atlas and i >= 0: ci.draw_texture_rect_region(atlas, r, Rect2((i % 5) * 128, floori(i / 5.0) * 128, 128, 128), Color.WHITE if lit else Color(0.10, 0.07, 0.20, 0.22))
func heart(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 24: var a := i * TAU / 24.0; p.append(c + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 16.0)
	ci.draw_colored_polygon(p, col)
func _new(at: Vector2) -> void: draw_circle(at, 11, PINK); _t("N", at.x, at.y + 5, 13, Color.WHITE, true)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.08, 0.72)); var b := _box(); var x := b.position.x; var y := b.position.y; var w := b.size.x
	var sh := _sb(PAPER, 26); sh.shadow_color = Color(0, 0, 0, 0.4); sh.shadow_size = 18; draw_style_box(sh, b)
	_t("미드나잇 도감", x + 22, y + 40, 22, TEXT); _t("%d / %d" % [found(), all()], x + w - 116, y + 39, 16, SOFT)
	var cx := Vector2(b.end.x - 32, y + 32); draw_circle(cx, 15, Color(TEXT, 0.09)); draw_line(cx + Vector2(-5, -5), cx + Vector2(5, 5), TEXT, 2.5, true); draw_line(cx + Vector2(5, -5), cx + Vector2(-5, 5), TEXT, 2.5, true)
	var tw := (w - 32) / 3; draw_style_box(_sb(Color(TEXT, 0.08), 20), Rect2(x + 16, y + 64, w - 32, 40)); draw_style_box(_sb(TEXT, 18), Rect2(x + 18 + tab * tw, y + 66, tw - 4, 36))
	var counts := [hearts.size(), dances.size(), figs.size()]
	for i in 3: _t("%s %d" % [TABS[i], counts[i]], x + 16 + (i + 0.5) * tw, y + 90, 16, Color.WHITE if tab == i else TEXT, true)
	var top := y + 118; var h := b.end.y - top - 16
	if tab == 0:
		var ids: Array = main.cast.keys(); var rh := h / ids.size()
		for i in ids.size():
			var id: String = ids[i]; var r := Rect2(x + 16, top + i * rh, w - 32, rh - 7); var ok := hearts.has(id); draw_style_box(_sb(Color(1, 1, 1, 0.85) if ok else Color(TEXT, 0.05), 16), r); var q := r.size.y - 4; fig(self, id, Rect2(r.position + Vector2(8, 2), Vector2(q, q)), ok)
			_t(main.NAMES[id] if ok else "아직 못 만난 손님", r.position.x + q + 20, r.position.y + r.size.y * 0.44, 17, TEXT if ok else SOFT); _t(HABIT[id] if ok else "밤이 깊으면 올지도", r.position.x + q + 20, r.position.y + r.size.y * 0.77, 13, SOFT)
			if ok: for k in 3: heart(self, Vector2(r.end.x - 66 + k * 22, r.get_center().y - 8), 9.0, PINK if k < hearts[id] else Color(TEXT, 0.13))
			if fresh.has(id): _new(r.position + Vector2(12, 10))
	elif tab == 1:
		var ids: Array = main.dance.SONGS.keys(); var cw := (w - 42) / 2; var ph := h * 0.30 if photo else 0.0; var rh := (h - ph) / 3
		for i in ids.size():
			var id: String = ids[i]; var sd: Dictionary = main.dance.SONGS[id]; var r := Rect2(x + 16 + (i % 2) * (cw + 10), top + floori(i / 2.0) * rh, cw, rh - 10); var ok := dances.has(id); draw_style_box(_sb(TEXT if ok else Color(TEXT, 0.06), 18), r); var c := Vector2(r.get_center().x, r.position.y + r.size.y * 0.36); var pts := PackedVector2Array()
			for k in 81: pts.append(c + main.dance.path(id, k * 0.1) * Vector2(cw * 0.26, r.size.y * 0.20))
			draw_polyline(pts, sd.a if ok else Color(TEXT, 0.16), 4.0, true)
			if ok: draw_circle(c + main.dance.path(id, t * sd.bpm / 60.0) * Vector2(cw * 0.26, r.size.y * 0.20), 7, Color.WHITE)
			_t(sd.name if ok else "???", r.get_center().x, r.end.y - 30, 17, Color.WHITE if ok else SOFT, true); _t(sd.kind, r.get_center().x, r.end.y - 11, 12, Color(1, 1, 1, 0.6) if ok else SOFT, true)
			if fresh.has(id): _new(r.position + Vector2(10, 10))
		if photo:
			var pw := ph * 0.86; var pr := Rect2(x + w / 2 - pw / 2, top + rh * 3 + 2, pw, ph - 4); draw_style_box(_sb(Color.WHITE, 4), pr); var iw := pw - 14; draw_texture_rect(photo, Rect2(pr.position + Vector2(7, 7), Vector2(iw, minf(iw * photo.get_height() / photo.get_width(), pr.size.y - 28))), false); _t("지난 무대", pr.get_center().x, pr.end.y - 7, 12, SOFT, true)
	else:
		var cw := (w - 32) / 4; var rh := h / 5
		for i in FIGS.size():
			var id: String = FIGS[i]; var r := Rect2(x + 16 + (i % 4) * cw + 3, top + floori(i / 4.0) * rh, cw - 6, rh - 7); var ok := figs.has(id); draw_style_box(_sb(Color(1, 1, 1, 0.85) if ok else Color(TEXT, 0.05), 14), r); var q := minf(cw - 14, r.size.y - 24); fig(self, id, Rect2(r.get_center().x - q / 2, r.position.y + 3, q, q), ok)
			_t(label(id) if ok else "?", r.get_center().x, r.end.y - 8, 12, TEXT if ok else SOFT, true)
			if ok and figs[id] > 1: _t("x%d" % figs[id], r.end.x - 22, r.position.y + 16, 11, SOFT)
			if fresh.has("f_" + id): _new(r.position + Vector2(9, 9))
