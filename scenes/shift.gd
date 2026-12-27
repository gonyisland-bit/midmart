extends Node2D
## Midnight Mart: Beep! - the shift.
## A customer spills their basket on the counter. Hold the screen and draw one line through every
## barcode without lifting: the longer the line, the bigger the tip. Some customers pour out so much
## that tapping is faster. Beeps without a mistake build the music up and fill the fever gauge.
## Three angry customers, or too few tips, and the night is lost.
## This file: customers, rules, nights. The rest: orders (who comes), save_file, world/ (the 3D shop), game/stage (HUD),
## game/spill (the pile), game/laser (input), game/fever, card (panels), frontend (menus).

const D := preload("res://scenes/shift_data.gd")
const Orders := preload("res://scenes/orders.gd")
const SaveFile := preload("res://scenes/save_file.gd")
const Frontend := preload("res://scenes/frontend.gd")
const ShiftAudio := preload("res://scenes/shift_audio.gd")
const Stage := preload("res://scenes/game/stage.gd")
const Spill := preload("res://scenes/game/spill.gd")
const Laser := preload("res://scenes/game/laser.gd")
const Fx := preload("res://scenes/game/fx.gd")
const Fever := preload("res://scenes/game/fever.gd")
const World := preload("res://scenes/world/world.gd")
const Goods := preload("res://scenes/world/goods.gd")
const Guide := preload("res://scenes/game/guide.gd")
const Style := preload("res://scenes/style.gd")
const Lang := preload("res://scenes/lang.gd")
const Card := preload("res://scenes/card.gd")
const Shutter := preload("res://scenes/game/shutter.gd")
const BotPlayer := preload("res://scenes/game/bot.gd")
const ENDLESS_NIGHT := 9001   # ordinary nights count 1, 2, 3... without end
const DAILY_NIGHT := 9002
const DAILY_UNLOCK := 3        # nights to clear before the daily receipt opens
const MAX_ANGRY := 3
const TWIN_PAY := 40
const NEED := 1.9              # the party gauge fills over most of a night: "fever" times this and a little
const AIR_PAY := 12            # caught before it landed
const AIR_ALL := 60
const FISH := 3               # happy customers until the cat's punch is ready
const CAT_NIGHT := 6          # the cat is a guest: this night, "fish" nights and the cat offer
const PUNCH_MOST := 7         # things it hits in one go
const HEAL_EVERY := 4         # one-line customers in a row that win a heart back
const REVIVE_COST := 300
const PAYDAY := 1000          # for the seventh night of a week
const REROLL := 50
const SAVE_FILE := "user://shift_save.json"
const SITE := "https://midmart.vercel.app"

var night: int = 1
var state: String = "menu"     # menu, card, serving, result
var phase: String = ""         # while serving: enter, play, leave
var run_id: int = 0            # guards awaits after a restart
var schedule: Array = []
var perk: String = ""          # tonight's special offer (D.PERKS)
var offers: Array = []         # the three to pick from
var hearts: int = MAX_ANGRY
var revived: bool = false
var last_tip: String = ""
var fish: int = 0              # eaten by the cat since its last punch
var punching: bool = false
var _cfg_now: Dictionary = {}
var _cfg_key: String = ""
var cust_index: int = 0        # customers so far tonight, 1-based once serving
var order: Dictionary = {}
var patience: float = 0.0
var patience_max: float = 1.0
var clock_running: bool = false
var tutorial: bool = false
var seen := {}                 # captions already shown tonight

var strokes: int = 0
var chain: int = 0
var twin_t: bool = false       # a 1+1 was scanned in this stroke: its other half pays extra
var tappy: bool = false        # flood and basket customers: lifting the finger is fine
var goofs: float = 0.0         # mistakes with this customer; three make them bang on the counter
var mistakes: int = 0
var glare_t: float = 0.0       # the laser is in their eyes
var rage_t: float = 0.0
var combo: int = 0             # beeps in a row without a mistake, across customers
var heat: float = 0.0          # fever gauge, in beeps
var fevers: int = 0            # 1 once tonight's party has been
var party_ready: bool = false  # the gauge was filled: there will be a party at closing time
var line_up: Array = []        # who went home happy so far
var last_look: int = 6         # the last happy guest, who starts the dance
var party_at: int = 0          # with which customer the gauge was filled (for the test player)
var air_all: int = 0
var air: int = 0               # caught in the air, this customer
var stall_t: float = 0.0       # how long the counter has been empty while they dig in the basket
var cust_tip: float = 0.0

var tips: int = 0
var served: int = 0
var angry: int = 0
var lines: int = 0             # customers done in one line
var streak: int = 0
var best_chain: int = 0
var sold: Array = []

var save_path: String = SAVE_FILE
var save: Dictionary = SaveFile.fresh()

var frontend: Node2D
var world: Node3D
var fever: Node
var audio: Node
var stage: Node2D
var spill: Node2D
var laser: Node2D
var fx: Node2D
var guide: Node2D
var card: Node2D
var shutter: Node2D

var pose_t: float = 0.0        # the customer is busy with a photo or a snack
var sold_now: int = 0           # beeps for this customer
var on_sale: bool = false      # started with the half-price sticker: first stroke pays double
var look: int = 0               # who is at the counter
var favor := -1
var basket_help := 0
var swapped := false
var left_first := false
var favor_done := false
var assisted := false
var test_seed := 0
var bot: bool = false          # -- --bot (see game/bot.gd)
var shots_dir: String = ""


