extends Node2D
## Barcode label drawn on top of a product. Each item gets its own size, angle and bar pattern.

var sticker_size: Vector2 = Vector2(20, 12)
var pattern_seed: int = 0
var show_back: bool = false   # item is upside down: barcode not visible
var ready_glow: bool = false  # item is inside the scan zone

var _bars: Array[Vector2] = []  # x offset, width (0..1 space)


func setup(size_px: Vector2, seed_value: int) -> void:
	sticker_size = size_px
	pattern_seed = seed_value
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_bars.clear()
	var x := 0.08
	while x < 0.92:
		var w := rng.randf_range(0.025, 0.07)
		if rng.randf() < 0.62:
			_bars.append(Vector2(x, w))
		x += w + rng.randf_range(0.02, 0.05)
	queue_redraw()


func set_ready_glow(on: bool) -> void:
	if on != ready_glow:
		ready_glow = on
		queue_redraw()


func set_back(on: bool) -> void:
	show_back = on
	queue_redraw()


func _draw() -> void:
	var r := Rect2(-sticker_size * 0.5, sticker_size)
	if ready_glow and not show_back:
		draw_rect(r.grow(2.5), Color(1.0, 0.25, 0.35, 0.85), false, 1.5)
	if show_back:
		draw_rect(r, Color(0.55, 0.58, 0.66, 1.0))
		draw_rect(r, Color(0.12, 0.12, 0.18, 1.0), false, 1.0)
		var f := ThemeDB.fallback_font
		var fs := int(maxf(sticker_size.y - 2.0, 7.0))
		draw_string(f, Vector2(-fs * 0.3, fs * 0.38), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95))
		return
	draw_rect(r, Color(0.98, 0.98, 0.96, 1.0))
	var bar_h := sticker_size.y * 0.72
	for b in _bars:
		var bx := r.position.x + b.x * sticker_size.x
		draw_rect(Rect2(bx, r.position.y + 1.0, maxf(b.y * sticker_size.x, 1.0), bar_h), Color(0.08, 0.08, 0.12, 1.0))
	draw_rect(r, Color(0.10, 0.10, 0.15, 1.0), false, 1.0)
