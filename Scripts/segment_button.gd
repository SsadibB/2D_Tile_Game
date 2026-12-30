extends Button
## One part of a sliding switch on the Options screen.

var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var label := ""
var accent := Color("63c74d")
var chosen := false
var clock := 0.0


func _init() -> void:
	for style in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _pill(r: Rect2, color: Color) -> void:
	draw_rect(Rect2(r.position + Vector2(2, 0), r.size - Vector2(4, 0)), color)
	draw_rect(Rect2(r.position + Vector2(0, 2), r.size - Vector2(0, 4)), color)
	draw_rect(r.grow(-1), color)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if chosen:
		var knob := r.grow(-2)
		_pill(knob, accent.darkened(0.25))
		draw_rect(Rect2(knob.position + Vector2(1, 1), Vector2(knob.size.x - 2, floorf(knob.size.y * 0.45))), accent)
		draw_rect(Rect2(knob.position + Vector2(2, 1), Vector2(knob.size.x - 4, 1)), Color(1, 1, 1, 0.5))
	if has_focus():
		var edge := Color("fff6b0", 0.7 + 0.3 * sin(clock * 6.0))
		draw_rect(r.grow(-1), edge, false, 1.0)
	var at := Vector2(floorf((size.x - font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) * 0.5), floorf(size.y * 0.5) + 4)
	if chosen:
		draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color("181425"))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE if chosen else Color("8b9bb4"))
