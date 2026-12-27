extends RefCounted
## The game's look: bronze-and-parchment buttons, panels and labels.

const FONT := preload("res://Sprites/fonts/PixelOperator8.ttf")
const BOLD := preload("res://Sprites/fonts/PixelOperator8-Bold.ttf")

const GOLD := Color(1.0, 0.82, 0.45)
const PARCHMENT := Color(0.92, 0.87, 0.74)
const BLOOD := Color(0.85, 0.2, 0.2)
const DIM := Color(0.62, 0.57, 0.52)


static func box(fill: Color, border: Color, thickness := 3, shadow := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(thickness)
	s.border_width_bottom = thickness + 2
	s.set_corner_radius_all(8)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = shadow
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 16
	t.set_stylebox("normal", "Button", box(Color(0.16, 0.08, 0.08), Color(0.55, 0.38, 0.2)))
	t.set_stylebox("hover", "Button", box(Color(0.3, 0.1, 0.09), GOLD, 3, 10))
	t.set_stylebox("pressed", "Button", box(Color(0.45, 0.18, 0.08), GOLD, 4, 2))
	t.set_stylebox("disabled", "Button", box(Color(0.1, 0.09, 0.1), Color(0.28, 0.26, 0.26)))
	var focus := box(Color(0, 0, 0, 0), GOLD, 3, 0)
	focus.draw_center = false
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", PARCHMENT)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.42, 0.42))
	t.set_stylebox("panel", "PanelContainer", box(Color(0.07, 0.04, 0.07, 0.96), Color(0.55, 0.38, 0.2), 3, 14))
	return t


static func label(parent: Node, text: String, size: int, color := PARCHMENT, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", BOLD if bold else FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_constant_override("line_spacing", 8)
	parent.add_child(l)
	return l


static func centred(parent: Node, text: String, size: int, color := PARCHMENT, bold := false) -> Label:
	var l := label(parent, text, size, color, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func wrapped(parent: Node, text: String, size: int, width: float, color := PARCHMENT) -> Label:
	var l := centred(parent, text, size, color)
	l.custom_minimum_size.x = width
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(parent: Node, text: String, action: Callable, min_width := 320.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 52)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c
