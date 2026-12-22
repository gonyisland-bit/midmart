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
const Card := preload("res://scenes/card.gd")
const BotPlayer := preload("res://scenes/game/bot.gd")
const NIGHTS: Array = D.NIGHTS
const ENDLESS_NIGHT := 8
const DAILY_NIGHT := 9
const DAILY_UNLOCK := 3        # nights to clear before the daily receipt opens
const MAX_ANGRY := 3
const SAVE_FILE := "user://shift_save.json"
const SITE := "https://midmart.vercel.app"

var night: int = 1
var state: String = "menu"     # menu, card, serving, result
var phase: String = ""         # while serving: enter, play, leave
var run_id: int = 0            # guards awaits after a restart
var schedule: Array = []
var cust_index: int = 0        # customers so far tonight, 1-based once serving
var order: Dictionary = {}
var patience: float = 0.0
var patience_max: float = 1.0
var clock_running: bool = false
var tutorial: bool = false
var seen := {}                 # captions already shown tonight

var strokes: int = 0
var chain: int = 0
var last_pair: int = -1
var tappy: bool = false        # flood and basket customers: lifting the finger is fine
var goofs: float = 0.0         # mistakes with this customer; three make them bang on the counter
var mistakes: int = 0
var glare_t: float = 0.0       # the laser is in their eyes
var rage_t: float = 0.0
var combo: int = 0             # beeps in a row without a mistake, across customers
var heat: float = 0.0          # fever gauge, in beeps
var fevers: int = 0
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

var pose_t: float = 0.0        # the customer is busy with a photo or a snack
var sold_now: int = 0           # beeps for this customer
var on_sale: bool = false      # started with the half-price sticker: first stroke pays double
var look: int = 0               # who is at the counter
var bot: bool = false          # -- --bot (see game/bot.gd)
var shots_dir: String = ""


func _ready() -> void:
	randomize()
	bot = OS.get_cmdline_user_args().has("--bot")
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
	laser = Laser.new()
	laser.world = world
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

func _cfg() -> Dictionary:
	if night == DAILY_NIGHT:
		return D.DAILY
	return D.ENDLESS if night == ENDLESS_NIGHT else NIGHTS[night - 1]


func _night_name() -> String:
	return "NIGHT %d" % night if night <= NIGHTS.size() else str(_cfg()["title"])


## Intro card: title, the boss's note, what is new tonight.
func show_night_intro(n: int) -> void:
	_stop()
	night = n
	state = "card"
	var c := _cfg()
	var info := "손님 %d명 · 팁 목표 $%d" % [c["customers"], c["goals"][0]] if n <= NIGHTS.size() else ""
	if n == ENDLESS_NIGHT:
		info = "최고 기록 %d명" % int(save["endless_best"])
	elif n == DAILY_NIGHT:
		info = "%s · 오늘 최고 $%d" % [today(), daily_best()]
	frontend.backdrop()
	card.open([
		[_night_name() if n <= NIGHTS.size() else "보너스", 13, Style.SOFT],
		[c["title"], 26, Style.INK],
		[c["tag"], 15, Color(0.88, 0.14, 0.5)],
		["사장님: " + str(c["note"]), 13, Style.SOFT.darkened(0.25)],
		[info, 13, Style.INK],
	], [["출근!", func(): start_night(n)], ["근무 일지", to_menu]], str(c["icon"]))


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
	best_chain = 0
	cust_index = 0
	sold.clear()
	seen.clear()
	stage.reset_tips()
	stage.show_play(true)
	laser.style = str(save["laser"])
	world.hold(str(save["gun"]))
	laser.enabled = true
	schedule = Orders.schedule(night, int(_cfg()["customers"]))
	SoundManager.play_chime()
	fx.big_text(_night_name(), 300, Color(1, 0.85, 0.45), 40)
	var my := run_id
	await _wait(0.7)
	if my == run_id:
		_next_customer()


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
		["근무 일지", to_menu],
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
	return str(order["reg"].get("name", "손님"))


