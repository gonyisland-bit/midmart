extends Node2D
## First customer ever: a dotted line with a moving light shows the one-stroke idea.

var spill: Node2D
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
	var todo: Array = spill.items.filter(func(p): return not p.bad and not p.done)
	if todo.size() < 2 or not spill.settled():
		return
	todo.sort_custom(func(a, b): return a.position.x < b.position.x)
	var length := 0.0
	for i in range(1, todo.size()):
		length += todo[i].position.distance_to(todo[i - 1].position)
	var head := fmod(_t * 0.55, 1.3) * length
	var gone := 0.0
	for i in range(1, todo.size()):
		var a: Vector2 = todo[i - 1].position
		var b: Vector2 = todo[i].position
		var d := a.distance_to(b)
		draw_dashed_line(a, b, Color(1, 1, 1, 0.55), 3.0, 9.0)
		if head >= gone and head < gone + d:
			draw_circle(a.lerp(b, (head - gone) / d), 13.0, Color(1, 0.25, 0.4, 0.45))
			draw_circle(a.lerp(b, (head - gone) / d), 6.0, Color(1, 1, 1))
		gone += d
