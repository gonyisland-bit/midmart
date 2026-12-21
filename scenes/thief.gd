extends Node2D
## Shoplifter: sneaks in, crouches at the shelf and grabs a snack.
## Tap him before he gets away. main.gd forwards taps via contains()/catch().

const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const FRAMES := [
	preload("res://assets/gen/thief_0.png"), preload("res://assets/gen/thief_1.png"),
	preload("res://assets/gen/thief_2.png"), preload("res://assets/gen/thief_3.png"),
]
const DOOR := Vector2(127.0, 200.0)
const SNEAK_SPEED := 42.0
const RUN_SPEED := 150.0
const SCALE := 0.55

signal escaped(thief: Node2D)
signal caught(thief: Node2D)

var state: String = "sneak"   # sneak, grab, flee, caught, gone
var spot: Vector2
var grab_time: float = 4.0
var t: float = 0.0
var anim: float = 0.0
var sprite: Sprite2D
var mark: Label


func setup(grab_seconds: float) -> void:
	grab_time = grab_seconds
	spot = Vector2(randf_range(326.0, 342.0), 236.0) if randf() < 0.7 else Vector2(randf_range(48.0, 70.0), 236.0)


func _ready() -> void:
	z_index = -13
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_SHADER
	sprite = Sprite2D.new()
	sprite.texture = FRAMES[0]
	sprite.offset = Vector2(0, -85)
	sprite.scale = Vector2(SCALE, SCALE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.material = mat
	add_child(sprite)
	mark = Label.new()
	mark.text = "?"
	mark.add_theme_font_size_override("font_size", 20)
	mark.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	mark.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.08))
	mark.add_theme_constant_override("outline_size", 4)
	mark.position = Vector2(-6, -128)
	add_child(mark)
	position = DOOR
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)


func _process(delta: float) -> void:
	if GameManager.is_paused:
		return
	t += delta
	match state:
		"sneak":
			_walk_to(spot, SNEAK_SPEED, delta, 0.28)
			if position.distance_to(spot) < 2.0:
				state = "grab"
				t = 0.0
				sprite.texture = FRAMES[2]
				sprite.position.y = 0.0
				mark.text = "!"
				mark.add_theme_color_override("font_color", Color(1.0, 0.3, 0.32))
		"grab":
			mark.modulate.a = 0.55 + 0.45 * sin(t * 18.0)
			mark.scale = Vector2.ONE * (1.0 + 0.15 * sin(t * 9.0))
			sprite.position.x = sin(t * 30.0) * 1.0
			if t >= grab_time:
				state = "flee"
				mark.text = ""
				escaped.emit(self)
		"flee", "caught":
			sprite.texture = FRAMES[3]
			var target := Vector2(DOOR.x, DOOR.y) if state == "flee" else Vector2(spot.x + (60.0 if spot.x > 180.0 else -60.0), spot.y)
			var to := target - position
			if to.length() < 4.0:
				state = "gone"
				var tw := create_tween()
				tw.tween_property(self, "modulate:a", 0.0, 0.3)
				tw.tween_callback(queue_free)
			else:
				position += to.normalized() * RUN_SPEED * delta
				sprite.flip_h = to.x < 0.0
				sprite.position.y = -absf(sin(t * 22.0)) * 3.0


func _walk_to(target: Vector2, speed: float, delta: float, frame_time: float) -> void:
	var to := target - position
	if to.length() < 2.0:
		position = target
		return
	position += to.normalized() * minf(speed * delta, to.length())
	sprite.flip_h = to.x < 0.0
	anim += delta
	sprite.texture = FRAMES[int(anim / frame_time) % 2]
	sprite.position.y = -absf(sin(anim * 11.0)) * 1.2


func can_catch() -> bool:
	return state == "sneak" or state == "grab"


## Generous tap box around the body (he is small and far away).
func contains(world_pos: Vector2) -> bool:
	var r := Rect2(global_position + Vector2(-30, -104), Vector2(60, 108))
	return can_catch() and r.has_point(world_pos)


func catch() -> void:
	state = "caught"
	mark.text = ""
	caught.emit(self)


## Never picked as the next counter customer (shares the walkers layer).
func is_available() -> bool:
	return false