func _ready() -> void:
	randomize()
	bot = OS.get_cmdline_user_args().has("--bot")
	Lang.install()
	if bot:   # the test bot never touches the player's save
		save_path = "user://shift_save_bot_%d.json" % OS.get_process_id()
	load_game()
	for k in D.ITEMS:   # build the toys now, so nothing hitches when it first drops in
		Goods.mesh(k["id"])
	Goods.mesh("phone")
	world = World.new()
	add_child(world)
	audio = ShiftAudio.new()
	add_child(audio)
	var cam := Camera2D.new()
	cam.position = Vector2(180, 320)
	cam.ignore_rotation = false
	add_child(cam)
	fx = Fx.new()
	fx.cam = cam
	fx.world = world
	spill = Spill.new()
	spill.world = world
	guide = Guide.new()
	guide.spill = spill
	spill.add_child(guide)
	spill.moved.connect(_on_moved)
	spill.added.connect(_on_added)
	spill.acted.connect(_on_acted)
	laser = Laser.new()
	laser.world = world
	guide.laser = laser
	laser.pressed.connect(_on_pressed)
	laser.swept.connect(_on_swept)
	laser.lifted.connect(_on_lifted)
	stage = Stage.new()
	stage.fx = fx
	stage.world = world
	stage.build(spill, laser)
	stage.pause_pressed.connect(_pause)
	add_child(stage)
	frontend = Frontend.new()
	frontend.main = self
	add_child(frontend)
	shutter = Shutter.new()
	shutter.frontend = frontend
	add_child(shutter)
	card = Card.new()
	card.frontend = frontend
	card.theme_ui = frontend.theme_ui
	add_child(card)
	fever = Fever.new()
	fever.main = self
	add_child(fever)
	apply_settings()
	if bot:
		var b: Node = BotPlayer.new()
		b.main = self
		add_child(b)
	audio.start()
	stage.show_play(false)
	frontend.show_title()


# ---------------------------------------------------------------- nights

func is_story() -> bool:
	return night <= D.NIGHTS.size()


func is_night() -> bool:
	return night < ENDLESS_NIGHT


## Tonight's numbers, with the special offer worked in.
func _cfg() -> Dictionary:
	var key := "%d %s %d" % [night, perk, int(save["fails"])]
	if key != _cfg_key:
		_cfg_key = key
		_cfg_now = (D.DAILY if night == DAILY_NIGHT else (D.ENDLESS if night == ENDLESS_NIGHT else D.night(night))).duplicate()
		if is_night():   # stuck on a night? everyone quietly waits a little longer, up to a third
			_cfg_now["patience"] *= 1.0 + 0.11 * mini(int(save["fails"]), 3)
		match perk:
			"hourglass": _cfg_now["patience"] *= 1.3
			"gold": _cfg_now["gold"] = 0.6
			"pair": _cfg_now["pair"] = 0.9
			"cat": _cfg_now["fish"] = maxi(1, int(_cfg_now.get("fish", FISH)) - 1)
			"boxes": _cfg_now["items"] += Vector2i(2, 2)
	return _cfg_now


func _night_name() -> String:
	return "NIGHT %d" % night if is_night() else tr(str(_cfg()["title"]))


func week_of(n: int) -> int:
	return (n - 1) / 7


## Intro card: title, the boss's note, what is new tonight, and three special offers to pick from.
func show_night_intro(n: int) -> void:
	_stop()
	night = n
	perk = ""
	state = "card"
	if n == DAILY_NIGHT:   # the same offer for everybody
		perk = D.PERKS[absi(hash(today() + "perk")) % D.PERKS.size()]["id"]
	_dress_shop()
	_deal()
	_intro_card()


func _dress_shop() -> void:
	world.theme(week_of(night) if is_night() else (absi(hash(today())) if night == DAILY_NIGHT else week_of(int(save["unlocked"]))))


func _deal() -> void:
	offers = []
	if night >= 2 and night != DAILY_NIGHT:
		var has: int = _cfg().get("fish", 0)   # the cat first comes on night 6, and one fish is the least it takes
		var all := D.PERKS.filter(func(p): return p["id"] != "cat" or (night >= CAT_NIGHT and has != 1))
		all.shuffle()
		offers = all.slice(0, 3)


func _intro_card() -> void:
	var c := _cfg()
	var info := ""
	if is_night():
		info = tr("손님 %d명 · 팁 목표 $%d") % [c["customers"], c["goals"][0]]
	elif night == ENDLESS_NIGHT:
		info = tr("최고 기록 %d명") % int(save["endless_best"])
	else:
		info = tr("%s · 오늘 최고 $%d") % [today(), daily_best()]
	frontend.backdrop()
	var rows := [
		[_night_name() if is_night() else tr("보너스"), 13, Style.SOFT],
		[c["title"], 25, Style.INK],
		[c["tag"], 15, Color(0.88, 0.14, 0.5)]]
	if is_story() or offers.is_empty():
		rows.append([tr("사장님: ") + tr(str(c["note"])), 13, Style.SOFT.darkened(0.25)])
	rows.append([info, 13, Style.INK])
	if offers.is_empty():
		if perk != "":
			var p: Dictionary = D.PERKS.filter(func(x): return x["id"] == perk)[0]
			rows.append([tr("오늘의 행사: ") + tr(p["name"]) + " · " + tr(p["desc"]).replace("\n", " "), 13, Color(0.88, 0.14, 0.5)])
		card.open(rows, [["출근!", func(): start_night(night)], ["홈으로", to_menu]], str(c["icon"]))
		return
	rows.append(["오늘의 행사, 하나만 골라요!", 15, Style.INK])
	card.open(rows, [[tr("다시 뽑기 $%d") % REROLL, _reroll], ["홈으로", to_menu]], str(c["icon"]), offers, choose)


func _reroll() -> void:
	if int(save["wallet"]) < REROLL:
		SoundManager.play_misread()
		return
	save["wallet"] = int(save["wallet"]) - REROLL
	save_game()
	SoundManager.play_whoosh()
	_deal()
	_intro_card()


func choose(id: String) -> void:
	perk = id
	SoundManager.play_buy()
	start_night(night)


func start_night(n: int) -> void:
	_stop()
	night = n
	state = "serving"
	frontend.hide_all()
	tips = 0
	served = 0
	angry = 0
	lines = 0
	streak = 0
	combo = 0
	heat = 0.0
	fevers = 0
	party_ready = false
	line_up.clear()
	air_all = 0
	party_at = 0
	best_chain = 0
	cust_index = 0
	sold.clear()
	seen.clear()
	revived = false
	fish = 0
	punching = false
	hearts = MAX_ANGRY + int(perk == "heart")
	if perk == "rocket":
		heat = _need() * 0.4
	spill.bonus = 11.0 if perk == "magnet" else (6.0 if perk == "giant" else 0.0)
	spill.size = 1.28 if perk == "giant" else 1.0
	spill.floaty = perk == "moon"
	_dress_shop()
	stage.reset_tips()
	_show_fish()
	stage.show_play(true)
	laser.style = str(save["laser"])
	world.hold(str(save["gun"]))
	world.cat.dress(str(save["cat"]))
	laser.enabled = true
	if bot and test_seed:
		seed(test_seed + night * 137)
	schedule = Orders.schedule(night, int(_cfg()["customers"]))
	_mood_up()
	stage.customers([], _crowd_size())
	stage.set_hud(_night_name(), hearts, 0, _cfg()["goals"])
	var my := run_id
	shutter.write(_night_name(), "영업 시작!", _promise())
	shutter.shut()
	SoundManager.play_chime()
	await _wait(1.0)
	if my != run_id:
		return
	SoundManager.play_whoosh()
	shutter.rise()
	await _wait(0.45)
	if my == run_id:
		_next_customer()


