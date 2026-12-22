extends RefCounted
## The save: a small JSON file. Knows how to bring older saves up to date.

const VERSION := 2


static func fresh() -> Dictionary:
	return {"version": VERSION, "unlocked": 1, "stars": {}, "best": {}, "opening_seen": false, "haptics": true, "wallet": 0,
		"vol_music": 1.0, "vol_sfx": 1.0, "shake": true, "endless_best": 0,
		"owned": ["red", "beep"], "laser": "red", "voice": "beep",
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


static func write(path: String, save: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save))
