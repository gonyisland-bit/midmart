extends Node2D
## A product lying on the counter (P0 "one customer at a time" prototype).
## Origin = bottom centre. It has 3 faces (front / side / back); the barcode is printed on one.
## Tap turns it to the next face; drag it over the scanner glass with the barcode showing to scan.

const BarcodeSticker := preload("res://scenes/barcode_sticker.gd")
const PIXEL_SHADER: Shader = preload("res://assets/shaders/pixel_smooth.gdshader")
const SCALE := 0.55

const KINDS := [
	{"id": "milk", "name": "바나나우유", "price": 1.80, "tex": "res://assets/item_milk.png"},
	{"id": "onigiri", "name": "삼각김밥", "price": 1.50, "tex": "res://assets/item_onigiri.png"},
	{"id": "chips", "name": "감자칩", "price": 2.20, "tex": "res://assets/item_chips.png"},
	{"id": "ramen", "name": "컵라면", "price": 1.70, "tex": "res://assets/item_ramen.png"},
	{"id": "coffee_can", "name": "캔커피", "price": 1.40, "tex": "res://assets/gen/goods_coffee_can.png"},
	{"id": "sandwich", "name": "샌드위치", "price": 3.20, "tex": "res://assets/gen/goods_sandwich.png"},
	{"id": "bento", "name": "도시락", "price": 4.90, "tex": "res://assets/gen/goods_bento.png"},
	{"id": "choco", "name": "초코바", "price": 1.20, "tex": "res://assets/gen/goods_choco.png"},
	{"id": "water", "name": "생수", "price": 0.90, "tex": "res://assets/gen/goods_water.png"},
	{"id": "hot_coffee", "name": "핫커피", "price": 2.50, "tex": "res://assets/gen/goods_hot_coffee.png"},
]

var kind: Dictionary
var face: int = 0
var barcode_face: int = 0
var scanned: bool = false
var held: bool = false
var settled: bool = false   # landed on the counter, can be touched
var size: Vector2

var sprite: Sprite2D
var barcode: Node2D
var turn_icon: Label
var _bar_offset: Vector2
var _turning: bool = false
var _bob: float = 0.0
var heat: bool = false        # "데워 주세요" request
var is_ghost: bool = false    # 4:44 customer's goods fade in and out
var ghost_t: float = 0.0
var heat_badge: Label
var edge: Node2D              # barcode edge peeking out on the side it is on


func setup(k: Dictionary, hidden: bool) -> void:
	kind = k
	barcode_face = (1 if randf() < 0.45 else 2) if hidden else 0
	face = 0


func _ready() -> void:
	var tex: Texture2D = load(kind["tex"])
	size = tex.get_size() * SCALE
	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.position = Vector2(0, -size.y * 0.5)
	sprite.scale = Vector2(SCALE, SCALE)
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_SHADER
	sprite.material = mat
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(sprite)
	barcode = BarcodeSticker.new()
	barcode.setup(Vector2(24, 14), randi())
	_bar_offset = Vector2(randf_range(-0.18, 0.18) * size.x, -size.y * randf_range(0.3, 0.55))
	barcode.position = _bar_offset
	add_child(barcode)
	turn_icon = Label.new()
	turn_icon.text = "↻"
	turn_icon.add_theme_font_size_override("font_size", 16)
	turn_icon.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6))
	turn_icon.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.05))
	turn_icon.add_theme_constant_override("outline_size", 4)
	turn_icon.position = Vector2(size.x * 0.5 - 8, -size.y - 6)
	turn_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(turn_icon)
	edge = Node2D.new()
	edge.draw.connect(_draw_edge)
	add_child(edge)
	heat_badge = Label.new()
	heat_badge.text = "데우기"
	heat_badge.add_theme_font_size_override("font_size", 11)
	heat_badge.add_theme_color_override("font_color", Color(1, 0.62, 0.3))
	heat_badge.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.02))
	heat_badge.add_theme_constant_override("outline_size", 4)
	heat_badge.position = Vector2(-20, -size.y - 18)
	heat_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_badge.visible = heat
	add_child(heat_badge)
	_apply_face()


