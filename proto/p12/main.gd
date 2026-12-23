extends Node3D
# P12 look prototype: scan at the counter, spot the thief, chase, arrest, power cut. One verb everywhere: draw a line over barcodes.
const KINDS := ["can_a", "can_b", "tea", "juice", "chips_a", "chips_b", "chips_c", "noodle", "milk", "onigiri", "choco"]
const TUNE := [0, 4, 7, 12, 7, 12, 16, 19, 24, 19, 24, 28]
const PERIOD := 4.6
const SPOTS := [Vector2(-0.30, 0.98), Vector2(-0.11, 1.00), Vector2(0.07, 0.98), Vector2(-0.33, 0.75), Vector2(-0.14, 0.77), Vector2(0.05, 0.75), Vector2(0.24, 0.77), Vector2(-0.22, 0.57), Vector2(-0.03, 0.58), Vector2(0.16, 0.57)]
const SEAT := -0.07; const BAG := Vector3(0.30, 1.0, -1.03); const TRUCK_TIME := 18.0; const GATE := 0.50   # boxes count once they are through the green gate
const NAMES := {"boy": "지호", "grandpa": "박 할아버지", "kid": "꼬마 도윤", "yuna": "셀카 유나", "kim": "김 대리", "sunja": "순자 할머니", "mina": "간호사 미나", "thief": "도둑"}
const TALK := {"boy": ["안녕하세요!", "감사합니다!"], "grandpa": ["어디 보자... 천천히 꺼내마", "고맙네, 젊은이"], "kid": ["심부름 왔어요!", "엄마한텐 비밀이에요!"], "yuna": ["잠깐, 한 장만요!", "인생샷 건졌다!"], "kim": ["막차까지 1분이에요!", "살았다, 막차 탔어요!"], "sunja": ["흥이 나야 장도 보지!", "오늘 밤도 신나게!"], "mina": ["가지런히 둘게요", "야간 근무, 파이팅!"]}
const HINT := {"boy": "한 줄로 그어요", "grandpa": "바구니를 톡톡, 빨리 나와요", "kid": "한 줄로 그어요", "yuna": "찰칵! 하면 자리가 바뀌어요", "kim": "빠를수록 팁이 많아요", "sunja": "물건도 박자를 타요", "mina": "두 줄을 한 번에 그어요"}
const TILT := -0.40; const LIMIT := 25.0
const DARK := Vector3(0.03, 0.04, 0.10)
var mode := "counter"; var clock := 0.0;
var cam: Camera3D; var hud; var env: Environment
var store: Node3D; var hall: Node3D; var chunks: Array[Node3D] = []; var baked: Array[ShaderMaterial] = []; var street_m: ShaderMaterial
var guest: Node3D; var thief: Node3D; var gj := {}; var tj := {}; var scanner: Node3D; var bag: Node3D
var key: DirectionalLight3D; var back: DirectionalLight3D
var props := {}; var items := []      # {n, vel, spin, r, state, t, from}
var cash := 0.0; var shown := 0.0; var combo := 0; var quiet := 0.0
var down := false; var trail := PackedVector2Array(); var tip := Vector2(195, 700); var aim := Vector2(195, 640)
var run := 0.0; var gap := 3.7; var speed := 0.0; var next_throw := 0.0; var fall := 0.0; var thief_z := -7.0; var spotted := false
var power := Vector3.ONE; var power_to := Vector3.ONE; var siren := 0.0; var torch := 0.0; var bot := false; var show_fps := false; var shots := []; var shot_dir := ""; var age := 0.0; var frame := 0
var start := "counter"; var waves := 0
var cast := {}; var who := "boy"; var ev := ""; var plan := []; var night := 0; var night_cash := 0.0; var last_ev := ""; var only := ""   # tonight: guests and events in order
var guest_line := 0; var dealt := false; var todo := []; var next_item := 0.0; var sneaks := 0; var shake := 0.0; var base_y := 0.0
var basket: Node3D; var truck: Node3D; var ramp: Node3D; var horn: AudioStreamWAV; var best := 0; var spawn := 0.0; var boxes := 0; var lane := 0.0
var halt := false; var disco := 0.0; var tip_left := 0.0; var snap_t := 0.0; var line_best := 0; var stops := 5; var stop_at := 0; var decks := {}; var dance; var book; var machine: Node3D; var knob: Node3D; var prize := {}; var pulls := 0; var twist := 0.0; var boombox: Node3D; var won := []
var cheer := 0.0; var brow_y := 0.0; var codes: Array[ShaderMaterial] = []
var mus := {}; var blob_mat: ShaderMaterial; var step_t := 0.0; var bench := 0.0; var low := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--bot": bot = true
		if a == "--fps": show_fps = true
		if a.begins_with("--shots="): shot_dir = a.get_slice("=", 1)
		if a.begins_with("--only="): only = a.get_slice("=", 1)
		if a.begins_with("--mode="): mode = a.get_slice("=", 1)
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("location.search", true); show_fps = str(q).contains("fps"); bot = str(q).contains("bot")
		for k in ["truck", "thief", "dark", "dance", "close"] + NAMES.keys() + ["shuffle", "club", "idol", "sync", "waack", "piano"]: if str(q).contains(k): only = k
	_world(); _people(); _sound(); dance = preload("res://dance.gd").new(); dance.main = self; dance.ball = props.mirrorball; dance.add_child(props.mirrorball); add_child(dance)
	var cl := CanvasLayer.new(); add_child(cl); var v := ColorRect.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; var vm := ShaderMaterial.new(); vm.shader = Shader.new()
	vm.shader.code = "shader_type canvas_item; void fragment(){ float d=length((UV-vec2(0.5,0.46))*vec2(0.85,1.0)); COLOR=vec4(0.01,0.01,0.05,smoothstep(0.34,0.74,d)*0.62);}"; v.material = vm; cl.add_child(v)
	hud = preload("res://hud.gd").new(); hud.main = self; hud.font = load("res://font/f.ttf"); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(hud); book = preload("res://book.gd").new(); book.main = self; book.font = hud.font; book.set_anchors_preset(Control.PRESET_FULL_RECT); book.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(book)
	if only in dance.SONGS: dance.only = only; only = "dance"
	start = mode; _warm()

var steps: Array[Callable] = []; var step_n := 0; var draw_steps := 0
func _warm() -> void:   # one thing per frame, with a bar: the first picture of each kind makes the phone prepare its drawing program
	mode = "warm"; hud.cover = 1.0; cam.position = Vector3(0, 1.6, 0.27); cam.rotation = Vector3(-0.35, 0, 0); thief.position = Vector3(0.3, 0, -2.6); thief.hide(); store.hide(); hall.hide(); guest.hide(); bag.hide(); scanner.hide()
	for part in store.get_children(): part.hide(); steps.append(part.show)
	steps[0] = func() -> void: store.show(); store.get_child(0).show()
	for n in [guest, scanner, bag, machine, truck, dance, hall, thief]: steps.append(n.show)
	steps.append(func() -> void: _spark(Vector3(0, 1.2, -1.0)))
	steps.append(func() -> void: for i in KINDS.size(): var d := _new_item(KINDS[i]); d.state = "show"; d.n.position = Vector3(-0.3 + 0.06 * i, 1.1, -1.0))
	draw_steps = steps.size()
	var snd: Array = [mus.music_base.stream, mus.music_drive.stream, mus.rain.stream, horn] + dance.streams.values() + Sound.voices.values()
	for p in Sound.get_property_list(): if String(p.name).begins_with("sfx_") and Sound.get(p.name) is AudioStream: snd.append(Sound.get(p.name))
	for a in snd: if a is AudioStream and a.can_be_sampled(): steps.append(func() -> void: if not AudioServer.is_stream_registered_as_sample(a): AudioServer.register_stream_as_sample(a))   # unpacked now, so it sounds the moment it is asked for
func _do_warm(_dt: float) -> void:
	if frame < 3: return
	if step_n < steps.size():
		var t0 := Time.get_ticks_msec(); var drawn := step_n < draw_steps; steps[step_n].call(); step_n += 1
		while not drawn and step_n < steps.size() and Time.get_ticks_msec() - t0 < 30: steps[step_n].call(); step_n += 1   # sounds need no picture: several at once
		return
	for part in store.get_children(): part.show()
	dance.hide(); power = Vector3.ONE; torch = 0.0
	if bot or shot_dir != "": hud.cover = 0.99; _begin()
	else: _set_counter(); mode = "title"; clock = 0; hud.cover = 0.99; _seat("boy"); bag.hide(); scanner.hide()
