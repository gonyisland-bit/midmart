extends Node2D
## Customer standing on the far side of the belt. Their lower body hides behind the BeltFront overlay.
## Their arm reaches over the belt to put items down, toss them, or take one back.

const HAND_OPEN: Texture2D = preload("res://assets/gen/cust_hand_open.png")
const HAND_GRAB: Texture2D = preload("res://assets/gen/cust_hand_grab.png")
const HAND_SCALE := 0.7
const RAIL_Y := 318.0   # the hand rises from behind the belt's back rail and sinks back there
const GRIP_Y := 0.72   # grip point, as a fraction of the hand height from the wrist
const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")

const HOME := Vector2(204.0, 252.0)
const OFFSTAGE_X := 460.0
const BODY_SCALE := 0.9
const SHOULDER := Vector2(55.0, 50.0)  # local to body center

var look_id: int = 0
var skin: Color = Color(0.95, 0.8, 0.68)
var sleeve: Color = Color(0.3, 0.5, 0.8)
var basket_left: int = 0
var items_on_belt: int = 0
var had_miss: bool = false
var is_leaving: bool = false
var is_busy: bool = false   # arm currently in use

var body: Sprite2D
var arm: Node2D
var hand: Sprite2D
var arm_target: Vector2 = Vector2.ZERO   # world
var arm_t: float = 0.0
var bob_time: float = 0.0
var _textures: Dictionary = {}


func setup(id: int, skin_color: Color, top_color: Color, basket: int) -> void:
	look_id = id
	skin = skin_color
	sleeve = top_color
	basket_left = basket
	for mood in ["normal", "happy", "angry"]:
		_textures[mood] = load("res://assets/gen/customer_%d_%s.png" % [id, mood])


func _ready() -> void:
	z_index = -12
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_SHADER
	body = Sprite2D.new()
	body.texture = _textures.get("normal")
	body.scale = Vector2(BODY_SCALE, BODY_SCALE)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	body.material = mat
	add_child(body)

	arm = Node2D.new()
	arm.z_as_relative = false
	arm.z_index = 42
	arm.visible = false
	add_child(arm)
	hand = Sprite2D.new()
	hand.texture = HAND_OPEN
	hand.modulate = skin
	hand.scale = Vector2(HAND_SCALE, HAND_SCALE)
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hand.material = mat
	arm.add_child(hand)

	position = Vector2(OFFSTAGE_X, HOME.y)


func _process(delta: float) -> void:
	bob_time += delta
	body.position.y = round(sin(bob_time * 2.2) * 1.5)
	if arm.visible:
		_update_arm()


## 04:44 ghost: see-through, bluish and floating.
func make_ghost() -> void:
	modulate = Color(0.72, 0.9, 1.0, 0.7)
	var tw := body.create_tween().set_loops()
	tw.tween_property(body, "position:x", 3.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(body, "position:x", -3.0, 0.9).set_trans(Tween.TRANS_SINE)


func set_mood(mood: String) -> void:
	if _textures.has(mood):
		body.texture = _textures[mood]


func arrive(on_done: Callable) -> void:
	position = Vector2(OFFSTAGE_X, HOME.y)
	var tw := create_tween()
	tw.tween_property(self, "position:x", HOME.x, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(on_done)


func leave(happy: bool) -> void:
	is_leaving = true
	set_mood("happy" if happy else "angry")
	retract_arm()
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(self, "position", position + Vector2(26.0, 10.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)


func flash_angry() -> void:
	set_mood("angry")
	var tw := create_tween()
	tw.tween_property(body, "position:x", 4.0, 0.04)
	tw.tween_property(body, "position:x", -4.0, 0.06)
	tw.tween_property(body, "position:x", 0.0, 0.04)
	tw.tween_interval(0.6)
	tw.tween_callback(func():
		if not is_leaving:
			set_mood("normal"))


# ---------- arm ----------
func get_shoulder_world() -> Vector2:
	return global_position + SHOULDER


## The hand starts just behind the back rail, above where it is going, and travels down to the target.
func get_hand_start() -> Vector2:
	return Vector2(arm_target.x + 6.0, minf(RAIL_Y, arm_target.y - 6.0))


func get_hand_world() -> Vector2:
	return get_hand_start().lerp(arm_target, arm_t)


## Reach to a world point. on_reached runs at full extension, then the arm pulls back.
func reach(target: Vector2, out_time: float, hold: float, back_time: float, on_reached: Callable, grab_pose: bool = false) -> void:
	is_busy = true
	arm_target = target
	arm_t = 0.0
	hand.texture = HAND_OPEN
	arm.visible = true
	hand.scale = Vector2(HAND_SCALE, HAND_SCALE)
	var tw := create_tween()
	tw.tween_property(self, "arm_t", 1.0, out_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if grab_pose:
			hand.texture = HAND_GRAB
		on_reached.call())
	# a small press: the hand sets the item down ("tuk") before pulling back
	var press := minf(hold, 0.12)
	tw.tween_property(hand, "scale", Vector2(HAND_SCALE * 1.06, HAND_SCALE * 0.92), press * 0.4)
	tw.tween_property(hand, "scale", Vector2(HAND_SCALE, HAND_SCALE), press * 0.6)
	tw.tween_interval(maxf(hold - press, 0.0))
	tw.tween_property(self, "arm_t", 0.0, back_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		arm.visible = false
		is_busy = false)


func retract_arm() -> void:
	if not arm.visible:
		return
	var tw := create_tween()
	tw.tween_property(self, "arm_t", 0.0, 0.15)
	tw.tween_callback(func():
		arm.visible = false
		is_busy = false)


func hand_contains(world_pos: Vector2) -> bool:
	return arm.visible and arm_t > 0.35 and world_pos.distance_to(get_hand_world()) < 22.0


## Only the hand is drawn: it reaches down from the customer, the wrist end fading out.
func _update_arm() -> void:
	var hw := get_hand_world() - global_position
	var to := hw - (get_hand_start() - global_position)
	hand.offset = Vector2(0, -hand.texture.get_height() * (GRIP_Y - 0.5))
	hand.position = hw
	# lean the hand along the reach, but keep the fingers pointing down
	hand.rotation = clampf(atan2(-to.x, maxf(to.y, 1.0)), -0.6, 0.6)
	# fades only right at the rail, so it reads as sinking back behind the belt
	hand.modulate = Color(skin.r, skin.g, skin.b, smoothstep(0.0, 0.3, arm_t))
