extends Node

const SAVE_PATH := "user://mart_save.json"
const SAVE_VERSION := 2

const MAX_HP := 5
const BASE_FEVER_DURATION := 5.0
const FEVER_MAX := 100.0

# One shift = 03:00 -> 06:00, one real second per in-game minute
const SHIFT_DURATION := 180.0
const MAX_BELT_SPEED := 295.0

const POINTS_PERFECT := 300
const POINTS_GOOD := 80

const POWER_DURATION := {"wide": 6.0, "slow": 6.0, "auto": 5.0}
const POWER_NAMES := {"wide": "와이드 레이저", "slow": "슬로우 벨트", "auto": "자동 스캔", "churu": "츄르 +1"}

# Day-by-day content. Each day unlocks one new idea on top of the previous ones.
const DAYS := [
	{"title": "첫 출근", "intro": "스캔 구역에서 바코드를 탭하면 PERFECT!\n바코드가 안 보이면 탭해서 돌리고,\n다 찍으면 봉투를 탭해서 건네요",
		"items": ["milk", "onigiri"], "barcode": 0, "throw": 0.0, "snatch": 0.0, "hidden": 0.25, "flip": 0.0,
		"cat": 0.0, "power": 0.0, "discount": 0.0, "rush": false,
		"speed": [92.0, 122.0], "interval": [1.19, 0.94], "basket": [2, 4], "target": 28000,
		"events": [], "event_count": 0},
	{"title": "고양이 등장", "intro": "NEW! 고양이가 벨트 위로 뛰어올라요\n고양이는 절대 찍지 마세요",
		"items": ["milk", "onigiri", "ramen"], "barcode": 0, "throw": 0.0, "snatch": 0.0, "hidden": 0.35, "flip": 0.0,
		"cat": 17.0, "power": 0.0, "discount": 0.0, "rush": false,
		"speed": [98.0, 138.0], "interval": [1.12, 0.86], "basket": [3, 5], "target": 30000,
		"events": [], "event_count": 0},
	{"title": "성급한 손님", "intro": "NEW! 물건을 던지는 손님 + 좀도둑\n진열대의 도둑은 탭해서 잡아요!",
		"items": ["milk", "onigiri", "ramen", "chips"], "barcode": 1, "throw": 0.18, "snatch": 0.0, "hidden": 0.45, "flip": 0.0,
		"cat": 16.0, "power": 0.0, "discount": 0.0, "rush": false,
		"speed": [104.0, 150.0], "interval": [1.08, 0.79], "basket": [3, 5], "target": 32000,
		"events": ["thief"], "event_count": 1},
	{"title": "러시아워", "intro": "NEW! 04:00 러시아워 + 파워업 캔\n가끔 정전이 돼요. 스캐너 불빛을 믿어요!",
		"items": ["milk", "onigiri", "ramen", "chips"], "barcode": 1, "throw": 0.2, "snatch": 0.0, "hidden": 0.50, "flip": 0.0,
		"cat": 15.0, "power": 0.07, "discount": 0.12, "rush": true,
		"speed": [108.0, 162.0], "interval": [1.01, 0.71], "basket": [3, 6], "target": 34000,
		"events": ["thief", "blackout"], "event_count": 2},
	{"title": "변덕쟁이 손님", "intro": "NEW! 계산 전에 물건을 빼가는 손님\n04:44에는 이상한 손님이 와요...",
		"items": ["milk", "onigiri", "ramen", "chips"], "barcode": 2, "throw": 0.2, "snatch": 0.12, "hidden": 0.55, "flip": 0.14,
		"cat": 14.0, "power": 0.07, "discount": 0.12, "rush": true,
		"speed": [114.0, 172.0], "interval": [0.97, 0.68], "basket": [4, 6], "target": 36000,
		"events": ["thief", "blackout", "ghost"], "event_count": 2},
	{"title": "바쁜 밤", "intro": "모든 손님이 바빠졌어요\n속도 UP!",
		"items": ["milk", "onigiri", "ramen", "chips"], "barcode": 2, "throw": 0.26, "snatch": 0.15, "hidden": 0.60, "flip": 0.18,
		"cat": 12.0, "power": 0.08, "discount": 0.14, "rush": true,
		"speed": [124.0, 188.0], "interval": [0.90, 0.61], "basket": [4, 7], "target": 38000,
		"events": ["thief", "blackout", "ghost"], "event_count": 3},
	{"title": "월급날", "intro": "월급날! 손님이 몰려와요\n클리어하면 철야 모드 해금",
		"items": ["milk", "onigiri", "ramen", "chips"], "barcode": 2, "throw": 0.3, "snatch": 0.16, "hidden": 0.65, "flip": 0.2,
		"cat": 11.0, "power": 0.09, "discount": 0.16, "rush": true,
		"speed": [134.0, 205.0], "interval": [0.81, 0.54], "basket": [5, 8], "target": 40000,
		"events": ["thief", "blackout", "ghost"], "event_count": 3},
]