## What the night asks for, in one line.
func _promise() -> String:
	var c := _cfg()
	if night == ENDLESS_NIGHT:
		return tr("화난 손님 %d명이면 문 닫아요") % hearts
	if (c["goals"] as Array).is_empty():
		return tr("손님 %d명") % c["customers"]
	return tr("손님 %d명 · 팁 $%d이면 통과") % [c["customers"], c["goals"][0]]


## 0 when nobody knows how many will come.
func _crowd_size() -> int:
	return 0 if night == ENDLESS_NIGHT else int(_cfg()["customers"])


## The night is over: the shutter comes down before the receipt.
func _close_shop() -> void:
	var my := run_id
	var walked := angry >= hearts
	state = "serving"
	phase = "leave"
	laser.cancel()
	laser.enabled = false
	stage.caption("")
	stage.hush()
	await _wait(0.25)
	if my != run_id:
		return
	shutter.write(_night_name(), "오늘은 여기까지" if walked else "영업 끝!", tr("손님 %d명이 웃으며 갔어요") % served)
	shutter.fall()
	SoundManager.play_whoosh()
	await _wait(0.5)
	if my != run_id:
		return
	if not walked:
		SoundManager.play_chime()
	await _wait(1.0)
	if my == run_id:
		_end_night()


## Drop whatever is going on (restart, menu, end of the night).
func _stop() -> void:
	run_id += 1
	get_tree().paused = false
	phase = ""
	clock_running = false
	if fever.on:
		fever.stop()
	laser.enabled = false
	laser.cancel()
	fx.beep_clear()
	spill.clear()
	guide.on = false
	stage.customer_gone()
	stage.set_dark(false)
	stage.patience(-1.0)
	stage.caption("")
	stage.show_play(false)
	audio.heat = 0.0
	world.party_to = 0.0
	world.crowd = 0.0
	world.customer.energy = 0.0
	world.cat.energy = 0.0
	world.cat.visible = false
	shutter.gone()
	card.close()


func to_menu() -> void:
	_stop()
	state = "menu"
	frontend.show_menu()


func _pause() -> void:
	if state != "serving" or get_tree().paused:
		return
	SoundManager.play_ui_click()
	laser.cancel()
	_end_stroke()
	get_tree().paused = true
	card.open([["일시정지", 24, Style.INK], [str(_cfg()["title"]), 13, Style.SOFT]], [
		["계속하기", func():
			card.close()
			get_tree().paused = false],
		["처음부터", func(): start_night(night)],
		["홈으로", to_menu],
	])


## Leaving the tab / app pauses, so customers don't get angry while you're away.
func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED) and not bot and card:
		_pause()


func _wait(sec: float) -> Signal:
	return get_tree().create_timer(sec, false).timeout


# ---------------------------------------------------------------- customers

func _who_name() -> String:
	if order["ghost"]:
		return "???"
	if order["king"]:
		return "왕손님"
	return str(order["reg"].get("name", "손님"))


func _next_customer() -> void:
	if cust_index >= int(_cfg()["customers"]):
		if party_ready and fevers == 0:   # the last one left in a huff: somebody comes back to dance
			var now := run_id
			await stage.customer_in(last_look, false).finished
			if now != run_id:
				return
			await _party()
			if now != run_id:
				return
		_close_shop()
		return
	var my := run_id
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today()) + cust_index * 7919 if night == DAILY_NIGHT else randi()
	if bot and test_seed and night != DAILY_NIGHT:
		rng.seed = test_seed + night * 137 + cust_index * 7919
	order = Orders.make(cust_index, night, _cfg(), schedule, rng)
	cust_index += 1
	phase = "enter"
	air = 0
	strokes = 0
	chain = 0
	twin_t = false
	cust_tip = 0.0
	goofs = 0.0
	mistakes = 0
	rage_t = 0.0
	glare_t = 0.0
	pose_t = 0.0
	on_sale = false
	sold_now = 0
	stall_t = 0.4
	tappy = order["flood"] or order["basket"] or order["crowd"]
	tutorial = night == 1 and cust_index == 1
	basket_help = 0
	swapped = false
	left_first = false
	favor_done = false
	assisted = false
	favor = int(order["reg"].get("look", -1))
	# A special night can override the guest's usual way of placing goods.
	if not D.FAVORS.has(favor) or (order["style"] != order["reg"].get("style", "spill") and not (favor == 2 and order["toss"])):
		favor = -1
	_update_hud()
	look = order["reg"].get("look", order["who"].get("look", 6))
	world.friends_on = order["crowd"] and not order["king"]
	if cust_index == _crowd_size() and not order["king"]:
		fx.big_text("마지막 손님!", 330, Color(1, 0.85, 0.35), 40)
		SoundManager.play_chime()
	await stage.customer_in(look, order["ghost"], order["king"]).finished
	if my != run_id:
		return
	var who: Dictionary = order["who"]
	var habit: String = " · " + tr(str(order["reg"]["habit"])) if order["reg"].has("habit") else ""
	match str(who["kind"]):
		"story": stage.say(tr(_who_name()) + habit, order["reg"]["story"][night][0])
		"regular": stage.say(tr(_who_name()) + habit, order["reg"]["lines"].pick_random())
		"ghost": stage.say("???", D.GHOST_LINES[0])
		"king":
			stage.say("왕손님", D.KING_LINES[0])
			SoundManager.play_fever()
			fx.big_text("왕손님 등장!", 330, Color(1, 0.85, 0.35), 40)
		_: stage.say("손님", D.RANDOM_ARRIVE.pick_random())
	if order["ghost"] or (order["dark"] and night in [5, 6]):
		SoundManager.play_ghost()
	stage.set_dark(order["dark"])
	var caption := _pick_caption()
	if favor >= 0:
		var favor_goal: String = D.FAVORS[favor][0]
		if favor == 2 and not order["toss"]:
			favor_goal = "게이지 절반 전에 한 줄"
		if favor == 4 and order["sale"]:
			favor_goal = "게이지 절반 전에 한 줄"
		var task := tr(favor_goal) + "  +$%d" % D.FAVOR_TIP
		if caption.is_empty() or order["toss"]:
			caption = task
		else:
			stage.request(task)
	stage.caption(caption)
	spill.spill(order, order["seed"])
	spill.moving = true
	SoundManager.play_whoosh()
	patience_max = order["patience"]
	if is_night() and night >= 3 and not order["basket"]:
		patience_max *= 1.0 - 0.025 * mini(night - 2, 5)
	patience = patience_max
	stage.patience(1.0)
	clock_running = false
	guide.on = tutorial
	phase = "play"


