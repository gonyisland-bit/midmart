extends RefCounted
## The save: a small JSON file. Knows how to bring older saves up to date.

const VERSION := 2
const D := preload("res://scenes/shift_data.gd")


static func fresh() -> Dictionary:
	return {"version": VERSION, "unlocked": 1, "stars": {}, "best": {}, "opening_seen": false, "haptics": true, "wallet": 0,
		"vol_music": 1.0, "vol_sfx": 1.0, "shake": true, "endless_best": 0,
		"owned": ["red", "beep", "scanner", "cheese"], "laser": "red", "voice": "beep", "gun": "scanner", "cat": "cheese",
		"lang": "", "revive_day": "", "fails": 0,
		"stamps": {}, "met": {}, "book_new": false,   # customer book: look -> {n: visits, one: one-line beeps, story: [nights]}
		"daily_date": "", "daily_best": 0, "daily_days": 0}


## Reads the file, if there is one, over the values in save.
static func read(path: String, save: Dictionary) -> void:
	if not FileAccess.file_exists(path):
		return
	var d = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	if not d is Dictionary:
		return
	if int(d.get("version", 1)) < 2:   # older rules: tips meant something else, upgrades are gone
		var paid := {"scanner": [500, 1100, 2000], "chair": [500, 1000, 1800], "jar": [700, 1400, 2400]}
		for id in d.get("upg", {}):
			for i in mini(int(d["upg"][id]), 3):
				d["wallet"] = int(d.get("wallet", 0)) + int(paid.get(id, [0, 0, 0])[i])
		for k in ["stars", "best", "endless_best", "upg", "style"]:
			d.erase(k)
		d["version"] = VERSION
	for k in d:
		save[k] = d[k]
	for id in ["scanner", "cheese"]:
		if not save["owned"].has(id):
			save["owned"].append(id)
	if not d.has("met"):   # nights passed before there was a book: those customers have been here
		for n in save["stars"]:
			if int(save["stars"][n]) > 0 and D.STORY.has(int(n)):
				for visit in D.STORY[int(n)]:
					meet(save, D.REGULARS[visit[0]]["look"], false, int(n))
				if int(n) == D.GHOST_NIGHT:
					meet(save, 8, false, int(n))


## Write a served customer into the book. Returns "new", "secret" or "".
static func meet(save: Dictionary, look: int, one_line: bool, story_night := 0) -> String:
	var key := str(look)
	var news := "" if save["met"].has(key) else "new"
	var m: Dictionary = save["met"].get_or_add(key, {"n": 0, "one": 0, "story": []})
	m["n"] = int(m["n"]) + 1
	if one_line:
		m["one"] = int(m["one"]) + 1
		if int(m["one"]) == need(look):
			news = "secret"
	if story_night > 0 and not m["story"].any(func(x): return int(x) == story_night):
		m["story"].append(story_night)
	if news != "":
		save["book_new"] = true
	return news


## A stamp is personal to this regular. Wallet rewards never affect night scores.
static func stamp(save: Dictionary, look: int) -> int:
	var stamps: Dictionary = save["stamps"]
	var key := str(look)
	var count := int(stamps.get(key, 0)) + 1
	stamps[key] = count
	if count % D.STAMP_GOAL == 0:
		save["wallet"] = int(save["wallet"]) + D.STAMP_REWARD
		save["book_new"] = true
	return count


## One-line beeps it takes to hear the secret.
static func need(look: int) -> int:
	return int(D.page(look).get("need", D.SECRET_AT))


static func write(path: String, save: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save))
