extends Node2D
## The pile on the counter: places the products, moves the rolling ones and the cat's paw, and
## tells the owner what a laser stroke runs over.

const Product := preload("res://scenes/game/product.gd")
const Pixel := preload("res://scenes/pixel.gd")
const HIT_R := 20.0
const LEAVE_R := 29.0
const PAW_HALF := 19.0
const CAT_CYCLE := 3.4

var items: Array = []
var area := Rect2(50, 354, 260, 210)
var moving: bool = false        # products roll and the cat plays only while serving
var paw: Sprite2D
var cat_on: bool = false

var _cat_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	y_sort_enabled = true
	paw = Sprite2D.new()
	paw.texture = load("res://assets/gen/cat_paw.png")
	paw.centered = false
	paw.offset = Vector2(0, -paw.texture.get_height() * 0.5)
	paw.scale = Vector2(0.5, 0.5)
	paw.visible = false
	paw.z_index = 3
	Pixel.setup(paw)
	add_child(paw)


## order: kinds (Array of ITEMS entries), phone, rolling, cat, ghost, pair
func spill(order: Dictionary, seed_value: int) -> void:
	clear()
	_rng.seed = seed_value
	var list: Array = order["kinds"].duplicate()
	var pair_at := -1
	if order["pair"] and list.size() >= 3:
		pair_at = 0
		list[1] = list[0]
	if order["phone"]:
		list.append({})
	var spots := _spots(list.size())
	var rolling: int = order["rolling"]
	for i in list.size():
		var p: Node2D = Product.new()
		var from := Vector2(180 + _rng.randf_range(-20, 20), 236)
		p.setup(list[i], from, spots[i], i * 0.055, _rng.randf_range(-1.2, 1.2), _rng.randf_range(-3, 3), _rng.randf_range(0, TAU))
		p.ghost = order["ghost"]
		if pair_at >= 0 and i < 2:
			p.pair = 0
		elif rolling > 0 and not p.bad:
			rolling -= 1
			p.vel = Vector2(50, 0).rotated(_rng.randf_range(0, TAU)) * Vector2(1, 0.7)
		items.append(p)
		add_child(p)
	cat_on = order["cat"]
	_cat_t = 0.0


## Scatter n spots that keep their distance: best candidate out of many tries.
func _spots(n: int) -> Array:
	var out := []
	for i in n:
		var best := Vector2.ZERO
		var best_d := -1.0
		for t in 40:
			var p := area.position + Vector2(_rng.randf(), _rng.randf()) * area.size
			var d := 999.0
			for o in out:
				d = minf(d, p.distance_to(o))
			if d > best_d:
				best = p
				best_d = d
			if d > 84.0 and t > _rng.randi_range(0, 10):
				best = p
				break
		out.append(best)
	return out


func clear() -> void:
	for p in items:
		if is_instance_valid(p):
			p.queue_free()
	items.clear()
	cat_on = false
	paw.visible = false


func left() -> int:
	var n := 0
	for p in items:
		if not p.bad and not p.done:
			n += 1
	return n


func settled() -> bool:
	return items.all(func(p): return p.landed())


func _process(delta: float) -> void:
	for p in items:
		if is_instance_valid(p) and moving:
			p.advance(delta, area)
	if not moving:
		paw.visible = false
		return
	if cat_on:
		var before := fmod(_cat_t, CAT_CYCLE)
		_cat_t += delta
		var u := fmod(_cat_t, CAT_CYCLE)
		if u < before or _cat_t - delta <= 0.0:
			paw.position.y = _rng.randf_range(area.position.y + 20, area.end.y - 20)
		var on := u > 0.6 and u < 2.8
		paw.visible = on
		if on:
			paw.position.x = 400.0 - sin((u - 0.6) / 2.2 * PI) * 215.0


## Walk a laser stroke from a to b in small steps. touched(product or null for the paw) returns
## false when the stroke is cut.
func sweep(a: Vector2, b: Vector2, touched: Callable) -> bool:
	var n := maxi(1, int(ceil(a.distance_to(b) / 4.0)))
	for s in range(1, n + 1):
		var at := a.lerp(b, float(s) / n)
		if paw.visible and at.x > paw.position.x + 2.0 and absf(at.y - paw.position.y) < PAW_HALF:
			if not touched.call(null, at):
				return false
		for p in items:
			if not is_instance_valid(p) or not p.landed():
				continue
			var d: float = at.distance_to(p.position)
			if d < HIT_R:
				if not p.inside:
					p.inside = true
					if not touched.call(p, at):
						return false
			elif d > LEAVE_R:
				p.inside = false
	return true


func stroke_over() -> void:
	for p in items:
		if is_instance_valid(p):
			p.inside = false


func send_to_bag(target: Vector2) -> void:
	var i := 0
	for p in items:
		if is_instance_valid(p) and not p.bad:
			p.fly_to(target, 0.18 + i * 0.045)
			i += 1
	moving = false