func _pick_caption() -> String:
	if tutorial:
		return "손을 떼지 말고 셋을 이어요"
	if _cat_ready() and not seen.has("punch"):
		seen["punch"] = true
		return "고양이를 톡! 한꺼번에 찍어 줘요"
	for key in D.CAPTIONS:
		if order[key] and not seen.has(key):
			seen[key] = true
			return D.CAPTIONS[key]
	return ""


# ---------------------------------------------------------------- scanning

func _on_pressed(at: Vector2) -> void:
	if punching:
		return
	if phase == "play" and _fish_need() > 0 and at.distance_to(Vector2(40, 300)) < 44.0:
		_tap_cat()
		return
	if not tappy:
		chain = 0
	twin_t = false
	spill.stroke_over()
	if phase == "play" and spill.poke_basket(at):
		basket_help += 1
		clock_running = true   # helping out cheers them up
		patience = minf(patience_max, patience + patience_max * 0.06)
		fx.float_text(Spill.BASKET + Vector2(26, -34), "♥", Color(1, 0.45, 0.65), 24)
		SoundManager.haptic(12)


func _on_swept(from: Vector2, to: Vector2) -> void:
	if punching:
		return
	if phase == "play" or phase == "fever":
		if to.distance_to(world.face_point()) < 48.0 and glare_t <= 0.0 and not order["toss"] and not order["whim"]:   # things fly past their face
			_glare(to)
		spill.sweep(from, to, _touched)


## The laser ran onto something. Returns false when that ends the stroke.
func _touched(p: Node2D, at: Vector2) -> bool:
	if phase == "fever":
		if p:
			fever.hit(p)
		return true
	if p.bad:
		return _cut(at, "그건 제 휴대폰인데요!", 0.16)
	if p.shy:
		SoundManager.play_fizz()
		SoundManager.haptic(20)
		fx.spark(p.position, Color(1, 0.95, 0.85))
		fx.float_text(p.position + Vector2(0, -46), "치이익!", Color(1, 0.8, 0.75), 20)
		spill.flee(p)
		return true
	if p.air:
		air += 1
		air_all += 1
		cust_tip += AIR_PAY
		fx.float_text(p.position + Vector2(0, -74), tr("공중 삑! +$%d") % AIR_PAY, Color(0.55, 0.95, 1), 19)
		SoundManager.play_pop()
	if favor == 4 and sold_now == 0:
		left_first = not spill.items.any(func(other): return not other.bad and other.position.x < p.position.x)
	spill.take(p)
	if p.sale and sold_now == 0:
		on_sale = true
		fx.float_text(p.position + Vector2(0, -72), "첫 줄 팁 2배!", Color(1, 0.5, 0.55), 20)
	sold_now += 1
	if p.kind.has("gold"):
		heat += _need() * float(p.kind["gold"]) * 0.6
		fx.confetti()
		fx.float_text(p.position + Vector2(0, -72), "황금! 게이지 쑥!", Color(1, 0.88, 0.35), 21)
		SoundManager.play_buy()
	sold.append([p.kind["name"], p.kind["price"]])
	chain += 1
	combo += 1
	# Long swipes build the party. A flood cannot fill the gauge by itself.
	if not punching:
		heat += (0.68 if chain <= 10 else 0.18) if tappy else (0.45 if chain == 1 else 1.25 + 0.32 * mini(chain, 5))
	best_chain = maxi(best_chain, chain)
	laser.chain = chain
	laser.kick()
	if not tappy and not punching:
		laser.mark_scan(p.position, at)
	clock_running = not tutorial   # the very first customer waits as long as you need
	if tutorial and sold_now == 1:
		stage.hush()
	var tune: Array = _cfg()["tune"]
	SoundManager.play_note(tune[(chain - 1) % tune.size()] + (12 if chain > tune.size() and chain <= tune.size() * 2 - 3 else 0), save["voice"])
	var last: bool = not p.twin and spill.left() == 0
	if not last:
		SoundManager.haptic(mini(8 + chain * 2, 18))
	fx.ring(p.position, laser.color(), 26.0 + mini(chain, 6) * 3.0, 0.2)
	fx.spark(p.position, laser.color().lightened(0.3))
	if not last and not order["basket"]:
		fx.chain_badge(chain, laser.color())
	if p.twin:
		twin_t = true
		spill.second_half(p)
	elif p.second and twin_t:
		twin_t = false
		var pay := TWIN_PAY * (2 if perk == "pair" else 1)
		cust_tip += pay
		fx.float_text(p.position + Vector2(0, -72), "1+1! +$%d" % pay, Color(1, 0.83, 0.3), 22)
		SoundManager.play_coin()
	if perk == "coins" and combo % 10 == 0:
		cust_tip += 40
		fx.float_text(p.position + Vector2(0, -92), tr("%d콤보! +$40") % combo, Color(1, 0.83, 0.3), 21)
		SoundManager.play_coin()
	_mood_up()
	if spill.left() == 0:
		_paid()
		return false
	return true


## Click! Something is somewhere else now.
func _on_moved(p: Node2D) -> void:
	swapped = true
	pose_t = 0.75
	world.customer.pose = "selfie"
	world.customer.mood("happy")
	world.customer.anger(0.0)
	fx.flash(Color(1, 1, 1, 0.28))
	fx.ring(p.position, Color(1, 0.75, 0.95), 40.0, 0.3)
	SoundManager.play_shutter()
	if randf() < 0.4:
		stage.say(_who_name(), D.SNAP.pick_random())


