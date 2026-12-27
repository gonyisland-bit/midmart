extends Node2D
## First customer ever: a dotted line with a moving light shows the one-stroke idea.

var spill: Node2D
var laser: Node2D
var on: bool = false
var _t: float = 0.0


func _ready() -> void:
	z_index = 2


func _process(delta: float) -> void:
	visible = on
	if on:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var todo: Array = spill.items.filter(func(p): return not p.bad)
	if todo.is_empty() or not spill.settled():
		return
	todo.sort_custom(func(a, b): return a.position.x < b.position.x)
	var points := PackedVector2Array()
	if laser.live() and laser.chain > 0:
		points.append(laser.at)
		if laser.at.distance_to(todo.back().position) < laser.at.distance_to(todo.front().position):
			todo.reverse()
	for p in todo:
		points.append(p.position)
		draw_arc(p.position, 25.0 + 1.5 * sin(5.0 * _t), 0, TAU, 32, Color(1, 0.92, 0.45, 0.88), 2.0, true)
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i].distance_to(points[i - 1])
	var head := fmod(_t * 0.55, 1.3) * length
	var gone := 0.0
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var d := a.distance_to(b)
		if d < 1.0:
			gone += d
			continue
		if d > 46.0:
			var inset := (b - a).normalized() * 23.0
			draw_dashed_line(a + inset, b - inset, Color(1, 1, 1, 0.9), 3.0, 7.0)
		if head >= gone and head < gone + d:
			draw_circle(a.lerp(b, (head - gone) / d), 13.0, Color(1, 0.25, 0.4, 0.45))
			draw_circle(a.lerp(b, (head - gone) / d), 6.0, Color(1, 1, 1))
		gone += d
