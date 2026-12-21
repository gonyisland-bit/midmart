extends Node2D

const ITEM_SCENE: PackedScene = preload("res://scenes/item.tscn")
const ItemScript := preload("res://scenes/item.gd")
const FLOATING_TEXT_SCENE: PackedScene = preload("res://scenes/floating_text.tscn")
const CustomerScript := preload("res://scenes/customer.gd")
const WalkerScript := preload("res://scenes/walker.gd")
const AmbientScript := preload("res://scenes/ambient.gd")
const NightEventsScript := preload("res://scenes/night_events.gd")
const ICONS := {
	"pause": preload("res://assets/gen/icon_pause.png"),
	"sound": preload("res://assets/gen/icon_sound.png"),
	"mute": preload("res://assets/gen/icon_mute.png"),
	"vibe": preload("res://assets/gen/icon_vibe.png"),
}

# Diagonal conveyor belt path (upper-right -> lower-left) matching the background
const BELT_START := Vector2(420.0, 408.0)   # close-up counter: the belt runs straight right -> left
const BELT_END := Vector2(-70.0, 408.0)
const BELT_TOP := 339.0
const BELT_BOTTOM := 460.0
const SCAN_CENTER_X := 165.0
const PLACE_X := 316.0            # where customers put items down
const LASER_DURATION := 0.1
const SCANNER_ORIGIN_OFFSET := Vector2(-75.0, -108.0)  # laser tip relative to the scanner sprite

const ZONE_FILL_NORMAL := Color(0.24, 0.92, 0.72, 0.10)
const ZONE_BORDER_NORMAL := Color(0.32, 0.96, 0.78, 0.55)
const ZONE_FILL_FEVER := Color(1.0, 0.78, 0.18, 0.22)
const ZONE_FILL_WIDE := Color(0.35, 0.65, 1.0, 0.20)
const FEVER_COLOR_A := Color(1.0, 0.82, 0.18, 1.0)
const FEVER_COLOR_B := Color(1.0, 0.28, 0.62, 1.0)
const TREAD_COUNT := 8

# Counter cat: peeks over the back rail, then jumps onto the belt
const PEEK_X := 262.0
const PEEK_UP_Y := 264.0
const PEEK_HIDDEN_Y := 316.0

const SIM_SAFE_TOP_PT := 59.0
const SIM_SAFE_BOTTOM_PT := 34.0

# Customer looks (skin, sleeve colour) sampled from the AI sprites in assets/gen (tools/cut_people.py)
const LOOKS := [
	[Color8(251, 193, 140), Color8(176, 188, 221)], [Color8(251, 178, 139), Color8(181, 51, 46)],
	[Color8(226, 148, 90), Color8(42, 86, 62)], [Color8(252, 222, 200), Color8(136, 91, 142)],
	[Color8(176, 103, 71), Color8(222, 93, 30)], [Color8(240, 195, 160), Color8(86, 78, 86)],
	[Color8(250, 193, 149), Color8(32, 95, 97)], [Color8(218, 146, 102), Color8(153, 136, 137)],
]

var shake_strength: float = 0.0
var shake_decay: float = 28.0
var laser_timer: float = 0.0
var fever_pulse_time: float = 0.0
var danger_pulse_time: float = 0.0
var scanner_base_pos: Vector2 = Vector2.ZERO
var scanner_idle: float = 0.0
var scanner_tween: Tween
var belt_treads: Array[Line2D] = []
var tread_offsets: Array[float] = []

# customers / walkers
var customer: Node2D = null
var customer_incoming: bool = false
var customer_gap: float = 0.0
var customer_seq: int = 0
var customers_by_id: Dictionary = {}
var ledger: Dictionary = {}   # cid -> {left, miss, unloaded}: settles after the customer walks off
var unload_timer: float = 0.0
# Paper bag: every scanned item of the current customer goes in; tap it to hand it over.
const BAG_POS := Vector2(190.0, 556.0)
const BAG_PATIENCE := 4.0
const BAG_EMPTY: Texture2D = preload("res://assets/gen/bag_empty.png")
const BAG_FULL: Texture2D = preload("res://assets/gen/bag_full.png")
var bag_sprite: Sprite2D
var bag_label: Label
var bag_state: String = "idle"   # idle, ready
var bag_count: int = 0
var bag_timer: float = 0.0
var bag_ready_time: float = 0.0
var pos_cust_label: Label
var walker_timer: float = 1.0
var last_look: int = -1
var queued_look: int = -1          # next shopper already waiting at the till
var queue_pending: bool = false

# counter cat
var cat_timer: float = 12.0
var peek_state: String = "hidden"   # hidden, up
var peek_timer: float = 0.0
var peek_tween: Tween

# misc state
var shop_return_target: String = "title"
var selected_day: int = 1
var selected_mode: String = "shift"
var last_summary: Dictionary = {}
var hints_shown: Dictionary = {}
var safe_top: float = 0.0
var safe_bottom: float = 0.0

# nodes created in code
var toast_box: VBoxContainer
var mission_label: Label
var power_label: Label
var sim_notch: Panel
var customers_layer: Node2D
var walkers_layer: Node2D
var ambient: Node2D
var night: Node2D
var day_grid: GridContainer
var sound_toggle: Button
var vibe_toggle: Button
var preshift_overlay: ColorRect
var preshift_title: Label
var preshift_intro: Label
var preshift_missions: Label
var hint_label: Label

@onready var camera: Camera2D = $Camera2D
@onready var belt_treads_layer: Node2D = $BeltTreads
@onready var fever_rail_top: Line2D = $FeverRails/RailTop
@onready var fever_rail_bottom: Line2D = $FeverRails/RailBottom
@onready var zone_fill: Polygon2D = $ScanZone/ZoneFill
@onready var zone_border: Line2D = $ScanZone/ZoneBorder
@onready var zone_label: Label = $ScanZone/ZoneLabel
@onready var bracket_tl: Line2D = $ScanZone/BracketTL
@onready var bracket_tr: Line2D = $ScanZone/BracketTR
@onready var bracket_bl: Line2D = $ScanZone/BracketBL
@onready var bracket_br: Line2D = $ScanZone/BracketBR
@onready var items_layer: Node2D = $ItemsLayer
@onready var effects_layer: Node2D = $EffectsLayer
@onready var scanner_sprite: Sprite2D = $ScannerVisual/ScannerSprite
@onready var laser_glow: Line2D = $LaserGlow
@onready var laser_line: Line2D = $LaserLine

@onready var peek_sprite: Sprite2D = $PeekabooCat/CatSprite
@onready var peek_warn_label: Label = $PeekabooCat/WarnLabel

@onready var pos_total_label: Label = $POSDisplay/TotalLabel
@onready var pos_item_label: Label = $POSDisplay/ItemLabel

@onready var hud: Control = $UI/HUD
@onready var top_frame: PanelContainer = $UI/HUD/TopFrame
@onready var bottom_panel: Control = $UI/HUD/BottomPanel
@onready var danger_vignette: Control = $UI/HUD/DangerVignette
@onready var score_label: Label = $UI/HUD/TopFrame/HBox/LeftCol/ScoreLabel
@onready var combo_label: Label = $UI/HUD/TopFrame/HBox/LeftCol/ComboLabel
@onready var shield_label: Label = $UI/HUD/TopFrame/HBox/LeftCol/ShieldLabel
@onready var clock_label: Label = $UI/HUD/TopFrame/HBox/CenterCol/ClockLabel
@onready var hp_label: Label = $UI/HUD/TopFrame/HBox/CenterCol/HPLabel
@onready var stage_label: Label = $UI/HUD/TopFrame/HBox/RightCol/StageLabel
@onready var items_label: Label = $UI/HUD/TopFrame/HBox/RightCol/ItemsLabel
@onready var pause_btn: Button = $UI/HUD/TopFrame/HBox/ToolsCol/PauseButton
@onready var mute_btn: Button = $UI/HUD/TopFrame/HBox/ToolsCol/MuteButton
@onready var fever_banner: Label = $UI/HUD/FeverBanner
@onready var rush_banner: Label = $UI/HUD/RushBanner
@onready var fever_title: Label = $UI/HUD/BottomPanel/FeverTitle
@onready var fever_bar: ProgressBar = $UI/HUD/BottomPanel/FeverBar

@onready var title_overlay: ColorRect = $UI/TitleOverlay
@onready var title_card: PanelContainer = $UI/TitleOverlay/Card
@onready var title_vbox: VBoxContainer = $UI/TitleOverlay/Card/VBox
@onready var title_label: Label = $UI/TitleOverlay/Card/VBox/TitleLabel
@onready var title_meta_label: Label = $UI/TitleOverlay/Card/VBox/MetaLabel
@onready var title_guide_label: Label = $UI/TitleOverlay/Card/VBox/GuideLabel
@onready var title_start_btn: Button = $UI/TitleOverlay/Card/VBox/StartButton
@onready var title_shop_btn: Button = $UI/TitleOverlay/Card/VBox/ShopButton

