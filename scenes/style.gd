extends RefCounted
## Colours and boxes shared by every panel and button: flat faces like the shop itself, no outlines. A button stands on a
## darker edge of its own colour, a sheet floats on a soft shadow. One strong colour (PINK) for the thing to press.

const INK := Color(0.12, 0.09, 0.25)
const CREAM := Color(1, 0.98, 0.95)
const GOLD := Color(1, 0.85, 0.36)
const PINK := Color(0.94, 0.22, 0.5)
const CYAN := Color(0.36, 0.88, 0.95)
const VIOLET := Color(0.42, 0.32, 0.78)
const SOFT := Color(0.45, 0.4, 0.6)
const LILAC := Color(0.9, 0.88, 0.98)      # everything that can wait
const OFF := Color(0.88, 0.87, 0.92)

static var _theme: Theme
static var _boxes := {}


## The same colour in shade: darker and richer, never grey.
static func shade(c: Color) -> Color:
	return Color.from_hsv(c.h, minf(1.0, c.s * 1.25 + 0.08), c.v * 0.78, c.a)


## Break a text into lines at spaces only (the engine would cut Korean words in half).
static func wrap(text: String, fs: int, width: float) -> String:
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	var out := PackedStringArray()
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var more := word if line == "" else line + " " + word
			if line != "" and font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
				out.append(line)
				line = word
			else:
				line = more
		out.append(line)
	return "\n".join(out)


## Rounded box. foot = height of the darker edge below it; border > 0 without a dark background = it floats on a shadow.
static func box(bg: Color, radius: int, margin: int, border: int, foot := 0) -> StyleBoxFlat:
	var key := [bg, radius, margin, border, foot]
	if _boxes.has(key):
		return _boxes[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.corner_detail = 10
	if foot > 0 and border < 4:
		sb.border_color = shade(bg)
		sb.border_width_bottom = foot
	elif border > 0 and bg.get_luminance() > 0.3:
		sb.shadow_color = Color(0.04, 0.02, 0.14, 0.32)
		sb.shadow_size = 3 + border * 3
		sb.shadow_offset = Vector2(0, 1 + border)
	if _boxes.size() < 200:
		_boxes[key] = sb
	return sb


static func paint(b: Button, col: Color, radius := 14) -> void:
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color.WHITE if col.get_luminance() < 0.5 else INK)
	b.add_theme_stylebox_override("normal", box(col, radius, 6, 3, 4))
	b.add_theme_stylebox_override("hover", box(col.lightened(0.08), radius, 6, 3, 4))
	b.add_theme_stylebox_override("pressed", box(col.darkened(0.12), radius, 6, 3, 1))
	b.add_theme_stylebox_override("disabled", box(OFF, radius, 6, 3, 2))


static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.set_stylebox("normal", "Button", box(LILAC, 14, 6, 3, 4))
		_theme.set_stylebox("hover", "Button", box(LILAC.lightened(0.3), 14, 6, 3, 4))
		_theme.set_stylebox("pressed", "Button", box(LILAC.darkened(0.08), 14, 6, 3, 1))
		_theme.set_stylebox("disabled", "Button", box(OFF, 14, 6, 3, 2))
		_theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			_theme.set_color(k, "Button", INK)
		_theme.set_color("font_disabled_color", "Button", Color(0.58, 0.54, 0.68))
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