const UPGRADE_MAX_LV := 5
const UPGRADE_DEFS := {
	"wide_scan": {"name": "정밀 스캐너", "desc": "바코드 인식 범위 +", "base_cost": 80, "growth": 1.6},
	"cat_shield": {"name": "고양이 츄르", "desc": "고양이 실수 방어 +1회", "base_cost": 100, "growth": 1.6},
	"fever_boost": {"name": "피버 부스터", "desc": "피버 충전·시간 증가", "base_cost": 90, "growth": 1.6},
	"energy_drink": {"name": "에너지 드링크", "desc": "고콤보 시 하트 회복", "base_cost": 120, "growth": 1.6},
}

signal score_changed(new_score: int, high_score: int)
signal combo_changed(new_combo: int)
signal hp_changed(new_hp: int, max_hp: int)
signal fever_changed(value: float, is_active: bool)
signal fever_started()
signal fever_ended()
signal rush_changed(is_active: bool)
signal shields_changed(count: int)
signal coins_changed(new_coins: int)
signal upgrades_changed()
signal healed_hp()
signal mission_completed(title: String, reward: int)
signal mission_progress()
signal power_changed(kind: String, time_left: float, duration: float)
signal game_over(summary: Dictionary)
signal game_reset()
signal night_event(kind: String)

# Persistent save fields
var high_score: int = 0        # best endless (철야) score
var coins: int = 0
var upgrades: Dictionary = {"wide_scan": 0, "cat_shield": 0, "fever_boost": 0, "energy_drink": 0}
var unlocked_day: int = 1
var day_stars: Dictionary = {}  # "1" -> stars
var day_best: Dictionary = {}   # "1" -> score
var endless_unlocked: bool = false
var sound_on: bool = true
var haptics_on: bool = true

# Active run state
var is_playing: bool = false
var is_paused: bool = false
var is_game_over: bool = false
var mode: String = "shift"      # "shift" or "endless"
var day: int = 1

var score: int = 0
var combo: int = 0
var max_combo: int = 0
var hp: int = MAX_HP
var cat_shields: int = 0
var scanned_count: int = 0
var perfect_count: int = 0
var good_count: int = 0
var misread_count: int = 0
var miss_count: int = 0
var cats_avoided: int = 0
var fevers_triggered: int = 0
var powerups_used: int = 0
var customers_served: int = 0
var perfect_customers: int = 0
var perfect_streak: int = 0
var elapsed_time: float = 0.0
var shift_revenue: float = 0.0
var previous_best: int = 0

var fever_gauge: float = 0.0
var is_fever: bool = false
var fever_timer: float = 0.0

var is_rush: bool = false
var power_timers: Dictionary = {}  # kind -> seconds left

var active_missions: Array[Dictionary] = []

# Night events (blackout, shoplifter, 04:44 ghost): [{"kind", "time"}], sorted by time
const EVENT_KINDS := ["thief", "blackout", "ghost"]
const GHOST_TIME := 104.0   # 04:44
var event_schedule: Array = []
var next_endless_event: float = 0.0
var thieves_caught: int = 0
var thieves_total: int = 0


func _ready() -> void:
	load_save_data()


func _process(delta: float) -> void:
	if not is_playing or is_paused or is_game_over:
		return

	elapsed_time += delta

	if is_fever:
		fever_timer -= delta
		fever_gauge = clampf((fever_timer / get_fever_duration()) * FEVER_MAX, 0.0, FEVER_MAX)
		fever_changed.emit(fever_gauge, true)
		if fever_timer <= 0.0:
			is_fever = false
			fever_timer = 0.0
			fever_gauge = 0.0
			fever_changed.emit(fever_gauge, false)
			fever_ended.emit()

	var rush_now := _is_rush_time()
	if rush_now != is_rush:
		is_rush = rush_now
		rush_changed.emit(is_rush)

	for kind in power_timers.keys():
		power_timers[kind] = float(power_timers[kind]) - delta
		var left: float = power_timers[kind]
		power_changed.emit(kind, maxf(left, 0.0), float(POWER_DURATION.get(kind, 1.0)))
		if left <= 0.0:
			power_timers.erase(kind)

	_update_night_events()

	if mode == "shift" and elapsed_time >= SHIFT_DURATION:
		_finish_shift(true)


