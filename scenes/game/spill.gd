extends Node2D
## What is on the counter: places the products the way each customer does it, moves the rolling
## ones, and tells the owner what a laser stroke runs over.

signal added(p: Node2D)         # a customer put one more thing down
signal acted(what: String, p: Node2D)   # drip, tease, snatch, toss: for the voice, the pose and the sound
signal moved(p: Node2D)         # ... or carried one to another place

const Product := preload("res://scenes/game/product.gd")
const HIT_R := 20.0
const LEAVE_R := 29.0
const BASKET := Vector2(146, 328)
const BASKET_EVERY := 1.7
const SELFIE_EVERY := 1.9
const ACTS := ["drip", "tease", "toss", "whim"]   # they put things down one after another, each in their own way
const HAND := Vector2(180, 306)
const SNATCHES := 2             # how often one of them takes a thing back again
const CROWD_FULL := 9           # the three keep the counter this full

var world: Node3D
var items: Array = []
var area := Rect2(58, 372, 244, 200)
var moving: bool = false        # products roll only while serving
var floaty: bool = false        # low gravity: everything drifts slowly
var size: float = 1.0           # everything bigger (a night's special offer)
var reach: float = 0.0          # extra hit radius when it is about tapping fast
var bonus: float = 0.0          # a wider laser (a night's special offer)
var waiting: Array = []         # not on the counter yet: in the basket, up a sleeve, in a sports bag

var _style: String = ""
var _next_t: float = 0.0
var _beat: int = 0
var _snatches: int = 0
var _snatch_t: float = 0.0
var _rng := RandomNumberGenerator.new()


## order: kinds (Array of ITEMS entries), style, extra, phone, rolling, ghost, pair, sale
func spill(order: Dictionary, seed_value: int) -> void:
	clear()
	_rng.seed = seed_value
	var style: String = order["style"]
	_style = style
	var list: Array = order["kinds"].slice(0, order["kinds"].size() - int(order["extra"]))
	for k in order["kinds"].slice(list.size()):
		waiting.append([k, Vector2.ZERO])
	if order["phone"]:
		if style in ACTS:   # never the last one: the pile must be able to run out
			list.insert(1, {})
		else:
			list.append({})
	if style in ACTS:
		var way := _walk(list.size())
		for i in list.size():
			waiting.append([list[i], way[i]])
		reach = {"toss": 12.0, "whim": 9.0}.get(style, 0.0)
		_next_t = 0.12
		_snatches = SNATCHES if style == "tease" else (1 if style == "whim" else 0)
		_snatch_t = 1.5
		return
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
			p.small = (0.86 if style in ["flood", "crowd"] else 1.0) * size
			if order["pair"] and i == 0:
				p.twin = true
			elif order["sale"] and i == 0:
				p.sale = true
			elif rolling > 0 and not p.bad:
				rolling -= 1
				p.vel = Vector2(50, 0).rotated(_rng.randf_range(0, TAU)) * Vector2(1, 0.7)
			if floaty:
				p.hop = 1.7
				p.ghost = true
				if p.vel == Vector2.ZERO:
					p.vel = Vector2(15, 0).rotated(_rng.randf_range(0, TAU))
			add_child(p)


func _put(kind: Dictionary, from: Vector2, to: Vector2, delay: float) -> Node2D:
	var p: Node2D = Product.new()
	p.world = world
	p.setup(kind, from, to, delay, _rng.randf_range(-1.2, 1.2), _rng.randf_range(-0.4, 0.4), _rng.randf_range(0, TAU))
	items.append(p)
	return p


## Fever: something falls from the sky.
func drop(kind: Dictionary) -> void:
	var at := _free_spot()
	var p := _put(kind, at + Vector2(randf_range(-30, 30), -40), at, 0.0)
	p.hop = 1.8
	p.small = 0.95 * size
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


## Spots one comfortable stroke apart, so the finger can follow the hand.
func _walk(n: int) -> Array:
	var out := []
	var last := area.get_center() + Vector2(_rng.randf_range(-70, 70), -50)
	for i in n:
		var best := last
		var best_d := -INF
		for t in 24:
			var q := area.position + Vector2(_rng.randf(), _rng.randf()) * area.size
			var d := -absf(q.distance_to(last) - 105.0)
			for o in out.slice(-4):
				d -= maxf(0.0, 80.0 - q.distance_to(o)) * 2.0
			if d > best_d:
				best = q
				best_d = d
		out.append(best)
		last = best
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
	reach = 0.0
	if world:
		world.basket.visible = false


## The phone goes back into a pocket.
func clear_leftovers() -> void:
	for p in items:
		p.queue_free()
	items.clear()
	waiting.clear()
	world.basket.visible = false


