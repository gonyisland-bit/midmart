extends Node3D
# Dance time: lights down, the guests line up in the aisle, the finger follows a moving light on the beat.
# Moves are the common steps of club and idol dancing (running man, T-step, charleston, criss-cross, hands up, point moves, waacking arms, low amapiano steps), put together here.
var main: Node3D
const SONGS := {
	"shuffle": {"name": "셔플", "kind": "클럽 댄스", "bpm": 128.0, "moves": ["run", "tstep", "criss", "charl"], "a": Color(0.2, 1.0, 0.9), "b": Color(1.0, 0.25, 0.75), "snap": 0.75},
	"club": {"name": "클럽 바운스", "kind": "클럽 댄스", "bpm": 126.0, "moves": ["hands", "jack", "hands", "pump"], "a": Color(0.45, 0.4, 1.0), "b": Color(1.0, 0.35, 0.35), "snap": 0.9},
	"idol": {"name": "상큼 아이돌", "kind": "아이돌 댄스", "bpm": 124.0, "moves": ["flower", "wave", "point", "heart"], "a": Color(1.0, 0.55, 0.8), "b": Color(1.0, 0.85, 0.4), "snap": 0.6},
	"sync": {"name": "칼군무", "kind": "아이돌 댄스", "bpm": 112.0, "moves": ["stomp", "frame", "lean", "frame"], "a": Color(1.0, 0.2, 0.25), "b": Color(0.35, 0.45, 1.0), "snap": 0.38},
	"waack": {"name": "왁킹", "kind": "스트리트 댄스", "bpm": 118.0, "moves": ["roll", "throw", "roll", "disco"], "a": Color(1.0, 0.6, 0.2), "b": Color(0.8, 0.3, 1.0), "snap": 0.6},
	"piano": {"name": "아마피아노", "kind": "클럽 댄스", "bpm": 112.0, "moves": ["low", "kick", "low", "swing"], "a": Color(0.4, 1.0, 0.45), "b": Color(1.0, 0.7, 0.25), "snap": 0.95}}