## 0 when the cat is not here tonight.
func _fish_need() -> int:
	return int(_cfg().get("fish", 0))


func _cat_ready() -> bool:
	return _fish_need() > 0 and fish >= _fish_need()


func _show_fish() -> void:
	stage.cat_meter(fish, _fish_need())


## Every happy customer leaves a fish for the cat.
func _feed_cat() -> void:
	var my := run_id
	if fish >= _fish_need():
		return
	stage.feed(func():
		if my != run_id:
			return
		fish += 1
		_show_fish()
		if fish >= _fish_need():
			SoundManager.play_meow()
			SoundManager.haptic(30)
		else:
			SoundManager.play_pop())


func _tap_cat() -> void:
	if _cat_ready() and spill.left() > 0:
		_punch()
		return
	world.cat.squash()   # not hungry for work yet
	world.cat.happy = 0.8
	SoundManager.play_meow()
	fx.float_text(Vector2(52, 226), "♥" if _cat_ready() else tr("생선 %d마리 더!") % (_fish_need() - fish), Color(1, 0.65, 0.8), 15)


## The cat dashes from thing to thing and beeps them all. It never breaks your line.
func _punch() -> void:
	var my := run_id
	punching = true
	assisted = true
	fish = 0
	_show_fish()
	guide.on = false
	stage.caption("냥펀치!")
	SoundManager.play_meow()
	SoundManager.haptic(40)
	var at := Vector2(40, 338)
	for i in PUNCH_MOST:
		var todo: Array = spill.items.filter(func(p): return not p.bad and (p.landed() or p.second))
		if todo.is_empty():
			break
		todo.sort_custom(func(a, b): return a.position.distance_to(at) < b.position.distance_to(at))
		var p: Node2D = todo[0]
		p.vel = Vector2.ZERO
		at = p.position
		world.cat.leap(world.at(at + Vector2(0, 16)), 0.13, 0.5)
		await _wait(0.14)
		if my != run_id:
			return
		if phase != "play" or not is_instance_valid(p) or not spill.items.has(p):
			break
		p.shy = false
		fx.ring(at, Color(1, 0.85, 0.35), 52.0, 0.25)
		SoundManager.play_pop()
		_touched(p, at)
		if phase != "play":
			break
	if phase == "play" and not tappy:
		_end_stroke()
	punching = false
	stage.caption("")
	world.cat.leap(world.at(world.CAT_AT), 0.34, 1.2)
	world.cat.happy = 1.5


func _on_added(p: Node2D) -> void:
	SoundManager.play_whoosh()
	if order["sneak"]:
		pose_t = 0.6
		world.customer.pose = "give"
		world.customer.mood("happy")
		stage.say(_who_name(), D.SNEAK.pick_random())


## They put things down one after another, in their own way.
func _on_acted(what: String, p: Node2D) -> void:
	match what:
		"drip":
			world.customer.pose = "give"
			pose_t = 0.3
			SoundManager.play_pop()
		"tease", "snatch":
			world.customer.pose = "give"
			pose_t = 0.7
			SoundManager.play_boing()
			if what == "snatch":
				fx.float_text(p.position + Vector2(0, -40), "쏙!", Color(1, 0.75, 0.9), 20)
			if randf() < 0.45:
				stage.say(_who_name(), (D.TEASE if what == "tease" else D.SNATCH).pick_random())
		"toss":
			world.customer.pose = "happy"
			world.customer.mood("happy")
			pose_t = 0.6
			SoundManager.play_whoosh()
			stage.hush()   # nothing may hide what flies
			if randf() < 0.35:
				fx.float_text(Vector2(180, 118), D.TOSS.pick_random(), Color(1, 0.95, 0.8), 20)


func _need() -> float:
	return float(_cfg()["fever"]) * (NEED + 0.08 * mini(night, 7))


## Combo and gauge drive the music, the customer's groove and the dancers in the back.
func _mood_up() -> void:
	var need := _need()
	if heat >= need and not party_ready and fevers == 0:
		party_ready = true
		fx.big_text("마감 파티 확정!", 106, Color(1, 0.7, 0.9), 23)
		fx.confetti()
		SoundManager.play_buy()
	if party_ready and bot and party_at == 0:
		party_at = cust_index
	if party_ready:   # won is won
		heat = need
	stage.combo = combo
	stage.heat = heat / need
	audio.heat = clampf((combo - 3) / 5.0, 0.0, 1.0) + clampf((combo - 14) / 10.0, 0.0, 1.0)
	world.customer.energy = clampf(combo / 14.0, 0.0, 1.0)
	world.cat.energy = world.customer.energy
	world.crowd = 0.7 * clampf((heat / need - 0.7) / 0.3, 0.0, 1.0) if fevers == 0 else 0.0   # they wait in the back


## A mistake: the customer minds, the music drops back.
func _goof(cost: float, weight: float) -> void:
	patience -= patience_max * cost
	streak = 0
	combo = 0
	mistakes += 1
	heat = maxf(0.0, heat - 6.0 * weight)
	goofs += weight
	_mood_up()
	if goofs >= 3.0 and phase == "play":
		_rage()


## Something that must not be scanned: the stroke ends here.
func _cut(at: Vector2, why: String, cost: float) -> bool:
	laser.finish_line(false)
	SoundManager.play_misread()
	SoundManager.haptic(40)
	fx.shake(0.4)
	fx.float_text(at + Vector2(0, -44), why, Color(1, 0.55, 0.5), 18)
	_end_stroke()
	_goof(cost, 1.0)
	return false


## The laser hits the customer's face. During the fever they love it.
func _glare(at: Vector2) -> void:
	glare_t = 1.0
	world.customer.kick()
	SoundManager.play_boing()
	if phase == "fever":
		fx.float_text(at, "꺄아~!", Color(1, 0.6, 0.9), 22)
		return
	if order["ghost"]:
		fx.float_text(at, "...?", Color(0.8, 0.95, 1), 22)
		return
	stage.mood("shield")
	stage.say(_who_name(), D.GLARE.pick_random())
	_goof(0.05, 1.0)


