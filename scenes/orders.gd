extends RefCounted
## Decides who comes to the counter tonight and what they bring. Pure rules, no nodes.

const D := preload("res://scenes/shift_data.gd")


## Who comes tonight: story visits at their time, regulars and strangers in between.
static func schedule(night: int, total: int) -> Array:
	var plan := []
	if night > D.NIGHTS.size():
		return plan
	for i in total:
		plan.append({})
	var used := {}
	var place := func(at: float, e: Dictionary):
		var i := clampi(int(round(at * (total - 1))), 0, total - 1)
		while not plan[i].is_empty():
			i = (i + 1) % total
		plan[i] = e
	if night == D.GHOST_NIGHT:
		place.call(D.GHOST_AT, {"kind": "ghost"})
	for s in D.STORY.get(night, []):
		place.call(float(s[1]), {"kind": "story", "r": s[0]})
		used[s[0]] = true
	var others := range(D.REGULARS.size()).filter(func(r): return not used.has(r))
	others.shuffle()
	for i in total:
		if plan[i].is_empty():
			if not others.is_empty() and randf() < 0.5:
				plan[i] = {"kind": "regular", "r": others.pop_back()}
			else:
				plan[i] = {"kind": "random", "look": D.RANDOM_LOOKS.pick_random()}
	return plan


## Everything about customer i: who, what they spill, what else happens on the counter.
## planned is tonight's schedule; empty on the endless and daily nights, where anyone may come.
static func make(i: int, night: int, c: Dictionary, planned: Array, rng: RandomNumberGenerator) -> Dictionary:
	var who: Dictionary
	if not planned.is_empty():
		who = planned[i]
	elif rng.randf() < 0.5:
		who = {"kind": "regular", "r": rng.randi_range(0, D.REGULARS.size() - 1)}
	else:
		who = {"kind": "random", "look": D.RANDOM_LOOKS[rng.randi_range(0, D.RANDOM_LOOKS.size() - 1)]}
	var reg: Dictionary = D.REGULARS[who["r"]] if who.has("r") else {}
	var ghost: bool = who["kind"] == "ghost"
	var n: int = rng.randi_range(c["items"].x, c["items"].y)
	var hurry := 1.0
	var style: String = reg.get("style", "spill")
	if not who.has("r") and not ghost and not c["mix"].is_empty() and rng.randf() < 0.45:
		style = c["mix"][rng.randi_range(0, c["mix"].size() - 1)]
	var special: bool = style in ["flood", "basket"]
	if style == "flood":
		n = rng.randi_range(10, 12)
	elif style == "shape":
		n = maxi(n, 5)
	if c.get("endless", false):
		n += mini(i / 10, 3)
		hurry = maxf(0.4, 1.0 - i * 0.02)
	var kinds := []
	var likes: Array = reg.get("likes", [])
	for k in n:
		var it: Dictionary = D.ITEMS[rng.randi_range(0, D.ITEMS.size() - 1)]
		if not likes.is_empty() and rng.randf() < 0.45:
			var want: String = likes[rng.randi_range(0, likes.size() - 1)]
			it = D.ITEMS.filter(func(x): return x["id"] == want)[0]
		kinds.append(it)
	var o := {"who": who, "reg": reg, "kinds": kinds, "ghost": ghost, "seed": rng.randi(), "rolling": 0, "style": style, "flood": style == "flood", "basket": style == "basket"}
	var things := 0
	for key in ["cat", "dark", "roll", "pair", "phone"]:
		var chance: float = c[key]
		var forced: bool = c["new"] == key and i == 2
		if (key == "dark" and (ghost or (night in [5, 6] and i == int(D.GHOST_AT * (c["customers"] - 1))))) or (key == "roll" and reg.get("roll", false) and night >= 4):
			forced = true
		o[key] = (forced or (things < 2 and i > 0 and rng.randf() < chance)) and not (special and key != "phone") and not (style == "shape" and key == "roll")
		if o[key]:
			things += 1
	if o["roll"]:
		o["rolling"] = rng.randi_range(2, 3)
	o["patience"] = (3.0 + n * (0.42 if style == "flood" else (1.25 if style == "basket" else 0.8)) + (0.5 if o["phone"] else 0.0) + (1.5 if o["dark"] else 0.0) + (1.0 if o["cat"] else 0.0)) \
		* float(c["patience"]) * float(reg.get("patience", 1.0)) * hurry * (1.4 if ghost else 1.0)
	return o