func _next_customer() -> void:
	if cust_index >= int(_cfg()["customers"]):
		_end_night()
		return
	var my := run_id
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today()) + cust_index * 7919 if night == DAILY_NIGHT else randi()
	order = Orders.make(cust_index, night, _cfg(), schedule, rng)
	cust_index += 1
	phase = "enter"
	strokes = 0
	chain = 0
	last_pair = -1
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
	_update_hud()
	look = order["reg"].get("look", order["who"].get("look", 6))
	world.friends_on = order["crowd"]
	await stage.customer_in(look, order["ghost"]).finished
	if my != run_id:
		return
	var who: Dictionary = order["who"]
	var habit: String = " · " + str(order["reg"]["habit"]) if order["reg"].has("habit") else ""
	match str(who["kind"]):
		"story": stage.say(_who_name() + habit, order["reg"]["story"][night][0])
		"regular": stage.say(_who_name() + habit, order["reg"]["lines"].pick_random())
		"ghost": stage.say("???", D.GHOST_LINES[0])
		_: stage.say("손님", D.RANDOM_ARRIVE.pick_random())
	if order["ghost"] or (order["dark"] and night in [5, 6]):
		SoundManager.play_ghost()
	stage.set_dark(order["dark"])
	stage.caption(_pick_caption())
	spill.spill(order, order["seed"])
	spill.moving = true
	SoundManager.play_whoosh()
	patience_max = order["patience"]
	patience = patience_max
	stage.patience(1.0)
	clock_running = false
	guide.on = tutorial
	phase = "play"


func _pick_caption() -> String:
	if tutorial:
		return "바코드를 한 번에 쭉 이어 긁어요"
	for key in D.CAPTIONS:
		if order[key] and not seen.has(key):
			seen[key] = true
			return D.CAPTIONS[key]
	return ""


# ---------------------------------------------------------------- scanning

func _on_pressed(at: Vector2) -> void:
	if not tappy:
		chain = 0
	last_pair = -1
	spill.stroke_over()
	if phase == "play" and spill.poke_basket(at):
		clock_running = true   # helping out cheers them up
		patience = minf(patience_max, patience + patience_max * 0.06)
		fx.float_text(Spill.BASKET + Vector2(26, -34), "♥", Color(1, 0.45, 0.65), 24)
		SoundManager.haptic(12)


func _on_swept(from: Vector2, to: Vector2) -> void:
	if phase == "play" or phase == "fever":
		if to.distance_to(world.face_point()) < 48.0 and glare_t <= 0.0:
			_glare(to)
		spill.sweep(from, to, _touched)


## The laser ran onto something. Returns false when that ends the stroke.
func _touched(p: Node2D, at: Vector2) -> bool:
	if phase == "fever":
		if p:
			fever.hit(p)
		return true
	if p == null:
		SoundManager.play_meow()
		return _cut(at, "야옹!", 0.1)
	if p.bad:
		return _cut(at, "그건 제 휴대폰인데요!", 0.16)
	if p.shy:
		SoundManager.play_fizz()
		SoundManager.haptic(20)
		fx.spark(p.position, Color(1, 0.95, 0.85))
		fx.float_text(p.position + Vector2(0, -46), "치이익!", Color(1, 0.8, 0.75), 20)
		spill.flee(p)
		return true
	spill.take(p)
	if p.sale and sold_now == 0:
		on_sale = true
		fx.float_text(p.position + Vector2(0, -72), "첫 줄 팁 2배!", Color(1, 0.5, 0.55), 20)
	sold_now += 1
	if p.kind.has("gold"):
		heat += float(_cfg()["fever"]) * float(p.kind["gold"])
		fx.confetti()
		fx.float_text(p.position + Vector2(0, -72), "황금! 게이지 쑥!", Color(1, 0.88, 0.35), 21)
		SoundManager.play_buy()
	sold.append([p.kind["name"], p.kind["price"]])
	chain += 1
	combo += 1
	heat += 1.0 + minf(chain, 6) * 0.25
	best_chain = maxi(best_chain, chain)
	laser.chain = chain
	laser.kick()
	clock_running = not tutorial   # the very first customer waits as long as you need
	guide.on = false
	var tune: Array = _cfg()["tune"]
	SoundManager.play_note(tune[(chain - 1) % tune.size()] + (12 if chain > tune.size() and chain <= tune.size() * 2 - 3 else 0), save["voice"])
	SoundManager.haptic(12)
	fx.shake(0.1 + 0.04 * mini(chain, 8))
	fx.ring(p.position, laser.color(), 34.0 + mini(chain, 8) * 6.0, 0.32)
	fx.spark(p.position, laser.color().lightened(0.3))
	fx.float_text(p.position + Vector2(0, -46), "삑" if chain == 1 else "삑 x%d" % chain, Color(0.75, 1, 0.85) if chain < 4 else Color(1, 0.88, 0.45), mini(16 + chain * 2, 30))
	if p.pair >= 0 and last_pair == p.pair:
		cust_tip += 30
		fx.float_text(p.position + Vector2(0, -72), "1+1! +$30", Color(1, 0.83, 0.3), 19)
	last_pair = p.pair
	_mood_up()
	if spill.left() == 0:
		_paid()
		return false
	return true


