extends Node2D
## Shopper wandering the aisle behind the counter (background life).

const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const DOOR := Vector2(127.0, 198.0)
const X_RANGE := Vector2(15.0, 356.0)
const Y_RANGE := Vector2(203.0, 231.0)
const SPEED := 30.0

signal reached_counter(walker: Node2D)

var look_id: int = 0
var frames: Array[Texture2D] = []
var sprite: Sprite2D
var target: Vector2
var state: String = "enter"   # enter, walk, browse, exit, to_counter
var state_time: float = 0.0
var anim_time: float = 0.0
var visits_left: int = 2
var browse_for: float = 3.0


func setup(id: int) -> void:
	look_id = id
	frames = [load("res://assets/gen/walker_%d_0.png" % id), load("res://assets/gen/walker_%d_1.png" % id)]


func _ready() -> void:
	z_index = -14
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_SHADER
	sprite = Sprite2D.new()
	sprite.texture = frames[0]
	sprite.offset = Vector2(0, -85)
	sprite.scale = Vector2(0.55, 0.55)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.material = mat
	add_child(sprite)
	position = DOOR
	modulate.a = 0.0
	visits_left = randi_range(1, 3)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.5)
	_pick_target()
	state = "walk"


func _process(delta: float) -> void:
	state_time += delta
	match state:
		"walk", "exit", "to_counter":
			var to := target - position
			if to.length() < 2.0:
				_arrived()
			else:
				position += to.normalized() * SPEED * (2.6 if state == "to_counter" else 1.0) * delta
				sprite.flip_h = to.x < 0.0
				anim_time += delta
				sprite.texture = frames[int(anim_time / 0.2) % 2]
				sprite.position.y = -absf(sin(anim_time * 15.7)) * 1.5
		"browse":
			sprite.texture = frames[0]
			sprite.position.y = 0.0
			if state_time > 0.0 and fmod(state_time, 1.6) < delta:
				sprite.flip_h = not sprite.flip_h
			if state_time > browse_for:
				visits_left -= 1
				if visits_left <= 0:
					_exit()
				else:
					_pick_target()
					state = "walk"
	var depth := inverse_lerp(Y_RANGE.x, Y_RANGE.y, position.y)
	scale = Vector2.ONE * lerpf(0.9, 1.0, depth)


func _pick_target() -> void:
	target = Vector2(randf_range(X_RANGE.x, X_RANGE.y), randf_range(Y_RANGE.x, Y_RANGE.y))
	state_time = 0.0


func _arrived() -> void:
	match state:
		"walk":
			state = "browse"
			state_time = 0.0
			browse_for = randf_range(2.0, 4.5)
		"exit", "to_counter":
			var was_counter := state == "to_counter"
			state = "gone"
			var tw := create_tween()
			tw.tween_property(self, "modulate:a", 0.0, 0.35)
			tw.tween_callback(func():
				if was_counter:
					reached_counter.emit(self)
				queue_free())


func _exit() -> void:
	state = "exit"
	target = DOOR
	state_time = 0.0


func is_available() -> bool:
	return state == "walk" or state == "browse"


## Head to the till; main spawns the counter customer when they get there.
func go_to_counter() -> void:
	state = "to_counter"
	target = Vector2(362.0, 229.0)
	state_time = 0.0