const ROUND := 32          # beats: one stage is one song, twice through its four moves
const KEYS := ["lax", "laz", "lfx", "lfz", "rax", "raz", "rfx", "rfz", "llx", "llz", "lkx", "rlx", "rlz", "rkx", "tx", "ty", "tz", "hy", "sx", "jump", "nx", "ny", "nz", "yaw"]
# Arms: x forward/up (minus), z out to the side. Legs the same. k = knee, t = torso, h = hips, n = head, sx = step sideways. Left is the guest's left.
const BASE := {"lax": -0.25, "laz": 0.25, "lfx": -0.6, "rax": -0.25, "raz": 0.25, "rfx": -0.6, "llz": 0.05, "rlz": 0.05}
const MOVES := {
	# [beats per pose, add the mirrored half, poses]
	"run": [0.5, true, [{"llx": -1.25, "lkx": 1.45, "rlx": 0.05, "rkx": 0.10, "rax": -1.15, "rfx": -1.35, "lax": 0.55, "lfx": -1.25, "tx": 0.10, "ty": 0.22, "jump": 0.05}, {"llx": -0.50, "lkx": 0.20, "rlx": 0.55, "rkx": 0.30, "rax": -0.3, "rfx": -1.3, "lax": -0.1, "lfx": -1.2, "tx": 0.14, "nx": 0.10}]],
	"tstep": [0.5, false, [{"llz": 0.80, "lkx": 0.1, "hy": 0.35, "sx": -0.10, "laz": 1.45, "lfx": -0.4, "raz": 1.45, "rfx": -0.4, "tz": -0.10}, {"llx": -1.0, "lkx": 1.7, "llz": -0.10, "hy": -0.35, "sx": -0.02, "lax": -1.0, "laz": 0.5, "lfz": -1.3, "rax": -1.0, "raz": 0.5, "rfz": -1.3, "jump": 0.03},
		{"llz": 0.80, "lkx": 0.1, "hy": 0.35, "sx": 0.06, "laz": 1.45, "lfx": -0.4, "raz": 1.45, "rfx": -0.4, "tz": -0.10}, {"llx": -1.0, "lkx": 1.7, "llz": -0.10, "hy": -0.35, "sx": 0.14, "lax": -1.0, "laz": 0.5, "lfz": -1.3, "rax": -1.0, "raz": 0.5, "rfz": -1.3, "jump": 0.03},
		{"rlz": 0.80, "rkx": 0.1, "hy": -0.35, "sx": 0.10, "laz": 1.45, "lfx": -0.4, "raz": 1.45, "rfx": -0.4, "tz": 0.10}, {"rlx": -1.0, "rkx": 1.7, "rlz": -0.10, "hy": 0.35, "sx": 0.02, "lax": -1.0, "laz": 0.5, "lfz": -1.3, "rax": -1.0, "raz": 0.5, "rfz": -1.3, "jump": 0.03},
		{"rlz": 0.80, "rkx": 0.1, "hy": -0.35, "sx": -0.06, "laz": 1.45, "lfx": -0.4, "raz": 1.45, "rfx": -0.4, "tz": 0.10}, {"rlx": -1.0, "rkx": 1.7, "rlz": -0.10, "hy": 0.35, "sx": -0.14, "lax": -1.0, "laz": 0.5, "lfz": -1.3, "rax": -1.0, "raz": 0.5, "rfz": -1.3, "jump": 0.03}]],
	"criss": [0.5, false, [{"llz": 0.55, "rlz": 0.55, "lkx": 0.1, "rkx": 0.1, "laz": 1.9, "lfz": 0.3, "raz": 1.9, "rfz": 0.3}, {"llz": -0.16, "rlz": -0.16, "llx": -0.22, "rlx": 0.22, "lax": -0.9, "laz": 0.2, "lfz": -1.2, "rax": -0.9, "raz": 0.2, "rfz": -1.2, "jump": 0.05},
		{"llz": 0.55, "rlz": 0.55, "lkx": 0.1, "rkx": 0.1, "laz": 1.9, "lfz": 0.3, "raz": 1.9, "rfz": 0.3}, {"llz": -0.16, "rlz": -0.16, "llx": 0.22, "rlx": -0.22, "lax": -0.9, "laz": 0.2, "lfz": -1.2, "rax": -0.9, "raz": 0.2, "rfz": -1.2, "jump": 0.05}]],
	"charl": [1.0, true, [{"llx": -1.05, "lkx": 0.15, "rkx": 0.25, "rlx": -0.12, "rax": -1.3, "rfx": -0.3, "lax": 0.7, "lfx": -0.3, "ty": 0.3, "tx": -0.08, "nz": 0.1}, {"llx": 0.75, "lkx": 0.9, "rkx": 0.3, "rlx": -0.15, "lax": -1.3, "lfx": -0.3, "rax": 0.7, "rfx": -0.3, "ty": -0.3, "tx": 0.18, "nz": -0.1}]],
	"hands": [0.5, false, [{"llx": -0.45, "lkx": 0.95, "rlx": -0.45, "rkx": 0.95, "lax": -0.3, "laz": 2.25, "lfz": 0.75, "rax": -0.3, "raz": 2.25, "rfz": 0.75, "nx": 0.22, "tz": 0.07}, {"laz": 2.65, "lfz": 0.15, "raz": 2.65, "rfz": 0.15, "jump": 0.13, "nx": -0.12, "tz": 0.03}, {"llx": -0.45, "lkx": 0.95, "rlx": -0.45, "rkx": 0.95, "lax": -0.3, "laz": 2.25, "lfz": 0.75, "rax": -0.3, "raz": 2.25, "rfz": 0.75, "nx": 0.22, "tz": -0.07}, {"laz": 2.65, "lfz": 0.15, "raz": 2.65, "rfz": 0.15, "jump": 0.13, "nx": -0.12, "tz": -0.03}]],
	"jack": [0.5, true, [{"tx": 0.30, "nx": 0.20, "llx": -0.50, "lkx": 0.90, "rlx": -0.30, "rkx": 0.60, "lax": -0.9, "lfx": -1.3, "rax": -0.9, "rfx": -1.3, "sx": 0.10, "hy": 0.2}, {"tx": -0.16, "nx": -0.14, "llx": -0.12, "lkx": 0.2, "rlz": 0.35, "lax": -0.2, "laz": 0.7, "lfx": -1.5, "rax": -0.2, "raz": 0.7, "rfx": -1.5, "sx": 0.13}]],
	"pump": [0.5, false, [{"raz": 2.7, "rfz": 0.1, "lax": -0.4, "laz": 0.5, "lfx": -1.6, "llx": -0.3, "lkx": 0.65, "rlx": -0.3, "rkx": 0.65, "tz": 0.12, "nz": 0.12, "nx": 0.15}, {"raz": 2.2, "rfz": 1.3, "lax": -0.4, "laz": 0.5, "lfx": -1.6, "jump": 0.06, "tz": 0.06}, {"raz": 2.7, "rfz": 0.1, "lax": -0.4, "laz": 0.5, "lfx": -1.6, "llx": -0.3, "lkx": 0.65, "rlx": -0.3, "rkx": 0.65, "tz": -0.12, "nz": -0.12, "nx": 0.15}, {"raz": 2.2, "rfz": 1.3, "lax": -0.4, "laz": 0.5, "lfx": -1.6, "jump": 0.06, "tz": -0.06}]],
	"flower": [1.0, true, [{"lax": -0.95, "laz": 0.45, "lfx": -1.95, "lfz": -0.25, "rax": -0.95, "raz": 0.45, "rfx": -1.95, "rfz": -0.25, "tz": 0.13, "nz": 0.20, "sx": 0.09, "llx": -0.25, "lkx": 0.55, "hy": 0.2}, {"lax": -0.95, "laz": 0.55, "lfx": -1.85, "lfz": -0.1, "rax": -0.95, "raz": 0.55, "rfx": -1.85, "rfz": -0.1, "tz": 0.06, "nz": 0.10, "sx": 0.04, "jump": 0.03}]],
	"wave": [0.5, true, [{"laz": 2.35, "lfz": 0.75, "rax": -0.1, "raz": 0.75, "rfz": -1.7, "tz": 0.10, "nz": 0.14, "sx": 0.08, "rkx": 0.4, "rlx": -0.2}, {"laz": 2.35, "lfz": -0.05, "rax": -0.1, "raz": 0.75, "rfz": -1.7, "tz": 0.10, "nz": 0.16, "sx": 0.10}, {"laz": 2.35, "lfz": 0.75, "rax": -0.1, "raz": 0.75, "rfz": -1.7, "tz": 0.10, "nz": 0.14, "sx": 0.10, "rkx": 0.4, "rlx": -0.2}, {"laz": 1.6, "lfz": 0.9, "raz": 1.6, "rfz": 0.9, "jump": 0.05}]],
	"point": [1.0, true, [{"rax": -1.45, "raz": 0.15, "rfx": -0.05, "lax": -0.1, "laz": 0.75, "lfz": -1.7, "llz": 0.32, "rlz": 0.12, "rkx": 0.35, "rlx": -0.2, "ty": 0.28, "nz": -0.12, "sx": 0.06}, {"raz": 2.45, "rax": -0.2, "rfz": 0.0, "lax": -0.1, "laz": 0.75, "lfz": -1.7, "llz": 0.32, "rlz": 0.12, "ty": -0.12, "tz": -0.10, "nz": 0.12, "sx": -0.02, "jump": 0.02}]],
	"heart": [1.0, false, [{"lax": -1.25, "laz": 0.35, "lfx": -1.15, "lfz": -0.75, "rax": -1.25, "raz": 0.35, "rfx": -1.15, "rfz": -0.75, "tx": 0.10, "nx": 0.02, "nz": 0.16, "llx": -0.35, "lkx": 0.7, "rlx": -0.35, "rkx": 0.7}, {"laz": 2.2, "lfz": 1.35, "raz": 2.2, "rfz": 1.35, "jump": 0.05, "nz": 0.0}, {"lax": -1.25, "laz": 0.35, "lfx": -1.15, "lfz": -0.75, "rax": -1.25, "raz": 0.35, "rfx": -1.15, "rfz": -0.75, "tx": 0.10, "nz": -0.16, "llx": -0.35, "lkx": 0.7, "rlx": -0.35, "rkx": 0.7}, {"laz": 2.2, "lfz": 1.35, "raz": 2.2, "rfz": 1.35, "jump": 0.05}]],
	"stomp": [1.0, true, [{"llx": -1.15, "lkx": 1.25, "lax": 0.3, "laz": 0.5, "lfx": -1.7, "rax": -1.2, "raz": 0.4, "rfx": -1.5, "tx": -0.05, "ty": -0.2, "ny": 0.35}, {"llz": 0.48, "rlz": 0.40, "lkx": 0.0, "rkx": 0.0, "lax": -0.5, "laz": 0.65, "lfx": -0.05, "rax": -0.5, "raz": 0.65, "rfx": -0.05, "tx": 0.22, "nx": 0.20, "jump": -0.01}]],
	"frame": [1.0, true, [{"llz": 0.48, "rlz": 0.48, "laz": 1.5, "lfz": 1.55, "raz": 1.5, "rfz": -1.5, "tz": 0.10, "ny": 0.6}, {"llz": 0.48, "rlz": 0.48, "lax": -1.3, "laz": 0.35, "lfz": -1.45, "rax": -1.3, "raz": 0.35, "rfz": -1.45, "nx": 0.15, "tz": -0.04}]],
	"lean": [1.0, true, [{"llz": 0.62, "rlz": 0.35, "rlx": -0.55, "rkx": 1.0, "tz": -0.22, "sx": -0.16, "lax": 0.1, "laz": 1.75, "lfz": 0.0, "rax": -0.9, "raz": 0.4, "rfx": -1.6, "nz": -0.12, "ny": 0.4}, {"llz": 0.45, "rlz": 0.45, "lax": -0.6, "laz": 0.4, "lfx": -1.7, "rax": -0.6, "raz": 0.4, "rfx": -1.7, "tx": 0.18, "nx": 0.22}]],
	"roll": [0.5, false, [{"laz": 2.75, "lfz": 0.1, "raz": 1.75, "rfz": 2.35, "tz": 0.06, "sx": 0.05, "lkx": 0.3, "llx": -0.15}, {"laz": 1.75, "lfz": 2.35, "raz": 2.75, "rfz": 0.1, "tz": -0.06, "sx": 0.05}, {"laz": 2.75, "lfz": 0.1, "raz": 1.75, "rfz": 2.35, "tz": 0.06, "sx": -0.05, "rkx": 0.3, "rlx": -0.15}, {"laz": 1.75, "lfz": 2.35, "raz": 2.75, "rfz": 0.1, "tz": -0.06, "sx": -0.05}]],
	"throw": [1.0, true, [{"laz": 1.75, "lfz": 0.0, "raz": 1.9, "rfz": 2.2, "llz": 0.42, "rlx": -0.3, "rkx": 0.6, "tz": 0.12, "ty": 0.2, "ny": 0.5, "sx": 0.10}, {"lax": -0.9, "laz": 0.5, "lfz": -1.7, "raz": 1.9, "rfz": 2.2, "llz": 0.42, "tz": -0.05, "ny": 0.1, "sx": 0.06}]],
	"disco": [1.0, true, [{"raz": 2.55, "rfz": -0.05, "lax": -0.1, "laz": 0.75, "lfz": -1.7, "llz": 0.42, "rlz": 0.15, "tz": 0.16, "sx": 0.08, "nz": 0.1, "ny": -0.3}, {"rax": -0.7, "raz": -0.35, "rfx": -0.2, "lax": -0.1, "laz": 0.75, "lfz": -1.7, "rlx": -0.3, "rkx": 0.6, "tz": -0.12, "sx": -0.04, "nx": 0.15, "ny": 0.3}]],
	"low": [0.5, true, [{"llx": -0.55, "lkx": 1.05, "rlx": -0.55, "rkx": 1.05, "llz": 0.30, "rlz": 0.12, "sx": 0.10, "tx": 0.16, "tz": 0.10, "lax": -0.5, "laz": 0.7, "lfx": -0.8, "rax": -0.1, "raz": 0.3, "rfx": -0.9}, {"llx": -0.35, "lkx": 0.70, "rlx": -0.35, "rkx": 0.70, "llz": 0.10, "rlz": 0.10, "sx": 0.14, "tx": 0.08, "tz": 0.05, "lax": -0.2, "laz": 0.5, "lfx": -1.1, "rax": -0.5, "raz": 0.5, "rfx": -0.7}]],
	"kick": [0.5, true, [{"llx": -0.85, "lkx": 0.35, "rlx": -0.40, "rkx": 0.80, "tx": -0.14, "lax": 0.35, "laz": 0.4, "lfx": -0.9, "rax": -0.9, "raz": 0.4, "rfx": -0.9, "ty": 0.2, "nz": 0.08}, {"llx": -0.45, "lkx": 0.90, "rlx": -0.45, "rkx": 0.90, "tx": 0.14, "nx": 0.10, "sx": 0.03}, {"llx": -0.45, "lkx": 0.90, "rlx": -0.45, "rkx": 0.90, "tx": 0.05, "laz": 0.8, "raz": 0.8, "lfx": -1.3, "rfx": -1.3, "sx": 0.05}, {"llx": -0.35, "lkx": 0.70, "rlx": -0.35, "rkx": 0.70, "tx": 0.14, "laz": 0.4, "raz": 0.4}]],
	"swing": [1.0, true, [{"llx": -0.5, "lkx": 0.95, "rlx": -0.3, "rkx": 0.6, "rlz": 0.35, "lax": -0.7, "laz": 0.9, "lfx": -0.3, "rax": -0.7, "raz": -0.5, "rfx": -0.3, "ty": 0.35, "tz": 0.10, "tx": 0.18, "sx": 0.08, "nx": 0.06}, {"llx": -0.3, "lkx": 0.6, "rlx": -0.3, "rkx": 0.6, "lax": -0.4, "laz": 0.3, "rax": -0.4, "raz": 0.3, "tx": 0.05}]]}