func _do_title(_dt: float) -> void:
	_guest_pose(_dt, 0.0); cheer = 0.6; gj.garmR.rotation = Vector3(-0.3, 0, 2.55 + sin(clock * 6.0) * 0.22); gj.gforeR.rotation = Vector3(-0.2, 0, 0)
func _begin() -> void:   # to work
	for k in mus: mus[k].play()
	scanner.show()
	if start == "chase": _chase()
	else: _next()

func _sm(path: String, tex: Texture2D = null) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(path)
	if tex: m.set_shader_parameter("tex", tex)
	return m
func _part(par: Node3D, mesh: String, mat: ShaderMaterial, mir := false, clip := Vector2(-100, 100), order := 0) -> void:
	var n := MeshInstance3D.new(); n.mesh = load("res://mesh/%s.res" % mesh)
	var m := mat
	if mir or clip.x > -99:
		m = mat.duplicate(); m.set_shader_parameter("mirror", 1.0 if mir else 0.0); m.set_shader_parameter("clip", clip)
	if mir: n.scale.y = -1
	m.render_priority = order; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(n)
	if m not in baked: baked.append(m)
func _room(par: Node3D, tag: String, clip: Vector2) -> void:
	var lm: Texture2D = load("res://art/lm_shell.png")
	var sh := _sm("res://shell.gdshader"); sh.set_shader_parameter("lm", lm); var fl := _sm("res://floor.gdshader"); fl.set_shader_parameter("lm", lm)
	var pal: Texture2D = load("res://art/palette.png")
	for mir in [false, true]:
		_part(par, "fixtures" + tag, _sm("res://baked.gdshader", pal), mir, clip); _part(par, "pack" + tag, _sm("res://baked.gdshader", load("res://art/pack.webp")), mir, clip)
		_part(par, "drink" + tag, _sm("res://baked.gdshader", load("res://art/drink.webp")), mir, clip); _part(par, "glow" + tag, _sm("res://glow.gdshader", pal), mir, clip); _part(par, "shell" + tag, sh, mir, clip)
	_part(par, "shell" + tag, fl, false, clip, -5)
	if tag != "_end": _part(par, "glass" + tag, _sm("res://glass.gdshader"), false)
func _street(par: Node3D, z: float) -> void:
	if not street_m: street_m = _sm("res://street.gdshader", load("res://art/street.webp"))
	for mir in [1.0, -1.0]:
		var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.orientation = PlaneMesh.FACE_Z; pm.size = Vector2(11, 6.16); q.mesh = pm; q.material_override = street_m; q.position = Vector3(0.5, 1.33 * mir, z); q.scale.y = mir; par.add_child(q)

func _world() -> void:
	store = Node3D.new(); add_child(store); _room(store, "", Vector2(-100, 100)); _street(store, -11.5)
	var ct := _sm("res://counter.gdshader"); ct.set_shader_parameter("lm", load("res://art/lm_counter.png")); ct.set_shader_parameter("pano", load("res://art/pano.res")); _part(store, "counter", ct); var cn := store.get_child(store.get_child_count() - 1) as Node3D; cn.name = "counter"; cn.scale.z = 1.3; cn.position.z = 0.372
	hall = Node3D.new(); add_child(hall)
	for i in 4: var c := Node3D.new(); hall.add_child(c); chunks.append(c); _room(c, "_mid", Vector2(-7.6, -3.0))
	var e := Node3D.new(); hall.add_child(e); _room(e, "_end", Vector2(-9.2, -7.6)); e.position.z = -9.2 + 7.6; _street(e, -10.4)
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.01, 0.01, 0.025)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.adjustment_enabled = true; env.adjustment_contrast = 1.05; env.adjustment_saturation = 1.10; env.tonemap_exposure = 1.22; env.tonemap_white = 3.4
	env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_strength = 0.9; env.glow_bloom = 0.04; env.glow_hdr_threshold = 0.92; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	cam = Camera3D.new(); cam.fov = 64; cam.near = 0.05; cam.far = 40; add_child(cam)
	key = DirectionalLight3D.new(); key.rotation_degrees = Vector3(-46, 28, 0); key.light_color = Color(1, 0.86, 0.70); key.light_energy = 0.95   # not in the scene: the toy shader does the lighting, these only hold the numbers
	back = DirectionalLight3D.new(); back.rotation_degrees = Vector3(-24, 212, 0); back.light_color = Color(0.45, 0.72, 1.0); back.light_energy = 0.9
	blob_mat = ShaderMaterial.new(); blob_mat.shader = Shader.new(); blob_mat.shader.code = "shader_type spatial; render_mode unshaded, depth_draw_never; void fragment(){ ALBEDO=vec3(0.0,0.0,0.015); ALPHA=pow(clamp(1.0-length(UV-0.5)*2.0,0.0,1.0),1.4)*0.72; }"