# ---------- run lifecycle ----------
func start_shift(day_number: int, run_mode: String = "shift") -> void:
	mode = run_mode
	day = clampi(day_number, 1, DAYS.size())
	previous_best = high_score if mode == "endless" else int(day_best.get(str(day), 0))
	is_playing = true
	is_paused = false
	is_game_over = false

	score = 0
	combo = 0
	max_combo = 0
	hp = MAX_HP
	cat_shields = get_upgrade_level("cat_shield")
	scanned_count = 0
	perfect_count = 0
	good_count = 0
	misread_count = 0
	miss_count = 0
	cats_avoided = 0
	fevers_triggered = 0
	powerups_used = 0
	customers_served = 0
	perfect_customers = 0
	perfect_streak = 0
	elapsed_time = 0.0
	shift_revenue = 0.0

	fever_gauge = 0.0
	is_fever = false
	fever_timer = 0.0
	is_rush = false
	power_timers.clear()
	thieves_caught = 0
	thieves_total = 0
	_plan_night_events()

	_generate_shift_missions()

	score_changed.emit(score, previous_best)
	combo_changed.emit(combo)
	hp_changed.emit(hp, MAX_HP)
	shields_changed.emit(cat_shields)
	fever_changed.emit(fever_gauge, false)
	rush_changed.emit(false)
	game_reset.emit()


func abandon_shift() -> void:
	is_playing = false
	is_paused = false
	is_game_over = false
	power_timers.clear()


func get_config() -> Dictionary:
	return DAYS[(DAYS.size() - 1) if mode == "endless" else (day - 1)]


func has_feature(key: String) -> bool:
	var v = get_config().get(key, 0)
	if typeof(v) == TYPE_BOOL:
		return v
	return float(v) > 0.0


# 0..1 over the shift (endless keeps climbing to 2.5)
func get_progress() -> float:
	if mode == "endless":
		return minf(elapsed_time / SHIFT_DURATION, 2.5)
	return clampf(elapsed_time / SHIFT_DURATION, 0.0, 1.0)


func get_time_left() -> float:
	return maxf(SHIFT_DURATION - elapsed_time, 0.0)


func _is_rush_time() -> bool:
	if not bool(get_config().get("rush", false)):
		return false
	var t := elapsed_time
	if mode == "endless":
		return fmod(t, 45.0) > 35.0
	return (t >= 60.0 and t < 82.0) or (t >= 162.0 and t < SHIFT_DURATION)


# ---------- night events ----------
func _plan_night_events() -> void:
	event_schedule.clear()
	next_endless_event = 40.0
	if mode == "endless":
		return
	var cfg := get_config()
	var kinds: Array = cfg.get("events", []).duplicate()
	var count := int(cfg.get("event_count", 0))
	if kinds.is_empty() or count <= 0:
		return
	var picked: Array = []
	# the ghost always comes at 04:44 when it is part of the day
	if kinds.has("ghost") and count >= 2:
		picked.append({"kind": "ghost", "time": GHOST_TIME})
		count -= 1
	kinds.erase("ghost")
	# free slots away from the rush hours and the ghost, at least 22 s apart
	var slots: Array = [28.0, 44.0, 90.0, 128.0, 146.0]
	slots.shuffle()
	var used: Array = picked.map(func(e): return float(e["time"]))
	var n_new := 0
	for t in slots:
		if count <= 0:
			break
		var ok := true
		for u in used:
			if absf(float(t) - float(u)) < 22.0:
				ok = false
		if not ok:
			continue
		# every kind of the day shows up once (thief first) before any repeats
		var kind: String = kinds[n_new] if n_new < kinds.size() else kinds.pick_random()
		n_new += 1
		picked.append({"kind": kind, "time": float(t) + randf_range(-4.0, 4.0)})
		used.append(float(t))
		count -= 1
	picked.sort_custom(func(a, b): return float(a["time"]) < float(b["time"]))
	event_schedule = picked