const FINISH := [{"raz": 2.55, "rfz": -0.05, "lax": -0.1, "laz": 0.75, "lfz": -1.7, "llz": 0.42, "rlz": 0.15, "tz": 0.14, "nz": 0.12}, {"laz": 2.4, "lfz": 0.3, "raz": 2.4, "rfz": 0.3, "llz": 0.35, "rlz": 0.35, "nz": -0.12}, {"laz": 2.55, "lfz": -0.05, "rax": -0.1, "raz": 0.75, "rfz": -1.7, "rlz": 0.42, "llz": 0.15, "tz": -0.14, "nz": -0.12}, {"lax": -0.95, "laz": 0.45, "lfx": -1.95, "lfz": -0.25, "rax": -0.95, "raz": 0.45, "rfx": -1.95, "rfz": -0.25, "nz": 0.18, "llx": -0.35, "lkx": 0.7}]
const PLACE := [Vector3(0, 0, -3.75), Vector3(-0.62, 0, -4.45), Vector3(0.62, 0, -4.45), Vector3(-0.40, 0.28, -5.5), Vector3(0.40, 0.28, -5.5), Vector3(0.0, 0.56, -6.2)]   # the back rows stand on delivery boxes

var set_list := []; var turn := 0; var song := ""; var beat := 0.0; var state := "off"; var clock := 0.0
var beads := []; var got := 0; var total := 0; var round_got := 0; var round_all := 0; var crew := []; var energy := 0.6; var learned := []
var seqs := {}; var player: AudioStreamPlayer; var ball: Node3D; var floor_m: ShaderMaterial; var floor_n: MeshInstance3D; var beams := []; var photo: ImageTexture; var pulse := 0.0; var guide := Vector2.ZERO; var only := ""
var lag := clampf(AudioServer.get_output_latency(), 0.0, 0.25); var streams := {}; var boxes := []

