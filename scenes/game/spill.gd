extends Node2D
## What is on the counter: places the products the way each customer does it, moves the rolling
## ones and the cat's paw, and tells the owner what a laser stroke runs over.

signal added(p: Node2D)         # a customer put one more thing down
signal moved(p: Node2D)         # ... or carried one to another place

const Product := preload("res://scenes/game/product.gd")
const HIT_R := 20.0
const LEAVE_R := 29.0
const PAW_HALF := 21.0
const CAT_CYCLE := 3.4
const BASKET := Vector2(76, 330)
const BASKET_EVERY := 1.7
const SELFIE_EVERY := 1.9
const CROWD_FULL := 9           # the three keep the counter this full

var world: Node3D
var items: Array = []
var area := Rect2(58, 372, 244, 200)
var moving: bool = false        # products roll and the cat plays only while serving
var paw := Vector2.ZERO
var paw_on: bool = false
var cat_on: bool = false
var reach: float = 0.0          # extra hit radius when it is about tapping fast
var waiting: Array = []         # not on the counter yet: in the basket, up a sleeve, in a sports bag

var _style: String = ""
var _cat_t: float = 0.0
var _next_t: float = 0.0
var _rng := RandomNumberGenerator.new()


## order: kinds (Array of ITEMS entries), style, extra, phone, rolling, cat, ghost, pair, sale
func spill(order: Dictionary, seed_value: int) -> void:
	clear()
	_rng.seed = seed_value
	var style: String = order["style"]
	_style = style
	var list: Array = order["kinds"].slice(0, order["kinds"].size() - int(order["extra"]))
	for k in order["kinds"].slice(list.size()):
		waiting.append([k, Vector2.ZERO])
	var pair_at := -1
	if order["pair"] and list.size() >= 3:
		pair_at = 0
		list[1] = list[0]
	if order["phone"]:
		list.append({})
	var spots := _shape(list.size()) if style == "shape" else (_grid(list.size()) if style == "grid" else _spots(list.size(), 60.0 if style in ["flood", "crowd"] else 84.0))
	reach = 12.0 if style in ["flood", "basket", "crowd"] else 0.0
	if style == "basket":
		for i in list.size():
			waiting.append([list[i], spots[i]])
		_next_t = 0.1
		world.basket.visible = true
	else:
		_next_t = SELFIE_EVERY if style == "selfie" else 0.0
		var rolling: int = order["rolling"]
		for i in list.size():
			var p := _put(list[i], Vector2(180 + _rng.randf_range(-20, 20), 300), spots[i], i * (0.035 if style in ["flood", "crowd"] else 0.055))
			p.ghost = order["ghost"]
			p.small = 0.86 if style in ["flood", "crowd"] else 1.0
			if pair_at >= 0 and i < 2:
				p.pair = 0
			elif order["sale"] and i == 0:
				p.sale = true
			elif rolling > 0 and not p.bad:
				rolling -= 1
				p.vel = Vector2(50, 0).rotated(_rng.randf_range(0, TAU)) * Vector2(1, 0.7)
			add_child(p)
	cat_on = order["cat"]
	_cat_t = 0.0


func _put(kind: Dictionary, from: Vector2, to: Vector2, delay: float) -> Node2D:
	var p: Node2D = Product.new()
	p.world = world
	p.setup(kind, from, to, delay, _rng.randf_range(-1.2, 1.2), _rng.randf_range(-3, 3), _rng.randf_range(0, TAU))
	items.append(p)
	return p


## Fever: something falls from the sky.
func drop(kind: Dictionary) -> void:
	var at := _free_spot()
	var p := _put(kind, at + Vector2(randf_range(-30, 30), -40), at, 0.0)
	p.hop = 1.8
	p.small = 0.95
	add_child(p)


## The emptiest of a few random places.
func _free_spot() -> Vector2:
	var best := Vector2.ZERO
	var best_d := -1.0
	for t in 14:
		var q := area.position + Vector2(randf(), randf()) * area.size
		var d := 999.0
		for o in items:
			d = minf(d, q.distance_to(o.home))
		if d > best_d:
			best = q
			best_d = d
	return best


## Scatter n spots that keep their distance: best candidate out of many tries.
func _spots(n: int, gap: float) -> Array:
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
			if d > gap and t > _rng.randi_range(0, 10):
				best = p
				break
		out.append(best)
	return out


## The painter lays things out as a picture: heart, ring, wave or star.
func _shape(n: int) -> Array:
	var out := []
	var c := area.get_center()
	var what := _rng.randi_range(0, 3)
	for i in n:
		var t := TAU * i / n
		match what:
			0: out.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - 2.0) * Vector2(7.2, 6.2))
			1: out.append(c + Vector2(sin(t), -cos(t)) * Vector2(112, 88))
			2: out.append(Vector2(lerpf(area.position.x, area.end.x, float(i) / (n - 1)), c.y + 78.0 * (1.0 if i % 2 else -1.0)))
			_: out.append(c + Vector2(sin(t * 2.0), -cos(t * 2.0)) * Vector2(115, 92) if n % 2 == 1 else c + Vector2(sin(t), -cos(t)) * (Vector2(118, 96) if i % 2 == 0 else Vector2(58, 48)))
	return out