@onready var pause_overlay: ColorRect = $UI/PauseOverlay
@onready var pause_resume_btn: Button = $UI/PauseOverlay/Card/VBox/ResumeButton
@onready var pause_restart_btn: Button = $UI/PauseOverlay/Card/VBox/RestartButton
@onready var pause_title_btn: Button = $UI/PauseOverlay/Card/VBox/TitleButton

@onready var game_over_overlay: ColorRect = $UI/GameOverOverlay
@onready var receipt_title_label: Label = $UI/GameOverOverlay/PopupCard/VBox/TitleLabel
@onready var receipt_rank_label: Label = $UI/GameOverOverlay/PopupCard/VBox/RankLabel
@onready var final_score_label: Label = $UI/GameOverOverlay/PopupCard/VBox/FinalScoreLabel
@onready var high_score_label: Label = $UI/GameOverOverlay/PopupCard/VBox/HighScoreLabel
@onready var new_record_label: Label = $UI/GameOverOverlay/PopupCard/VBox/NewRecordLabel
@onready var receipt_stats_label: Label = $UI/GameOverOverlay/PopupCard/VBox/StatsLabel
@onready var receipt_coins_label: Label = $UI/GameOverOverlay/PopupCard/VBox/CoinsLabel
@onready var receipt_menu_btn: Button = $UI/GameOverOverlay/PopupCard/VBox/BtnRow/ShopButton
@onready var restart_button: Button = $UI/GameOverOverlay/PopupCard/VBox/BtnRow/RestartButton

@onready var shop_overlay: ColorRect = $UI/ShopOverlay
@onready var shop_coins_label: Label = $UI/ShopOverlay/Card/VBox/CoinsLabel
@onready var shop_items_box: VBoxContainer = $UI/ShopOverlay/Card/VBox/ItemsBox
@onready var shop_close_btn: Button = $UI/ShopOverlay/Card/VBox/CloseButton


func _ready() -> void:
	randomize()
	scanner_base_pos = scanner_sprite.position
	SoundManager.muted = not GameManager.sound_on
	SoundManager.haptics_enabled = GameManager.haptics_on

	walkers_layer = Node2D.new()
	walkers_layer.name = "WalkersLayer"
	add_child(walkers_layer)
	customers_layer = Node2D.new()
	customers_layer.name = "CustomersLayer"
	add_child(customers_layer)
	ambient = AmbientScript.new()
	add_child(ambient)
	night = NightEventsScript.new()
	night.main = self
	add_child(night)

	_setup_belt_treads()
	_build_bag_and_pos()
	_unify_button_states($UI)
	_build_hud_extras()
	_build_title_menu()
	_build_preshift_overlay()
	_connect_signals()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_refresh_scan_zone_geometry()
	_reset_peekaboo_cat()
	_show_title_screen()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_inside_tree() and GameManager.is_playing and not GameManager.is_paused and not GameManager.is_game_over:
			_on_pause_pressed()


func _connect_signals() -> void:
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.combo_changed.connect(_on_combo_changed)
	GameManager.hp_changed.connect(_on_hp_changed)
	GameManager.shields_changed.connect(_on_shields_changed)
	GameManager.fever_changed.connect(_on_fever_changed)
	GameManager.fever_started.connect(_on_fever_started)
	GameManager.fever_ended.connect(_on_fever_ended)
	GameManager.rush_changed.connect(_on_rush_changed)
	GameManager.healed_hp.connect(_on_healed_hp)
	GameManager.mission_completed.connect(_on_mission_completed)
	GameManager.mission_progress.connect(_update_mission_label)
	GameManager.power_changed.connect(_on_power_changed)
	GameManager.upgrades_changed.connect(_on_upgrades_changed)
	GameManager.game_over.connect(_on_game_over)
	GameManager.night_event.connect(night.start_event)

	pause_btn.pressed.connect(_on_pause_pressed)
	mute_btn.pressed.connect(_on_mute_pressed)
	title_start_btn.pressed.connect(func(): _open_preshift(GameManager.unlocked_day, "shift"))
	title_shop_btn.pressed.connect(func(): _open_shop("title"))
	pause_resume_btn.pressed.connect(_on_pause_resume_pressed)
	pause_restart_btn.pressed.connect(func(): _open_preshift(GameManager.day, GameManager.mode))
	pause_title_btn.pressed.connect(func():
		GameManager.abandon_shift()
		_show_title_screen())
	receipt_menu_btn.pressed.connect(_show_title_screen)
	restart_button.pressed.connect(_on_receipt_next_pressed)
	shop_close_btn.pressed.connect(_on_shop_close_pressed)


# ==========================================================
# Input: tap-to-aim scanning (multi-touch, mouse on desktop)
# ==========================================================
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and GameManager.is_playing and not GameManager.is_game_over:
		if GameManager.is_paused:
			_on_pause_resume_pressed()
		else:
			_on_pause_pressed()
		return
	var tap_pos := Vector2.ZERO
	var is_tap := false
	if event is InputEventScreenTouch and event.pressed:
		tap_pos = event.position
		is_tap = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		tap_pos = event.position
		is_tap = true
	if is_tap and _handle_game_tap(tap_pos):
		get_viewport().set_input_as_handled()


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


func _handle_game_tap(screen_pos: Vector2) -> bool:
	if not GameManager.is_playing or GameManager.is_paused or GameManager.is_game_over:
		return false
	if top_frame.get_global_rect().has_point(screen_pos):
		return false
	var world := _screen_to_world(screen_pos)
	_aim_scanner(world)
	night.note_tap(world)
	if night.try_tap(world):
		return true
	if _bag_contains(world):
		_hand_bag()
		return true

	# Tapping the customer's hand
	if customer and is_instance_valid(customer) and customer.hand_contains(world):
		_fire_laser(world, false)
		SoundManager.play_misread()
		customer.flash_angry()
		GameManager.register_misread()
		_spawn_floating_text(world + Vector2(0, -26), "손 조심!", Color(1.0, 0.6, 0.3), 15)
		return true

	# Topmost item under the finger
	var best: Node = null
	var best_hit := ""
	for it in items_layer.get_children():
		if not it.has_method("hit_test"):
			continue
		var hit: String = it.hit_test(world)
		if hit == "":
			continue
		if best == null or it.z_index > best.z_index:
			best = it
			best_hit = hit
	if best == null:
		_fire_laser(world, false)
		SoundManager.play_ui_click()
		return true

	if best.is_cat():
		best.handle_tap("perfect")
		return true
	if best.is_flipped:
		# barcode turned away: a tap turns the product (anywhere on the belt)
		best.handle_tap("good")
		return true
	if not _is_in_scan_zone(best.position.x):
		_fire_laser(world, false)
		SoundManager.play_misread()
		GameManager.register_misread()
		_spawn_floating_text(world + Vector2(0, -30), "너무 멀어요!", Color(1.0, 0.7, 0.4), 14)
		pos_item_label.text = "TOO FAR"
		_show_hint("zone", "초록 스캔 구역에 들어왔을 때 찍어요!", best.position)
		return true
	var quality := "perfect" if (best_hit == "barcode" or GameManager.is_power_active("wide") or best.is_power()) else "good"
	_fire_laser(world, true)
	best.handle_tap(quality)
	return true