func _ready() -> void:
	for k in MOVES: seqs[k] = _build(MOVES[k])
	for k in SONGS: var s: AudioStreamOggVorbis = load("res://snd/d_%s.ogg" % k); s.loop = true; streams[k] = s
	player = AudioStreamPlayer.new(); add_child(player)
	floor_n = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2.36, 6.6); floor_n.mesh = pm; floor_n.position = Vector3(0, 0.008, -4.6); floor_m = ShaderMaterial.new(); floor_m.shader = load("res://stage.gdshader"); floor_n.material_override = floor_m; add_child(floor_n)
	for i in 4:
		var n := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.02; cy.bottom_radius = 0.34; cy.height = 2.7; cy.radial_segments = 14; cy.rings = 1; cy.cap_top = false; cy.cap_bottom = false; n.mesh = cy
		var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_back; uniform vec3 col : source_color; uniform float amount; void fragment(){ float e = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6); ALBEDO = col * e * pow(1.0 - UV.y * 1.9, 1.0) * step(UV.y, 0.52) * amount; }"
		n.material_override = m; var piv := Node3D.new(); piv.position = Vector3(-0.8 + 0.53 * i, 2.55, -5.0 - 0.5 * (i % 2)); n.position.y = -1.35; piv.add_child(n); add_child(piv); beams.append([piv, m])
	for i in [3, 4, 5]:
		for k in (2 if i == 5 else 1): var c: Node3D = main.props.carton.duplicate(); c.scale = Vector3(2.5, 1.36, 2.5); c.position = PLACE[i] + Vector3(0, 0.28 * k - PLACE[i].y, 0.26); c.set_meta("i", i); add_child(c); boxes.append(c)
	hide()

