extends Node2D
## Square particles and floating numbers.

var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var bits: Array = []
var texts: Array = []


func burst(at: Vector2, color: Color, count := 8, speed := 70.0) -> void:
	for i in count:
		var a := randf() * TAU
		bits.append({"p": at, "v": Vector2(cos(a), sin(a)) * randf_range(speed * 0.3, speed),
			"life": randf_range(0.2, 0.55), "c": color, "s": randi_range(1, 2)})


func say(at: Vector2, text: String, color := Color.WHITE) -> void:
	texts.append({"p": at, "t": text, "c": color, "life": 0.8})


func _process(delta: float) -> void:
	for b in bits:
		b.life -= delta
		b.v.y += 160.0 * delta
		b.p += b.v * delta
	bits = bits.filter(func(b): return b.life > 0.0)
	for t in texts:
		t.life -= delta
		t.p.y -= 18.0 * delta
	texts = texts.filter(func(t): return t.life > 0.0)
	queue_redraw()


func _draw() -> void:
	for b in bits:
		draw_rect(Rect2(b.p.floor(), Vector2(b.s, b.s)), Color(b.c, minf(1.0, b.life * 4.0)))
	for t in texts:
		var at: Vector2 = t.p.floor() - Vector2(t.t.length() * 4, 0)
		draw_string_outline(font, at, t.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color.BLACK)
		draw_string(font, at, t.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, t.c)