func _draw() -> void:
	if not scanned:
		var w := size.x * 0.55
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, w, Color(0.15, 0.08, 0.03, 0.28 if not held else 0.14))
		draw_set_transform(Vector2.ZERO)


func _process(delta: float) -> void:
	if turn_icon.visible:
		_bob += delta * 6.0
		turn_icon.position.y = -size.y * 0.55 + sin(_bob) * 2.0
	if is_ghost and not scanned:
		ghost_t += delta
		modulate.a = clampf(0.5 + sin(ghost_t * 3.4) * 1.3, 0.06, 1.0)


func ghost_solid() -> bool:
	return not is_ghost or modulate.a > 0.5


## +1 = the barcode is on the right-hand face (tap the right side), -1 = left, 0 = showing.
func barcode_side() -> int:
	if barcode_visible():
		return 0
	return 1 if barcode_face == (face + 1) % 3 else -1


func _draw_edge() -> void:
	var side := barcode_side()
	if side == 0 or scanned:
		return
	# a thin strip of barcode peeking round the edge
	var x := side * (sprite.scale.x / SCALE) * size.x * 0.5 - (4.0 if side > 0 else -1.0)
	var y := _bar_offset.y - 7.0
	edge.draw_rect(Rect2(x, y, 3.5, 14), Color(0.98, 0.98, 0.96))
	for i in 4:
		edge.draw_rect(Rect2(x + 0.3, y + 1.5 + i * 3.2, 3.0, 1.4), Color(0.1, 0.1, 0.14))
	edge.draw_rect(Rect2(x, y, 3.5, 14), Color(0.1, 0.1, 0.15), false, 0.8)


func land() -> void:
	sprite.scale = Vector2(_face_scale_x() * 1.18, SCALE * 0.8)
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2(_face_scale_x(), SCALE), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func barcode_visible() -> bool:
	return face == barcode_face


func barcode_world() -> Vector2:
	return barcode.global_position


func hit(world: Vector2) -> bool:
	var r := Rect2(global_position + Vector2(-size.x * 0.5, -size.y), size).grow(10.0)
	return r.has_point(world)


func set_held(on: bool) -> void:
	held = on
	var tw := create_tween()
	tw.tween_property(sprite, "position:y", -size.y * 0.5 - (10.0 if on else 0.0), 0.08)
	barcode.position.y = _bar_offset.y - (10.0 if on else 0.0)
	z_index = 20 if on else 0
	queue_redraw()


func set_glow(on: bool) -> void:
	barcode.set_ready_glow(on and barcode_visible())


func turn(dir: int = 1) -> void:
	if _turning or scanned:
		return
	_turning = true
	var tw := create_tween()
	tw.tween_property(sprite, "scale:x", 0.0, 0.06)
	tw.tween_callback(func():
		face = (face + dir + 3) % 3
		_apply_face())
	tw.tween_property(sprite, "scale:x", _face_scale_x(), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _turning = false)


func _face_scale_x() -> float:
	return SCALE * (0.7 if face == 1 else 1.0)


func _apply_face() -> void:
	sprite.scale.x = _face_scale_x()
	sprite.flip_h = face == 2
	var shade := 1.0 if face == 0 else (0.86 if face == 1 else 0.76)
	sprite.self_modulate = Color(shade, shade, shade, 1.0)
	barcode.visible = barcode_visible()
	barcode.position.x = _bar_offset.x * (0.6 if face == 1 else 1.0)
	turn_icon.visible = not barcode_visible() and not scanned
	var side := barcode_side()
	turn_icon.text = "↻" if side > 0 else "↺"
	turn_icon.position.x = (size.x * 0.5 - 2.0) if side > 0 else (-size.x * 0.5 - 14.0)
	if edge:
		edge.queue_redraw()


func shake() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(sprite, "position:x", 4.0 if i % 2 == 0 else -4.0, 0.035)
	tw.tween_property(sprite, "position:x", 0.0, 0.035)


func mark_scanned() -> void:
	scanned = true
	modulate.a = 1.0
	turn_icon.visible = false
	heat_badge.visible = false
	edge.queue_redraw()
	barcode.set_ready_glow(false)
	queue_redraw()
