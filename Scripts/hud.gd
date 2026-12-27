extends Control
## In-game heads-up display, drawn pixel by pixel.

const Art := preload("res://Scripts/art.gd")
const Portraits := preload("res://Scripts/portraits.gd")
const COIN := preload("res://Sprites/sprites/coin.png")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")

var world: Node2D
var toast_text := ""
var toast_time := 0.0
var goal_time := 0.0
var coins_before := 0
var touch := false
var clock := 0.0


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
	clock = Time.get_ticks_msec() * 0.001
	var right := size.x - 384.0
	_status(p)
	_purse(right)

	# Power badges along the bottom, with their keys.
	var slots := [["sword", "J"], ["dash", "K"], ["wings", "SPC"], ["fire", "L"], ["slam", "S+J"]]
	var x := 5.0
	for s in slots:
		if touch or not p.powers.has(s[0]):
			continue
		var w: float = 18.0 + font.get_string_size(s[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_box(Rect2(x, 199, w, 15))
		_diamond(Vector2(x + 8, 206.5), 7.0, Color("3a2a5c"))
		_icon(s[0], Vector2(x + 8, 206))
		_text(Vector2(x + 15, 210), s[1], Color("fff4c0"))
		x += w + 3
	if not touch:
		var keys_hint := "H hint  R rewind"
		var width := font.get_string_size(keys_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_box(Rect2(size.x - width - 11, 199, width + 8, 15))
		_text(Vector2(size.x - 7 - width, 210), keys_hint, Color("c0cbdc"))

	for e in world.enemies:
		if e.boss() and not e.dead and absf(e.position.x - p.position.x) < 210.0:
			_boss_bar(e)

	if goal_time > 0.0:
		_banner(world.data.title, world.data.goal, clampf(minf(goal_time, (4.0 - goal_time) * 1.5), 0.0, 1.0))
	if toast_time > 0.0 and toast_text != "":
		var w := font.get_string_size(toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 26.0
		var at := Vector2(floorf((size.x - w) * 0.5), 180)
		_box(Rect2(at, Vector2(w, 16)))
		_diamond(at + Vector2(0, 8), 4.0, Color("e43b44"))
		_diamond(at + Vector2(w, 8), 4.0, Color("e43b44"))
		_centered(at.y + 11, toast_text, Color("fee761"))


## A dark glass plate with a gold rim.
func _box(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position + Vector2(1, 2), rect.size), Color(0, 0, 0, 0.35))
	draw_rect(rect, Color("181425"))
	draw_rect(rect.grow(-1), Color("b8743c"))
	draw_rect(rect.grow(-2), Color("231c42"))
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, floorf(rect.size.y * 0.35))), Color("322658"))
	draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 1)), Color("fee761"))


func _diamond(c: Vector2, r: float, color: Color) -> void:
	for layer in [[r + 1.0, Color("181425")], [r, Color("feae34")], [r - 1.5, color]]:
		var d: float = layer[0]
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), layer[1])


func _bar(at: Vector2, width: float, amount: float, color: Color) -> void:
	draw_rect(Rect2(at, Vector2(width, 7)), Color("181425"))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(width - 2, 5)), Color("2a2440"))
	var fill := floorf((width - 2) * clampf(amount, 0.0, 1.0))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(fill, 5)), color.darkened(0.25))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(fill, 3)), color)
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(fill, 1)), color.lightened(0.6))
	for i in range(1, 4):
		draw_rect(Rect2(at + Vector2(floorf(width * i / 4.0), 1), Vector2(1, 5)), Color(0, 0, 0, 0.35))


