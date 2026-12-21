extends Area2D
## A product (or cat, or power-up can) riding the belt.
## Taps are routed here from main.gd via hit_test() / handle_tap().

enum ItemType { MILK, ONIGIRI, CHIPS, RAMEN_BUNDLE, CAT, POWER }

signal scanned(item: Area2D, quality: String)
signal partial_hit(item: Area2D, quality: String)
signal flipped(item: Area2D)
signal cat_tapped(item: Area2D)
signal cat_avoided(item: Area2D)
signal missed(item: Area2D)

const BarcodeSticker := preload("res://scenes/barcode_sticker.gd")

const TEXTURES := {
	ItemType.MILK: preload("res://assets/item_milk.png"),
	ItemType.ONIGIRI: preload("res://assets/item_onigiri.png"),
	ItemType.CHIPS: preload("res://assets/item_chips.png"),
	ItemType.RAMEN_BUNDLE: preload("res://assets/item_ramen.png"),
	ItemType.CAT: preload("res://assets/cat_full.png"),
}
const POWER_TEXTURES := {
	"wide": preload("res://assets/gen/power_wide.png"),
	"slow": preload("res://assets/gen/power_slow.png"),
	"auto": preload("res://assets/gen/power_auto.png"),
	"churu": preload("res://assets/gen/power_churu.png"),
}
const SPRITE_Y := {
	ItemType.MILK: -14.0, ItemType.ONIGIRI: -10.0, ItemType.CHIPS: -14.0,
	ItemType.RAMEN_BUNDLE: -14.0, ItemType.CAT: -14.0, ItemType.POWER: -10.0,
}
# Where a barcode label can sit on each product (local to the item origin)
const BARCODE_SPOTS := {
	ItemType.MILK: [Vector2(0, -6), Vector2(-9, -28), Vector2(8, 8), Vector2(2, -40)],
	ItemType.ONIGIRI: [Vector2(0, 2), Vector2(-15, 8), Vector2(13, -2), Vector2(0, -18)],
	ItemType.CHIPS: [Vector2(0, -8), Vector2(-13, 6), Vector2(11, -28), Vector2(-6, -36)],
	ItemType.RAMEN_BUNDLE: [Vector2(0, 2), Vector2(-11, -22), Vector2(11, 8), Vector2(8, -30)],
}

var item_type: ItemType = ItemType.MILK
var power_kind: String = ""
var is_discount: bool = false
var is_flipped: bool = false   # legacy name: true while the barcode face is turned away
# Barcode search: a product has 3 faces (front / side / back); the barcode is on one of them.
# Tapping an item whose barcode is hidden turns it to the next face.
var face: int = 0
var barcode_face: int = 0
var turn_icon: Label
static var bag_target: Vector2 = Vector2.INF   # scanned goods fly into the paper bag
var speed_mult: float = 1.0
var move_direction: Vector2 = Vector2(-0.8774, 0.4797)
var belt_end: Vector2 = Vector2(-55.0, 602.0)
var belt_start: Vector2 = Vector2(405.0, 350.0)
var hits_remaining: int = 1
var is_resolved: bool = false
var is_airborne: bool = false   # being thrown / jumping in: not on the belt yet
var is_grabbed: bool = false    # held by a customer's hand
var customer_id: int = -1
var is_ghost: bool = false   # ghost customer's goods fade in and out
var ghost_t: float = 0.0
var wiggle_time: float = 0.0
var barcode_level: int = 0
var _spot_index: int = 0

@onready var visual: Node2D = $Visual
@onready var shadow: Polygon2D = $Visual/Shadow
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var badge_panel: PanelContainer = $Visual/BadgePanel
@onready var badge_label: Label = $Visual/BadgePanel/BadgeLabel
var barcode: Node2D


func _ready() -> void:
	input_pickable = false
	barcode = BarcodeSticker.new()
	barcode.z_index = 1
	visual.add_child(barcode)
	turn_icon = Label.new()
	turn_icon.text = "↻"
	turn_icon.add_theme_font_size_override("font_size", 15)
	turn_icon.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.9))
	turn_icon.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.18, 1.0))
	turn_icon.add_theme_constant_override("outline_size", 4)
	turn_icon.position = Vector2(-7, -16)
	turn_icon.z_index = 2
	turn_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(turn_icon)
	_apply_visuals()