## Three mistakes: a fist on the counter, and everything jumps to another place.
func _rage() -> void:
	goofs = 0.0
	rage_t = 1.8
	glare_t = 0.0
	stage.mood("angry")
	stage.say(_who_name(), D.RAGE.pick_random())
	fx.big_text("쾅!", 330, Color(1, 0.4, 0.35), 54)
	fx.shake(0.8)
	SoundManager.play_thud()
	SoundManager.haptic(80)
	spill.jolt()


func _on_lifted() -> void:
	if not tappy and phase == "play":
		if tutorial and chain > 0:
			stage.caption("남은 바코드도 쭉 긁어요")
		_end_stroke()


## A finished stroke pays the square of its length; where tapping is fine, every beep pays the same.
func _end_stroke() -> void:
	fx.beep_clear()
	laser.chain = 0
	if chain == 0:
		return
	if not punching:   # the cat's work is free
		strokes += 1
	var pay := chain * chain * 3
	if tappy:
		pay = (mini(chain, 10) * 7 + maxi(chain - 10, 0) * 4) * (2 if perk == "glove" else 1)
	elif chain >= 3:
		pay += 4 * (chain - 2)
	if on_sale and strokes <= 1:
		pay *= 2
	cust_tip += pay
	if chain > 1 and phase == "play":
		fx.float_text(Vector2(180, 314), "+$%d" % pay, Color(1, 0.85, 0.42), 18)
	chain = 0


func _fulfilled(one: bool, left: float) -> bool:
	if favor < 0 or assisted or mistakes > 0:
		return false
	match favor:
		0, 1: return one and left >= 0.5
		2: return air >= 2 if order["toss"] else one and left >= 0.5
		4: return one and (left >= 0.5 if order["sale"] else left_first)
		5: return basket_help >= 2
		10: return one and not swapped
	return one


func _paid() -> void:
	phase = "leave"
	clock_running = false
	guide.on = false
	_end_stroke()
	var left := clampf(patience / patience_max, 0.0, 1.0)
	var one := strokes <= 1 and mistakes == 0
	laser.finish_line(one and not tappy and not punching)
	SoundManager.haptic(32 if one else 14)
	var note := ""
	if one:
		lines += 1
		streak += 1
		cust_tip += (12 if tappy else 20) + 10 * mini(streak - 1, 4)
		note = tr("싹쓸이!") if tappy else tr("한 줄 삑!")
		if angry > 0 and streak % HEAL_EVERY == 0:
			angry -= 1
			fx.float_text(Vector2(270, 60), "♥ +1", Color(1, 0.45, 0.65), 30)
			fx.float_text(Vector2(180, 230), "하트 회복!", Color(1, 0.6, 0.78), 22)
			SoundManager.play_buy()
		if streak > 1:
			note += " x%d" % streak
		heat += 1.0 if tappy else 4.0
		if streak % 3 == 0:
			fx.confetti()
		SoundManager.play_line()
		if not bot:
			fx.hit_stop(0.06)
	else:
		streak = 0
		SoundManager.play_coin()
	if order["toss"] and air > 0 and air == order["kinds"].size():
		cust_tip += AIR_ALL
		fx.float_text(Vector2(180, 330), tr("전부 공중에서! +$%d") % AIR_ALL, Color(0.55, 0.95, 1), 22)
		fx.confetti()
	var quick := int(maxf(0.0, left - 0.35) * mini(order["kinds"].size(), 6) * 8.0)
	var total := int(round((cust_tip + quick) * float(order["reg"].get("tip", 2.0 if order["king"] else 1.0)) * {"giant": 1.15, "moon": 1.4}.get(perk, 1.0)))
	favor_done = _fulfilled(one, left)
	if favor_done:
		total += D.FAVOR_TIP
		var count := SaveFile.stamp(save, favor)
		var reward := count % D.STAMP_GOAL == 0
		var msg := tr("도장 3개 · 지갑 +$200") if reward else tr("도장 %d/3") % (count % D.STAMP_GOAL)
		fx.float_text(Vector2(180, 282), msg, Style.GOLD, 17)
	tips += total
	served += 1
	line_up.append(true)
	stage.customers(line_up, _crowd_size())
	last_look = look if not order["ghost"] else last_look
	stage.set_dark(false)
	stage.patience(-1.0)
	stage.caption("")
	stage.mood("happy")
	if note != "":
		fx.line_finish(note, total, spill.area.get_center().y - 48.0)
	stage.hush()
	last_tip = "" if one else "+$%d" % total + ("  " + tr("(빨라요!)") if left > 0.7 else "")
	var night_story: int = night if order["ghost"] or order["who"]["kind"] == "story" else 0
	match SaveFile.meet(save, 8 if order["ghost"] else look, one, night_story):
		"new": _book_news("도감에 새 손님!")
		"secret": _book_news("숨은 이야기 발견!")
	spill.clear_leftovers()
	_mood_up()
	_update_hud()
	_goodbye(true)


func _book_news(text: String) -> void:
	save_game()
	await get_tree().create_timer(1.6).timeout   # after the tip has been read
	fx.float_text(Vector2(180, 480), "♥ " + tr(text), Color(1, 0.62, 0.78), 20)


func _goodbye(happy: bool) -> void:
	var my := run_id
	var who: Dictionary = order["who"]
	var ghost: bool = order["ghost"]
	var story: bool = happy and (ghost or who["kind"] == "story")
	await _wait(0.42)   # the last thing has to drop into the bag first
	if my != run_id:
		return
	if happy:
		if party_ready and fevers == 0 and not ghost and (night == ENDLESS_NIGHT or cust_index >= _crowd_size()):
			await _party()
			if my != run_id:
				return
			stage.mood("happy")
		world.hand_over()
		await _wait(0.3)
		if my != run_id:
			return
		stage.tips = tips   # the money comes when the bag goes over
		if last_tip != "":
			fx.big_text(last_tip, 428, Color(1, 0.88, 0.42), 27)
		SoundManager.play_coin()
		_feed_cat()
	var farewell: String = D.GHOST_LINES[1] if ghost and happy else (D.KING_LINES[1] if order["king"] and happy else (order["reg"]["story"][night][1] if story else (D.LINES_HAPPY if happy else D.LINES_ANGRY).pick_random()))
	if happy and favor_done and not story:
		farewell = D.FAVORS[favor][1]
	stage.say(_who_name(), farewell)
	await _wait(1.5 if story else (0.68 if happy and favor_done else 0.45))
	if my != run_id:
		return
	await stage.customer_out(happy, ghost).finished
	if my != run_id:
		return
	if angry < hearts:
		_next_customer()
	elif not _offer_revive():
		_close_shop()


