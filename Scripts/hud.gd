extends Control
## In-game heads-up display, drawn pixel by pixel.

const Art := preload("res://Scripts/art.gd")
const COIN := preload("res://Sprites/sprites/coin.png")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")

var world: Node2D
var toast_text := ""
var toast_time := 0.0
var goal_time := 0.0
var coins_before := 0
var touch := false


func say(text: String, seconds := 2.5) -> void:
	toast_text = text
	toast_time = seconds


func _process(delta: float) -> void:
	toast_time -= delta
	goal_time -= delta
	queue_redraw()


func _text(at: Vector2, text: String, color := Color.WHITE) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color("181425"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


func _centered(y: float, text: String, color := Color.WHITE) -> void:
	_text(Vector2(size.x * 0.5 - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x * 0.5, y).floor(), text, color)


func _draw() -> void:
	if world == null or not is_instance_valid(world):
		return
	var p = world.player
	var right := size.x - 384.0
	# Soft plates behind the counters so they read over any sky.
	_plate(Rect2(3, 2, world.max_hearts * 16 + 5, 20))
	_plate(Rect2(right + 314, 2, 67, 30 if world.keys == 0 else 43))
	for i in world.max_hearts:
		var tex := Art.tex("heart" if i < world.hearts else "heart_empty")
		draw_texture_rect(tex, Rect2(6 + i * 16, 5, 14, 14), false)
	if p.powers.has("fire"):
		draw_rect(Rect2(6, 22, 66, 6), Color("181425"))
		draw_rect(Rect2(7, 23, floorf(64.0 * p.energy / p.max_energy), 4), Color("f77622"))
		draw_rect(Rect2(7, 23, floorf(64.0 * p.energy / p.max_energy), 1), Color("fee761"))

	draw_texture_rect_region(COIN, Rect2(right + 318, 3, 16, 16), Rect2(0, 0, 16, 16))
	_text(Vector2(right + 336, 15), str(world.coins + coins_before), Color("fee761"))
	draw_texture(Art.tex("shard"), Vector2(right + 322, 21))
	_text(Vector2(right + 336, 29), "%d/3" % (world.data.get("had_shards", 0) + world.shards_found.size()), Color("fee761"))
	if world.keys > 0:
		draw_texture(Art.tex("key"), Vector2(right + 321, 35))
		_text(Vector2(right + 336, 42), "x%d" % world.keys)

	# Power slots along the bottom, with their keys.
	var slots := [["sword", "J"], ["dash", "K"], ["wings", "SPC"], ["fire", "L"], ["slam", "S+J"]]
	var x := 5.0
	for s in slots:
		if touch or not p.powers.has(s[0]):
			continue
		var w: float = 14.0 + s[1].length() * 8.0
		draw_rect(Rect2(x, 201, w, 13), Color(0.09, 0.08, 0.15, 0.85))
		draw_rect(Rect2(x, 201, w, 1), Color("8b9bb4"))
		_icon(s[0], Vector2(x + 7, 208))
		_text(Vector2(x + 13, 211), s[1], Color("c0cbdc"))
		x += w + 3
	if not touch:
		var keys_hint := "H hint  R rewind"
		_text(Vector2(size.x - 5 - font.get_string_size(keys_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 211), keys_hint, Color(0.75, 0.8, 0.9, 0.85))

	for e in world.enemies:
		if e.boss() and not e.dead and absf(e.position.x - p.position.x) < 210.0:
			var name := "KING SLIME" if e.t == "king_slime" else "UMBRA, THE HOLLOW KING"
			_centered(30, name, Color("ff9bd8"))
			var bar := floorf(size.x * 0.5) - 100.0
			draw_rect(Rect2(bar, 33, 200, 7), Color("181425"))
			draw_rect(Rect2(bar + 1, 34, floorf(198.0 * e.hp / e.HP[e.t]), 5), Color("b55088") if e.shield else Color("e43b44"))

	if goal_time > 0.0:
		_centered(52, world.data.title, Color("fee761"))
		_centered(64, world.data.goal, Color("c0cbdc"))
	if toast_time > 0.0:
		_centered(192, toast_text, Color("fee761"))


func _plate(rect: Rect2) -> void:
	draw_rect(rect, Color(0.09, 0.07, 0.16, 0.55))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), Color("feae34", 0.7))
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 1), Vector2(rect.size.x, 1)), Color("181425", 0.8))


func _icon(power: String, c: Vector2) -> void:
	match power:
		"sword":
			draw_line(c + Vector2(-3, 3), c + Vector2(3, -3), Color("c0cbdc"), 2.0)
			draw_line(c + Vector2(-4, 1), c + Vector2(-1, 4), Color("feae34"), 1.0)
		"dash":
			for i in 3:
				draw_rect(Rect2(c + Vector2(-4 + i, -3 + i * 3), Vector2(7, 1)), Color("2ce8f5"))
		"wings":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -3), c + Vector2(5, -3), c + Vector2(0, 4)]), Color.WHITE)
		"fire":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(4, 2), c + Vector2(0, 4), c + Vector2(-4, 2)]), Color("f77622"))
			draw_rect(Rect2(c + Vector2(-1, 0), Vector2(2, 3)), Color("fee761"))
		"slam":
			draw_rect(Rect2(c + Vector2(-1, -5), Vector2(2, 6)), Color("fee761"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(4, 0), c + Vector2(0, 4)]), Color("fee761"))