## Click! Something is somewhere else now.
func _on_moved(p: Node2D) -> void:
	pose_t = 0.75
	world.customer.pose = "selfie"
	world.customer.mood("happy")
	world.customer.anger(0.0)
	fx.flash(Color(1, 1, 1, 0.28))
	fx.ring(p.position, Color(1, 0.75, 0.95), 40.0, 0.3)
	SoundManager.play_shutter()
	if randf() < 0.4:
		stage.say(_who_name(), D.SNAP.pick_random())


func _on_added(p: Node2D) -> void:
	SoundManager.play_whoosh()
	if order["sneak"]:
		pose_t = 0.6
		world.customer.pose = "give"
		world.customer.mood("happy")
		stage.say(_who_name(), D.SNEAK.pick_random())


## Combo and gauge drive the music, the customer's groove and the dancers in the back.
func _mood_up() -> void:
	var need := float(_cfg()["fever"])
	stage.combo = combo
	stage.heat = heat / need
	audio.heat = clampf((combo - 3) / 5.0, 0.0, 1.0) + clampf((combo - 14) / 10.0, 0.0, 1.0)
	world.customer.energy = clampf(combo / 14.0, 0.0, 1.0)
	world.crowd = clampf((heat / need - 0.55) / 0.45, 0.0, 1.0)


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
	laser.cut = true
	SoundManager.play_misread()
	SoundManager.haptic(40)
	fx.shake(0.45)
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
	fx.shake(1.0)
	SoundManager.play_thud()
	SoundManager.haptic(80)
	spill.jolt()


func _on_lifted() -> void:
	if not tappy and phase == "play":
		_end_stroke()


## A finished stroke pays the square of its length; where tapping is fine, every beep pays the same.
func _end_stroke() -> void:
	laser.chain = 0
	if chain == 0:
		return
	strokes += 1
	var pay := chain * 8 if tappy else chain * chain * 3
	if on_sale and strokes == 1:
		pay *= 2
	cust_tip += pay
	if chain > 1 and phase == "play":
		fx.float_text(laser.at + Vector2(0, -70), "+$%d" % pay, Color(1, 0.85, 0.42), 20)
	chain = 0


