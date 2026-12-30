extends Button
## The blue gems that turn the world map's pages: "left" and "right".

var kind := "right"
var clock := 0.0


func _init() -> void:
	for style in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	mouse_entered.connect(func():
		if not disabled:
			grab_focus())


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	var chosen := has_focus() and not disabled
	var way := 1.0 if kind == "right" else -1.0
	var c := (size * 0.5).floor() + Vector2(0, 1 if button_pressed else 0)
	# A faceted arrowhead that leans towards the page it leads to.
	if chosen:
		c.x += way * floorf(absf(sin(clock * 5.0)) * 2.0)
	var tip := c + Vector2(9 * way, 0)
	var top := c + Vector2(-6 * way, -10)
	var notch := c + Vector2(-2 * way, 0)
	var low := c + Vector2(-6 * way, 10)
	var outline := PackedVector2Array([tip + Vector2(2 * way, 0), top + Vector2(-1.5 * way, -2), notch + Vector2(-2.5 * way, 0), low + Vector2(-1.5 * way, 2)])
	draw_colored_polygon(outline, Color("181425"))
	var light := Color("5a6988") if disabled else (Color("c0f4ff") if chosen else Color("2ce8f5"))
	var deep := Color("3a4466") if disabled else (Color("2ce8f5") if chosen else Color("0099db"))
	draw_colored_polygon(PackedVector2Array([tip, top, notch]), light)
	draw_colored_polygon(PackedVector2Array([tip, notch, low]), deep)
	draw_line(top, tip, Color(1, 1, 1, 0.3 if disabled else 0.9), 1.0)
	if chosen and fmod(clock, 0.9) < 0.3:
		var spark := top + Vector2(way * 2, 1)
		draw_rect(Rect2(spark + Vector2(-2, 0), Vector2(5, 1)), Color.WHITE)
		draw_rect(Rect2(spark + Vector2(0, -2), Vector2(1, 5)), Color.WHITE)