func _aim_scanner(world: Vector2) -> void:
	scanner_idle = 0.0
	var origin := scanner_base_pos + SCANNER_ORIGIN_OFFSET
	var offset := (world - origin) * 0.28
	offset.x = clampf(offset.x, -70.0, 30.0)
	offset.y = clampf(offset.y, -60.0, 20.0)
	if scanner_tween:
		scanner_tween.kill()
	scanner_tween = create_tween()
	scanner_tween.tween_property(scanner_sprite, "position", scanner_base_pos + offset, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _is_in_scan_zone(x_pos: float) -> bool:
	return absf(x_pos - SCAN_CENTER_X) <= GameManager.get_scan_zone_half_width()


func _belt_point(x: float) -> Vector2:
	var t := (BELT_START.x - x) / (BELT_START.x - BELT_END.x)
	return BELT_START.lerp(BELT_END, t)


# ==========================================================
# Main loop
# ==========================================================
func _process(delta: float) -> void:
	_update_camera_shake(delta)
	_update_laser(delta)
	_update_walkers(delta)

	if not GameManager.is_playing or GameManager.is_paused or GameManager.is_game_over:
		return

	scanner_idle += delta
	if scanner_idle > 0.7 and scanner_sprite.position.distance_to(scanner_base_pos) > 0.5 and (scanner_tween == null or not scanner_tween.is_running()):
		scanner_tween = create_tween()
		scanner_tween.tween_property(scanner_sprite, "position", scanner_base_pos, 0.25)

	_update_belt_treads(delta)
	_update_clock_label()
	_update_customers(delta)
	_update_cat(delta)
	_update_items_in_zone()
	ambient.progress = GameManager.get_progress() if GameManager.mode == "shift" else 0.0

	if GameManager.hp == 1:
		danger_vignette.visible = true
		danger_pulse_time += delta * 6.5
		danger_vignette.modulate.a = 0.35 + 0.45 * ((sin(danger_pulse_time) + 1.0) * 0.5)
	else:
		danger_vignette.visible = false

	if GameManager.is_fever:
		fever_pulse_time += delta * 10.0
		var t := (sin(fever_pulse_time) + 1.0) * 0.5
		var pulse_color := FEVER_COLOR_A.lerp(FEVER_COLOR_B, t)
		fever_rail_top.default_color = pulse_color
		fever_rail_bottom.default_color = pulse_color
		zone_border.default_color = pulse_color
		fever_banner.modulate = Color(1.0, 0.92, 0.35, 0.78 + 0.22 * t)


func _update_items_in_zone() -> void:
	var auto := GameManager.is_power_active("auto")
	for it in items_layer.get_children():
		if not it.has_method("hit_test") or it.is_resolved or it.is_airborne:
			continue
		var in_zone := _is_in_scan_zone(it.position.x)
		it.set_in_zone(in_zone)
		if in_zone and it.is_product():
			if absf(it.position.x - SCAN_CENTER_X) < 30.0 and not hints_shown.has("barcode"):
				_show_hint("barcode", "빨간 테두리 바코드를 탭!", it.position)
		if auto and it.is_product() and absf(it.position.x - SCAN_CENTER_X) < 10.0:
			_fire_laser(it.global_position + Vector2(0, -12), true)
			for _i in range(2):
				if it.is_flipped:
					it.turn()
			it.handle_tap("perfect")
		if it.is_product() and it.is_flipped and it.position.x < 330.0 and not hints_shown.has("turn"):
			_show_hint("turn", "바코드가 안 보이면 탭해서 돌려요!", it.position)
		if it.is_cat() and it.position.x < 300.0 and not hints_shown.has("cat"):
			_show_hint("cat", "고양이는 찍지 마세요!", it.position)
		if it.is_power() and it.position.x < 330.0 and not hints_shown.has("power"):
			_show_hint("power", "캔을 찍으면 파워업!", it.position)


# ==========================================================
# Customers
# ==========================================================
func _update_customers(delta: float) -> void:
	if customer == null or not is_instance_valid(customer):
		customer = null
		if customer_incoming:
			return
		customer_gap -= delta
		if customer_gap <= 0.0:
			if queued_look >= 0:
				customer_incoming = true
				var look := queued_look
				queued_look = -1
				_spawn_counter_customer(look)
			elif not queue_pending:
				_call_next_customer()
		return
	if customer.basket_left <= 1 and queued_look < 0 and not queue_pending:
		_queue_next_shopper()
	if customer.is_leaving or customer.position.x > CustomerScript.HOME.x + 2.0:
		return

	if customer.basket_left > 0:
		if customer.is_busy:
			return
		unload_timer -= delta
		if unload_timer > 0.0:
			return
		# don't stack items at the drop point
		for it in items_layer.get_children():
			if it is Node2D and not it.is_resolved and it.position.distance_to(_belt_point(PLACE_X)) < 46.0:
				unload_timer = 0.12
				return
		var cfg := GameManager.get_config()
		if randf() < float(cfg["snatch"]) and _try_snatch():
			unload_timer = GameManager.get_spawn_interval()
			return
		_deliver_item(randf() < float(cfg["throw"]))
		unload_timer = GameManager.get_spawn_interval() + randf_range(-0.08, 0.08)
	elif not customer.is_busy:
		var cid0: int = customer.get_meta("cid")
		if ledger.has(cid0) and not ledger[cid0]["unloaded"]:
			ledger[cid0]["unloaded"] = true
			_try_settle(cid0)
		elif bag_state == "ready":
			bag_timer -= delta
			bag_label.modulate.a = 0.6 + 0.4 * sin(bag_timer * 12.0)
			if bag_timer <= 0.0:
				_spawn_floating_text(customer.global_position + Vector2(-30, -70), "봉투는 제가 챙길게요!", Color(1.0, 0.6, 0.55), 12)
				customer.flash_angry()
				_finish_customer(false)


func _call_next_customer() -> void:
	customer_incoming = true
	var candidates: Array = []
	for w in walkers_layer.get_children():
		if w.is_available():
			candidates.append(w)
	if candidates.size() > 0:
		var w: Node2D = candidates.pick_random()
		var look: int = w.look_id
		w.reached_counter.connect(func(_w): _spawn_counter_customer(look))
		w.go_to_counter()
	else:
		var look := randi() % LOOKS.size()
		if look == last_look:
			look = (look + 1) % LOOKS.size()
		get_tree().create_timer(0.3).timeout.connect(func(): _spawn_counter_customer(look))


## Send a browsing shopper to the till early so the next order starts right away.
func _queue_next_shopper() -> void:
	var candidates: Array = []
	for w in walkers_layer.get_children():
		if w.is_available():
			candidates.append(w)
	if candidates.is_empty():
		return
	var w: Node2D = candidates.pick_random()
	var look: int = w.look_id
	queue_pending = true
	w.reached_counter.connect(func(_w):
		queue_pending = false
		queued_look = look)
	w.go_to_counter()


func _spawn_counter_customer(look: int) -> void:
	if not GameManager.is_playing or GameManager.is_game_over:
		customer_incoming = false
		return
	last_look = look
	customer_seq += 1
	var cfg := GameManager.get_config()
	var basket_range: Array = cfg["basket"]
	var c: Node2D = CustomerScript.new()
	c.setup(look, LOOKS[look][0], LOOKS[look][1], randi_range(int(basket_range[0]), int(basket_range[1])))
	c.set_meta("cid", customer_seq)
	if night.take_ghost():
		c.set_meta("ghost", true)
	customers_layer.add_child(c)
	if c.has_meta("ghost"):
		c.make_ghost()
		_show_hint("ghost", "깜빡이는 유령 물건! 보일 때 찍어요", Vector2(200, 330))
	customers_by_id[customer_seq] = c
	ledger[customer_seq] = {"left": 0, "miss": false, "unloaded": false, "total": 0, "settling": false}
	_reset_bag()
	customer = c
	_update_pos_customer()
	c.arrive(func():
		customer_incoming = false
		unload_timer = 0.25)
	_update_customer_label()


func _pick_item_type() -> Dictionary:
	var cfg := GameManager.get_config()
	var pool: Array = cfg["items"]
	var opts := {"barcode": int(cfg["barcode"]), "customer": customer.get_meta("cid"), "ghost": customer.has_meta("ghost")}
	if randf() < float(cfg["power"]):
		opts["power"] = ["wide", "slow", "auto", "churu"].pick_random()
		return {"type": 5, "opts": opts}
	var item_name: String = pool.pick_random()
	if item_name == "ramen" and randf() < 0.45:
		item_name = "milk"
	var type: int = {"milk": 0, "onigiri": 1, "chips": 2, "ramen": 3}[item_name]
	opts["discount"] = randf() < float(cfg["discount"])
	opts["hidden"] = randf() < float(cfg["hidden"])
	return {"type": type, "opts": opts}


func _make_item(type: int, opts: Dictionary) -> Node2D:
	var item := ITEM_SCENE.instantiate()
	item.setup(type, BELT_START, BELT_END, opts)
	item.scanned.connect(_on_item_scanned)
	item.partial_hit.connect(_on_item_partial_hit)
	item.flipped.connect(_on_item_flipped)
	item.cat_tapped.connect(_on_item_cat_tapped)
	item.cat_avoided.connect(_on_item_cat_avoided)
	item.missed.connect(_on_item_missed)
	item.tree_exiting.connect(_on_item_gone.bind(item))
	items_layer.add_child(item)
	return item


func _deliver_item(throw_it: bool) -> void:
	var pick := _pick_item_type()
	var c := customer
	var cid: int = c.get_meta("cid")
	c.basket_left -= 1
	ledger[cid]["left"] += 1
	ledger[cid]["total"] += 1
	_update_pos_customer()
	if throw_it:
		var land_x := randf_range(232.0, 300.0)
		c.reach(c.get_shoulder_world() + Vector2(70, -18), 0.12, 0.0, 0.16, func():
			if not GameManager.is_playing:
				return
			var item := _make_item(int(pick["type"]), pick["opts"])
			item.throw_in(c.get_hand_world(), _belt_point(land_x), 0.5)
			SoundManager.play_whoosh()
			_spawn_floating_text(c.get_hand_world() + Vector2(-10, -20), "휙!", Color(1.0, 0.85, 0.5), 14)
			_show_hint("throw", "던진 물건은 더 빨리 와요!", _belt_point(land_x)))
	else:
		var target := _belt_point(PLACE_X)
		c.reach(target + Vector2(0, -40), 0.18, 0.12, 0.24, func():
			if not GameManager.is_playing:
				return
			var item := _make_item(int(pick["type"]), pick["opts"])
			item.place_in(target))


func _try_snatch() -> bool:
	var cid: int = customer.get_meta("cid")
	var zone_right := SCAN_CENTER_X + GameManager.get_scan_zone_half_width() + 12.0
	var choices: Array = []
	for it in items_layer.get_children():
		if it.has_method("hit_test") and it.customer_id == cid and it.is_product() and not it.is_resolved \
				and not it.is_airborne and it.position.x > zone_right and it.position.x < 345.0:
			choices.append(it)
	if choices.is_empty():
		return false
	var it: Node2D = choices.pick_random()
	var c := customer
	var lead: Vector2 = it.move_direction * GameManager.get_belt_speed() * it.speed_mult * 0.22
	c.reach(it.global_position + lead + Vector2(0, -12), 0.22, 0.12, 0.24, func():
		if not is_instance_valid(it) or it.is_resolved or not GameManager.is_playing:
			return
		if it.global_position.distance_to(c.get_hand_world()) > 42.0:
			return
		it.grab()
		if ledger.has(cid):
			ledger[cid]["left"] -= 1
			_try_settle(cid)
		var tw := it.create_tween()
		tw.tween_interval(0.1)
		tw.tween_property(it, "global_position", Vector2(it.global_position.x + 6.0, 318.0), 0.24)
		tw.parallel().tween_property(it, "modulate:a", 0.0, 0.24)
		tw.tween_callback(it.queue_free)
		_spawn_floating_text(c.global_position + Vector2(-40, -70), "앗, 이건 뺄게요~", Color(0.85, 0.9, 1.0), 13)
		_show_hint("snatch", "손님이 빼가는 물건은 안 찍어도 돼요", c.global_position + Vector2(0, 40)), true)
	return true


## Every item the customer put down is scanned, missed or taken back: the bag is ready to hand over.
func _try_settle(cid: int) -> void:
	if not ledger.has(cid):
		return
	var e: Dictionary = ledger[cid]
	if not e["unloaded"] or int(e["left"]) > 0 or e["settling"]:
		return
	e["settling"] = true
	if not GameManager.is_playing or GameManager.is_game_over:
		return
	if customer and is_instance_valid(customer) and customer.get_meta("cid") == cid and bag_count > 0:
		_bag_ready()
	else:
		_finish_customer(false)


func _bag_ready() -> void:
	bag_state = "ready"
	bag_timer = BAG_PATIENCE
	bag_ready_time = GameManager.elapsed_time
	bag_sprite.texture = BAG_FULL
	bag_label.visible = true
	SoundManager.play_chime()
	var tw := bag_sprite.create_tween()
	tw.tween_property(bag_sprite, "scale", Vector2(0.62, 0.62), 0.08)
	tw.tween_property(bag_sprite, "scale", Vector2(0.55, 0.55), 0.12)
	_show_hint("bag", "다 찍었으면 봉투를 탭해서 건네요!", BAG_POS + Vector2(0, -20))


func _bag_contains(world: Vector2) -> bool:
	return bag_state == "ready" and Rect2(BAG_POS + Vector2(-44, -64), Vector2(88, 116)).has_point(world)


func _hand_bag() -> void:
	var secs := GameManager.elapsed_time - bag_ready_time
	var bonus := GameManager.register_bag(secs)
	SoundManager.play_coin()
	SoundManager.haptic(15)
	var c := customer
	# the bag flies up to the customer
	var fly := Sprite2D.new()
	fly.texture = BAG_FULL
	fly.scale = bag_sprite.scale
	fly.material = bag_sprite.material
	fly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fly.global_position = bag_sprite.global_position
	fly.z_index = 44
	effects_layer.add_child(fly)
	var tw := fly.create_tween()
	tw.tween_property(fly, "global_position", c.global_position + Vector2(20, 40), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(fly, "scale", Vector2(0.38, 0.38), 0.28)
	tw.tween_property(fly, "modulate:a", 0.0, 0.15)
	tw.tween_callback(fly.queue_free)
	var fast := secs < 1.2
	_spawn_floating_text(BAG_POS + Vector2(0, -80), ("빠른 포장! " if fast else "") + "+%d" % bonus, Color(1.0, 0.9, 0.45), 15)
	_finish_customer(true)


## The customer leaves; perfect only if nothing was missed and the bag was handed over in time.
func _finish_customer(handed: bool) -> void:
	var c := customer
	if c == null or not is_instance_valid(c):
		return
	var cid: int = c.get_meta("cid")
	var e: Dictionary = ledger.get(cid, {"miss": true})
	var perfect: bool = handed and not e["miss"]
	ledger.erase(cid)
	customers_by_id.erase(cid)
	customer = null
	customer_gap = 0.3 if GameManager.is_rush else randf_range(0.4, 0.6)
	bag_state = "idle"
	bag_label.visible = false
	bag_count = 0
	bag_sprite.texture = BAG_EMPTY
	bag_sprite.modulate.a = 0.0
	bag_sprite.create_tween().tween_property(bag_sprite, "modulate:a", 1.0, 0.25).set_delay(0.25)
	if handed:
		_spawn_floating_text(c.global_position + Vector2(-34, -66), ["감사합니다~", "수고하세요~", "빠르시네요!", "또 올게요~"].pick_random(), Color(0.9, 0.93, 1.0), 12)
	c.leave(perfect)
	if not GameManager.is_playing or GameManager.is_game_over:
		return
	GameManager.register_customer_done(perfect)
	if perfect:
		_spawn_floating_text(Vector2(210, 150), "완벽 계산! ✔", Color(0.5, 1.0, 0.7), 14)
	else:
		_spawn_floating_text(Vector2(210, 150), "계산 실수...", Color(1.0, 0.6, 0.6), 13)
	_update_customer_label()
	_update_pos_customer()


func _reset_bag() -> void:
	bag_state = "idle"
	bag_count = 0
	bag_sprite.texture = BAG_EMPTY
	bag_sprite.modulate.a = 1.0
	bag_label.visible = false
	pos_total_label.text = "$0.00"
	pos_item_label.text = "READY"
	_update_pos_customer()


func _update_pos_customer() -> void:
	if customer and is_instance_valid(customer) and ledger.has(customer.get_meta("cid")):
		var e: Dictionary = ledger[customer.get_meta("cid")]
		pos_cust_label.text = "손님 %d/%d개" % [bag_count, int(e["total"]) + customer.basket_left]
	else:
		pos_cust_label.text = "다음 손님~"


func _build_bag_and_pos() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/pixel_smooth.gdshader")
	var pos_sprite := Sprite2D.new()
	pos_sprite.texture = load("res://assets/gen/pos_terminal.png")
	pos_sprite.centered = false
	pos_sprite.position = Vector2(6, 468)
	pos_sprite.scale = Vector2(0.5, 0.5)
	pos_sprite.material = mat
	pos_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pos_sprite.z_index = -10
	add_child(pos_sprite)
	bag_sprite = Sprite2D.new()
	bag_sprite.texture = BAG_EMPTY
	bag_sprite.position = BAG_POS
	bag_sprite.scale = Vector2(0.55, 0.55)
	bag_sprite.material = mat
	bag_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bag_sprite.z_index = -9
	add_child(bag_sprite)
	bag_label = Label.new()
	bag_label.text = "탭해서 건네기!"
	bag_label.add_theme_font_size_override("font_size", 12)
	bag_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	bag_label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	bag_label.add_theme_constant_override("outline_size", 4)
	bag_label.position = BAG_POS + Vector2(-44, -82)
	bag_label.size = Vector2(88, 18)
	bag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_label.z_index = 46
	bag_label.visible = false
	bag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bag_label)
	pos_cust_label = Label.new()
	pos_cust_label.add_theme_font_size_override("font_size", 10)
	pos_cust_label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8))
	pos_cust_label.position = Vector2(2, 0)
	pos_cust_label.size = Vector2(98, 16)
	pos_cust_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos_cust_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$POSDisplay.add_child(pos_cust_label)
	ItemScript.bag_target = BAG_POS + Vector2(0, -26)


