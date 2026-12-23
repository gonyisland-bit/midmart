extends SceneTree
# Real touch events, no bot: godot --headless --path . --script hand_test.gd
var main; var f := 0
func _initialize() -> void: main = load("res://main.tscn").instantiate(); root.add_child(main)
func _touch(p: Vector2, on: bool) -> void: var e := InputEventScreenTouch.new(); e.position = p; e.pressed = on; main._unhandled_input(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 90: _touch(Vector2(20, 430), true)
	if f > 90 and f < 150: var e := InputEventScreenDrag.new(); var k := (f - 90) / 60.0; e.position = Vector2(195 + 180 * sin(k * 25.0), 430 + 170 * k); main._unhandled_input(e)
	if f == 150: _touch(Vector2(0, 0), false); print("HAND cash after one line: ", main.cash, " left ", main.items.size())
	if f == 151: main._chase(); print("HAND chase")
	if f > 160 and main.mode == "counter": print("HAND missed after ", snappedf(main.age, 0.1), "s, round ", main.round_no); quit()
	return f > 3000