func _build(mv: Array) -> Array:
	var out := []
	for p in mv[2]: out.append(_pose(p))
	if mv[1]: for p in mv[2]: out.append(_flip(_pose(p)))
	return [mv[0], out]
func _pose(d: Dictionary) -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(KEYS.size())
	for i in KEYS.size(): a[i] = d.get(KEYS[i], BASE.get(KEYS[i], 0.0) if not (KEYS[i] in ["lax", "laz", "lfx"] and (d.has("laz") or d.has("lax")) or KEYS[i] in ["rax", "raz", "rfx"] and (d.has("raz") or d.has("rax"))) else 0.0)
	return a
func _flip(a: PackedFloat32Array) -> PackedFloat32Array:
	var b := a.duplicate()
	for i in 4: b[i] = a[i + 4]; b[i + 4] = a[i]
	for i in 3: b[8 + i] = a[11 + i]; b[11 + i] = a[8 + i]
	for i in [15, 16, 17, 18, 21, 22, 23]: b[i] = -a[i]
	return b
func pose_at(move: String, bt: float, snap: float) -> PackedFloat32Array:   # rests in a pose, then hits the next one right on the beat
	var sq: Array = seqs[move]; var ps: Array = sq[1]; var ph: float = bt / sq[0]; var k := floori(ph); var e := smoothstep(1.0 - snap, 1.0, ph - k); var a: PackedFloat32Array = ps[posmod(k, ps.size())]; var b: PackedFloat32Array = ps[posmod(k + 1, ps.size())]; var o := a.duplicate()
	for i in o.size(): o[i] = lerpf(a[i], b[i], e)
	return o