func _item_finished(item: Node) -> void:
	var cid: int = item.customer_id
	if cid < 0 or item.get_meta("counted", false):
		return
	item.set_meta("counted", true)
	if ledger.has(cid):
		ledger[cid]["left"] -= 1
		_try_settle(cid)


func _on_item_gone(item: Node) -> void:
	if item.is_grabbed:
		return
	_item_finished(item)


# ==========================================================
# Walkers (aisle background life)
# ==========================================================
func _update_walkers(delta: float) -> void:
	if GameManager.is_paused:
		return
	walker_timer -= delta
	if walker_timer <= 0.0:
		walker_timer = randf_range(3.0, 6.0) if GameManager.is_playing else randf_range(4.0, 8.0)
		if walkers_layer.get_child_count() < 3:
			var w: Node2D = WalkerScript.new()
			w.setup(randi() % LOOKS.size())
			walkers_layer.add_child(w)
			SoundManager.play_chime()


# ==========================================================
# Counter cat: peek -> jump onto the belt
# ==========================================================
func _reset_peekaboo_cat() -> void:
	if peek_tween:
		peek_tween.kill()
	peek_state = "hidden"
	peek_timer = 0.0
	peek_sprite.position = Vector2(PEEK_X, PEEK_HIDDEN_Y)
	peek_sprite.visible = false
	peek_warn_label.visible = false
	var cfg_cat := float(GameManager.get_config().get("cat", 0.0))
	cat_timer = cfg_cat * randf_range(0.6, 0.9) if cfg_cat > 0.0 else INF