func _update_night_events() -> void:
	if mode == "endless":
		if elapsed_time >= next_endless_event:
			next_endless_event += randf_range(32.0, 44.0)
			night_event.emit(EVENT_KINDS.pick_random())
		return
	while not event_schedule.is_empty() and elapsed_time >= float(event_schedule[0]["time"]):
		var e: Dictionary = event_schedule.pop_front()
		night_event.emit(str(e["kind"]))


## Bag handed over: 150 + up to 250 for doing it fast. Returns the points.
func register_bag(seconds: float) -> int:
	if not is_playing or is_game_over:
		return 0
	var bonus := 150 + int(round(250.0 * clampf(1.0 - seconds / 2.5, 0.0, 1.0)))
	score += bonus
	score_changed.emit(score, previous_best)
	return bonus


func register_thief(caught: bool) -> void:
	if not is_playing or is_game_over:
		return
	thieves_total += 1
	if caught:
		thieves_caught += 1
		score += 500
		score_changed.emit(score, previous_best)
		_check_missions()
	else:
		register_miss()


# Busy and calm stretches alternate through the shift instead of one flat ramp (Day 2+).
func get_pace() -> float:
	if mode == "shift" and day <= 1:
		return 1.0
	return 1.0 + 0.13 * sin(TAU * elapsed_time / 34.0 - PI * 0.5)


func get_clock_text() -> String:
	var total_mins := int(elapsed_time)
	var hour := 3 + floori(float(total_mins) / 60.0)
	var mins := total_mins % 60
	return "%02d:%02d" % [hour, mins]


# ---------- difficulty ----------
func get_belt_speed() -> float:
	var cfg := get_config()
	var sp: Array = cfg["speed"]
	var p := get_progress()
	var spd := lerpf(float(sp[0]), float(sp[1]), minf(p, 1.0))
	if p > 1.0:
		spd += (p - 1.0) * 40.0
	spd = minf(spd, MAX_BELT_SPEED)
	spd *= get_pace()
	if is_rush:
		spd *= 1.25
	if is_power_active("slow"):
		spd *= 0.55
	return spd


func get_spawn_interval() -> float:
	var iv_cfg: Array = get_config()["interval"]
	var p := get_progress()
	var iv := lerpf(float(iv_cfg[0]), float(iv_cfg[1]), minf(p, 1.0))
	if p > 1.0:
		iv -= (p - 1.0) * 0.12
	iv /= get_pace()
	if is_rush:
		iv *= 0.7
	if is_power_active("slow"):
		iv *= 1.6
	return maxf(iv, 0.38)


func get_fever_duration() -> float:
	return BASE_FEVER_DURATION + float(get_upgrade_level("fever_boost")) * 0.8


# Extra tolerance (px) around barcodes from the 정밀 스캐너 upgrade
func get_barcode_tolerance() -> float:
	# items are drawn 1.35x, so this stays about the same on screen as before
	return 3.0 + float(get_upgrade_level("wide_scan")) * 1.6


func get_scan_zone_half_width() -> float:
	return 62.0 + (26.0 if is_power_active("wide") else 0.0)


# ---------- power-ups ----------
func is_power_active(kind: String) -> bool:
	return power_timers.has(kind)


func activate_power(kind: String) -> void:
	powerups_used += 1
	if kind == "churu":
		cat_shields += 1
		shields_changed.emit(cat_shields)
	else:
		power_timers[kind] = float(POWER_DURATION[kind])
		power_changed.emit(kind, power_timers[kind], float(POWER_DURATION[kind]))
	_check_missions()


# ---------- scoring ----------
# quality: "perfect" or "good"
func register_scan(quality: String, fever_gain: float, price_usd: float, point_mult: float = 1.0) -> int:
	if not is_playing or is_game_over:
		return 0
	var is_perfect := quality == "perfect"

	combo += 1
	max_combo = maxi(max_combo, combo)
	combo_changed.emit(combo)

	if is_perfect:
		perfect_count += 1
	else:
		good_count += 1

	var base := float(POINTS_PERFECT if is_perfect else POINTS_GOOD) * point_mult
	var combo_mult := 1.0 + minf(float(floori(float(combo) / 10.0)) * 0.10, 0.50)
	var fever_mult := 2.0 if is_fever else 1.0
	var earned := int(round(base * combo_mult * fever_mult))
	score += earned
	shift_revenue += price_usd
	score_changed.emit(score, previous_best)

	var drink_lv := get_upgrade_level("energy_drink")
	if drink_lv > 0 and hp < MAX_HP:
		var combo_req := maxi(30 - drink_lv * 4, 14)
		if combo % combo_req == 0:
			hp = mini(hp + 1, MAX_HP)
			hp_changed.emit(hp, MAX_HP)
			healed_hp.emit()

	scanned_count += 1

	if not is_fever:
		var boost := 1.0 + float(get_upgrade_level("fever_boost")) * 0.18
		fever_gauge = clampf(fever_gauge + fever_gain * boost, 0.0, FEVER_MAX)
		if fever_gauge >= FEVER_MAX:
			_start_fever()
		else:
			fever_changed.emit(fever_gauge, false)

	_check_missions()
	return earned