func apply(j: Dictionary, root: Node3D, p: PackedFloat32Array, amp: float, at: Vector3) -> void:
	var g := j.has("gtorso"); var x := "g" if g else ""; var o := [[0, "L", 1.0], [4, "R", -1.0]]
	for q in o:
		j[x + "arm" + q[1]].rotation = Vector3(p[q[0]], 0, q[2] * lerpf(0.2, p[q[0] + 1], amp)); j[x + "fore" + q[1]].rotation = Vector3(p[q[0] + 2], 0, q[2] * p[q[0] + 3])
	var reach := 0.0
	for q in [[8, "L", 1.0], [11, "R", -1.0]]:
		var a: float = p[q[0]] * amp; var z: float = p[q[0] + 1] * amp; var k: float = p[q[0] + 2] * amp; j[x + "leg" + q[1]].rotation = Vector3(a, 0, q[2] * z); j[x + "shin" + q[1]].rotation = Vector3(k, 0, 0); reach = maxf(reach, cos(z) * (0.22 * cos(a) + 0.25 * cos(a + k)))
	var s := root.scale.y; root.position = at + Vector3(p[18] * amp, (reach - 0.47 + maxf(0.0, p[19]) * amp) * s, 0); root.rotation = Vector3(0, p[23] * amp, 0)
	if g:
		j.ghips.rotation = Vector3(0, p[17] * amp, 0); j.gtorso.rotation = Vector3(p[14], p[15] - p[17] * 0.4, p[16]) * amp; j.gtorso.position = Vector3(0, 0.6, 0); j.ghead.rotation = Vector3(p[20], p[21], p[22]) * amp
	else: j.torso.rotation = Vector3(p[14], p[15], p[16]) * amp; j.head.rotation = Vector3(p[20], p[21], p[22]) * amp; j.hips.position.y = 0.46; j.torso.scale = Vector3.ONE; j.sack.rotation = Vector3(sin(beat * PI) * 0.1, 0, p[16])
func rest(j: Dictionary) -> void:   # back to standing at the counter
	for k in ["ghips", "gtorso", "glegL", "glegR", "gshinL", "gshinR"]: j[k].rotation = Vector3.ZERO

# where the light goes: each genre draws its own figure. x, y in -1..1
func path(id: String, b: float) -> Vector2:
	var f := fposmod(b, 2.0); var tri := 1.0 - absf(f - 1.0) * 2.0   # -1 on even beats, 1 on odd beats
	match id:
		"shuffle": return Vector2(-tri, 0.55 * cos(b * PI * 0.25) + 0.35 * (absf(fposmod(b, 1.0) - 0.5) * 2.0 - 0.5))
		"club": return Vector2(0.75 * sin(b * PI / 8.0 * 2.0), -0.75 * tri)
		"idol": var t := b * TAU / 8.0; return Vector2(pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 15.0)
		"sync": var c := [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)]; var k := floori(b); return c[posmod(k, 4)].lerp(c[posmod(k + 1, 4)], smoothstep(0.25, 1.0, b - k))
		"waack": var t := b * PI / 2.0; return Vector2(0.95 * sin(t * 0.5), 0.8 * sin(t))
		_: var x := cos(b * PI / 2.0); return Vector2(x, 0.75 - 1.5 * x * x * 0.8)
func spot(id: String, b: float) -> Vector2:
	var s: Vector2 = main.get_viewport().get_visible_rect().size; return Vector2(s.x / 2, s.y * 0.775) + path(id, b) * Vector2(minf(130.0, s.x * 0.34), s.y * 0.105)

func begin(lead: String) -> void:
	main.mode = "dance"; main.clock = 0; clock = 0; show(); _front(false); photo = null; learned = []
	set_list = _pick().slice(0, 1); turn = 0; got = 0; total = 0; energy = 0.55; main.best = 0
	var names: Array = main.cast.keys(); names.shuffle(); names.erase(lead); crew = [lead] + names.slice(0, 4) + ["thief"]
	for c in main.cast.values(): c.n.hide()
	for i in crew.size(): var n := _node(crew[i]); n.visible = i < 3; n.position = PLACE[i]; n.rotation = Vector3.ZERO
	for c in boxes: c.visible = false
	main.thief.hide(); main.hud.say("음악 큐!", Color(1, 0.86, 0.36), 1.4); _cue()