func _update_cat(delta: float) -> void:
	match peek_state:
		"hidden":
			cat_timer -= delta
			if cat_timer <= 0.0:
				peek_state = "up"
				peek_timer = 0.75
				peek_warn_label.visible = true
				peek_warn_label.scale = Vector2(1.2, 1.2)
				SoundManager.play_meow_soft()
				_move_peek_cat(PEEK_UP_Y, 0.18, true)
		"up":
			peek_timer -= delta
			peek_warn_label.modulate.a = 0.55 + 0.45 * sin(peek_timer * 28.0)
			if peek_timer <= 0.0:
				peek_state = "hidden"
				peek_warn_label.visible = false
				if peek_tween:
					peek_tween.kill()
				peek_sprite.visible = false
				peek_sprite.position.y = PEEK_HIDDEN_Y
				var item := _make_item(4, {})
				item.hop_in(Vector2(PEEK_X + 54.0, PEEK_UP_Y + 40.0), _belt_point(randf_range(250.0, 292.0)))
				var base := float(GameManager.get_config().get("cat", 15.0))
				cat_timer = maxf(base * randf_range(0.8, 1.25) * (0.75 if GameManager.is_rush else 1.0), 6.0)


func _move_peek_cat(target_y: float, duration: float, rising: bool) -> void:
	if peek_tween:
		peek_tween.kill()
	peek_tween = create_tween()
	if rising:
		peek_sprite.visible = true
		peek_tween.tween_property(peek_sprite, "position:y", target_y, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		peek_tween.tween_property(peek_sprite, "position:y", target_y, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		peek_tween.tween_callback(func(): peek_sprite.visible = false)


func _handle_cat_penalty(pos: Vector2) -> void:
	_fire_laser(pos, true)
	if GameManager.try_consume_cat_shield():
		SoundManager.play_shield()
		_add_camera_shake(4.0)
		_spawn_floating_text(pos + Vector2(0, -34), "츄르 방어!", Color(0.42, 0.94, 1.0, 1.0), 16)
		pos_item_label.text = "SHIELD OK!"
	else:
		SoundManager.play_meow()
		SoundManager.haptic(80)
		_add_camera_shake(9.5)
		_spawn_floating_text(pos + Vector2(0, -36), "고양이를 찍었다!", Color(1.0, 0.32, 0.44, 1.0), 16)
		pos_item_label.text = "CAT ERROR!"
		GameManager.register_miss()


# ==========================================================
# Screens
# ==========================================================
func _show_title_screen() -> void:
	SoundManager.play_ui_click()
	GameManager.is_playing = false
	GameManager.is_paused = false
	_set_world_tweens_paused(false)
	_clear_world()
	_reset_peekaboo_cat()
	hud.visible = false
	_refresh_title_menu()
	title_overlay.visible = true
	pause_overlay.visible = false
	game_over_overlay.visible = false
	shop_overlay.visible = false
	preshift_overlay.visible = false
	pos_total_label.text = "$0.00"
	pos_item_label.text = "READY..."


func _clear_world() -> void:
	for child in items_layer.get_children():
		child.queue_free()
	for child in effects_layer.get_children():
		child.queue_free()
	for child in customers_layer.get_children():
		child.queue_free()
	customer = null
	customer_incoming = false
	queued_look = -1
	night.reset()
	_reset_bag()
	queue_pending = false
	customers_by_id.clear()
	ledger.clear()
	laser_line.visible = false
	laser_glow.visible = false
	laser_timer = 0.0
	shake_strength = 0.0
	camera.offset = Vector2.ZERO
	if scanner_tween:
		scanner_tween.kill()
	scanner_sprite.position = scanner_base_pos
	danger_vignette.visible = false
	fever_banner.visible = false
	rush_banner.visible = false
	power_label.visible = false
	hint_label.visible = false
	_apply_fever_visuals(false)


func _open_preshift(day_number: int, run_mode: String) -> void:
	SoundManager.play_ui_click()
	selected_day = day_number
	selected_mode = run_mode
	GameManager.abandon_shift()
	_set_world_tweens_paused(false)
	_clear_world()
	GameManager.mode = run_mode
	GameManager.day = day_number
	GameManager._generate_shift_missions()
	var cfg := GameManager.get_config()
	if run_mode == "endless":
		preshift_title.text = "철야 모드"
		preshift_intro.text = "끝없는 밤. 속도는 계속 빨라져요\n최고 기록 %s" % _format_score(GameManager.high_score)
	else:
		preshift_title.text = "DAY %d · %s" % [day_number, cfg["title"]]
		preshift_intro.text = str(cfg["intro"]) + "\n\n목표 점수 %s · 06:00까지 버티기" % _format_score(int(cfg["target"]))
	var lines := "오늘의 미션"
	for m in GameManager.active_missions:
		lines += "\n□ %s  (+%dC)" % [m["title"], m["reward"]]
	preshift_missions.text = lines
	title_overlay.visible = false
	pause_overlay.visible = false
	game_over_overlay.visible = false
	shop_overlay.visible = false
	hud.visible = false
	preshift_overlay.visible = true


func _start_new_run() -> void:
	SoundManager.play_ui_click()
	_clear_world()
	preshift_overlay.visible = false
	title_overlay.visible = false
	hud.visible = true
	for t in toast_box.get_children():
		t.queue_free()
	hints_shown.clear()
	if selected_mode == "endless" or selected_day > 1:
		for k in ["barcode", "zone", "good"]:
			hints_shown[k] = true

	var keep := GameManager.active_missions.duplicate(true)
	GameManager.start_shift(selected_day, selected_mode)
	GameManager.active_missions.assign(keep)
	_update_mission_label()
	_refresh_scan_zone_geometry()
	_reset_peekaboo_cat()
	stage_label.text = "철야" if selected_mode == "endless" else "DAY %d" % selected_day
	customer_gap = 0.4
	pos_total_label.text = "$0.00"
	pos_item_label.text = "OPEN"
	_update_customer_label()
	ambient.progress = 0.0


func _on_game_over(summary: Dictionary) -> void:
	last_summary = summary
	danger_vignette.visible = false
	rush_banner.visible = false
	fever_banner.visible = false
	power_label.visible = false
	hint_label.visible = false
	_apply_fever_visuals(false)
	_on_fever_changed(0.0, false)
	for it in items_layer.get_children():
		if it is CanvasItem:
			var tw := it.create_tween()
			tw.tween_property(it, "modulate:a", 0.0, 0.35)
			tw.tween_callback(it.queue_free)
	if customer and is_instance_valid(customer):
		customer.leave(bool(summary["cleared"]))
		customer = null
	peek_warn_label.visible = false
	if peek_sprite.visible:
		peek_state = "hidden"
		_move_peek_cat(PEEK_HIDDEN_Y, 0.18, false)

	var cleared: bool = summary["cleared"]
	var delay := 0.4
	if cleared and summary["mode"] == "shift":
		SoundManager.play_fever()
		_spawn_floating_text(Vector2(180, 250), "06:00 퇴근!", Color(1.0, 0.9, 0.5), 28)
		ambient.dawn_burst()
		delay = 1.5
	get_tree().create_timer(delay).timeout.connect(func(): _show_receipt(summary))


func _show_receipt(summary: Dictionary) -> void:
	var cleared: bool = summary["cleared"]
	var endless: bool = summary["mode"] == "endless"
	if endless:
		receipt_title_label.text = "철야 영수증"
		receipt_rank_label.text = "%s 까지 버팀" % str(summary["clock"])
	else:
		receipt_title_label.text = ("DAY %d 퇴근 완료!" if cleared else "DAY %d 중도 퇴근...") % int(summary["day"])
		var stars := int(summary["stars"])
		receipt_rank_label.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	final_score_label.text = "점수 %s" % _format_score(int(summary["score"]))
	high_score_label.text = ("최고 %s" % _format_score(int(summary["best"]))) + ("" if endless else "   목표 %s" % _format_score(int(summary["target"])))
	new_record_label.visible = bool(summary["is_new_record"])
	new_record_label.text = "★ 신기록! ★"
	var stats := "스캔 %d · PERFECT %d%% · 최대 콤보 x%d\n손님 %d명 (완벽 계산 %d) · 매출 $%.2f" % [
		int(summary["scanned"]), int(summary["accuracy_pct"]), int(summary["max_combo"]),
		int(summary["customers"]), int(summary["perfect_customers"]), float(summary["revenue"])]
	for m in summary["missions"]:
		stats += "\n%s %s" % ["✔" if m["done"] else "✘", m["title"]]
	receipt_stats_label.text = stats
	receipt_title_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32) if cleared or endless else Color(1.0, 0.45, 0.5))
	_update_receipt_coins()
	var has_next: bool = (not endless) and cleared and int(summary["day"]) < GameManager.DAYS.size()
	restart_button.text = "다음 날" if has_next else "다시하기"
	receipt_menu_btn.text = "메뉴"
	game_over_overlay.visible = true


func _update_receipt_coins() -> void:
	if last_summary.is_empty():
		return
	var txt := "+%d 코인   (보유 %d)" % [int(last_summary["total_coins_earned"]), GameManager.coins]
	if str(last_summary.get("unlocked", "")) != "":
		txt += "\n" + str(last_summary["unlocked"])
	if not bool(last_summary["cleared"]) and last_summary["mode"] == "shift":
		txt += "\n중도 퇴근: 코인 절반"
	receipt_coins_label.text = txt


