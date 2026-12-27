extends Node2D
## The main menu painting: sunrise over a mountain castle and its lake, the
## hero on a cliff with Dawnbrand raised, and the game's logo.

const Art := preload("res://Scripts/art.gd")
const KNIGHT := preload("res://Sprites/sprites/knight.png")

const LETTERS := {
	"D": ["11110.", "110011", "110011", "110011", "110011", "110011", "110011", "11110."],
	"A": [".1111.", "110011", "110011", "110011", "111111", "110011", "110011", "110011"],
	"W": ["110011", "110011", "110011", "110011", "111111", "111111", "111111", ".1..1."],
	"N": ["110011", "111011", "111011", "111111", "110111", "110111", "110011", "110011"],
	"B": ["11111.", "110011", "110011", "11111.", "110011", "110011", "110011", "11111."],
	"R": ["11111.", "110011", "110011", "110011", "11111.", "11011.", "110011", "110011"],
}
const HORIZON := 148.0

var clock := 0.0
## Story screens keep the painting but hide the logo.
var show_logo := true


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _glow(c: Vector2, r: float, color: Color) -> void:
	draw_texture_rect(Art.glow(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, color)


func _draw() -> void:
	var w := get_viewport_rect().size.x
	var mid := floorf(w * 0.5) - 14.0
	_sky(w, mid)
	_mountains(w, mid)
	_castle(mid + 14.0)
	_lake(w, mid)
	_cliff()
	_petals(w)
	if show_logo:
		_logo(floorf(w * 0.5))


func _sky(w: float, mid: float) -> void:
	var bands := ["1b1446", "2e1f63", "4b2a7a", "73357f", "a7447c", "d65f6e", "f08662", "fcb064", "fee08a"]
	var step := HORIZON / bands.size()
	for i in bands.size():
		var y := floorf(i * step)
		draw_rect(Rect2(0, y, w, ceilf(step) + 1), Color(bands[i]))
		if i > 0:
			for x in range(0, int(w), 4):
				draw_rect(Rect2(x, y - 2, 2, 2), Color(bands[i]))
				draw_rect(Rect2(x + 2, y - 4, 1, 1), Color(bands[i]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 70:
		var at := Vector2(rng.randi_range(0, int(w)), rng.randi_range(0, 64))
		var twinkle := 0.5 + 0.5 * sin(clock * 2.0 + i)
		draw_rect(Rect2(at, Vector2.ONE), Color(1, 1, 1, twinkle * (1.0 - at.y / 70.0)))
	# The returning sun, with slowly turning rays.
	var sun := Vector2(mid + 14.0, 112)
	for i in 14:
		var a := clock * 0.08 + i * TAU / 14.0
		draw_colored_polygon(PackedVector2Array([sun, sun + Vector2.from_angle(a - 0.07) * 240.0, sun + Vector2.from_angle(a + 0.07) * 240.0]), Color(1.0, 0.85, 0.5, 0.09))
	_glow(sun, 92.0, Color(1.0, 0.75, 0.35, 0.65))
	draw_circle(sun, 36, Color("fee761"))
	draw_circle(sun, 29, Color("fff4c0"))
	for i in 4:
		draw_rect(Rect2(sun.x - 38, sun.y + 6 + i * 8, 76, 1 + i), Color("fcb064"))
	for i in 6:
		var x := fposmod(rng.randf_range(0, w) + clock * (2.0 + i % 3), w + 80.0) - 70.0
		var y := rng.randi_range(58, 112)
		var cw := rng.randi_range(30, 62)
		var color := Color(1.0, 0.72, 0.68, 0.55)
		draw_rect(Rect2(floorf(x), y, cw, 3), color)
		draw_rect(Rect2(floorf(x) + 8, y - 3, cw - 20, 3), color)
		draw_rect(Rect2(floorf(x) + 5, y + 3, cw - 10, 1), Color(1.0, 0.9, 0.7, 0.8))
	# Birds heading for the light.
	for i in 5:
		var x := fposmod(clock * 11.0 + i * 13.0, w + 120.0) - 60.0
		var y := 70.0 + i % 3 * 6.0 + floorf(sin(clock + i) * 3.0)
		var flap := 1.0 if int(clock * 5.0 + i) % 2 == 0 else -1.0
		draw_line(Vector2(x - 3, y - flap), Vector2(x, y), Color("2e1f63"), 1.0)
		draw_line(Vector2(x, y), Vector2(x + 3, y - flap), Color("2e1f63"), 1.0)


func _mountains(w: float, mid: float) -> void:
	for layer in [[Color("8a4a8c"), 44.0, 0.019, 0.0], [Color("58306c"), 30.0, 0.033, 2.0]]:
		for x in range(0, int(w), 2):
			var h: float = absf(sin(x * layer[2] + layer[3])) * layer[1] + absf(sin(x * layer[2] * 3.1)) * layer[1] * 0.3
			# A valley in the middle leaves room for the sun.
			h *= clampf(absf(x - mid) / 110.0, 0.25, 1.0)
			var y := floorf((HORIZON - h) / 2.0) * 2.0
			draw_rect(Rect2(x, y, 2, HORIZON - y), layer[0])
			draw_rect(Rect2(x, y, 2, 1), Color("f0a0a0", 0.7))


func _castle(cx: float) -> void:
	var dark := Color("2a1a48")
	# Rock it stands on.
	for i in 9:
		var half := 26.0 + i * 5.0
		draw_rect(Rect2(cx - half, HORIZON - 18 + i * 2, half * 2, 2), dark)
	for tower in [[-24, 26, 9], [-11, 40, 10], [3, 54, 11], [18, 34, 10], [30, 22, 8]]:
		var x: float = cx + tower[0]
		var top: float = HORIZON - 18 - tower[1]
		var tw: float = tower[2]
		draw_rect(Rect2(x, top, tw, tower[1]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, top), Vector2(x + tw * 0.5, top - 13), Vector2(x + tw + 2, top)]), Color("3c2460"))
		draw_rect(Rect2(x + tw * 0.5, top - 19, 1, 7), dark)
		draw_rect(Rect2(x + tw * 0.5 + 1, top - 19 + floorf(sin(clock * 4.0 + x)), 5, 3), Color("e43b44"))
		for j in int(tower[1] / 11):
			if sin(clock * 1.3 + x + j * 2.0) > -0.7:
				draw_rect(Rect2(x + 3, top + 5 + j * 10, 2, 3), Color("fee761"))


func _lake(w: float, mid: float) -> void:
	for i in 7:
		var y := HORIZON + i * 10.0
		draw_rect(Rect2(0, y, w, 10), Color("6a3c7c").lerp(Color("171040"), i / 6.0))
	draw_rect(Rect2(0, HORIZON, w, 1), Color("fee08a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# Sunlight broken on the water.
	for i in 46:
		var y := HORIZON + 2.0 + (i % 22) * 3.0
		var spread := 8.0 + (y - HORIZON) * 0.9
		var x := mid + 14.0 + sin(clock * 1.7 + i * 2.4) * spread
		var length := rng.randf_range(3, 12)
		draw_rect(Rect2(floorf(x - length * 0.5), y, length, 1), Color(1.0, 0.86, 0.5, 0.75 - (y - HORIZON) / 110.0))
	for i in 40:
		var y := rng.randi_range(int(HORIZON) + 3, 214)
		var x := fposmod(rng.randf_range(0, w) + clock * rng.randf_range(2, 7), w)
		draw_rect(Rect2(floorf(x), y, rng.randi_range(4, 10), 1), Color(1.0, 0.7, 0.8, 0.22))


func _cliff() -> void:
	# A grassy ledge built from the game's own tiles.
	for i in 7:
		Art.tile(self, Vector2(i * 16 - 4, 174), Vector2i(0, 0))
		for d in range(1, 3):
			if i < 7 - d:
				Art.tile(self, Vector2(i * 16 - 4, 174 + d * 16), Vector2i(0, 1), Color(1, 1, 1).darkened(0.2 * d))
	for i in 3:
		Art.tile(self, Vector2(2, 158 - i * 16), Vector2i(0, 5 - i))
	Art.tile(self, Vector2(22, 158), Vector2i(1, 6))
	Art.tile(self, Vector2(88, 158), Vector2i(7, 6))
	var hero := Vector2(36, 126)
	var pulse := 0.5 + 0.5 * sin(clock * 2.0)
	var tip := hero + Vector2(59, -4)
	_glow(tip + Vector2(-6, 14), 34.0 + pulse * 6.0, Color(1.0, 0.85, 0.35, 0.55))
	draw_texture_rect_region(KNIGHT, Rect2(hero, Vector2(64, 64)), Rect2(int(clock * 5.0) % 4 * 32, 0, 32, 32))
	draw_set_transform(hero + Vector2(47, 33), -PI * 0.5 + 0.3, Vector2(2.2, 2.2))
	draw_texture(Art.sword(1), Vector2(-3, -3.5))
	draw_set_transform(Vector2.ZERO)
	var r := 2.0 + pulse * 7.0
	draw_rect(Rect2(tip.x - r, tip.y, r * 2 + 1, 1), Color.WHITE)
	draw_rect(Rect2(tip.x, tip.y - r, 1, r * 2 + 1), Color.WHITE)
	for i in 16:
		var y := fposmod(clock * (12.0 + i) + i * 19.0, 70.0)
		var x := tip.x - 6.0 + sin(clock * 2.0 + i) * (4.0 + i)
		draw_rect(Rect2(floorf(x), floorf(160.0 - y), 1, 1), Color(1.0, 0.92, 0.45, 1.0 - y / 70.0))


func _petals(w: float) -> void:
	for i in 34:
		var x := fposmod(i * 47.0 - clock * (9.0 + i % 5 * 3.0), w + 20.0) - 10.0
		var y := fposmod(i * 29.0 + clock * (7.0 + i % 4 * 2.0) + sin(clock * 2.0 + i) * 6.0, 230.0) - 8.0
		var color := Color("ff9bd8") if i % 3 else Color("fee761")
		draw_rect(Rect2(floorf(x), floorf(y), 2, 1 + i % 2), Color(color, 0.8))


func _logo(cx: float) -> void:
	var word := "DAWNBRAND"
	var scale := 4.0
	var left := cx - floorf(word.length() * 7 * scale / 2.0) + 2.0
	var top := 13.0 + floorf(sin(clock * 1.6) * 2.0)
	_glow(Vector2(cx, top + 18), 90.0, Color(1.0, 0.6, 0.3, 0.28))
	# The blade that underlines the name.
	var blade_y := top + 39.0
	var from := left - 12.0
	var to := left + word.length() * 7 * scale + 6.0
	draw_rect(Rect2(from + 22, blade_y - 1, to - from - 30, 5), Color("181425"))
	draw_rect(Rect2(from + 22, blade_y, to - from - 30, 1), Color.WHITE)
	draw_rect(Rect2(from + 22, blade_y + 1, to - from - 30, 2), Color("c0cbdc"))
	draw_colored_polygon(PackedVector2Array([Vector2(to - 9, blade_y - 1), Vector2(to + 4, blade_y + 1.5), Vector2(to - 9, blade_y + 4)]), Color("c0cbdc"))
	draw_rect(Rect2(from + 18, blade_y - 5, 5, 13), Color("181425"))
	draw_rect(Rect2(from + 19, blade_y - 4, 3, 11), Color("feae34"))
	draw_rect(Rect2(from + 4, blade_y - 1, 15, 5), Color("181425"))
	draw_rect(Rect2(from + 5, blade_y, 13, 3), Color("b86f50"))
	draw_rect(Rect2(from, blade_y - 2, 6, 7), Color("181425"))
	draw_rect(Rect2(from + 1, blade_y - 1, 4, 5), Color("fee761"))

	var shine := fposmod(clock * 90.0, 520.0) - 60.0
	var gold := [Color("fffbe0"), Color("fff08a"), Color("fee761"), Color("fec742"), Color("feae34"), Color("f7902a"), Color("f77622"), Color("d4542a")]
	for pass_no in 3:
		for n in word.length():
			var glyph: Array = LETTERS[word[n]]
			for y in 8:
				for x in 6:
					if glyph[y][x] != "1":
						continue
					var at := Vector2(left + (n * 7 + x) * scale, top + y * scale)
					if pass_no == 0:
						draw_rect(Rect2(at + Vector2(-2, -2), Vector2(scale + 4, scale + 7)), Color("181425"))
					elif pass_no == 1:
						draw_rect(Rect2(at + Vector2(0, 3), Vector2(scale, scale)), Color("8a2c30"))
					else:
						var color: Color = gold[y]
						if absf((at.x - left) - shine + y * 3.0) < 6.0:
							color = Color.WHITE
						draw_rect(Rect2(at, Vector2(scale, scale)), color)