func _pick() -> Array:   # one club, one idol, one more; new ones first
	var club := ["shuffle", "club", "piano"]; var idol := ["idol", "sync"]; club.shuffle(); idol.shuffle(); var third := ["waack", club[1]]; third.shuffle(); var known: Dictionary = main.book.dances
	for a in [club, idol, third]: a.sort_custom(func(p, q): return int(known.has(p)) < int(known.has(q)))
	return [club[0], idol[0], third[0]] if only == "" else [only, only, only]
func _node(id: String) -> Node3D: return main.thief if id == "thief" else main.cast[id].n
func _j(id: String) -> Dictionary: return main.tj if id == "thief" else main.cast[id].j
func _cue() -> void:
	song = set_list[turn]; beat = 0.0; state = "play"; beads = []; round_got = 0; round_all = 0; player.stream = streams[song]; player.volume_db = -5.0; player.play()
	for b in range(4 if turn == 0 else 3, ROUND + 1): beads.append({"b": float(b), "s": ""})
	main.trail = PackedVector2Array()
func touch(a: Vector2, b: Vector2) -> void:
	for d in beads:
		if d.s == "" and beat - d.b > -0.34 and beat - d.b < 0.34 and Geometry2D.get_closest_point_to_segment(spot(song, d.b), a, b).distance_to(spot(song, d.b)) < 50.0:
			if beat < d.b - 0.17: d["early"] = true   # there already: wait for the beat
			else: _good(d)
func _good(d: Dictionary) -> void:
	var tight := absf(beat - d.b) < 0.17; d.s = "ok"; got += 1; round_got += 1; round_all += 1; total += 1; main.combo += 1; main.best = maxi(main.best, main.combo); main.cash += 8.0 if tight else 5.0; energy = minf(1.0, energy + 0.05); pulse = 1.0
	Sound.play_pop(); Sound.haptic(10); main.hud.pop("딱!" if tight else "좋아", spot(song, d.b), 26 if tight else 20, SONGS[song].a.lerp(Color.WHITE, 0.4))
	if main.combo in [8, 16, 24]: _join()
func _join() -> void:   # a good run pulls more people onto the floor; the thief cannot resist either
	var i: int = {8: 3, 16: 4, 24: 5}[main.combo]
	if _node(crew[i]).visible: return
	_node(crew[i]).show(); for c in boxes: if c.get_meta("i") == i: c.show()
	Sound.play_whoosh(); main.hud.say("도둑도 못 참고 난입!" if i == 5 else "%s 합류!" % main.NAMES[crew[i]], Color(1, 0.86, 0.36), 1.3)