func left() -> int:
	return waiting.size() + items.filter(func(p): return not p.bad).size()


## Scanned: off the counter, it finds its own way to the bag.
func take(p: Node2D) -> void:
	items.erase(p)
	p.scan()


## The other half of a 1+1: it hops and wants a beep of its own.
func second_half(p: Node2D) -> void:
	var q := _put(p.kind, p.position, p.home, 0.0)
	q.second = true
	q.small = p.small
	q.vel = p.vel
	add_child(q)
	q.bounce()


## Nothing to scan yet because the customer is still digging in the basket.
func stalling() -> bool:
	return left() > 0 and not items.any(func(p): return not p.bad and p.landed())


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


## One after another, and never quite the way you expect.
func _hand_acts(delta: float) -> void:
	_snatch_t -= delta
	if _snatches > 0 and _snatch_t <= 0.0:
		var some := items.filter(func(p): return not p.bad and not p.inside and not p.touring() and p.age > 0.7)
		if not some.is_empty():
			_snatches -= 1
			_snatch_t = 1.5
			var p: Node2D = some.pick_random()
			var to := _free_spot()
			p.home = to
			p.tour([[0.2, HAND.lerp(p.position, 0.35), 0.9, 0.0], [0.28, HAND.lerp(p.position, 0.3), 1.0, 0.0], [0.3, to, 0.0, 0.0]], p.position, 0.0)
			acted.emit("snatch", p)
	if waiting.is_empty() or _next_t > 0.0:
		return
	var how := _style
	if how == "whim":
		how = ["drip", "tease", "toss"][_rng.randi_range(0, 2)]
	match how:
		"drip":   # on the beat of the shop's music
			var b := floori(world.beat)
			if b == _beat and _next_t > -0.55:
				return
			_beat = b
			_next_t = 0.2
			acted.emit("drip", _hand_out(0.0))
		"tease":
			if items.filter(func(p): return not p.bad).size() >= 3:
				return
			_next_t = 0.42
			var p := _hand_out(0.0)
			if _rng.randf() < 0.6:   # almost... no. There!
				var near: Vector2 = HAND.lerp(p.home, 0.8)
				var to: Vector2 = p.home
				if _rng.randf() < 0.6:
					to = _free_spot()
				p.tour([[0.26, near, 0.35, 0.0], [0.16, near + Vector2(6, 0), 0.4, 0.0], [0.2, HAND, 0.9, 0.0], [0.12, HAND, 0.95, 0.0], [0.26, to, 0.0, 0.0]], HAND, 0.8)
				p.home = to
				acted.emit("tease", p)
			else:
				acted.emit("drip", p)
		"toss":   # the next throw waits until the last one is down or caught
			if items.any(func(p): return p.touring()):
				return
			_next_t = 0.25
			for i in mini(waiting.size(), _rng.randi_range(2, 3)):
				var p := _hand_out(i * 0.2)
				var side := 1.0 if p.home.x > 180.0 else -1.0
				p.tour([[1.25 * (1.5 if floaty else 1.0), p.home, 0.0, _rng.randf_range(1.5, 1.9)]], HAND + Vector2(58.0 * side, 6), 0.5, not p.bad)
				acted.emit("toss", p)


func _hand_out(delay: float) -> Node2D:
	var w: Array = waiting.pop_front()
	var p := _put(w[0], HAND, w[1], delay)
	p.small = size
	p.ghost = floaty
	add_child(p)
	return p


## What the customer does while you scan.
func _customer_acts(delta: float) -> void:
	_next_t -= delta
	if _style in ACTS:
		_hand_acts(delta)
		return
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


func _toss(small: float) -> void:
	var p := _put(waiting.pop_front()[0], Vector2(180 + randf_range(-60, 60), 300), _free_spot(), 0.0)
	p.small = small * size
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


## Walk a laser stroke from a to b in small steps. touched(product) returns false when the stroke is cut.
func sweep(a: Vector2, b: Vector2, touched: Callable) -> bool:
	var n := maxi(1, int(ceil(a.distance_to(b) / 4.0)))
	for s in range(1, n + 1):
		var at := a.lerp(b, float(s) / n)
		for p in items.duplicate():
			if not p.landed():
				continue
			var d: float = at.distance_to(p.position)
			if d < HIT_R + (0.0 if p.bad else reach + bonus):
				if not p.inside:
					p.inside = true
					if not touched.call(p, at):
						return false
			elif d > LEAVE_R + reach + bonus:
				p.inside = false
	return true


func stroke_over() -> void:
	for p in items:
		p.inside = false
