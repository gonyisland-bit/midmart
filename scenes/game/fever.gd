extends Node
## The closing party: once a night, after the last customer, if the gauge was filled. One guest, one
## dance that everybody joins; products rain down and everything you touch counts, tapped or swept.

const SECONDS := 13.0
const FINALE := 4.0            # the last seconds pour
const EVERY := 0.17
const MOST := 11
const PAY := 3
const GOLD_PAY := 15
const TUNE := [9, 12, 14, 16, 19, 16, 21, 19, 24, 21, 16, 14]
const CHEERS := ["가즈아!", "삑삑삑!", "미쳤다!", "흔들어!", "춤춰!", "대박!"]

signal over

var main: Node2D
var on: bool = false
var hits: int = 0
var earned: int = 0
var left: float = 0.0
var _drop_t: float = 0.0
var _last: bool = false


func start() -> void:
	on = true
	hits = 0
	earned = 0
	left = SECONDS
	_drop_t = 0.0
	_last = false
	main.world.party_to = 1.0
	main.world.customer.style = [0, 1, 3, 5][main.night % 4]   # one dance tonight, another tomorrow
	main.world.customer.pose = "dance"
	main.world.customer.mood("happy")
	main.audio.party = true
	main.stage.hush()
	main.stage.caption("마구 두드려요!")
	main.spill.clear()
	main.spill.reach = 16.0
	main.spill.moving = true
	main.fx.flash(Color(1, 0.5, 0.9, 0.7))
	main.fx.big_text("마감 파티!", 300, Color(1, 0.9, 0.3), 50)
	main.fx.shake(0.5)
	SoundManager.play_fever()
	SoundManager.haptic(60)


func _process(delta: float) -> void:
	if not on:
		return
	left -= delta
	main.stage.patience(left / SECONDS)
	_drop_t -= delta
	if not _last and left < FINALE:
		_last = true
		main.fx.big_text("막판 스퍼트!", 300, Color(1, 0.9, 0.3), 40)
		main.fx.confetti()
		SoundManager.play_line()
	if _drop_t <= 0.0 and left > 0.5 and main.spill.items.size() < MOST + (4 if _last else 0):
		_drop_t = EVERY * (0.6 if _last else 1.0)
		main.spill.drop(main.D.GOLD if randf() < (0.2 if _last else 0.06) else main.D.ITEMS.pick_random())
	if left <= 0.0:
		stop()
		over.emit()


func hit(p: Node2D) -> void:
	hits += 1
	main.spill.take(p)
	var gold: bool = p.kind.has("gold")
	earned += GOLD_PAY if gold else PAY
	main.tips += GOLD_PAY if gold else PAY
	if gold:
		main.fx.float_text(p.position, "+$%d" % GOLD_PAY, Color(1, 0.88, 0.35), 24)
	main.stage.tips = main.tips
	main.sold.append([p.kind["name"], p.kind["price"]])
	main.laser.chain = 1 + hits % 8
	main.laser.kick()
	SoundManager.play_note(TUNE[hits % TUNE.size()], main.save["voice"])
	SoundManager.play_pop()
	SoundManager.haptic(14)
	main.fx.ring(p.position, main.laser.color(), 60.0, 0.3)
	main.fx.spark(p.position, Color.from_hsv(fmod(hits * 0.13, 1.0), 0.6, 1.0))
	main.stage.count(hits)
	if hits % 10 == 0:
		main.tips += 20
		earned += 20
		main.fx.confetti()
		main.fx.big_text(tr("%d연타!") % hits + " " + tr(CHEERS.pick_random()), 312, Color(1, 0.88, 0.42), 30)
		SoundManager.play_line()


## Also called when the night is dropped halfway.
func stop() -> void:
	on = false
	main.world.party_to = 0.0
	main.audio.party = false
	main.stage.patience(-1.0)
	main.stage.caption("")
	main.stage.count(0)
	main.spill.moving = false
	main.spill.clear()
	main.laser.chain = 0