func _paid() -> void:
	phase = "leave"
	clock_running = false
	_end_stroke()
	var left := clampf(patience / patience_max, 0.0, 1.0)
	var one := strokes == 1 and mistakes == 0
	var note := ""
	if one:
		lines += 1
		streak += 1
		cust_tip += 20 * mini(streak, 5)
		note = "싹쓸이!" if tappy else "한 줄 삑!"
		if streak > 1:
			note += " x%d" % streak
		heat += 3.0
		fx.confetti()
		SoundManager.play_line()
		fx.shake(0.5)
		if not bot:
			fx.hit_stop(0.06)
	else:
		streak = 0
		SoundManager.play_coin()
	var quick := int(maxf(0.0, left - 0.35) * order["kinds"].size() * 12.0)
	var total := int(round((cust_tip + quick) * float(order["reg"].get("tip", 1.0))))
	tips += total
	served += 1
	stage.tips = tips
	stage.set_dark(false)
	stage.patience(-1.0)
	stage.caption("")
	stage.mood("happy")
	if note != "":
		fx.big_text(note, 330, Color(1, 0.88, 0.42), 44 if streak < 2 else 38)
	fx.float_text(Vector2(180, 392), "팁 +$%d%s" % [total, "  (빨라요!)" if left > 0.7 else ""], Color(1, 0.9, 0.5), 18)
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
	await get_tree().create_timer(0.55).timeout   # after the tip has been read
	fx.float_text(Vector2(180, 430), "♥ " + text, Color(1, 0.62, 0.78), 20)


func _goodbye(happy: bool) -> void:
	var my := run_id
	var who: Dictionary = order["who"]
	var ghost: bool = order["ghost"]
	var story: bool = happy and (ghost or who["kind"] == "story")
	await _wait(0.5)
	if my != run_id:
		return
	if happy:
		world.fill_bag(true)
		world.kick_bag()
		if heat >= float(_cfg()["fever"]) and not ghost:
			await _party()
			if my != run_id:
				return
			stage.mood("happy")
	stage.say(_who_name(), D.GHOST_LINES[1] if ghost and happy else (order["reg"]["story"][night][1] if story else (D.LINES_HAPPY if happy else D.LINES_ANGRY).pick_random()))
	await _wait(1.5 if story else 0.45)
	if my != run_id:
		return
	await stage.customer_out(happy, ghost).finished
	if my != run_id:
		return
	if angry >= MAX_ANGRY:
		_end_night()
	else:
		_next_customer()


## The gauge is full: nine seconds of madness before this customer goes home.
func _party() -> void:
	heat = 0.0
	fevers += 1
	phase = "fever"
	stage.combo = 0
	fever.start()
	await fever.over
	phase = "leave"
	fx.big_text("피버 +$%d" % fever.earned, 320, Color(1, 0.88, 0.42), 36)
	_mood_up()
	await _wait(0.7)


func _walk_out() -> void:
	phase = "leave"
	clock_running = false
	angry += 1
	streak = 0
	combo = 0
	chain = 0
	_mood_up()
	laser.cancel()
	laser.chain = 0
	guide.on = false
	spill.clear()
	stage.mood("angry")
	stage.set_dark(false)
	stage.patience(-1.0)
	stage.caption("")
	fx.big_text("손님이 화났어요!", 340, Color(1, 0.5, 0.45), 26)
	fx.shake(0.5)
	SoundManager.play_miss()
	_update_hud()
	_goodbye(false)


func _process(delta: float) -> void:
	if frontend == null:
		return
	stage.layout(frontend.top_y())
	laser.bottom = frontend.bottom_y()
	spill.area.end.y = clampf(laser.bottom - 112.0, 520.0, 590.0)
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
		if not stalling:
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
		if spill.paw_on:
			lights.append(Vector4(spill.paw.x + 20, spill.paw.y, 44, 0.6))
		stage.light(lights)


func _update_hud() -> void:
	var c := _cfg()
	var second := "손님 %d" % cust_index
	if night != ENDLESS_NIGHT:
		var mins := int(float(cust_index - 1) / float(c["customers"] - 1) * 360.0)
		if order["ghost"]:
			mins = 284
		second = "%02d:%02d · %d/%d" % [mins / 60, mins % 60, cust_index, c["customers"]]
	stage.set_hud(_night_name() + "\n" + second, MAX_ANGRY - angry, c["goals"])


# ---------------------------------------------------------------- results

