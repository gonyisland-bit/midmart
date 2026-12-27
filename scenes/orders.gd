extends RefCounted
## Decides who comes to the counter tonight and what they bring. Pure rules, no nodes.

const D := preload("res://scenes/shift_data.gd")
static var _last_style := ""   # never the same way twice in a row
const ACTS := preload("res://scenes/game/spill.gd").ACTS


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
	if night == 1:
		plan[0] = {"kind": "random", "look": D.RANDOM_LOOKS.pick_random()}
	var others := range(D.REGULARS.size()).filter(func(r): return not used.has(r) and int(D.REGULARS[r].get("from", 1)) <= night)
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
	if i == 0:
		_last_style = ""
	var king: bool = c.get("king", false) and i == int(c["customers"]) - 1
	if king:
		who = {"kind": "king", "look": D.RANDOM_LOOKS[rng.randi_range(0, D.RANDOM_LOOKS.size() - 1)]}
	elif not planned.is_empty():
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
	if not who.has("r") and not ghost and not c["mix"].is_empty() and rng.randf() < float(c.get("mix_at", 0.75)):
		var ways: Array = c["mix"].filter(func(m): return m != _last_style or c["mix"].size() == 1)
		style = ways[rng.randi_range(0, ways.size() - 1)]
	if reg.get("toss", false) and night >= 2 and rng.randf() < 0.6:
		style = "toss"
	if c.has("debut") and i == int(c.get("debut_at", 4)) and not ghost:
		style = c["debut"]
	if i == 2 and c["new"] in ["pair", "roll", "dark"] and style in ACTS:   # tonight's new thing needs a quiet counter
		style = "spill"
	if who["kind"] == "random" and style in ["drip", "tease", "whim"]:   # the two strangers have their habits
		who = {"kind": "random", "look": 7 if style == "drip" else 6}
	if king:
		style = "crowd"
	if night == 1 and i == 0:
		style = "grid"
		n = 3
	_last_style = style
	var act: bool = style in ACTS
	var special: bool = style in ["flood", "basket", "crowd"]
	var extra := 0   # not on the counter at first
	if style == "flood":
		n = rng.randi_range(10, 12)
	elif style == "crowd":
		n = 34 if king else 22
		extra = n - 11
	elif style == "sneak":
		extra = rng.randi_range(2, 3)
		n += extra - 1
	elif act:
		n = clampi(n + 1, 5, 8)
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
	var o := {"who": who, "reg": reg, "kinds": kinds, "ghost": ghost, "seed": rng.randi(), "rolling": 0, "style": style, "extra": extra, "king": king}
	for s in ["flood", "basket", "selfie", "sneak", "crowd", "drip", "tease", "toss", "whim"]:
		o[s] = style == s
	var things := 0
	for key in ["dark", "roll", "pair", "phone"]:
		var chance: float = c[key]
		var forced: bool = c["new"] == key and i == 2
		if (key == "dark" and (ghost or (night in [5, 6] and i == int(D.GHOST_AT * (c["customers"] - 1))))) or (key == "roll" and reg.get("roll", false) and night >= 4):
			forced = true
		o[key] = (forced or (things < 2 and i > 0 and rng.randf() < chance)) and not (special and key != "phone") and not (style in ["shape", "selfie", "sneak"] and key == "roll") and not (act and key != "phone")
		if o[key]:
			things += 1
	for key in ["gold", "sale", "cola"]:
		o[key] = rng.randf() < c[key] and not special and not ghost and i > 0 and not (act and key != "gold")
	o["sale"] = o["sale"] and not o["pair"]   # one deal at a time
	if o["gold"]:   # from the back, so it never sits on a 1+1 pair
		kinds[n - extra - 1] = D.GOLD
	if o["cola"] and n - extra >= 4:
		kinds[n - extra - 2] = D.COLA
	else:
		o["cola"] = false
	if o["roll"]:
		o["rolling"] = rng.randi_range(2, 3)
	var each: float = {"flood": 0.42, "crowd": 0.72, "basket": 1.25, "drip": 1.0, "tease": 1.75, "toss": 1.0, "whim": 1.15}.get(style, 0.8)
	o["patience"] = (3.0 + n * each + (0.8 if o["cola"] else 0.0) + (0.8 if o["pair"] else 0.0) + (1.2 if o["sneak"] or o["selfie"] else 0.0) + (0.5 if o["phone"] else 0.0) + (1.5 if o["dark"] else 0.0)) \
		* (1.15 if king else 1.0) * float(c["patience"]) * float(reg.get("patience", 1.0)) * hurry * (1.4 if ghost else 1.0)
	return o