func _on_receipt_next_pressed() -> void:
	var d := int(last_summary.get("day", 1))
	var run_mode := str(last_summary.get("mode", "shift"))
	if run_mode == "shift" and bool(last_summary.get("cleared", false)) and d < GameManager.DAYS.size():
		_open_preshift(d + 1, "shift")
	else:
		_open_preshift(d, run_mode)


# ==========================================================
# UI construction (menus built on top of the scene's cards)
# ==========================================================
func _build_hud_extras() -> void:
	toast_box = VBoxContainer.new()
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -160.0
	toast_box.offset_right = 160.0
	toast_box.add_theme_constant_override("separation", 4)
	hud.add_child(toast_box)

	mission_label = Label.new()
	mission_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission_label.position = Vector2(12, 74)
	mission_label.add_theme_font_size_override("font_size", 11)
	var mbg := StyleBoxFlat.new()
	mbg.bg_color = Color(0.05, 0.07, 0.12, 0.55)
	mbg.set_corner_radius_all(4)
	mbg.content_margin_left = 6
	mbg.content_margin_right = 6
	mbg.content_margin_top = 2
	mbg.content_margin_bottom = 2
	mission_label.add_theme_stylebox_override("normal", mbg)
	mission_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 0.92))
	mission_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08, 1))
	mission_label.add_theme_constant_override("outline_size", 3)
	hud.add_child(mission_label)

	power_label = Label.new()
	power_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_label.anchor_left = 0.5
	power_label.anchor_right = 0.5
	power_label.anchor_top = 1.0
	power_label.anchor_bottom = 1.0
	power_label.offset_left = -140.0
	power_label.offset_right = 140.0
	power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_label.add_theme_font_size_override("font_size", 13)
	power_label.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	power_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08, 1))
	power_label.add_theme_constant_override("outline_size", 4)
	power_label.visible = false
	hud.add_child(power_label)

	hint_label = Label.new()
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.z_index = 60
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.add_theme_color_override("font_color", Color(1, 1, 1))
	hint_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08, 1))
	hint_label.add_theme_constant_override("outline_size", 4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.85, 0.2, 0.3, 0.92)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	hint_label.add_theme_stylebox_override("normal", sb)
	hint_label.visible = false
	add_child(hint_label)

	for b in [pause_btn, mute_btn]:
		b.text = ""
		b.expand_icon = true
		b.custom_minimum_size = Vector2(26, 24)
	pause_btn.icon = ICONS["pause"]
	_refresh_sound_icons()
	items_label.text = "손님 0명"


func _build_title_menu() -> void:
	title_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	title_guide_label.visible = false
	title_label.text = "MIDNIGHT MART"
	title_label.add_theme_font_size_override("font_size", 24)
	var sub := Label.new()
	sub.text = "심야 편의점 알바 · 삑!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(1.0, 0.55, 0.62))
	title_vbox.add_child(sub)
	title_vbox.move_child(sub, title_label.get_index() + 1)

	day_grid = GridContainer.new()
	day_grid.columns = 4
	day_grid.add_theme_constant_override("h_separation", 5)
	day_grid.add_theme_constant_override("v_separation", 5)
	title_vbox.add_child(day_grid)
	title_vbox.move_child(day_grid, title_start_btn.get_index())

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	sound_toggle = _make_small_button("소리")
	sound_toggle.pressed.connect(_on_mute_pressed)
	vibe_toggle = _make_small_button("진동")
	vibe_toggle.pressed.connect(func():
		GameManager.haptics_on = not GameManager.haptics_on
		SoundManager.haptics_enabled = GameManager.haptics_on
		SoundManager.haptic(30)
		GameManager.save_data()
		_refresh_sound_icons())
	row.add_child(sound_toggle)
	row.add_child(vibe_toggle)
	title_vbox.add_child(row)


## Scene buttons only style "normal"; give hover/pressed/focus the same look (slightly brighter on hover).
func _unify_button_states(node: Node) -> void:
	for child in node.get_children():
		if child is Button and child.has_theme_stylebox_override("normal"):
			var st: StyleBox = child.get_theme_stylebox("normal")
			var hover := st.duplicate()
			if hover is StyleBoxFlat:
				hover.bg_color = hover.bg_color.lightened(0.12)
			child.add_theme_stylebox_override("hover", hover)
			child.add_theme_stylebox_override("pressed", st)
			child.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			if child.has_theme_color_override("font_color"):
				var fc: Color = child.get_theme_color("font_color")
				child.add_theme_color_override("font_hover_color", fc)
				child.add_theme_color_override("font_pressed_color", fc)
				child.add_theme_color_override("font_focus_color", fc)
		_unify_button_states(child)


func _make_small_button(text_value: String) -> Button:
	var b := Button.new()
	b.text = text_value
	b.custom_minimum_size = Vector2(96, 30)
	b.add_theme_font_size_override("font_size", 12)
	var st: StyleBox = title_shop_btn.get_theme_stylebox("normal")
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, st)
	return b


func _refresh_title_menu() -> void:
	var total_stars := 0
	for k in GameManager.day_stars.keys():
		total_stars += int(GameManager.day_stars[k])
	title_meta_label.text = "코인 %d   ·   ★ %d / %d" % [GameManager.coins, total_stars, GameManager.DAYS.size() * 3]
	title_start_btn.text = "DAY %d 출근하기" % GameManager.unlocked_day
	for c in day_grid.get_children():
		c.queue_free()
	for d in range(1, GameManager.DAYS.size() + 2):
		var b := _make_small_button("")
		b.custom_minimum_size = Vector2(58, 40)
		b.add_theme_font_size_override("font_size", 10)
		if d <= GameManager.DAYS.size():
			var stars := int(GameManager.day_stars.get(str(d), 0))
			var unlocked := d <= GameManager.unlocked_day
			b.text = ("DAY %d\n" % d) + (("★".repeat(stars) + "☆".repeat(3 - stars)) if unlocked else "잠김")
			b.disabled = not unlocked
			var day_n := d
			b.pressed.connect(func(): _open_preshift(day_n, "shift"))
		else:
			b.text = "철야\n" + (_format_score(GameManager.high_score) if GameManager.endless_unlocked else "잠김")
			b.disabled = not GameManager.endless_unlocked
			b.pressed.connect(func(): _open_preshift(GameManager.DAYS.size(), "endless"))
		day_grid.add_child(b)
	_refresh_sound_icons()


func _refresh_sound_icons() -> void:
	mute_btn.icon = ICONS["mute"] if SoundManager.muted else ICONS["sound"]
	if sound_toggle:
		sound_toggle.text = " 소리 끔" if SoundManager.muted else " 소리 켬"
		sound_toggle.icon = ICONS["mute"] if SoundManager.muted else ICONS["sound"]
	if vibe_toggle:
		vibe_toggle.text = " 진동 켬" if GameManager.haptics_on else " 진동 끔"
		vibe_toggle.icon = ICONS["vibe"]


func _build_preshift_overlay() -> void:
	preshift_overlay = ColorRect.new()
	preshift_overlay.color = title_overlay.color
	preshift_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	preshift_overlay.visible = false
	$UI.add_child(preshift_overlay)
	$UI.move_child(preshift_overlay, title_overlay.get_index() + 1)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", title_card.get_theme_stylebox("panel"))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(300, 0)
	preshift_overlay.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	preshift_title = Label.new()
	preshift_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preshift_title.add_theme_font_size_override("font_size", 19)
	preshift_title.add_theme_color_override("font_color", Color(1, 0.84, 0.32))
	vb.add_child(preshift_title)
	preshift_intro = Label.new()
	preshift_intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preshift_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preshift_intro.custom_minimum_size = Vector2(264, 0)
	preshift_intro.add_theme_font_size_override("font_size", 12)
	preshift_intro.add_theme_color_override("font_color", Color(0.9, 0.93, 1.0))
	vb.add_child(preshift_intro)
	preshift_missions = Label.new()
	preshift_missions.add_theme_font_size_override("font_size", 12)
	preshift_missions.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0))
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.96, 0.95, 0.9, 0.08)
	msb.set_corner_radius_all(4)
	msb.content_margin_left = 10
	msb.content_margin_right = 10
	msb.content_margin_top = 6
	msb.content_margin_bottom = 6
	preshift_missions.add_theme_stylebox_override("normal", msb)
	vb.add_child(preshift_missions)

	var go := Button.new()
	go.text = "출근!"
	go.custom_minimum_size = Vector2(0, 44)
	go.add_theme_font_size_override("font_size", 16)
	for s in ["normal", "hover", "pressed", "focus"]:
		go.add_theme_stylebox_override(s, title_start_btn.get_theme_stylebox("normal"))
	go.add_theme_color_override("font_color", title_start_btn.get_theme_color("font_color"))
	go.pressed.connect(_start_new_run)
	vb.add_child(go)
	var back := _make_small_button("메뉴로")
	back.custom_minimum_size = Vector2(0, 32)
	back.pressed.connect(_show_title_screen)
	vb.add_child(back)


