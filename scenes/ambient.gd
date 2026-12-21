extends Node2D
## Background life drawn over the store art: rain in the windows,
## flickering neon signs and the dawn light creeping in near 06:00.

const RAIN_RECTS := [Rect2(-18, 0, 92, 172), Rect2(88, 62, 77, 130), Rect2(174, 40, 57, 132)]
const NEON_24H := Rect2(13, 64, 51, 26)
const NEON_RAMEN := Rect2(174, 75, 29, 31)
const WINDOW_GLOW := Rect2(-18, -13, 258, 209)

var progress: float = 0.0     # 0 = 03:00, 1 = 06:00
var drops: Array = []         # [rect_index, x, y, speed, len]
var time: float = 0.0
var neon_a: float = 0.0
var neon_b: float = 0.0
var flicker_timer: float = 2.0
var flicker_left: float = 0.0
var burst: float = 0.0


func _ready() -> void:
	z_index = -19
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	for i in range(46):
		drops.append(_new_drop(true))


func _new_drop(anywhere: bool) -> Array:
	var ri := randi() % RAIN_RECTS.size()
	var r: Rect2 = RAIN_RECTS[ri]
	var y := randf_range(r.position.y, r.end.y) if anywhere else r.position.y - randf_range(0.0, 20.0)
	return [ri, randf_range(r.position.x, r.end.x), y, randf_range(150.0, 230.0), randf_range(4.0, 8.0)]


func dawn_burst() -> void:
	var tw := create_tween()
	tw.tween_property(self, "burst", 1.0, 0.5)
	tw.tween_interval(0.6)
	tw.tween_property(self, "burst", 0.0, 1.2)


func _process(delta: float) -> void:
	time += delta
	for d in drops:
		d[2] += d[3] * delta
		d[1] -= d[3] * 0.18 * delta
		var r: Rect2 = RAIN_RECTS[d[0]]
		if d[2] > r.end.y or d[1] < r.position.x:
			var nd := _new_drop(false)
			for k in range(5):
				d[k] = nd[k]
	# neon: steady hum with the odd broken flicker
	flicker_timer -= delta
	if flicker_timer <= 0.0:
		flicker_left = randf_range(0.25, 0.6)
		flicker_timer = randf_range(2.5, 6.0)
	var on := 1.0
	if flicker_left > 0.0:
		flicker_left -= delta
		on = 0.0 if fmod(time * 23.0, 1.0) < 0.45 else 1.0
	neon_a = (0.20 + 0.05 * sin(time * 3.1)) * on
	neon_b = 0.16 + 0.04 * sin(time * 2.3 + 1.0)
	queue_redraw()


func _draw() -> void:
	# rain streaks (fade as the sky lightens)
	var rain_a := 0.20 * (1.0 - clampf((progress - 0.8) * 3.0, 0.0, 0.7))
	for d in drops:
		var r: Rect2 = RAIN_RECTS[d[0]]
		var p := Vector2(d[1], d[2])
		var q := p + Vector2(-0.18, 1.0) * float(d[4])
		if r.has_point(p) and r.has_point(q):
			draw_line(p, q, Color(0.55, 0.7, 0.95, rain_a), 1.0)
	# neon glow halos
	_draw_glow(NEON_24H, Color(1.0, 0.25, 0.6), neon_a)
	_draw_glow(NEON_RAMEN, Color(1.0, 0.6, 0.2), neon_b)
	# dawn: warm light through the windows from 05:00
	var dawn := clampf((progress - 0.66) / 0.34, 0.0, 1.0) * 0.16 + burst * 0.22
	if dawn > 0.001:
		var steps := 10
		for i in range(steps):
			var t := float(i) / float(steps)
			var band := Rect2(WINDOW_GLOW.position.x, WINDOW_GLOW.position.y + WINDOW_GLOW.size.y * t,
				WINDOW_GLOW.size.x, WINDOW_GLOW.size.y / float(steps) + 1.0)
			draw_rect(band, Color(1.0, 0.62, 0.35, dawn * (1.0 - t * 0.7)))


func _draw_glow(r: Rect2, c: Color, a: float) -> void:
	if a <= 0.001:
		return
	for i in range(3):
		var g := r.grow(float(i) * 3.0)
		draw_rect(g, Color(c.r, c.g, c.b, a / float(i + 2)))
