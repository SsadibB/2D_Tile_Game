extends Control
## The ornate window behind menus and dialogue.

var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(Vector2(3, 4), size), Color(0, 0, 0, 0.4))
	draw_rect(r, Color("181425"))
	# A dusk-coloured gradient.
	var bands := int(size.y / 4.0)
	for i in bands:
		var k := i / maxf(1.0, bands - 1.0)
		draw_rect(Rect2(2, 2 + i * 4, size.x - 4, 4).intersection(r.grow(-2)), Color("3a2a5c").lerp(Color("141230"), k) * Color(1, 1, 1, 0.97))
	# A slow glint crossing the glass.
	var x := fposmod(clock * 70.0, size.x + 260.0) - 60.0
	for i in int(size.y) - 4:
		var at := x - i * 0.5
		if at > 3.0 and at < size.x - 14.0:
			draw_rect(Rect2(at, 2 + i, 10, 1), Color(1, 1, 1, 0.045))
	# Two rims of gold.
	draw_rect(r.grow(-1.5), Color("b8743c"), false, 1.0)
	draw_rect(Rect2(2, 2, size.x - 4, 1), Color("fee761"))
	draw_rect(r.grow(-4.5), Color("6a4a7a"), false, 1.0)
	for corner in [Vector2(3, 3), Vector2(size.x - 3, 3), Vector2(3, size.y - 3), Vector2(size.x - 3, size.y - 3)]:
		_gem(corner, 5.0, Color("e43b44"))
	if size.x > 100.0:
		_gem(Vector2(floorf(size.x * 0.5), 2), 4.0, Color("2ce8f5"))


func _gem(c: Vector2, s: float, color: Color) -> void:
	for layer in [[s + 2.0, Color("181425")], [s + 1.0, Color("feae34")], [s - 1.0, color]]:
		var d: float = layer[0]
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), layer[1])
	var twinkle := 0.5 + 0.5 * sin(clock * 3.0 + c.x + c.y)
	draw_rect(Rect2(c + Vector2(-1, -2), Vector2(2, 2)), Color(1, 1, 1, twinkle))
