extends Node2D
## A product the customer holds up in front of the counter (hand-scanner prototype).
## It turns in the customer's hand: the barcode slides round the item and is only readable
## while it faces you. Origin = item centre. The customer's hand grips the top.

const BarcodeSticker := preload("res://scenes/barcode_sticker.gd")
const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const HEIGHT := 112.0
const BAR_SIZE := Vector2(30, 17)

## motion: spin (cans, bottles), flip (turns over in jumps), tilt (wobbles, mostly facing), crumple (soft bag)
const MOTION := {
	"milk": "spin", "coffee_can": "spin", "water": "spin", "hot_coffee": "tilt",
	"onigiri": "flip", "choco": "flip", "sandwich": "flip",
	"bento": "tilt", "ramen": "tilt", "chips": "crumple",
}

var kind: Dictionary
var motion: String = "spin"
var speed_mul: float = 1.0
var tremor: float = 0.0
var theta: float = 0.0          # turn around the vertical axis, 0 = barcode facing you
var spin: float = 2.0
var t: float = 0.0
var scanned: bool = false
var size: Vector2
var sprite: Sprite2D
var barcode: Node2D
var hand: Sprite2D
var _bar_v: float = 0.0
var _flip_hold: float = 0.0
var _flip_target: float = 0.0
var _tremor_off: Vector2


func setup(k: Dictionary, spd: float, trem: float, skin: Color) -> void:
	kind = k
	motion = MOTION.get(k["id"], "spin")
	speed_mul = spd
	tremor = trem
	theta = randf_range(PI * 0.6, PI * 1.4)   # start with the barcode round the back
	match motion:
		"spin":
			spin = randf_range(1.7, 2.6) * (1 if randf() < 0.5 else -1)
		"crumple":
			spin = randf_range(1.2, 1.7) * (1 if randf() < 0.5 else -1)
		"flip":
			_flip_target = theta
			_flip_hold = 0.4
		"tilt":
			theta = randf_range(-1.6, 1.6)
	var tex: Texture2D = load(k["tex"])
	var sc := HEIGHT / tex.get_height()
	size = tex.get_size() * sc
	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.scale = Vector2(sc, sc)
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_SHADER
	sprite.material = mat
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(sprite)
	barcode = BarcodeSticker.new()
	barcode.setup(BAR_SIZE, randi())
	_bar_v = randf_range(-0.05, 0.28) * size.y
	add_child(barcode)
	hand = Sprite2D.new()
	hand.texture = load("res://assets/gen/cust_hand_grab.png")
	hand.material = mat
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hand.scale = Vector2(0.62, 0.62)
	hand.position = Vector2(4, -size.y * 0.5 - 14)
	hand.modulate = skin
	add_child(hand)
	_apply()


func _process(delta: float) -> void:
	if scanned:
		return
	t += delta
	var d := delta * speed_mul
	match motion:
		"spin", "crumple":
			theta += spin * d
		"flip":
			_flip_hold -= d
			if _flip_hold <= 0.0:
				_flip_target += PI * (1 if randf() < 0.7 else 2) * 0.5 + randf_range(-0.3, 0.3)
				_flip_hold = randf_range(0.55, 0.95)
			theta = lerp_angle(theta, _flip_target, 1.0 - exp(-11.0 * d))
		"tilt":
			theta = sin(t * 1.3 * speed_mul) * 1.75
			rotation = sin(t * 2.1 * speed_mul + 1.0) * 0.32
	if tremor > 0.0:
		_tremor_off = _tremor_off.lerp(Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremor, 0.35)
	sprite.position = _tremor_off + Vector2(0, sin(t * 2.4) * 2.0)
	hand.position = Vector2(4, -size.y * 0.5 - 14) + sprite.position
	_apply()


## 1 = barcode faces you squarely, 0 = side-on, < 0 = round the back
func facing() -> float:
	return cos(theta)


func _apply() -> void:
	var f := facing()
	var s := sin(theta)
	# the box itself narrows a little as it turns so the spin reads
	var base: float = sprite.scale.y
	sprite.scale.x = base * (0.8 + 0.2 * absf(cos(theta * 2.0)))
	barcode.visible = f > 0.05
	barcode.position = sprite.position + Vector2(s * size.x * 0.4, _bar_v)
	barcode.scale = Vector2(maxf(f, 0.05), 1.0)
	if motion == "crumple":
		barcode.position.y += sin(t * 9.0) * 3.0


## Barcode centre in world space.
func barcode_center() -> Vector2:
	return barcode.global_position


func barcode_half() -> Vector2:
	return Vector2(BAR_SIZE.x * 0.5 * maxf(facing(), 0.0), BAR_SIZE.y * 0.5)