func _end_night() -> void:
	_stop()
	state = "result"
	var c := _cfg()
	var goals: Array = c["goals"]
	var walked := angry >= MAX_ANGRY
	var stars := -1
	var buttons := []
	var best := ""
	var note := str(c["after"])
	save["wallet"] = int(save["wallet"]) + tips
	if night == ENDLESS_NIGHT:
		var old := int(save["endless_best"])
		save["endless_best"] = maxi(old, served)
		best = "최고 기록!" if served > old else "최고 %d명" % old
		buttons = [["다시 도전", func(): start_night(night)], ["근무 일지", to_menu]]
	elif night == DAILY_NIGHT:
		var old := daily_best()
		if str(save["daily_date"]) != today():
			save["daily_days"] = int(save["daily_days"]) + 1
			save["daily_date"] = today()
		save["daily_best"] = maxi(old, tips)
		best = "%s · 출근 도장 %d개" % ["오늘 최고 기록!" if tips > old else "오늘 최고 $%d" % old, int(save["daily_days"])]
		buttons = [["한 판 더", func(): start_night(night)], ["자랑하기", _share_daily], ["근무 일지", to_menu]]
	else:
		stars = 0 if walked else goals.filter(func(g): return tips >= int(g)).size()
		var key := str(night)
		var old := int(save["best"].get(key, 0))
		save["best"][key] = maxi(old, tips)
		save["stars"][key] = maxi(int(save["stars"].get(key, 0)), stars)
		best = "최고 기록!" if tips > old else "최고 $%d" % old
		if stars < 3 and not walked:
			best += " · 다음 별까지 $%d" % (int(goals[stars]) - tips)
		if stars == 0:
			note = "손님 세 분이 그냥 가셨네. 휴대폰이랑 손님 얼굴만 조심해." if walked else "팁이 조금 모자라. 하나씩 말고 한 줄로 길게 이어야 팁이 커져."
			buttons = [["다시 하기", func(): start_night(night)], ["근무 일지", to_menu]]
		else:
			var first := night >= int(save["unlocked"])
			save["unlocked"] = maxi(int(save["unlocked"]), night + 1)
			if first and night == DAILY_UNLOCK:
				note += "\n새로 열림: 오늘의 영수증!"
			elif first and night == NIGHTS.size():
				note += "\n새로 열림: 끝없는 밤!"
			var next := night + 1
			buttons = [["다음 밤으로" if next <= NIGHTS.size() else "끝없는 밤으로", func(): show_night_intro(next)], ["다시 하기", func(): start_night(night)], ["근무 일지", to_menu]]
	save_game()
	if walked or stars == 0:
		SoundManager.play_miss()
	else:
		SoundManager.play_line()
	var rows := sold.slice(-5)
	frontend.backdrop()
	card.receipt({"title": "%s · %s" % [_night_name() if night <= NIGHTS.size() else today(), c["title"]], "rows": rows, "more": sold.size() - rows.size(),
		"stats": [["한 줄 삑", "%d / %d명" % [lines, served + angry]], ["가장 긴 줄", "%d개" % best_chain], ["삑 피버", "%d번" % fevers]],
		"score_name": "받은 손님" if night == ENDLESS_NIGHT else "받은 팁", "score": "%d명" % served if night == ENDLESS_NIGHT else "$%d" % tips,
		"stars": stars, "best": best, "note": "" if note == "" else "사장님: \"%s\"" % note, "code": tips * 31 + night}, buttons)


func today() -> String:
	return Time.get_date_string_from_system()


func daily_best() -> int:
	return int(save["daily_best"]) if str(save["daily_date"]) == today() else 0


## Phone share sheet on the web, clipboard everywhere else.
func _share_daily() -> void:
	var text := "미드나잇 마트 오늘의 영수증 %s\n받은 팁 $%d · 한 줄 삑 %d/%d · 가장 긴 줄 %d개\n%s" % [today(), tips, lines, served + angry, best_chain, SITE]
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(t){if(navigator.share){navigator.share({text:t}).catch(function(){})}else if(navigator.clipboard){navigator.clipboard.writeText(t).catch(function(){})}})(%s)" % JSON.stringify(text), true)
	else:
		DisplayServer.clipboard_set(text)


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