## Out of hearts: once a night you may go on. Free once a day, then it costs tips.
func _offer_revive() -> bool:
	var free: bool = str(save["revive_day"]) != today()
	if revived or bot or night == DAILY_NIGHT or (not free and int(save["wallet"]) < REVIVE_COST):
		return false
	state = "card"
	SoundManager.play_miss()
	card.open([["하트가 다 떨어졌어요", 21, Style.INK], ["하트 하나를 받고 여기서부터 이어 할 수 있어요", 14, Style.SOFT],
		[tr("받은 팁 $%d · 손님 %d명") % [tips, served], 14, Color(0.88, 0.14, 0.5)]],
		[[tr("이어하기 (오늘 1번 공짜)") if free else tr("이어하기 $%d") % REVIVE_COST, _revive.bind(free)], ["가게 닫기", func():
			card.close()
			_close_shop()]], "heart")
	return true


func _revive(free: bool) -> void:
	revived = true
	state = "serving"
	if free:
		save["revive_day"] = today()
	else:
		save["wallet"] = int(save["wallet"]) - REVIVE_COST
	save_game()
	card.close()
	angry = hearts - 1
	SoundManager.play_line()
	fx.confetti()
	_update_hud()
	_next_customer()


## Closing time and the gauge was filled: the one dance of the night, with the last guest.
func _party() -> void:
	fevers = 1
	party_ready = false
	phase = "fever"
	stage.combo = 0
	fever.start()
	await fever.over
	phase = "leave"
	heat = 0.0
	fx.big_text(tr("파티 +$%d") % fever.earned, 500, Color(1, 0.88, 0.42), 36)
	fx.confetti()
	SoundManager.play_line()
	stage.gauge(false)
	_mood_up()
	await _wait(0.7)


func _walk_out() -> void:
	phase = "leave"
	clock_running = false
	angry += 1
	line_up.append(false)
	stage.customers(line_up, _crowd_size())
	streak = 0
	combo = 0
	chain = 0
	_mood_up()
	laser.cancel()
	fx.beep_clear()
	laser.chain = 0
	guide.on = false
	spill.clear()
	stage.mood("angry")
	stage.set_dark(false)
	stage.patience(-1.0)
	stage.caption("")
	fx.big_text("손님이 화났어요!", 340, Color(1, 0.5, 0.45), 26)
	fx.float_text(Vector2(270, 60), "♥ -1", Color(1, 0.4, 0.45), 28)
	if angry == 1:
		fx.float_text(Vector2(180, 424), tr("한 줄 삑 %d번 연속이면 하트 회복") % HEAL_EVERY, Color(1, 0.75, 0.85), 15)
	SoundManager.play_miss()
	_update_hud()
	_goodbye(false)


func _process(delta: float) -> void:
	if frontend == null:
		return
	stage.layout(frontend.top_y())
	laser.bottom = frontend.bottom_y()
	spill.area.end.y = clampf(laser.bottom - 124.0, 508.0, 590.0)
	if not get_tree().paused:
		world.beat = audio.beat
	if state != "serving" or phase not in ["play", "fever"]:
		return
	glare_t = maxf(0.0, glare_t - delta)
	if phase == "fever":
		return
	rage_t = maxf(0.0, rage_t - delta)
	pose_t = maxf(0.0, pose_t - delta)
	if not clock_running and not tutorial and spill.settled():
		clock_running = true
	var stalling: bool = spill.stalling()
	if stalling:   # their own slowness never counts against you; the basket asks to be tapped
		stall_t += delta
		if stall_t > 0.7 and order["basket"]:
			stall_t = 0.0
			world.kick_basket()
			fx.float_text(Spill.BASKET + Vector2(0, -44), "톡톡!", Color(1, 0.9, 0.5), 22)
	if clock_running:
		if not stalling and not punching:
			patience -= delta
		var r := clampf(patience / patience_max, 0.0, 1.0)
		stage.patience(r)
		if rage_t <= 0.0 and glare_t <= 0.1 and pose_t <= 0.0:
			stage.mood("wait" if r < 0.35 else "normal")
			world.customer.anger(clampf((0.35 - r) * 2.6, 0.0, 0.9))
		if patience <= 0.0:
			_walk_out()
			return
	if order["dark"]:
		var lights := [Vector4(180, 170, 150, 0.5)]
		if laser.live():
			lights.append(Vector4(laser.at.x, laser.at.y, 118, 1.0))
		for p in spill.items:
			lights.append(Vector4(p.position.x, p.position.y, 32, 0.36))
		if _cat_ready() or punching:
			var c: Vector2 = world.screen(world.cat.position)
			lights.push_front(Vector4(c.x, c.y - 34, 60, 0.8))
		stage.light(lights)


func _update_hud() -> void:
	var c := _cfg()
	var second := tr("손님 %d") % cust_index
	if night != ENDLESS_NIGHT:
		var mins := int(float(cust_index - 1) / float(c["customers"] - 1) * 360.0)
		if order["ghost"]:
			mins = 284
		var more: int = int(c["customers"]) - cust_index
		second = "%02d:%02d · " % [mins / 60, mins % 60] + (tr("%d명 남음") % more if more > 0 else tr("마지막!"))
	stage.set_hud(_night_name() + "\n" + second, maxi(hearts - angry, 0), mini(angry, hearts), c["goals"])


# ---------------------------------------------------------------- results