# ==========================================================
# HUD helpers
# ==========================================================
func _apply_safe_area() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	var win_size := Vector2(DisplayServer.window_get_size())
	if win_size.y <= 0.0:
		return
	var to_vp := vp_size.y / win_size.y
	var top_px := 0.0
	var bottom_px := 0.0
	var simulate := false
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win_pos := Vector2(DisplayServer.window_get_position())
		top_px = maxf(float(safe.position.y) - win_pos.y, 0.0)
		bottom_px = maxf((win_pos.y + win_size.y) - float(safe.end.y), 0.0)
	elif win_size.y / maxf(win_size.x, 1.0) > 1.9:
		simulate = true
		var pt := win_size.y / 844.0
		top_px = SIM_SAFE_TOP_PT * pt
		bottom_px = SIM_SAFE_BOTTOM_PT * pt
	safe_top = top_px * to_vp
	safe_bottom = bottom_px * to_vp

	top_frame.offset_top = 6.0 + safe_top
	top_frame.offset_bottom = 70.0 + safe_top
	mission_label.position = Vector2(12, 74.0 + safe_top)
	fever_banner.offset_top = 112.0 + safe_top
	fever_banner.offset_bottom = 140.0 + safe_top
	rush_banner.offset_top = 138.0 + safe_top
	rush_banner.offset_bottom = 164.0 + safe_top
	toast_box.offset_top = 168.0 + safe_top
	toast_box.offset_bottom = 168.0 + safe_top
	bottom_panel.offset_top = -54.0 - safe_bottom
	bottom_panel.offset_bottom = -8.0 - safe_bottom
	power_label.offset_top = -80.0 - safe_bottom
	power_label.offset_bottom = -60.0 - safe_bottom
	_update_sim_notch(simulate, to_vp)


func _update_sim_notch(show: bool, to_vp: float) -> void:
	if not show:
		if sim_notch:
			sim_notch.visible = false
		return
	if sim_notch == null:
		sim_notch = Panel.new()
		sim_notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 1)
		sb.set_corner_radius_all(20)
		sim_notch.add_theme_stylebox_override("panel", sb)
		$UI.add_child(sim_notch)
	var pt := to_vp * DisplayServer.window_get_size().y / 844.0
	var w := 126.0 * pt
	var h := 37.0 * pt
	var vp_w := get_viewport().get_visible_rect().size.x
	sim_notch.position = Vector2((vp_w - w) * 0.5, 11.0 * pt)
	sim_notch.size = Vector2(w, h)
	sim_notch.visible = true


func _show_toast(text_value: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text_value
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08, 1))
	lbl.add_theme_constant_override("outline_size", 4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.13, 0.20, 0.88)
	sb.set_border_width_all(2)
	sb.border_color = Color(color.r, color.g, color.b, 0.7)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	lbl.add_theme_stylebox_override("normal", sb)
	lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toast_box.add_child(lbl)
	lbl.modulate.a = 0.0
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "modulate:a", 1.0, 0.12)
	tw.tween_interval(1.6)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.3)
	tw.tween_callback(lbl.queue_free)


## One-time contextual tip pointing at a world position.
func _show_hint(key: String, text_value: String, world_pos: Vector2) -> void:
	if hints_shown.has(key):
		return
	hints_shown[key] = true
	hint_label.text = text_value + " ▼"
	hint_label.visible = true
	hint_label.modulate.a = 1.0
	hint_label.reset_size()
	hint_label.position = Vector2(clampf(world_pos.x - hint_label.size.x * 0.5, 4.0, 356.0 - hint_label.size.x), world_pos.y - 96.0)
	var tw := hint_label.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(hint_label, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): hint_label.visible = false)


func _update_mission_label() -> void:
	var lines: Array[String] = []
	for m in GameManager.active_missions:
		if m["done"]:
			lines.append("✔ %s" % m["title"])
		else:
			lines.append("□ %s  %d/%d" % [m["title"], mini(int(m["progress"]), int(m["target"])), int(m["target"])])
	mission_label.text = "\n".join(lines)


func _update_customer_label() -> void:
	items_label.text = "손님 %d명" % GameManager.customers_served


func _setup_belt_treads() -> void:
	for i in range(TREAD_COUNT):
		var tread := Line2D.new()
		tread.width = 2.0
		tread.default_color = Color(0.10, 0.12, 0.16, 0.42)
		belt_treads_layer.add_child(tread)
		belt_treads.append(tread)
		tread_offsets.append(float(i) / float(TREAD_COUNT))
	_update_belt_treads(0.0)


func _belt_top_y(_x: float) -> float:
	return BELT_TOP


func _belt_bottom_y(_x: float) -> float:
	return BELT_BOTTOM


func _update_belt_treads(delta: float) -> void:
	var belt_len := BELT_START.distance_to(BELT_END)
	var step := (GameManager.get_belt_speed() * delta) / belt_len
	for i in range(TREAD_COUNT):
		tread_offsets[i] = fposmod(tread_offsets[i] + step, 1.0)
		var x := lerpf(370.0, -10.0, tread_offsets[i])
		var line := belt_treads[i]
		line.clear_points()
		line.add_point(Vector2(x, BELT_TOP + 3.0))
		line.add_point(Vector2(x, BELT_BOTTOM - 3.0))


func _refresh_scan_zone_geometry() -> void:
	var half_w := GameManager.get_scan_zone_half_width()
	var x1 := SCAN_CENTER_X - half_w
	var x2 := SCAN_CENTER_X + half_w
	var pts := PackedVector2Array([
		Vector2(x1, _belt_top_y(x1) + 2.0), Vector2(x2, _belt_top_y(x2) + 2.0),
		Vector2(x2, _belt_bottom_y(x2) - 4.0), Vector2(x1, _belt_bottom_y(x1) - 4.0),
	])
	zone_fill.polygon = pts
	zone_border.points = pts
	var bx1 := SCAN_CENTER_X - minf(half_w * 0.65, 48.0)
	var bx2 := SCAN_CENTER_X + minf(half_w * 0.65, 48.0)
	var by1 := BELT_TOP + 8.0
	var by2 := BELT_BOTTOM - 8.0
	bracket_tl.points = PackedVector2Array([Vector2(bx1, by1 + 16), Vector2(bx1, by1), Vector2(bx1 + 16, by1)])
	bracket_tr.points = PackedVector2Array([Vector2(bx2 - 16, by1), Vector2(bx2, by1), Vector2(bx2, by1 + 16)])
	bracket_bl.points = PackedVector2Array([Vector2(bx1, by2 - 16), Vector2(bx1, by2), Vector2(bx1 + 16, by2)])
	bracket_br.points = PackedVector2Array([Vector2(bx2 - 16, by2), Vector2(bx2, by2), Vector2(bx2, by2 - 16)])
	zone_label.position = Vector2(SCAN_CENTER_X - zone_label.size.x * 0.5, BELT_BOTTOM - 4.0)
	zone_label.text = "SCAN"


func _update_camera_shake(delta: float) -> void:
	if shake_strength > 0.01:
		camera.offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
		shake_strength = maxf(shake_strength - shake_decay * delta, 0.0)
	else:
		camera.offset = Vector2.ZERO


func _update_laser(delta: float) -> void:
	if laser_timer > 0.0:
		laser_timer -= delta
		if laser_timer <= 0.0:
			laser_line.visible = false
			laser_glow.visible = false


func _update_clock_label() -> void:
	if GameManager.mode == "endless":
		clock_label.text = "%s AM" % GameManager.get_clock_text()
	else:
		clock_label.text = "%s → 06:00" % GameManager.get_clock_text()


func _format_score(value: int) -> String:
	var s := str(value)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return out


func _fire_laser(target_pos: Vector2, strong: bool) -> void:
	var origin := scanner_sprite.position + SCANNER_ORIGIN_OFFSET
	var start_pt := laser_line.to_local(origin)
	var end_pt := laser_line.to_local(target_pos)
	laser_line.clear_points()
	laser_line.add_point(start_pt)
	laser_line.add_point(end_pt)
	laser_line.visible = true
	laser_line.default_color = Color(1, 0.30, 0.34, 0.96) if strong else Color(1, 0.55, 0.45, 0.55)
	laser_glow.clear_points()
	laser_glow.add_point(start_pt)
	laser_glow.add_point(end_pt)
	laser_glow.visible = strong
	laser_timer = LASER_DURATION


func _add_camera_shake(amount: float) -> void:
	shake_strength = maxf(shake_strength, amount)


func _spawn_floating_text(pos: Vector2, text_value: String, color: Color, font_size: int = 16) -> void:
	var ft := FLOATING_TEXT_SCENE.instantiate()
	ft.position = pos
	effects_layer.add_child(ft)
	ft.setup(text_value, color, font_size)