func setup(type: ItemType, start_pos: Vector2, end_pos: Vector2, opts: Dictionary = {}) -> void:
	item_type = type
	belt_start = start_pos
	belt_end = end_pos
	move_direction = (belt_end - belt_start).normalized()
	power_kind = str(opts.get("power", ""))
	is_discount = bool(opts.get("discount", false)) and type in [ItemType.MILK, ItemType.ONIGIRI, ItemType.CHIPS]
	face = 0
	barcode_face = 0
	if is_product() and bool(opts.get("hidden", false)):
		barcode_face = 1 if randf() < 0.55 else 2
	is_flipped = face != barcode_face
	barcode_level = int(opts.get("barcode", 0))
	customer_id = int(opts.get("customer", -1))
	is_ghost = bool(opts.get("ghost", false)) and type != ItemType.CAT
	speed_mult = 1.3 if is_discount else 1.0
	hits_remaining = 2 if type == ItemType.RAMEN_BUNDLE else 1
	is_resolved = false
	if is_inside_tree():
		_apply_visuals()


func is_product() -> bool:
	return item_type in [ItemType.MILK, ItemType.ONIGIRI, ItemType.CHIPS, ItemType.RAMEN_BUNDLE]


func is_cat() -> bool:
	return item_type == ItemType.CAT


func is_power() -> bool:
	return item_type == ItemType.POWER


func _apply_visuals() -> void:
	if sprite == null:
		return
	sprite.modulate = Color.WHITE
	sprite.texture = POWER_TEXTURES.get(power_kind) if is_power() else TEXTURES[item_type]
	sprite.position = Vector2(0.0, SPRITE_Y[item_type])
	sprite.flip_v = false
	_apply_face()
	badge_panel.visible = false
	shadow.visible = true

	match item_type:
		ItemType.RAMEN_BUNDLE:
			_set_badge("1+1", Color(1.0, 0.88, 0.30))
		ItemType.CAT:
			_set_badge("찍지마!", Color(1.0, 0.44, 0.56))
		ItemType.POWER:
			_set_badge(GameManager.POWER_NAMES.get(power_kind, "?"), Color(0.55, 0.95, 1.0))
	if is_discount:
		_set_badge("50%!", Color(1.0, 0.36, 0.36))

	if is_product():
		_place_barcode(true)
		barcode.visible = not is_flipped
		barcode.set_back(false)
	else:
		barcode.visible = false
	if turn_icon:
		turn_icon.visible = is_product() and is_flipped
	_update_perspective()


## Faces look different enough to read the turn: side = narrower and shaded, back = mirrored and darker.
func _apply_face() -> void:
	sprite.scale.x = absf(sprite.scale.y) * (0.66 if face == 1 else 1.0)
	sprite.flip_h = face == 2
	var shade := 1.0 if face == 0 else (0.86 if face == 1 else 0.78)
	sprite.self_modulate = Color(shade, shade, shade, 1.0)


func barcode_hidden() -> bool:
	return is_product() and face != barcode_face


func _set_badge(text_value: String, color: Color) -> void:
	badge_panel.visible = true
	badge_label.text = text_value
	badge_label.add_theme_color_override("font_color", color)
	badge_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	badge_panel.reset_size()
	badge_panel.position.x = -badge_panel.size.x * 0.5


func _place_barcode(first: bool) -> void:
	var spots: Array = BARCODE_SPOTS[item_type]
	if first:
		_spot_index = 0 if barcode_level == 0 and randf() < 0.45 else randi() % spots.size()
	else:
		# Next label (ramen second cup / flipped item): pick a different spot
		_spot_index = (_spot_index + 1 + randi() % (spots.size() - 1)) % spots.size()
	var size := Vector2(22, 13)
	var rot := 0.0
	match barcode_level:
		1:
			if randf() < 0.4:
				size = Vector2(15, 9)
			rot = deg_to_rad(randf_range(-22.0, 22.0))
		2:
			size = Vector2(14, 9) if randf() < 0.6 else Vector2(19, 11)
			rot = deg_to_rad(randf_range(-30.0, 30.0)) if randf() < 0.7 else deg_to_rad(90.0)
	barcode.position = spots[_spot_index]
	if face == 1:   # the side face is narrower
		barcode.position.x *= 0.6
	barcode.rotation = rot
	barcode.setup(size, randi())