func _end_night() -> void:
	_stop()
	state = "result"
	shutter.sign_on = false
	shutter.shut()   # the receipt hangs on it
	var c := _cfg()
	var goals: Array = c["goals"]
	var walked := angry >= hearts
	var stars := -1
	var buttons := []
	var best := ""
	var note := tr(str(c["after"]))
	save["wallet"] = int(save["wallet"]) + tips
	var share := ["자랑하기", _share]
	if night == ENDLESS_NIGHT:
		var old := int(save["endless_best"])
		save["endless_best"] = maxi(old, served)
		best = tr("최고 기록!") if served > old else tr("최고 %d명") % old
		buttons = [["다시 도전", func(): show_night_intro(night)], share, ["홈으로", to_menu]]
	elif night == DAILY_NIGHT:
		var old := daily_best()
		if str(save["daily_date"]) != today():
			save["daily_days"] = int(save["daily_days"]) + 1
			save["daily_date"] = today()
		save["daily_best"] = maxi(old, tips)
		best = (tr("오늘 최고 기록!") if tips > old else tr("오늘 최고 $%d") % old) + " · " + tr("출근 도장 %d개") % int(save["daily_days"])
		buttons = [["한 판 더", func(): start_night(night)], share, ["홈으로", to_menu]]
	else:
		stars = 0 if walked else goals.filter(func(g): return tips >= int(g)).size()
		var key := str(night)
		var old := int(save["best"].get(key, 0))
		save["best"][key] = maxi(old, tips)
		save["stars"][key] = maxi(int(save["stars"].get(key, 0)), stars)
		best = tr("최고 기록!") if tips > old else tr("최고 $%d") % old
		if stars < 3 and not walked:
			best += " · " + tr("다음 별까지 $%d") % (int(goals[stars]) - tips)
		save["fails"] = int(save["fails"]) + 1 if stars == 0 else 0
		if stars == 0:
			note = tr("하트를 다 썼네. 휴대폰이랑 손님 얼굴만 조심해. 행사를 바꿔 보는 것도 방법이야.") if walked else tr("팁이 조금 모자라. 하나씩 말고 한 줄로 길게 이어야 팁이 커져.")
			buttons = [["다시 하기", func(): show_night_intro(night)], share, ["홈으로", to_menu]]
		else:
			var first := night >= int(save["unlocked"])
			save["unlocked"] = maxi(int(save["unlocked"]), night + 1)
			if first and night == DAILY_UNLOCK:
				note += "\n" + tr("새로 열림: 오늘의 영수증!")
			elif first and night == D.NIGHTS.size():
				note += "\n" + tr("새로 열림: 끝없는 밤!")
			if first and night % 7 == 0:
				save["wallet"] = int(save["wallet"]) + PAYDAY
				best += "\n" + tr("월급날! 보너스 $%d") % PAYDAY
			var next := night + 1
			var wish := _next_wish()
			if wish != "":
				best += "\n" + wish
			buttons = [["다음 밤으로 ▶", func(): show_night_intro(next)], ["다시 하기", func(): show_night_intro(night)], share, ["홈으로", to_menu]]
	save_game()
	if walked or stars == 0:
		SoundManager.play_miss()
	else:
		SoundManager.play_line()
	var rows := sold.slice(-3)
	frontend.backdrop()
	card.receipt({"title": "%s · %s" % [_night_name() if is_night() else today(), tr(str(c["title"]))], "rows": rows, "more": sold.size() - rows.size(),
		"stats": [["한 줄 삑", tr("%d / %d명") % [lines, served + angry]], ["가장 긴 줄", tr("%d개") % best_chain], ["마감 파티", tr("신나게 했어요!") if fevers > 0 else tr("다음엔 꼭!")]],
		"score_name": "받은 손님" if night == ENDLESS_NIGHT else "받은 팁", "score": tr("%d명") % served if night == ENDLESS_NIGHT else "$%d" % tips,
		"stars": stars, "best": best, "note": "" if note == "" else tr("사장님: ") + "\"%s\"" % note, "code": tips * 31 + night}, buttons)


## The cheapest thing in the shop you do not have yet: something to work for.
func _next_wish() -> String:
	var all := D.SHOP.filter(func(u): return not save["owned"].has(u["id"]))
	if all.is_empty():
		return ""
	all.sort_custom(func(a, b): return int(a["cost"]) < int(b["cost"]))
	var gap := int(all[0]["cost"]) - int(save["wallet"])
	return tr("상점에서 '%s' 살 수 있어요!") % tr(all[0]["name"]) if gap <= 0 else tr("%s까지 $%d") % [tr(all[0]["name"]), gap]


func today() -> String:
	return Time.get_date_string_from_system()


func daily_best() -> int:
	return int(save["daily_best"]) if str(save["daily_date"]) == today() else 0


## The receipt as a picture into the phone's share sheet; plain text where pictures don't go.
func _share() -> void:
	var bars := "🟩".repeat(clampi(lines, 0, 14)) + "⬜".repeat(clampi(served + angry - lines, 0, 14))
	var head := tr("미드나잇 마트") + " · " + (_night_name() if is_night() else tr(str(_cfg()["title"])) + " " + today())
	var text := head + "\n" + bars + "\n" + tr("팁 $%d · 가장 긴 줄 %d") % [tips, best_chain] + "\n" + SITE
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(text)
		return
	var img := get_viewport().get_texture().get_image()
	var r: Rect2 = card.paper()
	var xf := get_viewport().get_screen_transform() * get_canvas_transform()
	var a := xf * r.position
	var b := xf * r.end
	img = img.get_region(Rect2i(Rect2(a, b - a).abs()).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	var png := Marshalls.raw_to_base64(img.save_png_to_buffer())
	JavaScriptBridge.eval("""(function(t,b){
		var f=null;try{f=new File([Uint8Array.from(atob(b),function(c){return c.charCodeAt(0)})],'midnight-mart.png',{type:'image/png'})}catch(e){}
		if(f&&navigator.canShare&&navigator.canShare({files:[f]})){navigator.share({files:[f],text:t}).catch(function(){})}
		else if(navigator.share){navigator.share({text:t}).catch(function(){})}
		else if(navigator.clipboard){navigator.clipboard.writeText(t).catch(function(){})}
	})(%s,%s)""" % [JSON.stringify(text), JSON.stringify(png)], true)


# ---------------------------------------------------------------- save / settings

func load_game() -> void:
	SaveFile.read(save_path, save)
	SoundManager.haptics_enabled = bool(save["haptics"])


func save_game() -> void:
	save["haptics"] = SoundManager.haptics_enabled
	SaveFile.write(save_path, save)


func apply_settings() -> void:
	ShiftAudio.set_volume("Music", float(save["vol_music"]))
	ShiftAudio.set_volume("Ambience", float(save["vol_music"]))
	ShiftAudio.set_volume("SFX", float(save["vol_sfx"]) * 0.8)   # headroom: beeps pile up in the fever
	fx.shake_enabled = bool(save["shake"])
	var lang := str(save["lang"])
	TranslationServer.set_locale(lang if lang != "" else ("ko" if OS.get_locale_language() == "ko" else "en"))