# Tap that hit nothing scannable (item outside the scan zone, customer's hand): combo breaks, no HP loss
func register_misread() -> void:
	if not is_playing or is_game_over:
		return
	misread_count += 1
	if combo > 0:
		combo = 0
		combo_changed.emit(combo)


func register_cat_avoided() -> void:
	if not is_playing or is_game_over:
		return
	cats_avoided += 1
	_check_missions()


func register_customer_done(perfect: bool) -> void:
	customers_served += 1
	if perfect:
		perfect_customers += 1
		perfect_streak += 1
		# clean orders in a row win back a heart (every order on Day 1-2, every 2nd after)
		if perfect_streak % (1 if (mode == "shift" and day <= 2) else 2) == 0 and hp < MAX_HP and is_playing and not is_game_over:
			hp += 1
			hp_changed.emit(hp, MAX_HP)
			healed_hp.emit()
	else:
		perfect_streak = 0
	_check_missions()


func try_consume_cat_shield() -> bool:
	if cat_shields > 0:
		cat_shields -= 1
		shields_changed.emit(cat_shields)
		return true
	return false


func register_miss() -> void:
	if not is_playing or is_game_over:
		return
	miss_count += 1
	combo = 0
	combo_changed.emit(combo)
	hp = maxi(hp - 1, 0)
	hp_changed.emit(hp, MAX_HP)
	if hp <= 0:
		_finish_shift(false)


func _start_fever() -> void:
	is_fever = true
	fevers_triggered += 1
	fever_timer = get_fever_duration()
	fever_gauge = FEVER_MAX
	fever_changed.emit(fever_gauge, true)
	fever_started.emit()
	_check_missions()


# ---------- missions ----------
func _generate_shift_missions() -> void:
	var d := day if mode == "shift" else DAYS.size()
	var pool: Array[Dictionary] = [
		{"id": "perfect", "title": "PERFECT %d회", "target": 30 + d * 6, "reward": 40},
		{"id": "combo", "title": "%d 콤보", "target": 15 + d * 4, "reward": 45},
		{"id": "scan", "title": "상품 %d개 스캔", "target": 55 + d * 8, "reward": 40},
		{"id": "fever", "title": "FEVER %d회", "target": 1 if d < 4 else 2, "reward": 35},
		{"id": "clean", "title": "완벽 계산 손님 %d명", "target": 5 + d, "reward": 50},
	]
	if has_feature("cat"):
		pool.append({"id": "cat", "title": "고양이 %d번 피하기", "target": 2 + int(d / 3.0), "reward": 40})
	if has_feature("power"):
		pool.append({"id": "power", "title": "파워업 %d번 사용", "target": 2, "reward": 45})
	if mode == "shift" and get_config().get("events", []).has("thief"):
		pool.append({"id": "thief", "title": "도둑 %d명 잡기", "target": 1, "reward": 50})
	pool.shuffle()
	active_missions.clear()
	for i in range(3):
		var m: Dictionary = pool[i]
		m["title"] = str(m["title"]) % int(m["target"])
		m["progress"] = 0
		m["done"] = false
		active_missions.append(m)


func _check_missions() -> void:
	for m in active_missions:
		if m["done"]:
			continue
		match m["id"]:
			"perfect": m["progress"] = perfect_count
			"combo": m["progress"] = max_combo
			"scan": m["progress"] = scanned_count
			"fever": m["progress"] = fevers_triggered
			"clean": m["progress"] = perfect_customers
			"cat": m["progress"] = cats_avoided
			"power": m["progress"] = powerups_used
			"thief": m["progress"] = thieves_caught
		if int(m["progress"]) >= int(m["target"]):
			m["done"] = true
			mission_completed.emit(str(m["title"]), int(m["reward"]))
	mission_progress.emit()