func _process(delta: float) -> void:
	if is_resolved or is_airborne or is_grabbed:
		return
	if not GameManager.is_playing or GameManager.is_paused or GameManager.is_game_over:
		return

	position += move_direction * GameManager.get_belt_speed() * speed_mult * delta
	if is_ghost:
		ghost_t += delta
		visual.modulate.a = clampf(0.55 + sin(ghost_t * 4.2) * 1.4, 0.07, 1.0)
	_update_perspective()

	if is_cat():
		wiggle_time += delta * 6.0
		sprite.rotation_degrees = sin(wiggle_time) * 3.0
	elif is_power():
		wiggle_time += delta * 8.0
		sprite.position.y = SPRITE_Y[item_type] + sin(wiggle_time) * 2.0
	elif is_discount:
		wiggle_time += delta * 14.0
		badge_panel.scale = Vector2.ONE * (1.0 + sin(wiggle_time) * 0.08)

	if position.x < belt_end.x or position.y > belt_end.y + 30.0:
		is_resolved = true
		if is_cat():
			cat_avoided.emit(self)
		elif is_product():
			missed.emit(self)
		queue_free()


func set_in_zone(on: bool) -> void:
	if barcode and barcode.visible:
		barcode.set_ready_glow(on)


const ITEM_SCALE := 1.35   # close-up counter: products are drawn big


func _update_perspective() -> void:
	var progress := clampf((belt_start.x - position.x) / maxf(belt_start.x - belt_end.x, 1.0), 0.0, 1.0)
	visual.scale = Vector2(ITEM_SCALE, ITEM_SCALE)
	z_index = 10 + int(progress * 20.0)


# ---------- hit testing ----------
func _body_rect() -> Rect2:
	var tex_size := sprite.texture.get_size() if sprite.texture else Vector2(60, 70)
	var s := visual.scale
	var center := sprite.position * s
	var size := tex_size * sprite.scale * s * 0.92
	return Rect2(center - size * 0.5, size)


## Returns "barcode", "body" or "" for a world-space point.
func hit_test(world_pos: Vector2) -> String:
	if is_resolved or is_airborne or is_grabbed:
		return ""
	var local := world_pos - global_position - visual.position
	if barcode and barcode.visible and not is_flipped:
		var b_local: Vector2 = (local / visual.scale - barcode.position).rotated(-barcode.rotation)
		var half: Vector2 = barcode.sticker_size * 0.5 + Vector2.ONE * GameManager.get_barcode_tolerance()
		if absf(b_local.x) <= half.x and absf(b_local.y) <= half.y:
			return "barcode"
	if _body_rect().grow(4.0).has_point(local):
		return "body"
	return ""


## Called by main.gd once it decided this tap reaches the item. quality = "perfect" | "good"
func handle_tap(quality: String) -> void:
	if is_resolved:
		return
	if is_cat():
		is_resolved = true
		cat_tapped.emit(self)
		_play_cat_penalty_anim()
		return
	if is_power():
		is_resolved = true
		scanned.emit(self, "perfect")
		_play_scan_complete_anim()
		return
	if is_flipped:
		turn()
		return

	hits_remaining -= 1
	if hits_remaining > 0:
		sprite.modulate = Color(1.18, 0.92, 0.55, 1.0)
		_set_badge("1/2", Color(0.42, 1.0, 0.72))
		_place_barcode(false)
		partial_hit.emit(self, quality)
		_play_hit_shake_anim()
	else:
		is_resolved = true
		scanned.emit(self, quality)
		_play_scan_complete_anim()


## Turn to the next face; stops once the barcode side shows.
func turn() -> void:
	if not barcode_hidden() or is_resolved:
		return
	face = (face + 1) % 3
	is_flipped = barcode_hidden()
	flipped.emit(self)
	var tw := create_tween()
	tw.tween_property(sprite, "scale:x", 0.02, 0.06)
	tw.tween_callback(func():
		_apply_face()
		var sx := sprite.scale.x
		sprite.scale.x = 0.02
		if not is_flipped:
			_place_barcode(false)
			barcode.visible = true
			barcode.set_ready_glow(false)
		turn_icon.visible = is_flipped
		var tw2 := create_tween()
		tw2.tween_property(sprite, "scale:x", sx, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


# ---------- arrival animations ----------
## Customer tossed it: arc through the air, land on the belt at land_pos.
func throw_in(from_pos: Vector2, land_pos: Vector2, duration: float = 0.5) -> void:
	is_airborne = true
	position = from_pos
	_update_perspective()
	var peak := minf(from_pos.y, land_pos.y) - 70.0
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var p := from_pos.lerp(land_pos, t)
		p.y = lerpf(lerpf(from_pos.y, peak, t), lerpf(peak, land_pos.y, t), t)
		position = p
		visual.rotation = t * TAU * (1.0 if from_pos.x > land_pos.x else -1.0)
		_update_perspective(), 0.0, 1.0, duration)
	tw.tween_callback(_land)


## Cat jumping down from behind the counter.
func hop_in(from_pos: Vector2, land_pos: Vector2) -> void:
	is_airborne = true
	position = from_pos
	var peak := minf(from_pos.y, land_pos.y) - 46.0
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var p := from_pos.lerp(land_pos, t)
		p.y = lerpf(lerpf(from_pos.y, peak, t), lerpf(peak, land_pos.y, t), t)
		position = p
		_update_perspective(), 0.0, 1.0, 0.42)
	tw.tween_callback(_land)