## The nurse lines everything up.
func _grid(n: int) -> Array:
	var out := []
	var rows := ceili(n / 3.0)
	for i in n:
		var in_row := mini(3, n - (i / 3) * 3)
		var x := (i % 3) - (in_row - 1) * 0.5
		out.append(area.get_center() + Vector2(x * 88.0, ((i / 3) - (rows - 1) * 0.5) * 82.0))
	return out


func clear() -> void:
	for p in get_children():
		if p is Product:
			p.queue_free()
	items.clear()
	waiting.clear()
	cat_on = false
	reach = 0.0
	if world:
		world.basket.visible = false


## The phone goes back into a pocket.
func clear_leftovers() -> void:
	for p in items:
		p.queue_free()
	items.clear()
	waiting.clear()
	cat_on = false
	world.basket.visible = false


func left() -> int:
	return waiting.size() + items.filter(func(p): return not p.bad).size()


## Scanned: off the counter, it finds its own way to the bag.
func take(p: Node2D) -> void:
	items.erase(p)
	p.scan()


## Nothing to scan yet because the customer is still digging in the basket.
func stalling() -> bool:
	return not waiting.is_empty() and not items.any(func(p): return not p.bad and p.landed())


func settled() -> bool:
	return items.all(func(p): return p.landed())


## A tap on grandpa's basket shakes one thing out.
func poke_basket(at: Vector2) -> bool:
	if _style != "basket" or waiting.is_empty() or at.distance_to(BASKET) > 62.0:
		return false
	_from_basket()
	return true


func _from_basket() -> void:
	var w: Array = waiting.pop_front()
	add_child(_put(w[0], BASKET, w[1], 0.0))
	_next_t = BASKET_EVERY
	world.kick_basket()
	SoundManager.play_whoosh()


## What the customer does while you scan.
func _customer_acts(delta: float) -> void:
	_next_t -= delta
	if _next_t > 0.0:
		return
	if _style == "selfie":
		var some := items.filter(func(p): return not p.bad and not p.inside and p.landed())
		if some.size() > 1:   # the last one stays where it is
			_next_t = SELFIE_EVERY
			var p: Node2D = some.pick_random()
			p.leap(_free_spot())
			moved.emit(p)
	elif waiting.is_empty():
		return
	elif _style == "basket":
		_from_basket()
	elif _style == "crowd" and items.size() < CROWD_FULL:
		_next_t = 0.09
		_toss(0.86)
	elif _style == "sneak" and items.filter(func(p): return not p.bad).size() <= 1:
		_next_t = 0.5
		_toss(0.9)


func _toss(size: float) -> void:
	var p := _put(waiting.pop_front()[0], Vector2(180 + randf_range(-60, 60), 300), _free_spot(), 0.0)
	p.small = size
	add_child(p)
	added.emit(p)


## The shaken cola fizzes off to another place.
func flee(p: Node2D) -> void:
	p.shy = false
	p.leap(_free_spot())


## Bang! Everything jumps to a new place.
func jolt() -> void:
	var spots := _spots(items.size(), 84.0)
	for i in items.size():
		items[i].leap(spots[i])


func _process(delta: float) -> void:
	for p in items:
		if moving:
			p.advance(delta, area)
	if moving:
		_customer_acts(delta)
	paw_on = false
	if moving and cat_on:
		var before := fmod(_cat_t, CAT_CYCLE)
		_cat_t += delta
		var u := fmod(_cat_t, CAT_CYCLE)
		if u < before or _cat_t - delta <= 0.0:
			paw.y = _rng.randf_range(area.position.y + 20, area.end.y - 20)
		if u > 0.6 and u < 2.8:
			paw_on = true
			paw.x = 400.0 - sin((u - 0.6) / 2.2 * PI) * 215.0
	world.paw.visible = paw_on
	if paw_on:
		world.paw.position = world.at(paw + Vector2(20, 0), 0.35)
		world.paw.rotation = Vector3(-0.5, 0, 0.12 * sin(_cat_t * 9.0))
		world.paw.scale = Vector3.ONE * 0.72


## Walk a laser stroke from a to b in small steps. touched(product or null for the paw) returns
## false when the stroke is cut.
func sweep(a: Vector2, b: Vector2, touched: Callable) -> bool:
	var n := maxi(1, int(ceil(a.distance_to(b) / 4.0)))
	for s in range(1, n + 1):
		var at := a.lerp(b, float(s) / n)
		if paw_on and at.x > paw.x + 2.0 and absf(at.y - paw.y) < PAW_HALF:
			if not touched.call(null, at):
				return false
		for p in items.duplicate():
			if not p.landed():
				continue
			var d: float = at.distance_to(p.position)
			if d < HIT_R + (0.0 if p.bad else reach):
				if not p.inside:
					p.inside = true
					if not touched.call(p, at):
						return false
			elif d > LEAVE_R + reach:
				p.inside = false
	return true


func stroke_over() -> void:
	for p in items:
		p.inside = false
