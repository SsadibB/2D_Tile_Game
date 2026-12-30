extends Button
## A main menu banner: pointed plate, icon medallion, and a sword that points
## at the chosen one.

const Icons := preload("res://Scripts/icons.gd")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var bold: Font = preload("res://Sprites/fonts/PixelOperator8-Bold.ttf")

var label := ""
var icon_key := "play"
var accent := Color("8a5ab0")
var main := false          # the big first choice
var glow := 0.0            # eases towards 1 while chosen
var clock := 0.0


func _init() -> void:
	for style in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())


func _process(delta: float) -> void:
	clock += delta
	glow = move_toward(glow, 1.0 if has_focus() else 0.0, delta * 8.0)
	queue_redraw()


func _plate(r: Rect2, color: Color) -> void:
	var half := r.size.y * 0.5
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(0, half), r.position + Vector2(7, 0), Vector2(r.end.x - 7, r.position.y),
		Vector2(r.end.x, r.position.y + half), Vector2(r.end.x - 7, r.end.y), Vector2(r.position.x + 7, r.end.y)]), color)


func _draw() -> void:
	var push := 1.0 if button_pressed else 0.0
	var r := Rect2(Vector2(-roundf(glow * 7.0), push), size)
	_plate(Rect2(r.position + Vector2(1, 2), r.size), Color(0, 0, 0, 0.35))
	_plate(r.grow(1.0), Color("181425"))
	_plate(r, Color("feae34").lerp(Color("fff6b0"), glow) if glow > 0.0 or main else Color("b8743c"))
	var base := accent.darkened(0.5).lerp(accent, glow)
	if main:
		base = Color("9c2f38").lerp(Color("d9582e"), glow)
	var inner := r.grow(-1.5)
	_plate(inner, base.darkened(0.25))
	_plate(Rect2(inner.position, Vector2(inner.size.x, floorf(inner.size.y * 0.52))), base)
	draw_rect(Rect2(inner.position + Vector2(8, 1), Vector2(inner.size.x - 16, 1)), Color(1, 1, 1, 0.25 + 0.2 * glow))
	# A glint sweeps across the chosen plate.
	if glow > 0.5:
		var x := fposmod(clock * 90.0, size.x + 50.0) - 20.0
		for i in int(inner.size.y):
			var at := x - i * 0.6
			if at > 8.0 and at < size.x - 18.0:
				draw_rect(Rect2(r.position.x + at, inner.position.y + i, 8, 1), Color(1, 1, 1, 0.16))

	var c := r.position + Vector2(13, floorf(size.y * 0.5))
	var rim := floorf(size.y * 0.5)
	for layer in [[rim + 1.0, Color("181425")], [rim, Color("fee761") if glow > 0.5 else Color("feae34")], [rim - 1.0, Color("241a40")]]:
		draw_circle(c, layer[0], layer[1])
	draw_texture_rect(Icons.tex(icon_key), Rect2(c - Vector2(5, 5), Vector2(11, 11)), false, Color("ff6f8a") if icon_key == "heart" else Color("fff4c0"))

	var face: Font = bold if main else font
	var at := r.position + Vector2(29, floorf(size.y * 0.5) + 4)
	draw_string_outline(face, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color("181425"))
	draw_string(face, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE if glow > 0.5 or main else Color("ead4aa"))

	if glow > 0.0:
		# The pointing sword.
		var tip := Vector2(r.position.x - 5 + sin(clock * 6.0) * 2.0, r.position.y + floorf(size.y * 0.5))
		var tone := Color(1, 1, 1, glow)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-5, -2.5), tip + Vector2(-13, -2.5), tip + Vector2(-13, 2.5), tip + Vector2(-5, 2.5)]), Color(Color("fff4c0"), glow))
		draw_rect(Rect2(tip + Vector2(-15, -5), Vector2(3, 10)), Color(Color("feae34"), glow))
		draw_rect(Rect2(tip + Vector2(-20, -1.5), Vector2(5, 3)), Color(Color("8a4836"), glow))
		draw_rect(Rect2(tip + Vector2(-12, -0.5), Vector2(7, 1)), tone)