## Customer's hand put it down.
func place_in(land_pos: Vector2) -> void:
	is_airborne = true
	position = land_pos + Vector2(0, -30)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(self, "position", land_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_land)


func _land() -> void:
	is_airborne = false
	visual.rotation = 0.0
	var base := visual.scale
	var tw := create_tween()
	tw.tween_property(visual, "scale", base * Vector2(1.18, 0.82), 0.06)
	tw.tween_property(visual, "scale", base, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A customer's hand took it back before it was scanned.
func grab() -> void:
	is_grabbed = true
	is_resolved = true


# ---------- data ----------
func get_fever_gain(quality: String) -> float:
	var g := 15.0 if quality == "perfect" else 6.0
	return g * (1.4 if is_discount else 1.0)


func get_point_mult() -> float:
	if is_discount:
		return 1.5
	if item_type == ItemType.RAMEN_BUNDLE:
		return 1.6
	return 1.0


func get_display_name() -> String:
	match item_type:
		ItemType.MILK: return "MILK"
		ItemType.ONIGIRI: return "ONIGIRI"
		ItemType.CHIPS: return "CHIPS"
		ItemType.RAMEN_BUNDLE: return "RAMEN"
	return "ITEM"


func get_price_usd() -> float:
	if is_discount:
		return 0.90
	match item_type:
		ItemType.MILK: return 1.80
		ItemType.ONIGIRI: return 1.50
		ItemType.CHIPS: return 2.20
		ItemType.RAMEN_BUNDLE: return 3.40
	return 0.0


# ---------- feedback animations ----------
func _play_hit_shake_anim() -> void:
	var base_scale := visual.scale
	var tween := create_tween()
	tween.tween_property(visual, "scale", base_scale * Vector2(1.16, 0.88), 0.05)
	tween.tween_property(visual, "position:x", -6.0, 0.03)
	tween.tween_property(visual, "position:x", 6.0, 0.03)
	tween.tween_property(visual, "position:x", 0.0, 0.03)
	tween.tween_property(visual, "scale", base_scale, 0.06)


func _play_scan_complete_anim() -> void:
	var base_scale := visual.scale
	var tween := create_tween()
	tween.tween_property(visual, "scale", base_scale * 1.28, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "modulate", Color(1.5, 1.5, 1.5, 1.0), 0.07)
	if is_product() and bag_target != Vector2.INF:
		# into the paper bag on the counter
		z_index = 40
		var from := global_position
		var peak := Vector2((from.x + bag_target.x) * 0.5, minf(from.y, bag_target.y) - 60.0)
		tween.tween_method(func(t: float):
			global_position = from.lerp(peak, t).lerp(peak.lerp(bag_target, t), t)
			visual.scale = base_scale * lerpf(1.1, 0.45, t), 0.0, 1.0, 0.32)
		tween.tween_callback(queue_free)
		return
	tween.tween_property(visual, "scale", Vector2(0.05, 0.05), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(visual, "modulate:a", 0.0, 0.11)
	tween.tween_callback(queue_free)


func _play_cat_penalty_anim() -> void:
	sprite.modulate = Color(1.25, 0.55, 0.60, 1.0)
	_set_badge("냐앙!", Color(1.0, 0.44, 0.56))
	var tween := create_tween()
	tween.tween_property(visual, "position:y", -22.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(visual, "rotation_degrees", 14.0, 0.09)
	tween.tween_property(visual, "position:y", 28.0, 0.16)
	tween.parallel().tween_property(visual, "modulate:a", 0.0, 0.16)
	tween.tween_callback(queue_free)