const LOOKS := {"fab": [0.88, 0.0, 0.30], "skinm": [0.52, 0.0, 0.30], "hairm": [0.42, 0.0, 0.26], "gloss": [0.14, 0.0, 0.0], "mirror": [0.10, 0.95, 0.0], "chrome": [0.22, 0.95, 0.0]}   # rough, metal, rim
var toys := {}
func _dress(root: Node, _wool := true) -> void:   # every imported model gets the same toy shader, only its numbers differ
	for n in root.find_children("*", "MeshInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in n.mesh.get_surface_count():
			var o := n.mesh.surface_get_material(i) as StandardMaterial3D
			if not o: continue
			if not toys.has(o):
				var k := o.resource_name; var clear := k in ["glassy", "visor_"]; var m := _sm("res://toy_clear.gdshader" if clear else "res://toy.gdshader"); m.resource_name = k; toys[o] = m
				var person := k in ["fab", "skinm", "hairm", "gloss"]; var lk: Array = LOOKS.get(k, [o.roughness, o.metallic, 0.1]); var c := o.albedo_color.srgb_to_linear()
				if k in ["pack", "drink", "barcode"]: c = Color.WHITE; m.set_shader_parameter("tex", load("res://art/%s" % ("barcode.png" if k == "barcode" else k + ".webp")))
				m.set_shader_parameter("base", Vector3.ONE if person else Vector3(c.r, c.g, c.b)); m.set_shader_parameter("vc", 1.0 if person else 0.0); m.set_shader_parameter("rough", lk[0]); m.set_shader_parameter("metal", lk[1]); m.set_shader_parameter("rim", lk[2]); m.set_shader_parameter("pano", load("res://art/pano.res"))
				if k in ["fab", "sack"]: m.set_shader_parameter("knit", load("res://art/knit.png")); m.set_shader_parameter("wool", 0.5); m.set_shader_parameter("wool_n", 26.0 if k == "fab" else 17.0)
				if clear: m.set_shader_parameter("alpha", 0.16 if k == "glassy" else 0.72)
				if k == "ghost": m.set_shader_parameter("emis", Vector3(0.16, 0.22, 0.36))
				if k.begins_with("lamp"): m.set_shader_parameter("emis", Vector3(c.r, c.g, c.b) * 1.6)
				if k == "barcode": codes.append(m)
			n.mesh.surface_set_material(i, toys[o])
func _joints(root: Node) -> Dictionary:
	var d := {}
	for n in root.find_children("*", "Node3D", true, false): d[String(n.name)] = n
	return d
func _blob(par: Node3D, w: float, at := Vector3(0, 0.004, 0)) -> MeshInstance3D:
	var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(w, w); q.mesh = pm; q.material_override = blob_mat; q.position = at; par.add_child(q); return q
func _hire(id: String, file: String, y: float, size: float) -> void:
	var n: Node3D = load("res://art/%s.glb" % file).instantiate(); add_child(n); _dress(n); n.scale = Vector3.ONE * size; var j := _joints(n); n.hide()
	j.ghead.scale = Vector3.ONE * (1.17 if id == "kid" else 1.10)
	cast[id] = {"n": n, "j": j, "brow": j.gbrow.position.y, "y": y}
func _seat(id: String) -> void:
	for c in cast.values(): c.n.hide()
	var c: Dictionary = cast[id]; who = id; guest = c.n; gj = c.j; brow_y = c.brow; base_y = c.y; guest.position = Vector3(SEAT, base_y, -1.86); guest.show()
func _people() -> void:
	for k in [["boy", -0.13, 1.0], ["grandpa", -0.17, 1.0], ["kid", 0.0, 0.80], ["yuna", -0.12, 0.97], ["kim", -0.14, 1.02], ["sunja", -0.10, 0.94], ["mina", -0.12, 0.98]]: _hire(k[0], k[0], k[1], k[2])
	_seat("boy")
	var pt: Node = load("res://art/party.glb").instantiate(); _dress(pt, false)
	for k in ["ghost", "boombox", "mirrorball", "machine", "capsule", "stand"]: var n: Node3D = pt.find_child(k, true, false); n.owner = null; n.get_parent().remove_child(n); props[k] = n
	pt.free(); machine = props.machine; boombox = props.boombox; knob = machine.find_child("knob", true, false)
	for n in [machine, boombox]: add_child(n); n.hide()
	machine.position = Vector3(-0.02, 1.0, -0.98); boombox.position = Vector3(-0.225, 1.0, -1.05); boombox.rotation.y = 0.18; boombox.scale = Vector3.ONE * 0.92
	var dl: Node = load("res://art/delivery.glb").instantiate(); _dress(dl, false)
	for k in ["basket", "carton", "truck", "ramp"]: var n: Node3D = dl.find_child(k, true, false); n.owner = null; n.get_parent().remove_child(n); props[k] = n
	dl.free(); basket = props.basket; truck = props.truck; ramp = props.ramp
	for n in [basket, truck, ramp]: add_child(n); n.hide()
	basket.position = Vector3(-0.235, 1.0, -1.04); basket.rotation.y = 0.15; basket.scale = Vector3.ONE * 0.86
	for n in [props.capsule, props.stand]: add_child(n); n.hide()
	thief = load("res://art/thief.glb").instantiate(); add_child(thief); _dress(thief); tj = _joints(thief); _blob(thief, 0.95)
	var p: Node = load("res://art/props.glb").instantiate(); _dress(p, false)
	for k in KINDS + ["scanner", "bag", "sign"]: var n: Node3D = p.find_child(k, true, false); n.owner = null; n.get_parent().remove_child(n); n.transform = Transform3D.IDENTITY; props[k] = n
	p.free(); scanner = props.scanner; cam.add_child(scanner); scanner.scale = Vector3.ONE * 1.05
	bag = props.bag; add_child(bag); bag.position = BAG; bag.rotation.y = -0.25; bag.scale = Vector3.ONE * 0.72
func _sound() -> void:
	horn = Sound._make_sequence([{"dur": 0.16, "freq": 370.0, "wave": "square", "vol": 0.3}, {"dur": 0.07, "freq": 0.0, "wave": "square", "vol": 0.0}, {"dur": 0.42, "freq": 370.0, "wave": "square", "vol": 0.3}])
	for k in ["music_base", "music_drive", "rain"]:
		var s: AudioStreamWAV = load("res://snd/%s.wav" % k); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
		var a := AudioStreamPlayer.new(); a.stream = s; a.volume_db = {"music_base": -13.0, "music_drive": -60.0, "rain": -20.0}[k]; add_child(a); mus[k] = a

func _new_item(kind: String) -> Dictionary:
	var n: Node3D = props[kind].duplicate(); add_child(n); var d := {"n": n, "vel": Vector3.ZERO, "state": "wait", "t": 0.0, "from": Vector3.ZERO, "kind": kind, "lean": randf_range(-0.22, 0.22), "delay": 0.0, "home": Vector3.ZERO}
	items.append(d); return d
func _clear() -> void:
	for i in items: i.n.queue_free()
	items.clear()
func _deal(count := 10, kinds := KINDS, pool := range(10), from = null) -> void:   # puts goods on free places of the counter
	var ks := kinds.duplicate(); ks.shuffle(); var used := items.filter(func(d): return d.state in ["wait", "drop"]).map(func(d): return d.spot); var k := 0
	for i in pool:
		if k >= count or i in used: continue
		var d := _new_item(ks[k % ks.size()]); d["spot"] = i; d.home = Vector3(SPOTS[i].x * 0.86 + randf_range(-0.012, 0.012), 1.004, -SPOTS[i].y + 0.02); d.home = _fit(d.home); d.state = "drop"; d.t = -0.07 * k; d.from = from if from != null else Vector3(d.home.x * 0.7, 0.80, -1.24); d.n.position = d.from; d.n.visible = false; d.n.scale = Vector3.ONE * 0.92
		d["blob"] = _blob(self, 0.17, d.home + Vector3(0, 0.002 + 0.0002 * i, 0.012)); d.blob.visible = false; k += 1

func _draw_from(deck: String, all: Array, avoid := "") -> String:   # a shuffled deck: everybody comes once before anybody comes again
	if not decks.has(deck) or decks[deck].is_empty():
		var d := all.duplicate(); d.shuffle(); d.sort_custom(func(a, b): return int(book.hearts.has(a)) < int(book.hearts.has(b))) if deck == "guest" else null
		if d[0] == avoid: d.reverse()
		decks[deck] = d
	return decks[deck].pop_front()
func _next() -> void:   # a night: guest, guest, event, guest, event, closing time
	if only != "" and night == 0:
		var o := only; only = ""
		if o == "close": night = 1; stops = 1; stop_at = 1; _close(); return
		plan = [{"who": o if cast.has(o) else "boy", "ev": "" if cast.has(o) else o}]; stops = 1; stop_at = 1; _step(plan.pop_front()); return
	if plan.is_empty():
		if night > 0 and mode != "close": _close(); return
		night += 1; night_cash = cash; line_best = 0; won = []; stop_at = 0; plan = []
		if night == 1: decks["guest"] = ["boy", "grandpa", "yuna", "kid", "sunja", "kim", "mina"]; decks["ev"] = ["truck", "thief", "dark"]
		var last := who
		for i in 5: last = _draw_from("guest", cast.keys(), last); plan.append({"who": last, "ev": ""})
		last_ev = _draw_from("ev", ["truck", "thief", "dark"], last_ev); plan.insert(3, {"who": plan[2].who, "ev": last_ev})
		if night >= 3 and night % 2 == 1: plan.append({"who": plan[-1].who, "ev": "dance"})   # the last guest starts the party
		stops = plan.size()
	stop_at += 1; _step(plan.pop_front())
func _step(p: Dictionary) -> void:
	ev = p.ev
	if ev == "truck": _truck()
	elif ev == "dance": _seat(p.who); _set_counter(); bag.hide(); dance.begin(p.who)
	else: _seat(p.who); _counter()
func _do_dance(dt: float) -> void: dance.step(dt)

# ---- closing time: the night's receipt and a capsule machine. The handle turns with the same finger line.
func _close() -> void:
	mode = "close"; clock = 0; _set_counter(); for c in cast.values(): c.n.hide()
	bag.hide(); scanner.hide(); machine.show(); prize = {}; pulls = 0; twist = 0; book.nights += 1; book.save(); hud.said_t = 0; Sound.play_buy()
func price() -> int: return 0 if pulls == 0 else 600
func _turn(a: Vector2, b: Vector2) -> void:
	if not prize.is_empty() or clock < 0.6 or cash < price(): return
	var c := cam.unproject_position(knob.global_position)
	if a.distance_to(c) > 150.0 or a.distance_to(c) < 6.0: return
	var d := absf((a - c).angle_to(b - c)); var was := int(twist * 5.0); twist += minf(d, 0.6) / TAU; knob.rotation.z = -twist * TAU
	if int(twist * 5.0) != was: Sound._play(Sound.sfx_click, 0.6 + twist * 0.4, -2.0); Sound.haptic(8)
	if twist >= 1.0:
		cash -= price(); pulls += 1; var id: String = book.draw_fig(); var is_new: bool = book.win(id); prize = {"id": id, "new": is_new, "t": 0.0}; Sound.play_thud(); won.append(id)
		if not is_new: cash += 50
		var n: Node3D = (props[id] if props.has(id) else (thief if id == "thief" else cast[id].n)).duplicate(); add_child(n); n.show(); n.rotation = Vector3.ZERO; prize["n"] = n; prize["s"] = 1.15 if props.has(id) else 0.165; n.hide()
		if not props.has(id) and id != "thief": for k in ["glaugh", "goh"]: n.find_child(k, true, false).hide()
func _do_close(dt: float) -> void:
	machine.rotation.z = sin(clock * 40.0) * 0.02 * exp(-maxf(0.0, prize.t if prize.has("t") else 9.0) * 5.0)
	if prize.is_empty(): return
	prize.t += dt; var t: float = prize.t; var c: Node3D = props.capsule; var top: Node3D = c.find_child("captop", true, false); var n: Node3D = prize.n; var st: Node3D = props.stand
	var at := Vector3(-0.02, 1.0, -0.98).lerp(Vector3(0.0, 1.0, -0.64), smoothstep(0.1, 0.6, t)); c.visible = t < 1.25; c.position = at + Vector3(0, 0.05 * absf(cos(minf(t, 0.6) * 10.0)) * exp(-t * 4.0), 0); c.scale = Vector3.ONE * (1.0 + 0.12 * sin(clampf((t - 0.6) / 0.35, 0, 1) * PI * 4.0)); top.position.y = 0.06 + 0.4 * smoothstep(0.95, 1.2, t)
	if t > 0.95 and t - dt <= 0.95: Sound.play_fever() if prize.new else Sound.play_coin(); hud.flash = 0.8; hud.flash_col = Color(1, 0.95, 0.8); _spark(at + Vector3(0, 0.12, 0)); hud.stick("새 피규어!" if prize.new else "또 만났네! +$50")
	n.visible = t > 0.95; st.visible = n.visible; var k := 1.0 + 0.35 * exp(-(t - 0.95) * 7.0) * cos((t - 0.95) * 18.0); st.position = at; n.position = at + Vector3(0, 0.016, 0); n.scale = Vector3.ONE * prize.s * minf(1.0, (t - 0.9) * 6.0) * k; n.rotation.y = sin(t * 1.3) * 0.35
func again() -> void: _drop_prize(); twist = 0; clock = 1.0
func _drop_prize() -> void:
	if prize.has("n"): prize.n.queue_free()
	prize = {}; props.stand.hide(); props.capsule.hide(); knob.rotation.z = 0
func next_night() -> void: scanner.show(); hud.note_t = 0; _drop_prize(); machine.hide(); Sound.play_chime(); _next()
func _set_counter() -> void:
	store.show(); hall.hide(); truck.hide(); ramp.hide(); basket.hide(); boombox.hide(); machine.hide(); mus.music_base.volume_db = -13.0; song_off(); bag.show(); bag.position = BAG; _clear(); siren = 0; combo = 0; power_to = Vector3.ONE; thief.hide(); if hud.cover < 1.0: hud.cover = maxf(hud.cover, 0.6 if mode != "bye" else 0.0)
	cam.position = Vector3(0, 1.80, 0.27); cam.rotation = Vector3(TILT, 0, 0); cam.fov = 60
func song_off() -> void: if dance and dance.state == "off": dance.player.stop()
func _counter() -> void:   # one odd thing per guest: habits only show when there is no event
	_set_counter(); mode = "counter"; clock = 0; spotted = false; dealt = false; guest_line = 0; todo = []; sneaks = 0; shake = 0; waves = 0; guest.position.x = 1.0
	thief.visible = ev == "thief"
	if ev == "dark": power_to = DARK; waves = 1; hud.say("4시 44분, 유령은 피해요!", Color(0.75, 0.88, 1.0), 3.4); Sound.play_shutter(); Sound.play_ghost()
func _open() -> void:   # the guest has arrived
	dealt = true; tip_left = 0; snap_t = 2.4
	if ev == "dark": _deal(7); _haunt(3); return
	if ev == "thief": _deal(); hud.say("뒤가 수상한데...", Color.WHITE, 2.0); return
	hud.talk(TALK[who][0]); hud.say(HINT[who], Color.WHITE, 2.4)
	match who:
		"grandpa": todo = KINDS.duplicate(); todo.shuffle(); todo = todo.slice(0, 8); basket.show(); next_item = 0.5
		"kid": _deal(6, KINDS, [3, 4, 5, 6, 7, 9]); sneaks = 2
		"mina": _deal(10); _tidy()
		"kim": _deal(); tip_left = 100.0
		"sunja": boombox.show(); _deal(8, KINDS, range(2, 10)); dance.player.stream = dance.streams.waack; dance.player.volume_db = -11.0; dance.player.play(); mus.music_base.volume_db = -60.0
		_: _deal(8 if who == "yuna" else 10)
func _tidy() -> void:   # nurse Mina: two straight rows
	for i in items.size():
		var d: Dictionary = items[i]; d.lean = 0.0; d.home = _fit(Vector3(-0.25 + 0.115 * (i % 5), 1.004, -0.92 if i < 5 else -0.64)); d.blob.position = d.home + Vector3(0, 0.002, 0.012)
func _fit(h: Vector3) -> Vector3:
	var vs := get_viewport().get_visible_rect().size; var x := cam.unproject_position(h + Vector3(0, 0.05, 0)).x; var px := 2.0 * absf(cam.to_local(h).z) * tan(deg_to_rad(cam.fov) * 0.5) / vs.y
	h.x += (clampf(x, 46.0, vs.x - 46.0) - x) * px; return h
func _haunt(count: int) -> void:   # ghosts hide among the goods and wander; a line that touches one breaks
	var free := range(10); for d in items: free.erase(d.spot)
	free.shuffle()
	for i in mini(count, free.size()): var d := _new_item("ghost"); d.state = "boo"; d["spot"] = free[i]; d.home = Vector3(SPOTS[free[i]].x * 0.86, 1.02, -SPOTS[free[i]].y + 0.02); d.home = _fit(d.home); d.n.position = d.home; d["go"] = 1.2 + i * 0.9; d["ph"] = i * 2.0
func _boo(d: Dictionary) -> void:
	d.state = "scare"; d.t = 0; d.from = d.n.position; if combo > 1: hud.say("으악! x%d에서 끊겼다" % combo, Color(0.75, 0.88, 1.0), 1.3)
	combo = 0; Sound.play_ghost(); hud.flash = 0.5; hud.flash_col = Color(0.5, 0.65, 1.0); torch = -1.5; Sound.haptic(60)
func _swap_goods() -> void:   # Yuna's flash: the goods change places, sliding upright
	var w := items.filter(func(d): return d.state == "wait"); snap_t = 2.6; hud.flash = 0.75; hud.flash_col = Color.WHITE; Sound.play_shutter(); cheer = maxf(cheer, 0.7)
	if w.size() < 2: return
	var h := w.map(func(d): return [d.home, d.spot]); h.append(h.pop_front())
	for i in w.size(): var d: Dictionary = w[i]; d.from = d.n.position; d.home = h[i][0]; d.spot = h[i][1]; d.state = "slide"; d.t = 0; d.blob.position = d.home + Vector3(0, 0.003, 0.012)
func _take() -> void:   # one more thing out of the basket
	next_item = 1.5; shake = 1.0; var pool := range(2, 10); pool.shuffle(); _deal(1, [todo.pop_back()], pool, basket.position + Vector3(0, 0.10, 0)); Sound._play(Sound.sfx_pop, 0.7, -8.0)
	if todo.is_empty(): basket.hide()
func _bye() -> void:
	mode = "bye"; clock = 0; cheer = 1.0; hud.talk(TALK[who][1]); Sound.play_coin()
	if ev == "" and tip_left > 0: cash += int(tip_left); hud.pop("팁 +$%d" % int(tip_left), cam.unproject_position(BAG + Vector3(-0.05, 0.3, 0)), 30, Color(1, 0.86, 0.36)); tip_left = 0
	if book.meet(who, guest_line >= 6): hud.love = 1.6; Sound.play_chime()
func _do_bye(dt: float) -> void:
	_guest_pose(dt, 0); var k := smoothstep(0.55, 1.25, clock); guest.position.x = lerpf(SEAT, -1.15, k); guest.position.y = base_y + absf(sin(k * PI * 3.0)) * 0.03
	bag.position = BAG.lerp(Vector3(SEAT + 0.05, 1.0, -1.22), smoothstep(0.15, 0.55, clock)) + Vector3(guest.position.x - SEAT, 0, 0)
	if clock > 1.35: _next()

# ---- dawn delivery: boxes roll out of the truck, keep one line going
func _truck() -> void:
	_set_counter(); mode = "truck"; clock = 0; for c in cast.values(): c.n.hide()
	bag.hide(); truck.show(); ramp.show(); truck.position.z = -2.6; ramp.position.z = -4.4; best = 0; spawn = 0; boxes = 0; hud.say("빵빵! 새벽 배송이다!", Color(1, 0.86, 0.36), 1.7); Sound._play(horn, 1.0, -8.0)
func _do_truck(dt: float) -> void:
	truck.position.z = 0.32 - 2.9 * (1.0 - smoothstep(0.0, 0.9, clock)); ramp.position.z = -4.4 * (1.0 - smoothstep(0.9, 1.6, clock)); var k := smoothstep(0.2, 1.5, clock)
	cam.position = Vector3(0, 1.80, 0.27).lerp(Vector3(0, 1.78, -3.45), k); cam.rotation.x = lerpf(TILT, -0.36, k); cam.fov = lerpf(60, 64, k)
	var t := clock - 1.8
	if t > 0 and t - dt <= 0: hud.say("초록 문을 지나면 한 줄로 쭉!", Color.WHITE, 2.8)
	if t > 0 and t < TRUCK_TIME:
		spawn -= dt
		if spawn < 0:
			spawn = lerpf(0.50, 0.29, t / TRUCK_TIME); boxes += 1; lane = _lane(boxes)
			var d := _new_item("carton"); d.state = "roll"; d["u"] = 0.0; d["x"] = lane; d.lean = 0.0; d.n.position = Vector3(lane, 0.98, -8.72)
	if t > TRUCK_TIME and items.filter(func(d): return d.state == "roll").is_empty():
		mode = "unload"; clock = 0; var tip_cash := best * 5; cash += tip_cash; hud.say("한 줄 최고 x%d! +$%d" % [best, tip_cash], Color(1, 0.86, 0.36), 2.4); Sound.play_buy(); combo = 0
func _lane(i: int) -> float:   # eight boxes of one figure, then the next: wave, stairs, zigzag, two and two
	var k := i % 8
	match (i / 8) % 4:
		0: return sin(i * 0.8) * 0.29
		1: return [-0.29, 0.0, 0.29][k % 3]
		2: return 0.29 if k % 2 else -0.29
		_: return 0.27 if (k / 2) % 2 else -0.27
func _do_unload(_dt: float) -> void:
	ramp.position.z = -4.4 * smoothstep(0.3, 1.0, clock); truck.position.z = 0.32 - 2.9 * smoothstep(1.0, 2.0, clock)
	if clock > 2.5: _next()

func _spot_thief() -> void:
	spotted = true; mode = "alarm"; clock = 0; Sound.play_misread(); hud.say("도둑이다!", Color(1, 0.35, 0.4), 2.0); hud.flash = 0.7; hud.flash_col = Color(1, 0.1, 0.2)
func _chase() -> void:
	mode = "chase"; clock = 0; store.hide(); hall.show(); guest.hide(); bag.hide(); basket.hide(); thief.show(); power_to = Vector3.ONE * 0.85
	for i in items: if i.has("blob"): i.blob.queue_free()
	_clear(); gap = 3.7; run = 0; next_throw = 0.5; combo = 0; hud.say("던지는 물건을 찍어요!", Color.WHITE, 2.2); Sound.play_whoosh()

func _hit(d: Dictionary) -> void:
	var p := cam.unproject_position(d.n.global_position + d.n.global_basis.y * 0.06)
	combo += 1; quiet = 0; Sound.play_note(TUNE[combo - 1 if combo <= TUNE.size() else 4 + (combo - 1) % 8], "beep"); cash += 8.0 if mode == "truck" else 5.0 + mini(combo, 12) * 2; best = maxi(best, combo); line_best = maxi(line_best, combo); guest_line = maxi(guest_line, combo); Sound.haptic(12)
	if mode != "truck" or combo % 5 == 0: hud.pop("삑!" if combo < 2 else "삑 x%d" % combo, p, 22 + mini(combo, 10) * 2, Color(0.55, 1, 0.65))
	d.state = "got"; d.t = 0; d.from = d.n.position
	if d.has("blob"): d.blob.queue_free(); d.erase("blob")
	_spark(d.n.global_position)
	if mode == "chase": gap -= 0.13
func _spark(at: Vector3) -> void:
	var c := CPUParticles3D.new(); c.one_shot = true; c.amount = 12; c.lifetime = 0.45; c.explosiveness = 1; c.spread = 180; c.initial_velocity_min = 0.35; c.initial_velocity_max = 0.9; c.gravity = Vector3(0, -1.2, 0); c.scale_amount_min = 0.5; c.scale_amount_max = 1.0
	var q := QuadMesh.new(); q.size = Vector2(0.012, 0.012); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_color = Color(1.4, 3.0, 1.6); q.material = m; c.mesh = q
	add_child(c); c.global_position = at; c.emitting = true; get_tree().create_timer(0.8).timeout.connect(c.queue_free)
func _sweep(a: Vector2, b: Vector2) -> void:
	if mode == "dance": dance.touch(a, b); return
	if mode == "close": _turn(a, b); return
	for d in items:
		if (d.state in ["wait", "fly", "slide", "boo"] or (d.state == "drop" and d.t > 0.15) or (d.state == "roll" and d.u > GATE)) and not cam.is_position_behind(d.n.global_position):
			var c: Vector3 = d.n.global_position + d.n.global_basis.y * 0.065; var p := cam.unproject_position(c); var r := clampf(30.0 / maxf(0.3, cam.global_position.distance_to(c)), 22.0, 80.0)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < (r if d.kind != "ghost" else r * 0.62): _boo(d) if d.kind == "ghost" else _hit(d)
	if mode == "counter" and basket.visible and not todo.is_empty() and shake < 0.4:
		var p := cam.unproject_position(basket.position + Vector3(0, 0.08, 0))
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 46: _take()
	if mode == "counter" and thief.visible and clock > 3.0:
		var p := cam.unproject_position(thief.position + Vector3(0, 1.0, 0))
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 42: _spot_thief()
	if mode == "final":
		var p := cam.unproject_position(tj.sack.global_position)
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 90: _arrest()
func _arrest() -> void:
	mode = "caught"; clock = 0; Engine.time_scale = 0.45; Sound.play_fever(); Sound.play_line(); cash += 300; hud.say("삑! 도둑 1명 검거", Color(0.55, 1, 0.65), 3.2); hud.flash = 1; hud.flash_col = Color(0.7, 1, 0.8); hud.pop("+$300", Vector2(get_viewport().get_visible_rect().size.x / 2, 330), 58, Color(1, 0.86, 0.36))
	for i in 18:
		var d := _new_item(KINDS.pick_random()); d.state = "burst"; d.n.position = tj.sack.global_position + Vector3(randf_range(-.2, .2), 0.1, 0.1); d.vel = Vector3((1 if i % 2 else -1) * randf_range(0.45, 1.3), randf_range(0.8, 2.0), randf_range(-2.4, -0.9)); d.n.rotation = Vector3(-0.5, 0, d.lean * 2)

func _unhandled_input(e: InputEvent) -> void:
	if bot or e.device == InputEvent.DEVICE_ID_EMULATION: return   # a touch also arrives as a mouse click: count it once
	if (e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index == 1) and e.pressed and hud.press(e.position): return
	if mode in ["title", "warm"]:
		if mode == "title" and clock > 0.3 and (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed: Sound.play_chime(); _begin()   # on release: that is the moment a browser unlocks sound
		return
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e is InputEventMouseButton and e.button_index != 1: return
		down = e.pressed; trail = PackedVector2Array([e.position]) if down else PackedVector2Array()
		if down: aim = e.position; _sweep(aim, aim)
		else: _lift()
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and down: _drag(e.position)
func _drag(p: Vector2) -> void:
	_sweep(aim, p); aim = p; trail.append(p)
	if trail.size() > 26: trail = trail.slice(trail.size() - 26)
func _lift() -> void:
	if mode in ["dance", "close"]: return
	if combo >= 4: cheer = 1.0; Sound.play_line(); cash += combo * 5; hud.say("한 줄 x%d!" % combo, Color(1, 0.86, 0.36), 1.2)
	combo = 0
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT: down = false
var bot_i = null; var bot_rest := 0.8
func _bot(dt: float) -> void:   # draws like a person: glides from barcode to barcode
	bot_rest -= dt
	if bot_rest > 0: return
	var best = null; var bd := 1e9
	if mode == "dance":
		if dance.state != "play": down = false; return
		var nb = null
		for d in dance.beads: if d.s == "" and nb == null: nb = d
		if nb: down = true; _drag(aim.move_toward(dance.spot(dance.song, nb.b), 900 * dt))
		return
	if mode == "close":
		if prize.is_empty(): down = true; var kc := cam.unproject_position(knob.global_position); _drag(kc + Vector2(60, 0).rotated(clock * 5.0))
		elif prize.t > 2.4: down = false; next_night()
		return
	if mode == "final": best = cam.unproject_position(tj.sack.global_position); bd = 0
	elif mode == "counter" and basket.visible and items.filter(func(d): return d.state != "got").is_empty() and clock > 1.5: best = cam.unproject_position(basket.position + Vector3(0, 0.08, 0)); bd = 0
	elif mode == "counter" and thief.visible and clock > 6.5: best = cam.unproject_position(thief.position + Vector3(0, 1.0, 0))
	else:
		for d in items:
			if (d.state in ["wait", "fly", "slide"] or (d.state == "roll" and d.u > GATE)) and not cam.is_position_behind(d.n.global_position):
				var p := cam.unproject_position(d.n.global_position + d.n.global_basis.y * 0.065)
				if p.distance_to(aim) < bd and Rect2(10, 120, 370, 650).has_point(p): bd = p.distance_to(aim); best = p
	if best == null and (mode == "truck" or not todo.is_empty()) and down: return   # keeps the finger down while more is coming
	if best == null:
		if down: down = false; trail = PackedVector2Array(); _lift(); bot_rest = 0.35
		return
	if not down: down = true; trail = PackedVector2Array([aim])
	_drag(aim.move_toward(best, 640 * dt / maxf(0.3, Engine.time_scale)))

func _process(dt: float) -> void:
	if halt: return
	clock += dt; age += dt; frame += 1; shown = move_toward(shown, cash, maxf(1, absf(cash - shown)) * dt * 6)
	if bot: _bot(dt)
	power = power.lerp(power_to, minf(1, dt * 7)); var dark := 1.0 - clampf(power.x, 0, 1); torch = lerpf(torch, (0.0 if mode in ["dance", "warm"] else dark) * (1.0 if down else 0.55), minf(1, dt * 8))
	var swing := smoothstep(-0.5, 0.5, sin(age * 5.0))
	var pol := siren * Vector3(0.9, 0.05, 0.10).lerp(Vector3(0.08, 0.16, 1.1), swing); var vs := get_viewport().get_visible_rect().size; var tv := Vector3(aim.x / vs.x, aim.y / vs.y, torch * 2.2)
	for m in baked: m.set_shader_parameter("power", power); m.set_shader_parameter("siren", pol); m.set_shader_parameter("torch", tv)
	street_m.set_shader_parameter("siren", pol)
	key.light_energy = 0.95 * power.x; back.light_energy = 0.03 + 0.87 * power.x + siren * 1.2; back.light_color = Color(0.45, 0.72, 1.0) if siren < 0.1 else Color(1, 0.15, 0.2).lerp(Color(0.2, 0.35, 1), swing); var amb := 0.03 + 1.22 * power.x
	var night := power_to.x < 0.1 and disco <= 0.0   # lights out: no sky light at all (scaling the sky instead makes the engine rebuild its reflections)
	if night: amb = 0.20
	if disco > 0.0: key.light_energy = disco; back.light_energy = disco * 1.7; amb = 0.62
	for m in codes: m.set_shader_parameter("emis", Vector3.ONE * 0.04 * power.x)
	var ac := Color(0.5, 0.6, 1.0) if night else Color.WHITE; var kc := key.light_color * key.light_energy; var bc := back.light_color * back.light_energy; var rs := RenderingServer
	rs.global_shader_parameter_set("key_col", Vector3(kc.r, kc.g, kc.b)); rs.global_shader_parameter_set("back_col", Vector3(bc.r, bc.g, bc.b)); rs.global_shader_parameter_set("amb", Vector4(ac.r * amb, ac.g * amb, ac.b * amb, 0.0 if night else 1.0))
	rs.global_shader_parameter_set("torch_e", torch * 2.0); rs.global_shader_parameter_set("torch_dir", cam.project_ray_normal(aim))
	_scan_pose(dt); _items(dt); call("_do_" + mode, dt)
	var d := -60.0 if mode not in ["chase", "final", "alarm", "truck"] else -11.0; mus.music_base.volume_db = -60.0 if mode == "dance" else mus.music_base.volume_db; mus.music_drive.volume_db = move_toward(mus.music_drive.volume_db, d, dt * 90)
	if OS.get_cmdline_user_args().has("--bench"):
		bench += 1
		if age > 9.0: print("BENCH ", mode, " fps ", int(bench / age), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " vram ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, "MB"); get_tree().quit()
	if shot_dir != "" and frame % 1 == 0: _shoot()
func _scan_pose(dt: float) -> void:
	var vs := get_viewport().get_visible_rect().size; var a := Vector2(aim.x / vs.x - 0.5, aim.y / vs.y - 0.5)
	var home := Vector3(a.x * 0.27 + 0.02, -0.31 - absf(a.x) * 0.02, -0.60); scanner.position = scanner.position.lerp(home, minf(1, dt * 14))
	var to := cam.to_local(cam.global_position + cam.project_ray_normal(aim) * 1.15) - scanner.position; var bs := Basis.looking_at((to.normalized() + Vector3(0, 0.22, 0)).normalized(), Vector3(0.30, 1, 0))
	scanner.basis = scanner.basis.orthonormalized().slerp(bs, minf(1, dt * 14)).scaled(Vector3.ONE * 0.95); tip = cam.unproject_position(scanner.global_transform * Vector3(0, 0, -0.135))
func _miss_box() -> void:
	if combo >= 6: hud.say("아이고! x%d에서 끊겼다" % combo, Color(1, 0.55, 0.5), 1.0)
	combo = 0; Sound.play_thud(); hud.flash = 0.35; hud.flash_col = Color(1, 0.2, 0.25)
func _items(dt: float) -> void:
	for d in items:
		var n: Node3D = d.n; d.t += dt
		match d.state:
			"drop":
				var k := clampf(d.t / 0.34, 0, 1); n.visible = d.t > 0; n.position = d.from.lerp(d.home, 1.0 - pow(1.0 - k, 2.0)) + Vector3(0, sin(k * PI) * 0.10, 0); n.rotation = Vector3(-0.62 * k, 0, d.lean)
				if k >= 1: d.state = "wait"; d.t = 0; d.blob.visible = true; Sound.play_pop()
			"wait":
				var s := exp(-d.t * 9.0) * cos(d.t * 34.0) * 0.16; n.scale = Vector3(1 + s, 1 - s, 1 + s) * 0.92; n.rotation.x = -0.62
				if mode == "counter" and boombox.visible: var b: float = clock * 118.0 / 60.0; var q := fposmod(b, 1.0); n.position = d.home + Vector3((0.022 if (floori(b) + int(d.spot)) % 2 else -0.022) * cos(q * PI), 0.055 * sin(q * PI), 0)
			"slide":
				var k := smoothstep(0.0, 0.38, d.t); n.position = d.from.lerp(d.home, k) + Vector3(0, 0.05 * sin(k * PI), 0)
				if d.t > 0.40: d.state = "wait"; d.t = 0.2
			"boo":
				d.go -= dt; n.position = n.position.lerp(d.home + Vector3(0, 0.012 * sin(age * 3.0 + d.ph), 0), minf(1, dt * 3.0)); n.rotation = Vector3(-0.30, sin(age * 1.6 + d.ph) * 0.3, sin(age * 2.2 + d.ph) * 0.10); n.scale = Vector3.ONE * 1.1
				if d.go < 0:
					d.go = 2.4; var free := range(10); for q in items: if q.has("spot") and q.state in ["wait", "drop", "boo", "slide"]: free.erase(q.spot)
					if not free.is_empty(): d.spot = free.pick_random(); d.home = Vector3(SPOTS[d.spot].x * 0.86, 1.02, -SPOTS[d.spot].y + 0.02); d.home = _fit(d.home)
			"scare":
				var k := minf(1.0, d.t / 0.5); n.position = d.from.lerp(cam.to_global(Vector3(0, -0.06, -0.62)), k * k); n.rotation = Vector3(-0.35, sin(d.t * 30.0) * 0.12, 0); n.scale = Vector3.ONE * (1.1 + 0.9 * k)
				if d.t > 0.75: d.state = "gone"
			"got":
				var k := minf(1, d.t / 0.36)
				if d.kind == "carton": n.position = d.from + Vector3(signf(d.x + 0.001) * 1.2 * k * k, 0.10 * sin(k * PI), 0.25 * k)
				elif mode in ["chase", "final", "caught"]: n.position = d.from.lerp(cam.to_global(Vector3(0.05, -0.75, -0.7)), k * k)
				else: n.position = d.from.lerp(bag.position + Vector3(0, 0.12, 0), smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * 0.12, 0); n.rotation = n.rotation.lerp(Vector3(-0.2, 0, 0), k)
				if d.kind != "carton": n.scale = Vector3.ONE * (0.92 - 0.42 * k)
				if k >= 1: d.state = "gone"
			"roll":
				d.u += dt * lerpf(0.42, 0.68, clampf((clock - 1.8) / TRUCK_TIME, 0, 1)); n.position = Vector3(d.x, lerpf(0.985, 0.635, d.u), lerpf(-8.72, -4.80, d.u)); n.rotation.x = 0.085; n.position.y += absf(sin(d.u * 60.0)) * 0.004; n.scale = Vector3.ONE * (1.0 + 0.12 * exp(-maxf(0.0, d.u - GATE) * 18.0) * float(d.u > GATE))
				if d.u >= 1.0: d.state = "burst"; d.vel = Vector3(0, 0.2, 1.4); _miss_box()
			"fly":
				d.vel.y -= 1.9 * dt; n.position += d.vel * dt; n.rotation = Vector3(-0.15, 0, d.lean + sin(d.t * 3.0) * 0.12)
				if n.position.z > cam.position.z - 0.35 or n.position.y < 0.02: d.state = "gone"; gap += 0.20; combo = 0; Sound.play_thud()
			"burst":
				if d.kind == "carton" and d.t > 6.0 or n.position.z > cam.position.z: d.state = "gone"
				d.vel.y -= 5.0 * dt; n.position += d.vel * dt; if n.position.y < 0.03: n.position.y = 0.03; d.vel = Vector3(d.vel.x * 0.5, -d.vel.y * 0.35, d.vel.z * 0.5)
	for d in items.duplicate(): if d.state == "gone": d.n.queue_free(); items.erase(d)

func _arms(l: float, r: float, fl: float, fr: float) -> void: tj.armL.rotation.x = l; tj.armR.rotation.x = r; tj.foreL.rotation.x = fl; tj.foreR.rotation.x = fr
func _run_pose(ph: float, amp: float) -> void:
	var s := sin(ph); tj.legL.rotation.x = -s * 0.95 * amp; tj.legR.rotation.x = s * 0.95 * amp; tj.shinL.rotation.x = maxf(0, cos(ph)) * 1.5 * amp + 0.1; tj.shinR.rotation.x = maxf(0, -cos(ph)) * 1.5 * amp + 0.1
	_arms(s * 1.0 * amp, -2.35, -1.35, -0.9); tj.armL.rotation.z = 0.35 * amp; tj.armR.rotation.z = -0.2
	tj.hips.position.y = 0.46 + absf(cos(ph)) * 0.075 * amp; tj.torso.rotation = Vector3(0.18 * amp, s * 0.20 * amp, sin(ph) * 0.06); tj.torso.scale = Vector3(1, 1, 1) + Vector3(1, -1.4, 1) * 0.035 * cos(ph * 2.0) * amp; tj.sack.rotation = Vector3(sin(ph * 2) * 0.10, 0, s * 0.14) * amp
func face(c: Dictionary, joy: float, scared: float) -> void:
	var j: Dictionary = c.j; var oops := scared > 0.5; var beam := joy > 0.15 and not oops
	j.gsmile.visible = not oops and not beam; j.glaugh.visible = beam; j.goh.visible = oops; j.glaugh.scale = Vector3.ONE * (0.85 + 0.2 * joy); j.gbrow.position.y = c.brow + 0.010 * maxf(joy, scared)
	var shut := clampf(1.0 - absf(fmod(age + c.y * 40.0, 3.4) - 0.09) / 0.09, 0.0, 1.0)
	for k in ["geyeL", "geyeR"]: j[k].scale = Vector3(1.0, (1.0 - 0.92 * shut) * (1.0 + 0.10 * scared), 1.0)
func _guest_pose(dt: float, scared: float) -> void:
	var look := clampf(aim.x / get_viewport().get_visible_rect().size.x - 0.5, -0.5, 0.5); gj.ghead.rotation.y = lerpf(gj.ghead.rotation.y, look * 0.7 if scared < 0.5 else (0.0 if clock < 0.45 else 2.3), minf(1, dt * 7)); gj.ghead.rotation.x = lerpf(gj.ghead.rotation.x, (0.15 - cheer * 0.17) if scared < 0.5 else -0.05, minf(1, dt * 6)); gj.ghead.rotation.z = sin(age * (2.2 if who == "grandpa" else 3.8)) * 0.035
	var pace := 2.2 if who == "grandpa" else (5.2 if who == "kid" else 3.8)
	cheer = maxf(0.0, cheer - dt * 0.7)   # face: smiles, blinks, beams after a good line, gasps at the thief
	face(cast[who], cheer, scared)
	gj.gtorso.position.y = 0.6 + absf(sin(age * pace)) * (0.016 if who == "kid" else 0.008) + cheer * absf(sin(age * 11.0)) * 0.03 + scared * absf(sin(age * 16)) * 0.02
	for s in [["L", 1.0], ["R", -1.0]]: gj["garm" + s[0]].rotation = Vector3((-0.95 if who == "kid" else -0.42) - scared * (1.5 if who == "kid" else 2.0), 0, s[1] * (0.10 + scared * 0.25)); gj["gfore" + s[0]].rotation = Vector3(-1.02 + scared * 0.6, 0, 0)
	if mode == "counter" and ev == "" and who == "yuna": var u := smoothstep(0.9, 0.2, snap_t) if dealt else 0.0; gj.garmR.rotation = Vector3(lerpf(-0.42, -1.75, u), 0, lerpf(-0.10, -0.55, u)); gj.gforeR.rotation.x = lerpf(-1.02, -0.65, u); gj.ghead.rotation.z += 0.18 * u
	if mode == "counter" and ev == "" and who == "sunja": var b := sin(clock * 118.0 / 60.0 * PI); gj.ghead.rotation.z = b * 0.16; gj.gtorso.rotation.z = b * 0.09; gj.garmL.rotation.x = -1.3 + b * 0.5; gj.garmR.rotation.x = -1.3 - b * 0.5
	else: gj.gtorso.rotation.z = 0.0
	if who == "kim" and mode == "counter" and ev == "": gj.gtorso.position.y += absf(sin(age * 9.0)) * 0.012
func _do_counter(dt: float) -> void:
	_guest_pose(dt, 0); var walk := smoothstep(0.0, 0.7, clock); guest.position.x = lerpf(1.0, SEAT, walk); guest.position.y = base_y + absf(sin(walk * PI * 3.0)) * 0.03
	if clock > 0.55 and not dealt: _open()
	if thief.visible:                 # tiptoes around behind the customer, stuffing the sack
		thief_z = -5.5 + sin(clock * 0.5) * 0.4; var ph := clock * 5.0; thief.position = Vector3(0.74 + 0.10 * sin(clock * 0.8), 0, thief_z); thief.rotation.y = 0.5 + 0.9 * sin(clock * 0.8); _run_pose(ph, 0.32); tj.torso.rotation.x = 0.30; _arms(-1.7 + sin(clock * 5) * 0.5, -2.35, -0.6, -0.9); tj.head.rotation.y = sin(clock * 1.7) * 0.5
	if not dealt: return
	shake = maxf(0.0, shake - dt * 3.0); basket.rotation.z = sin(shake * 18.0) * 0.14 * shake
	if not todo.is_empty():
		next_item -= dt
		if next_item < 0: _take()
	var left := items.filter(func(d): return d.state in ["wait", "drop", "slide"]).size()
	if tip_left > 0: tip_left = maxf(0.0, tip_left - dt * 11.0)
	if ev == "" and who == "yuna" and left > 1:
		snap_t -= dt
		if snap_t < 0: _swap_goods()
	if boombox.visible: boombox.scale = Vector3.ONE * (0.92 + 0.05 * exp(-fposmod(clock * 118.0 / 60.0, 1.0) * 6.0))
	if sneaks > 0 and left <= 1:   # one more, and one more: the line goes on if the finger stays down
		sneaks -= 1; _deal(3, ["choco", "chips_a", "chips_b", "chips_c", "juice"], [4, 6, 8, 2, 0]); hud.talk("하나만 더요!" if sneaks == 1 else "이것도요!"); cheer = maxf(cheer, 0.6); Sound._play(Sound.sfx_pop, 1.3, -6.0); return
	if thief.visible:
		if clock > 12.0 or (left == 0 and clock > 3.8): _spot_thief()
	elif left == 0 and todo.is_empty():
		for d in items: if d.kind == "ghost" and d.state == "boo": d.state = "gone"; _spark(d.n.global_position)
		if waves > 0: waves -= 1; _deal(6); _haunt(4)
		else: _bye()
func _do_alarm(dt: float) -> void:
	_guest_pose(dt, 1); thief.rotation.y = lerp_angle(thief.rotation.y, 0.0 if clock < 0.7 else PI, minf(1, dt * 12)); _run_pose(clock * 16, 0.0 if clock < 0.7 else 1.0); tj.torso.rotation.x = -0.2 if clock < 0.7 else 0.2; tj.head.rotation.y = 0
	if clock < 0.7: thief.position.y = absf(sin(clock / 0.35 * PI)) * 0.14; _arms(-2.6, -2.6, -0.3, -0.3)
	else: thief.position.y = 0; thief.position.z -= 2.4 * dt; thief.position.x = lerpf(thief.position.x, 0, dt * 3)
	var k := smoothstep(0.75, 1.55, clock); cam.position = Vector3(-0.18 * sin(k * PI), 1.80 + 0.45 * sin(k * PI) - 0.42 * k, 0.27 - 3.0 * k); cam.rotation.x = TILT + (-0.14 - TILT) * k + (0.22 * sin(clamp(clock / 0.75, 0, 1) * PI / 2) * (1 - k)); cam.fov = 60 + 8 * k
	guest.position.x = SEAT - 0.55 * smoothstep(0.7, 1.05, clock)
	if clock > 1.55: guest.position.x = SEAT; _chase()
func _hall(dt: float, v: float) -> void:
	speed = lerpf(speed, v, minf(1, dt * 3)); run = fmod(run + speed * dt, PERIOD)
	for i in 4: chunks[i].position.z = 3.0 + PERIOD * (1 - i) + run
func _do_chase(dt: float) -> void:
	_hall(dt, 4.3); var ph := clock * 12.0; gap = clampf(gap + dt * 0.05, 1.1, 4.2); var x := sin(clock * 1.15) * 0.38 * clampf((gap - 0.4) / 2.6, 0.35, 1.0); var far := 2.15 + (gap - 1.2) * 0.64
	thief.position = Vector3(x, 0, lerpf(thief.position.z, -far, minf(1, dt * 5)) if clock > 0.1 else -far); thief.rotation.y = PI - cos(clock * 1.15) * 0.22; _run_pose(ph, 1.0)
	tj.head.rotation.y = (2.4 if fmod(clock, 3.0) > 2.2 else 0.0) * 0.55
	cam.position = Vector3(x * 0.35, 1.36 + absf(sin(clock * 6)) * 0.018, 0); cam.rotation = Vector3(-0.17, 0, -x * 0.05 + sin(clock * 6) * 0.004); cam.fov = 68
	step_t += dt; if step_t > 0.262: step_t = 0; Sound._play(Sound.sfx_thud, 1.7, -16.0)
	if clock > 17.0 and clock - dt <= 17.0: hud.say("서둘러요! 도망친다!", Color(1, 0.6, 0.4), 2.0)
	next_throw -= dt
	if next_throw < 0:
		next_throw = 0.85
		for i in (2 if clock < 4 else 3):
			var d := _new_item(KINDS.pick_random()); d.state = "fly"; d.n.scale = Vector3.ONE * 1.15; d.n.position = thief.position + Vector3((i - 1) * 0.16, 1.05 + 0.1 * i, 0.45); var fly := 1.25 + 0.12 * i; var to := Vector3(cam.position.x + [-0.13, 0.13, 0.0][i] + randf_range(-0.03, 0.03), 1.16 + randf_range(-0.06, 0.08), -0.75); d.vel = (to - d.n.position) / fly + Vector3(0, 0.95 * fly, 0)
	if clock > LIMIT and gap > 1.2: thief.rotation = Vector3.ZERO; _next(); hud.say("놓쳤다...", Color(1, 0.45, 0.45), 2.5); Sound.play_miss(); return
	if gap <= 1.2: mode = "final"; clock = 0; _clear(); hud.say("등에 바코드가 있다!", Color(1, 0.86, 0.36), 3.0); Sound.play_chime()
func _do_final(dt: float) -> void:
	Engine.time_scale = lerpf(Engine.time_scale, 0.35, minf(1, dt * 8)); _hall(dt, 4.3); _run_pose(age * 12, 1.0); thief.position = thief.position.lerp(Vector3(0, 0, -1.32), minf(1, dt * 5)); thief.rotation.y = lerp_angle(thief.rotation.y, PI, dt * 6); cam.position = cam.position.lerp(Vector3(0, 1.30, 0), dt * 4); cam.rotation = cam.rotation.lerp(Vector3(-0.22, 0, 0), dt * 5); cam.fov = lerpf(cam.fov, 60, dt * 4)
	if clock > 4.0: _arrest()
func _do_caught(dt: float) -> void:
	Engine.time_scale = move_toward(Engine.time_scale, 1.0, dt * 0.6); siren = move_toward(siren, 1.0, dt * 2); _hall(dt, 0.0); power_to = Vector3.ONE * 0.42; var k := smoothstep(0.0, 0.55, clock)
	thief.rotation = Vector3(-1.40 * k + 0.15 * sin(k * PI), PI, 0); thief.position = thief.position.lerp(Vector3(0.0, 0.30 * k + 0.45 * sin(k * PI), -2.75), minf(1, dt * 5)); tj.head.rotation = Vector3(-0.35 * k, 0, sin(clock * 5) * 0.25 * k); tj.sack.rotation.x = 0.5 * k; _run_pose(clock * (9.0 if clock < 2.2 else 3.0), 0.7 * (1.0 - smoothstep(1.4, 2.6, clock))); _arms(-2.7, -2.7, 0, 0)
	cam.position = cam.position.lerp(Vector3(0.0, 2.05, -0.55), minf(1, dt * 3.5)); cam.rotation = cam.rotation.lerp(Vector3(-0.80, 0, 0), minf(1, dt * 3.5)); scanner.position.y -= 0.25 * k
	if clock > 4.2: Engine.time_scale = 1; thief.rotation = Vector3.ZERO; tj.head.rotation = Vector3.ZERO; tj.armL.rotation.z = 0; _next()

func _shoot() -> void:
	if frame % 2 == 0: get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [shot_dir, frame / 2], 0.93)
	if age > 31.0: get_tree().quit()
