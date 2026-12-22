extends RefCounted
## Colours and boxes shared by every panel and button: flat toy colours with a thick dark outline.

const INK := Color(0.13, 0.07, 0.24)
const CREAM := Color(1, 0.97, 0.91)
const GOLD := Color(1, 0.85, 0.36)
const PINK := Color(1, 0.36, 0.68)
const CYAN := Color(0.36, 0.88, 0.95)
const VIOLET := Color(0.42, 0.32, 0.78)
const SOFT := Color(0.47, 0.4, 0.62)

static var _theme: Theme
static var _boxes := {}


## Rounded box; the bottom edge is thicker so it looks like a chunky key.
static func box(bg: Color, radius: int, margin: int, border: int, foot := 0) -> StyleBoxFlat:
	var key := [bg, radius, margin, border, foot]
	if _boxes.has(key):
		return _boxes[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.border_color = INK
	sb.set_border_width_all(border)
	sb.border_width_bottom = border + foot
	if _boxes.size() < 200:
		_boxes[key] = sb
	return sb


static func paint(b: Button, col: Color, radius := 14) -> void:
	b.add_theme_stylebox_override("normal", box(col, radius, 6, 3, 4))
	b.add_theme_stylebox_override("hover", box(col.lightened(0.08), radius, 6, 3, 4))
	b.add_theme_stylebox_override("pressed", box(col.darkened(0.12), radius, 6, 3, 1))
	b.add_theme_stylebox_override("disabled", box(Color(0.62, 0.58, 0.72), radius, 6, 3, 2))


static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.set_stylebox("normal", "Button", box(GOLD, 14, 6, 3, 4))
		_theme.set_stylebox("hover", "Button", box(GOLD.lightened(0.15), 14, 6, 3, 4))
		_theme.set_stylebox("pressed", "Button", box(GOLD.darkened(0.12), 14, 6, 3, 1))
		_theme.set_stylebox("disabled", "Button", box(Color(0.62, 0.58, 0.72), 14, 6, 3, 2))
		_theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			_theme.set_color(k, "Button", INK)
		_theme.set_color("font_disabled_color", "Button", Color(0.35, 0.3, 0.46))
		_theme.set_font_size("font_size", "Button", 15)
	return _theme


static func label(text: String, fs: int, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A picture button: art on top, name, small line. art = icon id or a ready Control.
static func tile(art: Variant, name_text: String, sub: String, col: Color, px: Vector2, pic: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = px
	b.focus_mode = Control.FOCUS_NONE
	paint(b, col)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 5
	v.offset_bottom = -9
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(icon(art, pic) if art is String else art)
	v.add_child(label(name_text, 13))
	if sub != "":
		v.add_child(label(sub, 11, Color(INK, 0.75)))
	return b


static func icon(id: String, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/%s.png" % id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(px, px)
	t.size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
