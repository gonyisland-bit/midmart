extends Node2D
## A barcode label: white with black bars, green once scanned.

const INK := Color(0.08, 0.07, 0.12)

var _size: Vector2
var _bars: Array[Vector2] = []   # x, width in px
var _scanned: bool = false


func setup(size_px: Vector2, seed_value: int) -> void:
	_size = size_px
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := 3.0
	while x < _size.x - 4.0:
		var w := float(rng.randi_range(1, 3))
		_bars.append(Vector2(x, w))
		x += w + rng.randi_range(1, 2)
	queue_redraw()


func set_scanned() -> void:
	_scanned = true
	queue_redraw()


func _draw() -> void:
	var r := Rect2(-_size * 0.5, _size)
	draw_rect(r.grow(2.0), INK)
	draw_rect(r, Color(0.49, 1.0, 0.69) if _scanned else Color(1, 1, 0.98))
	for b in _bars:
		draw_rect(Rect2(r.position + Vector2(b.x, 2), Vector2(b.y, _size.y - 4)), INK)