## Sadib's medallion with hearts, Sunfire and the ultimate meter.
func _status(p) -> void:
	var fire: bool = p.powers.has("fire")
	var ult: bool = p.ultimate != ""
	var width: float = maxf(world.max_hearts * 15 + 8, 84)
	var height := 21.0 + (9.0 if fire else 0.0) + (9.0 if ult else 0.0)
	_box(Rect2(24, 3, width, maxf(height, 22.0)))
	for i in world.max_hearts:
		var beat := 1.0 if world.hearts == 1 and i == 0 and fmod(clock, 0.8) < 0.15 else 0.0
		var tex := Art.tex("heart" if i < world.hearts else "heart_empty")
		draw_texture_rect(tex, Rect2(31 + i * 15 - beat, 7 - beat, 13 + beat * 2, 13 + beat * 2), false)
	var y := 22.0
	if fire:
		_bar(Vector2(32, y), 70, p.energy / p.max_energy, Color("f77622"))
		y += 9.0
	if ult:
		var full: bool = p.charge >= 100.0
		var tone := Color("ff6fd0") if not full else Color("fff6b0").lerp(Color("ff6fd0"), 0.5 + 0.5 * sin(clock * 10.0))
		_bar(Vector2(32, y), 70, p.charge / 100.0, tone)
		if full:
			_text(Vector2(width + 28, y + 7), "ULTIMATE!" if touch else "Q ULTIMATE!", tone)

	var c := Vector2(17, 17)
	draw_circle(c, 15.0, Color("181425"))
	draw_circle(c, 14.0, Color("fee761"))
	draw_circle(c, 12.5, Color("b8743c"))
	draw_circle(c, 11.5, Color("124e89"))
	var face := Portraits.face("SADIB")
	if face:
		draw_texture(face, c - Vector2(10, 10))
	draw_arc(c, 13.5, clock, clock + 1.2, 10, Color.WHITE, 1.0)


## Coins, the three sun shards and any keys.
func _purse(right: float) -> void:
	var keys: bool = world.keys > 0
	_box(Rect2(right + 317, 3, 64, 46 if keys else 33))
	draw_texture_rect_region(COIN, Rect2(right + 321, 5, 14, 14), Rect2(int(clock * 10.0) % 12 * 16, 0, 16, 16))
	_text(Vector2(right + 339, 16), str(world.coins + coins_before), Color("fee761"))
	var have: int = world.data.get("had_shards", 0) + world.shards_found.size()
	for i in 3:
		var c := Vector2(right + 330 + i * 19, 27)
		_diamond(c, 5.0, Color("fee761") if i < have else Color("2a2440"))
		if i < have:
			draw_texture_rect(Art.glow(), Rect2(c - Vector2(10, 10), Vector2(20, 20)), false, Color(1.0, 0.85, 0.3, 0.35 + 0.15 * sin(clock * 4.0 + i)))
			draw_rect(Rect2(c + Vector2(-2, -2), Vector2(2, 2)), Color.WHITE)
	if keys:
		draw_texture(Art.tex("key"), Vector2(right + 322, 34))
		_text(Vector2(right + 339, 44), "x%d" % world.keys)


func _boss_bar(e) -> void:
	var who := "KING SLIME" if e.t == "king_slime" else "UMBRA, THE HOLLOW KING"
	var left := floorf(size.x * 0.5) - 100.0
	_box(Rect2(left - 6, 24, 212, 25))
	_centered(34, who, Color("ff9bd8"))
	_bar(Vector2(left, 38), 200, float(e.hp) / e.HP[e.t], Color("b55088") if e.shield else Color("e43b44"))
	_diamond(Vector2(left - 6, 36), 6.0, Color("e43b44"))
	_diamond(Vector2(left + 206, 36), 6.0, Color("e43b44"))


## The realm's name on a ribbon that slides in and out.
func _banner(title: String, goal: String, shown: float) -> void:
	var wide := maxf(font.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 130.0) + 28.0
	var mid := floorf(size.x * 0.5)
	var y := floorf(lerpf(-48.0, 54.0, ease(shown, 0.4)))
	for side in [-1.0, 1.0]:
		var end: float = mid + side * 92.0
		draw_colored_polygon(PackedVector2Array([Vector2(end - side * 10, y + 3), Vector2(end + side * 24, y + 3), Vector2(end + side * 15, y + 11), Vector2(end + side * 24, y + 19), Vector2(end - side * 10, y + 19)]), Color("8a2c30"))
	_box(Rect2(mid - wide * 0.5, y + 14, wide, 19))
	draw_rect(Rect2(mid - 90, y - 1, 180, 19), Color("181425"))
	draw_rect(Rect2(mid - 89, y, 178, 17), Color("c2392e"))
	draw_rect(Rect2(mid - 89, y + 1, 178, 1), Color("fee761"))
	draw_rect(Rect2(mid - 89, y + 15, 178, 1), Color("fee761"))
	_centered(y + 12, title, Color("fff6b0"))
	_centered(y + 27, goal, Color("c0cbdc"))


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