# ---------- end of shift ----------
func _finish_shift(cleared: bool) -> void:
	is_game_over = true
	is_playing = false
	if is_rush:
		is_rush = false
		rush_changed.emit(false)
	power_timers.clear()

	var missions_done := 0
	var mission_coins := 0
	for m in active_missions:
		if m["done"]:
			missions_done += 1
			mission_coins += int(m["reward"])

	var cfg := get_config()
	var stars := 0
	if mode == "shift" and cleared:
		stars = 1
		if score >= int(cfg["target"]):
			stars += 1
		if missions_done == active_missions.size():
			stars += 1

	var is_new_record := score > previous_best and score > 0
	var unlocked_new := ""
	if mode == "endless":
		high_score = maxi(high_score, score)
	else:
		var key := str(day)
		day_best[key] = maxi(int(day_best.get(key, 0)), score)
		day_stars[key] = maxi(int(day_stars.get(key, 0)), stars)
		if cleared and day >= unlocked_day and day < DAYS.size():
			unlocked_day = day + 1
			unlocked_new = "Day %d 해금!" % unlocked_day
		if cleared and day == DAYS.size() and not endless_unlocked:
			endless_unlocked = true
			unlocked_new = "철야 모드 해금!"

	var base_coins := floori(float(score) / 300.0)
	var star_coins := stars * 15
	var total_earned := base_coins + mission_coins + star_coins
	if mode == "shift" and not cleared:
		total_earned = int(total_earned / 2.0)
	coins += total_earned
	coins_changed.emit(coins)
	save_data()

	var total_scans := perfect_count + good_count
	var acc := int(round(float(perfect_count) / float(total_scans) * 100.0)) if total_scans > 0 else 0

	game_over.emit({
		"cleared": cleared,
		"mode": mode,
		"day": day,
		"stars": stars,
		"target": int(cfg["target"]),
		"score": score,
		"best": high_score if mode == "endless" else int(day_best.get(str(day), 0)),
		"is_new_record": is_new_record,
		"scanned": scanned_count,
		"accuracy_pct": acc,
		"max_combo": max_combo,
		"customers": customers_served,
		"perfect_customers": perfect_customers,
		"revenue": shift_revenue,
		"total_coins_earned": total_earned,
		"missions": active_missions.duplicate(true),
		"missions_done": missions_done,
		"unlocked": unlocked_new,
		"clock": get_clock_text(),
	})


# ---------- upgrades ----------
func get_upgrade_level(key: String) -> int:
	return int(upgrades.get(key, 0))


func get_upgrade_cost(key: String) -> int:
	var def: Dictionary = UPGRADE_DEFS[key]
	return int(round(float(def["base_cost"]) * pow(float(def["growth"]), get_upgrade_level(key))))


func buy_upgrade(key: String) -> bool:
	if not UPGRADE_DEFS.has(key):
		return false
	if get_upgrade_level(key) >= UPGRADE_MAX_LV:
		return false
	var cost := get_upgrade_cost(key)
	if coins < cost:
		return false
	coins -= cost
	upgrades[key] = get_upgrade_level(key) + 1
	save_data()
	coins_changed.emit(coins)
	upgrades_changed.emit()
	return true


# ---------- save ----------
func save_data() -> void:
	var data := {
		"version": SAVE_VERSION,
		"high_score": high_score,
		"coins": coins,
		"upgrades": upgrades,
		"unlocked_day": unlocked_day,
		"day_stars": day_stars,
		"day_best": day_best,
		"endless_unlocked": endless_unlocked,
		"sound_on": sound_on,
		"haptics_on": haptics_on,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Failed to open save file for writing: %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(data))
	file.close()


func load_save_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	high_score = int(parsed.get("high_score", 0))
	coins = int(parsed.get("coins", 0))
	var saved_up = parsed.get("upgrades", {})
	if typeof(saved_up) == TYPE_DICTIONARY:
		for k in upgrades.keys():
			upgrades[k] = clampi(int(saved_up.get(k, 0)), 0, UPGRADE_MAX_LV)
	unlocked_day = clampi(int(parsed.get("unlocked_day", 1)), 1, DAYS.size())
	var ds = parsed.get("day_stars", {})
	if typeof(ds) == TYPE_DICTIONARY:
		day_stars = ds
	var db = parsed.get("day_best", {})
	if typeof(db) == TYPE_DICTIONARY:
		day_best = db
	endless_unlocked = bool(parsed.get("endless_unlocked", false))
	sound_on = bool(parsed.get("sound_on", true))
	haptics_on = bool(parsed.get("haptics_on", true))
