extends Node2D
## Night events that break up the shift: blackout, shoplifter and the 04:44 ghost customer.
## GameManager schedules them (night_event signal); this node plays them out on top of main.gd.

const ThiefScript := preload("res://scenes/thief.gd")
const DARK_SHADER: Shader = preload("res://assets/shaders/blackout.gdshader")
const BLACKOUT_TIME := 11.0
const TAP_LIGHT_TIME := 0.55

var main: Node2D
var dark: ColorRect
var dark_mat: ShaderMaterial
var blackout_left: float = 0.0
var dark_amount: float = 0.0
var dark_tween: Tween
var tap_light_left: float = 0.0
var flash: float = 0.0
var flash_timer: float = 0.0
var thief: Node2D = null
var ghost_next: bool = false
var time: float = 0.0


func _ready() -> void:
	z_index = 32   # above the belt items (10..30), below the laser, the scanner hand and texts
	dark_mat = ShaderMaterial.new()
	dark_mat.shader = DARK_SHADER
	dark = ColorRect.new()
	dark.position = Vector2(-120, -240)
	dark.size = Vector2(600, 1160)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.material = dark_mat
	dark.visible = false
	add_child(dark)


func reset() -> void:
	blackout_left = 0.0
	dark_amount = 0.0
	if dark_tween:
		dark_tween.kill()
	dark.visible = false
	flash = 0.0
	tap_light_left = 0.0
	ghost_next = false
	if thief and is_instance_valid(thief):
		thief.queue_free()
	thief = null
	if main and main.ambient:
		main.ambient.modulate = Color.WHITE


func is_blackout() -> bool:
	return blackout_left > 0.0


func start_event(kind: String) -> void:
	if not GameManager.is_playing or GameManager.is_game_over:
		return
	match kind:
		"blackout":
			_start_blackout()
		"thief":
			_spawn_thief()
		"ghost":
			ghost_next = true
			SoundManager.play_ghost()
			main._show_toast("04:44... 등골이 서늘해요", Color(0.7, 0.85, 1.0))


# ---------- blackout ----------
func _start_blackout() -> void:
	if is_blackout():
		return
	blackout_left = BLACKOUT_TIME
	dark.visible = true
	SoundManager.play_power_down()
	main._show_toast("정전! 스캐너 불빛 안에서만 보여요", Color(1.0, 0.85, 0.4))
	main._show_hint("blackout", "불빛 속 바코드를 노려요!", Vector2(165, 400))
	if dark_tween:
		dark_tween.kill()
	# lights stutter out
	dark_tween = create_tween()
	for a in [0.7, 0.0, 0.85, 0.2, 1.0]:
		dark_tween.tween_property(self, "dark_amount", a, 0.07)
	flash_timer = randf_range(1.5, 3.0)


func _end_blackout() -> void:
	SoundManager.play_power_up()
	main._show_toast("전기가 돌아왔어요", Color(0.6, 1.0, 0.75))
	if dark_tween:
		dark_tween.kill()
	dark_tween = create_tween()
	for a in [0.3, 0.9, 0.0]:
		dark_tween.tween_property(self, "dark_amount", a, 0.08)
	dark_tween.tween_callback(func(): dark.visible = false)


func note_tap(world: Vector2) -> void:
	if not is_blackout():
		return
	dark_mat.set_shader_parameter("light1", world)
	tap_light_left = TAP_LIGHT_TIME


# ---------- shoplifter ----------
func _spawn_thief() -> void:
	if thief and is_instance_valid(thief):
		return
	thief = ThiefScript.new()
	var d := GameManager.day if GameManager.mode == "shift" else 7
	thief.setup(lerpf(4.2, 3.2, clampf(float(d - 3) / 4.0, 0.0, 1.0)))
	thief.escaped.connect(_on_thief_escaped)
	main.walkers_layer.add_child(thief)
	SoundManager.play_chime()
	main._show_hint("thief", "수상한 손님! 탭해서 잡아요", Vector2(250, 260))


## Called first by main._handle_game_tap. Returns true when the tap caught the thief.
func try_tap(world: Vector2) -> bool:
	if thief == null or not is_instance_valid(thief) or not thief.contains(world):
		return false
	thief.catch()
	main._fire_laser(world, true)
	SoundManager.play_caught()
	SoundManager.haptic(40)
	main._spawn_floating_text(thief.global_position + Vector2(0, -120), "도둑 잡았다! +500", Color(0.5, 1.0, 0.7), 16)
	main._show_toast("도둑 검거! +500", Color(0.5, 1.0, 0.7))
	GameManager.register_thief(true)
	thief = null
	return true


func _on_thief_escaped(t: Node2D) -> void:
	if thief == t:
		thief = null
	if not GameManager.is_playing or GameManager.is_game_over:
		return
	SoundManager.play_alarm()
	main._add_camera_shake(6.0)
	main._spawn_floating_text(t.global_position + Vector2(0, -120), "도둑맞았다!", Color(1.0, 0.35, 0.4), 16)
	main._show_toast("도둑이 과자를 훔쳐 갔어요 (하트 -1)", Color(1.0, 0.45, 0.45))
	GameManager.register_thief(false)


# ---------- 04:44 ghost ----------
## main.gd calls this for each new counter customer.
func take_ghost() -> bool:
	if ghost_next:
		ghost_next = false
		return true
	return false


func _process(delta: float) -> void:
	time += delta
	if GameManager.is_paused:
		return
	if is_blackout() and GameManager.is_playing:
		blackout_left -= delta
		flash_timer -= delta
		if flash_timer <= 0.0:
			flash_timer = randf_range(2.2, 4.0)
			flash = 1.0
			SoundManager.play_thunder()
		if blackout_left <= 0.0:
			blackout_left = 0.0
			_end_blackout()
	elif is_blackout():
		blackout_left = 0.0
		_end_blackout()
	flash = maxf(flash - delta * 4.0, 0.0)
	tap_light_left = maxf(tap_light_left - delta, 0.0)
	if dark.visible:
		dark_mat.set_shader_parameter("amount", dark_amount)
		dark_mat.set_shader_parameter("flash", flash * 0.8)
		dark_mat.set_shader_parameter("light0", Vector2(main.SCAN_CENTER_X, 400.0))
		var hw: float = GameManager.get_scan_zone_half_width()
		dark_mat.set_shader_parameter("radius0", Vector2(hw + 34.0, 80.0))
		dark_mat.set_shader_parameter("radius1", 58.0 * (tap_light_left / TAP_LIGHT_TIME))
	# the customer's hand belongs to the dark too
	var c = main.customer
	if c and is_instance_valid(c) and c.arm:
		c.arm.z_index = 31 if dark_amount > 0.05 else 42