# ==========================================================
# Item events
# ==========================================================
func _on_item_scanned(item: Area2D, quality: String) -> void:
	var pos := item.global_position
	_item_finished(item)
	if item.is_power():
		GameManager.activate_power(item.power_kind)
		SoundManager.play_power()
		_add_camera_shake(5.0)
		_spawn_floating_text(pos + Vector2(0, -44), str(GameManager.POWER_NAMES[item.power_kind]) + "!", Color(0.55, 0.95, 1.0), 17)
		_refresh_scan_zone_geometry()
		_apply_fever_visuals(GameManager.is_fever)
		return
	var is_perfect := quality == "perfect"
	if customer and is_instance_valid(customer) and item.customer_id == customer.get_meta("cid"):
		bag_count += 1
		if bag_count >= 2:
			bag_sprite.texture = BAG_FULL
		var btw := bag_sprite.create_tween()
		btw.tween_interval(0.3)
		btw.tween_property(bag_sprite, "scale", Vector2(0.6, 0.5), 0.05)
		btw.tween_property(bag_sprite, "scale", Vector2(0.55, 0.55), 0.1)
		_update_pos_customer()
	var price: float = item.get_price_usd()
	var earned := GameManager.register_scan(quality, item.get_fever_gain(quality), price, item.get_point_mult())
	if customer and is_instance_valid(customer) and ledger.has(item.customer_id) and item.customer_id == customer.get_meta("cid"):
		ledger[item.customer_id]["sum"] = float(ledger[item.customer_id].get("sum", 0.0)) + price
		pos_total_label.text = "$%.2f" % ledger[item.customer_id]["sum"]
	pos_item_label.text = "%s %.2f" % [item.get_display_name(), price]
	if is_perfect:
		SoundManager.play_perfect(GameManager.combo)
		SoundManager.haptic(12)
		_add_camera_shake(4.0)
		_spawn_floating_text(pos + Vector2(0, -40), "PERFECT!\n+%d" % earned, Color(1.0, 0.88, 0.32, 1.0), 15)
	else:
		SoundManager.play_beep(GameManager.combo)
		_add_camera_shake(2.2)
		_spawn_floating_text(pos + Vector2(0, -36), "GOOD +%d" % earned, Color(0.55, 0.96, 0.78, 1.0), 14)
		_show_hint("good", "바코드를 정확히 맞히면 PERFECT!", pos)


func _on_item_partial_hit(item: Area2D, _quality: String) -> void:
	SoundManager.play_bundle_hit()
	_add_camera_shake(2.5)
	_spawn_floating_text(item.global_position + Vector2(0, -70), "1/2  다음 바코드!", Color(1.0, 0.75, 0.30, 1.0), 13)
	_show_hint("ramen", "1+1은 바코드 2개!", item.position)


func _on_item_flipped(item: Area2D) -> void:
	SoundManager.play_flip()


func _on_item_cat_tapped(item: Area2D) -> void:
	_handle_cat_penalty(item.global_position + Vector2(0, -14))


func _on_item_cat_avoided(_item: Area2D) -> void:
	GameManager.register_cat_avoided()
	SoundManager.play_meow_soft()


func _on_item_missed(item: Area2D) -> void:
	if ledger.has(item.customer_id):
		ledger[item.customer_id]["miss"] = true
	_item_finished(item)
	var c = customers_by_id.get(item.customer_id)
	if c and is_instance_valid(c):
		c.had_miss = true
		c.flash_angry()
	SoundManager.play_miss()
	SoundManager.haptic(60)
	_add_camera_shake(7.5)
	_spawn_floating_text(Vector2(40.0, 380.0), "MISS!", Color(1.0, 0.32, 0.36, 1.0), 19)
	pos_item_label.text = "MISSED!"
	GameManager.register_miss()


# ==========================================================
# GameManager signals
# ==========================================================
func _on_score_changed(new_score: int, _best: int) -> void:
	score_label.text = "SCORE %s" % _format_score(new_score)


func _on_combo_changed(new_combo: int) -> void:
	combo_label.text = "COMBO x%d" % new_combo
	combo_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34) if new_combo > 0 else Color(0.75, 0.80, 0.90))


func _on_hp_changed(new_hp: int, max_hp: int) -> void:
	var hearts := ""
	for i in range(max_hp):
		hearts += "♥ " if i < new_hp else "♡ "
	hp_label.text = hearts.strip_edges()


func _on_shields_changed(count: int) -> void:
	shield_label.visible = count > 0
	shield_label.text = "츄르 x%d" % count


func _on_healed_hp() -> void:
	SoundManager.play_heal()
	_show_toast("♥ HP +1!", Color(0.38, 1.0, 0.65))


func _on_mission_completed(title: String, reward: int) -> void:
	SoundManager.play_buy()
	_show_toast("미션 완료! %s  +%dC" % [title, reward], Color(0.45, 0.96, 1.0))


func _on_power_changed(kind: String, time_left: float, _duration: float) -> void:
	if time_left <= 0.0:
		power_label.visible = false
		_refresh_scan_zone_geometry()
		_apply_fever_visuals(GameManager.is_fever)
		return
	power_label.visible = true
	power_label.text = "⚡ %s  %.1f초" % [GameManager.POWER_NAMES.get(kind, kind), time_left]


func _on_fever_changed(value: float, is_active: bool) -> void:
	fever_bar.value = value
	fever_title.text = "★ FEVER! x2 ★" if is_active else "FEVER %d%%" % int(round(value))


func _on_fever_started() -> void:
	fever_pulse_time = 0.0
	_apply_fever_visuals(true)
	SoundManager.play_fever()
	_add_camera_shake(6.0)
	_spawn_floating_text(Vector2(180.0, 290.0), "FEVER!", Color(1.0, 0.84, 0.18, 1.0), 26)
	pos_item_label.text = "FEVER x2!!"


func _on_fever_ended() -> void:
	_apply_fever_visuals(false)


func _apply_fever_visuals(active: bool) -> void:
	fever_banner.visible = active
	fever_rail_top.visible = active
	fever_rail_bottom.visible = active
	if active:
		zone_fill.color = ZONE_FILL_FEVER
		zone_border.default_color = FEVER_COLOR_A
		fever_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25, 1.0))
	else:
		zone_fill.color = ZONE_FILL_WIDE if GameManager.is_power_active("wide") else ZONE_FILL_NORMAL
		zone_border.default_color = ZONE_BORDER_NORMAL
		fever_title.add_theme_color_override("font_color", Color(1.0, 0.62, 0.72, 1.0))


func _on_rush_changed(active: bool) -> void:
	rush_banner.visible = active
	rush_banner.text = "⚡ 러시아워! ⚡"
	if active:
		SoundManager.play_rush()
		_add_camera_shake(5.0)
		pos_item_label.text = "RUSH HOUR!"


func _on_upgrades_changed() -> void:
	_refresh_scan_zone_geometry()
	_rebuild_shop_list()


# ==========================================================
# Buttons
# ==========================================================
func _on_pause_pressed() -> void:
	if not GameManager.is_playing or GameManager.is_game_over:
		return
	SoundManager.play_ui_click()
	GameManager.is_paused = true
	_set_world_tweens_paused(true)
	pause_overlay.visible = true


func _on_pause_resume_pressed() -> void:
	SoundManager.play_ui_click()
	GameManager.is_paused = false
	_set_world_tweens_paused(false)
	pause_overlay.visible = false


## Customers, walkers and items animate with their own tweens; freeze them while paused.
func _set_world_tweens_paused(paused: bool) -> void:
	for layer in [items_layer, customers_layer, walkers_layer]:
		layer.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT


func _on_mute_pressed() -> void:
	SoundManager.muted = not SoundManager.muted
	GameManager.sound_on = not SoundManager.muted
	GameManager.save_data()
	_refresh_sound_icons()
	if not SoundManager.muted:
		SoundManager.play_ui_click()


func _open_shop(return_to: String) -> void:
	SoundManager.play_ui_click()
	shop_return_target = return_to
	title_overlay.visible = false
	game_over_overlay.visible = false
	shop_overlay.visible = true
	_rebuild_shop_list()


func _on_shop_close_pressed() -> void:
	SoundManager.play_ui_click()
	shop_overlay.visible = false
	if shop_return_target == "gameover":
		_update_receipt_coins()
		game_over_overlay.visible = true
	else:
		_refresh_title_menu()
		title_overlay.visible = true


func _rebuild_shop_list() -> void:
	shop_coins_label.text = "코인 %d" % GameManager.coins
	for child in shop_items_box.get_children():
		child.queue_free()
	for key in ["wide_scan", "cat_shield", "fever_boost", "energy_drink"]:
		var def: Dictionary = GameManager.UPGRADE_DEFS[key]
		var lv := GameManager.get_upgrade_level(key)
		var is_max := lv >= GameManager.UPGRADE_MAX_LV
		var cost := GameManager.get_upgrade_cost(key)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		title.text = "%s  Lv.%d/%d" % [str(def["name"]), lv, GameManager.UPGRADE_MAX_LV]
		title.add_theme_font_size_override("font_size", 12)
		title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
		info.add_child(title)
		var desc := Label.new()
		desc.text = str(def["desc"])
		desc.add_theme_font_size_override("font_size", 10)
		desc.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94, 1.0))
		info.add_child(desc)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(78, 34)
		btn.add_theme_font_size_override("font_size", 11)
		if is_max:
			btn.text = "MAX"
			btn.disabled = true
		else:
			btn.text = "%d C" % cost
			btn.disabled = GameManager.coins < cost
			var upgrade_key: String = key
			btn.pressed.connect(func():
				if GameManager.buy_upgrade(upgrade_key):
					SoundManager.play_buy())
		row.add_child(info)
		row.add_child(btn)
		shop_items_box.add_child(row)
