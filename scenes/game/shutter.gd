extends Node2D
## The metal shutter of the shop. It goes up when a night starts and comes down when it is over,
## so that a round has a clear beginning and a clear end.

const Style := preload("res://scenes/style.gd")
const SLAT := 26.0
const FALL := 0.42

var frontend: Node2D            # knows how much of the screen is visible
var small: String = ""
var title: String = ""
var sub: String = ""
var sign_on: bool = false       # the board with the words
var _u: float = 0.0             # 0 = up and away, 1 = closed
var _to: float = 0.0
var _hit: float = 0.0
var _font: Font


func _ready() -> void:
	visible = false
	_font = ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font


func write(s: String, t: String, u: String) -> void:
	small = tr(s)
	title = tr(t)
	sub = tr(u)
	sign_on = true
	queue_redraw()


## Closed at once, without a sound.
func shut() -> void:
	_u = 1.0
	_to = 1.0
	visible = true
	queue_redraw()


func rise() -> void:
	_to = 0.0


func fall() -> void:
	visible = true
	_u = 0.0
	_to = 1.0


func gone() -> void:
	_u = 0.0
	_to = 0.0
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_hit = maxf(0.0, _hit - delta * 5.0)
	if _u != _to:
		_u = move_toward(_u, _to, delta / FALL)
		if _u >= 1.0:   # it hits the floor
			_hit = 1.0
			SoundManager.play_thud()
			SoundManager.haptic(50)
		elif _u <= 0.0:
			visible = false
	queue_redraw()


func _draw() -> void:
	var r: Rect2 = frontend.visible_rect().grow(4.0)
	var e := _u * _u if _to > 0.5 else 1.0 - pow(1.0 - _u, 2.0)
	var foot := r.position.y + r.size.y * e - 9.0 * sin(_hit * PI) * _hit
	var y := foot
	while y > r.position.y:
		var k := clampf((y - r.position.y) / r.size.y, 0.0, 1.0)
		var c := Color(0.36, 0.27, 0.62).lerp(Color(0.23, 0.17, 0.44), k)
		draw_rect(Rect2(r.position.x, y - SLAT, r.size.x, SLAT), c)
		draw_rect(Rect2(r.position.x, y - SLAT, r.size.x, 4), c.lightened(0.16))
		draw_rect(Rect2(r.position.x, y - 4, r.size.x, 4), c.darkened(0.28))
		y -= SLAT
	draw_rect(Rect2(r.position.x, foot - 13, r.size.x, 13), Color(0.95, 0.78, 0.42))
	draw_style_box(Style.box(Color(0.13, 0.09, 0.27), 5, 0, 0), Rect2(150, foot - 31, 60, 10))
	if not sign_on:
		return
	var mid := foot - r.size.y * 0.56
	draw_line(Vector2(110, mid - 150), Vector2(120, mid - 64), Color(0.13, 0.09, 0.27), 3.0, true)
	draw_line(Vector2(250, mid - 150), Vector2(240, mid - 64), Color(0.13, 0.09, 0.27), 3.0, true)
	draw_style_box(Style.box(Style.CREAM, 20, 0, 5), Rect2(46, mid - 66, 268, 132))
	_line(small, mid - 34, 14, Color(0.86, 0.16, 0.5))
	_line(title, mid + 9, 34, Style.INK)
	_line(sub, mid + 42, 14, Style.SOFT.darkened(0.2))


func _line(text: String, y: float, fs: int, col: Color) -> void:
	while fs > 9 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 246.0:
		fs -= 1
	draw_string(_font, Vector2(50, y), text, HORIZONTAL_ALIGNMENT_CENTER, 260, fs, col)