func step(dt: float) -> void:
	clock += dt; pulse = maxf(0.0, pulse - dt * 5.0); var s: Dictionary = SONGS[song]
	if state == "play":
		beat += dt * s.bpm / 60.0; var heard: float = (player.get_playback_position() - lag) * s.bpm / 60.0   # follow what the ear hears, not the frame clock
		if player.playing and heard > 0.5 and heard - beat > -3.0: beat += (heard - beat) * minf(1.0, dt * (12.0 if absf(heard - beat) > 0.3 else 3.0))
		guide = spot(song, beat)
		if main.down: touch(main.aim, main.aim)
		for d in beads: if d.s == "" and d.has("early") and beat > d.b + 0.17: _good(d)
		for d in beads: if d.s == "" and beat > d.b + 0.34: d.s = "miss"; total += 1; round_all += 1; main.combo = 0; energy = maxf(0.35, energy - 0.07)
		if beat >= ROUND + 0.5:
			if round_got >= round_all * 0.75 and not song in learned: learned.append(song)
			turn += 1
			if turn < set_list.size(): Sound.play_whoosh(); main.hud.flash = 0.5; main.hud.flash_col = Color.WHITE; _cue(); s = SONGS[song]
			else: _finale()
	var hit := exp(-fposmod(beat, 1.0) * 3.0)
	for i in crew.size():
		var n := _node(crew[i]); if not n.visible: continue
		var p: PackedFloat32Array
		if state == "pose": p = pose_at("finish%d" % (i % FINISH.size()), 0.0, 0.5)
		else: var mv: String = s.moves[posmod(floori(beat / 4.0), 4)]; p = pose_at(mv, beat + (0.0 if song == "sync" else -0.04 * i), s.snap)
		apply(_j(crew[i]), n, p, 1.0 if state == "pose" else clampf(energy + 0.35, 0.65, 1.0), PLACE[i]); if crew[i] != "thief": main.face(main.cast[crew[i]], 1.0 if state == "pose" or energy > 0.7 else 0.0, 0.0)
	# lights: two colours swap on the beat
	var even := posmod(floori(beat), 2) == 0; var ca: Color = s.a if even else s.b; var cb: Color = s.b if even else s.a
	floor_m.set_shader_parameter("beat", beat); floor_m.set_shader_parameter("ca", Vector3(s.a.r, s.a.g, s.a.b)); floor_m.set_shader_parameter("cb", Vector3(s.b.r, s.b.g, s.b.b)); floor_m.set_shader_parameter("amount", 0.8 + 0.5 * energy)
	main.power_to = Vector3(ca.r, ca.g, ca.b) * (0.20 + 0.16 * hit) + Vector3.ONE * 0.13; ball.rotation.y = clock * 0.8; ball.position = Vector3(0, 2.36 + 0.5 * (1.0 - smoothstep(0.0, 0.8, clock)), -5.0)
	for i in 4: beams[i][0].rotation = Vector3(0.25 * sin(clock * 1.1 + i), 0, 0.5 * sin(clock * 1.4 + i * 1.7)); beams[i][1].set_shader_parameter("col", s.a if i % 2 else s.b); beams[i][1].set_shader_parameter("amount", 0.16 + 0.26 * hit * energy)
	main.key.light_color = Color(1, 0.90, 0.80).lerp(ca, 0.30); main.back.light_color = cb; main.disco = 0.55 + 0.35 * hit
	var k := smoothstep(0.0, 1.1, clock); var close := 1.0 if state == "pose" else 0.0; main.cam.position = main.cam.position.lerp(Vector3(sin(clock * 0.5) * 0.10, 1.46, -0.62 - 0.22 * close), minf(1.0, dt * 3.0 if k >= 1.0 else k * 0.2)); main.cam.rotation = main.cam.rotation.lerp(Vector3(-0.285 + 0.015 * hit, sin(clock * 0.5) * 0.03, 0), minf(1.0, dt * 4.0)); main.cam.fov = lerpf(main.cam.fov, 62.0 - 0.8 * hit, minf(1.0, dt * 6.0))
	if state == "pose" and clock > 3.6: finish()
func _finale() -> void:
	state = "pose"; clock = 0.0; beat = 0.0; player.stop(); Sound.play_fever(); main.down = false; main.trail = PackedVector2Array(); energy = 1.0
	for i in FINISH.size(): if not seqs.has("finish%d" % i): seqs["finish%d" % i] = [1.0, [_pose(FINISH[i])]]
	var part := float(got) / maxi(1, total); var tip := int(part * 200.0); main.cash += tip; main.hud.say(("완벽한 무대!" if part > 0.9 else ("멋진 무대!" if part > 0.6 else "다음엔 더 신나게!")) + " +$%d" % tip, Color(1, 0.86, 0.36), 3.2)
	for id in learned: if main.book.learn(id): main.hud.stick("새 춤: %s" % SONGS[id].name)
	_snap()
func _snap() -> void:   # a real picture of this very stage
	await get_tree().create_timer(0.25).timeout
	if state != "pose" or DisplayServer.get_name() == "headless": return
	main.hud.hide(); await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); main.hud.show(); var w := im.get_width(); var h := mini(int(w * 1.02), im.get_height()); im = im.get_region(Rect2i(0, int(im.get_height() * 0.14), w, h)); im.resize(300, int(300.0 * h / w)); photo = ImageTexture.create_from_image(im); main.book.keep_photo(im)
	Sound.play_shutter(); main.hud.flash = 1.0; main.hud.flash_col = Color.WHITE
func _front(on: bool) -> void:   # the counter and its neon strip step aside for the dance floor
	main.store.get_node("counter").visible = on; main.scanner.visible = on
	for m in main.baked: if m.shader.resource_path.ends_with("glow.gdshader"): m.set_shader_parameter("clip", Vector2(-100, 100 if on else -1.7))
func finish() -> void:
	stop(); main._next()
func stop() -> void:
	state = "off"; hide(); player.stop(); _front(true); main.disco = 0.0; main.key.light_color = Color(1, 0.86, 0.70)
	for c in main.cast.values(): rest(c.j); c.n.rotation = Vector3.ZERO; c.n.hide()
	main.thief.hide(); main.thief.rotation = Vector3.ZERO; main.tj.head.rotation = Vector3.ZERO; main.tj.armL.rotation.z = 0; main.tj.foreL.rotation = Vector3.ZERO; main.tj.foreR.rotation = Vector3.ZERO; main.tj.legL.rotation = Vector3.ZERO; main.tj.legR.rotation = Vector3.ZERO
