@tool
extends Node2D
## Collectibles, puzzle pieces and scenery you can use. Origin is bottom-centre.

const Art := preload("res://Scripts/art.gd")
const COIN := preload("res://Sprites/sprites/coin.png")
const FRUIT := preload("res://Sprites/sprites/fruit.png")
const KNIGHT := preload("res://Sprites/sprites/knight.png")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")

const GEM := {"r": Color("e43b44"), "y": Color("feae34"), "e": Color("63c74d"), "b": Color("0099db"), "p": Color("b55088")}

var t := ""
var data := {}
var group := ""
var idx := 0
var on := false        # pulled, lit, pressed, opened or taken
var value := 0         # dial face
var clock := 0.0
var flash := 0.0
var timer := 0.0
var woke := false     # a checkpoint that has played its awakening


func _ready() -> void:
	clock = fmod(position.x * 0.031, 3.0)


func _process(delta: float) -> void:
	clock += delta
	flash = maxf(0.0, flash - delta)
	queue_redraw()


## Area used for sword hits and touching.
func rect() -> Rect2:
	return Rect2(position + Vector2(-8, -16), Vector2(16, 16))


func _glow(at: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(Art.glow(), Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2), false, color)


func _img(art: String, at: Vector2) -> void:
	var tex := Art.tex(art)
	draw_texture(tex, (at - tex.get_size() * 0.5).floor())


func _hint(text: String, y := -26.0) -> void:
	var at := Vector2(-text.length() * 4, y + floorf(sin(clock * 4.0)))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("fee761"))


func _draw() -> void:
	var bob := floorf(sin(clock * 3.0) * 2.0)
	match t:
		"coin":
			draw_texture_rect_region(COIN, Rect2(-8, -16, 16, 16), Rect2(int(clock * 10.0) % 12 * 16, 0, 16, 16))
		"fruit":
			_glow(Vector2(0, -8 + bob), 12, Color(1, 0.4, 0.3, 0.35))
			draw_texture_rect_region(FRUIT, Rect2(-8, -16 + bob, 16, 16), Rect2(0, 48, 16, 16))
		"shard":
			_glow(Vector2(0, -8 + bob), 15 + sin(clock * 5.0) * 2.0, Color(1, 0.85, 0.2, 0.6))
			_img("shard", Vector2(0, -8 + bob))
		"key":
			_glow(Vector2(0, -8 + bob), 12, Color(1, 0.8, 0.3, 0.5))
			_img("key", Vector2(0, -8 + bob))
		"chest":
			draw_rect(Rect2(-8, -11, 16, 11), Color("181425"))
			draw_rect(Rect2(-7, -10, 14, 9), Color("733e39") if on else Color("b86f50"))
			draw_rect(Rect2(-7, -7, 14, 1), Color("181425"))
			draw_rect(Rect2(-6, -10, 2, 9), Color("feae34"))
			draw_rect(Rect2(4, -10, 2, 9), Color("feae34"))
			if not on:
				draw_rect(Rect2(-1, -8, 3, 3), Color("fee761"))
				if fmod(clock, 2.0) < 0.15:
					draw_rect(Rect2(3, -13, 1, 3), Color.WHITE)
					draw_rect(Rect2(2, -12, 3, 1), Color.WHITE)
		"sign":
			Art.tile(self, Vector2(-8, -16), Vector2i(8, 3))
			if flash > 0.0:
				_hint("E")
		"npc":
			var f := int(clock * 4.0) % 4
			draw_texture_rect_region(KNIGHT, Rect2(-16, -28, 32, 32), Rect2(f * 32, 0, 32, 32), Color(0.65, 0.9, 0.65))
			_hint("E" if flash > 0.0 else "!")
		"shrine":
			Art.tile(self, Vector2(-8, -16), Vector2i(8, 1))
			if not on:
				_glow(Vector2(0, -28), 24 + sin(clock * 3.0) * 3.0, Color(0.6, 0.9, 1.0, 0.55))
				if data.power == "sword":
					draw_set_transform(Vector2(0, -26 + bob), PI * 0.5, Vector2(1.3, 1.3))
					draw_texture(Art.sword(1), Vector2(-10, -3.5))
					draw_set_transform(Vector2.ZERO)
				else:
					_img("shard", Vector2(0, -26 + bob))
					draw_arc(Vector2(0, -26 + bob), 8, clock * 3.0, clock * 3.0 + 4.0, 10, Color("2ce8f5"), 1.0)
		"checkpoint":
			_checkpoint()
		"letter":
			# A sealed envelope floating in its own light.
			var lift := -18.0 + floorf(sin(clock * 2.5) * 3.0)
			for beam in [[13.0, 0.10], [7.0, 0.16]]:
				draw_rect(Rect2(-beam[0], -96, beam[0] * 2.0, 96), Color(1.0, 0.6, 0.75, beam[1]))
			_glow(Vector2(0, lift), 30, Color(1.0, 0.55, 0.7, 0.6))
			draw_rect(Rect2(-12, lift - 8, 24, 17), Color("181425"))
			draw_rect(Rect2(-11, lift - 7, 22, 15), Color("f4dfc0"))
			draw_polyline(PackedVector2Array([Vector2(-11, lift - 7), Vector2(0, lift + 2), Vector2(11, lift - 7)]), Color("8a5a40"), 1.0)
			draw_circle(Vector2(0, lift + 2), 4.0, Color("c2283c"))
			draw_rect(Rect2(-1, lift + 1, 2, 2), Color("ff9bd8"))
			for i in 4:
				var at := Vector2(cos(clock * 2.0 + i * PI * 0.5) * 18.0, lift + sin(clock * 2.0 + i * PI * 0.5) * 11.0).floor()
				draw_rect(Rect2(at, Vector2(2, 2)), Color("ffd0dc"))
		"exit":
			_glow(Vector2(0, -16), 26 + sin(clock * 2.0) * 3.0, Color(1.0, 0.85, 0.4, 0.55))
			draw_rect(Rect2(-11, -30, 22, 30), Color("181425"))
			draw_rect(Rect2(-9, -28, 18, 28), Color("feae34"))
			draw_rect(Rect2(-7, -26, 14, 26), Color("fee761"))
			for i in 6:
				var y := -fmod(clock * 14.0 + i * 5.0, 26.0)
				draw_rect(Rect2(-6 + (i * 5) % 12, y, 1, 2), Color.WHITE)
		"plate":
			var h := 2 if on else 4
			draw_rect(Rect2(-9, -h, 18, h), Color("181425"))
			draw_rect(Rect2(-8, -h, 16, h - 1), Color("63c74d") if on else Color("e43b44"))
			if not on:
				_hint("v", -10)
		"lever":
			draw_rect(Rect2(-6, -4, 12, 4), Color("181425"))
			draw_rect(Rect2(-5, -3, 10, 3), Color("8b9bb4"))
			var tip := Vector2(5 if on else -5, -12)
			draw_line(Vector2(0, -3), tip, Color("181425"), 3.0)
			draw_line(Vector2(0, -3), tip, Color("c0cbdc"), 1.0)
			draw_circle(tip, 3.0, Color("181425"))
			draw_circle(tip, 2.0, Color("63c74d") if on else Color("e43b44"))
			draw_rect(Rect2(-2, -20, 4, 4), Color("63c74d") if on else Color("3a4466"))
		"crystal":
			var color: Color = GEM[data.get("color", "b")]
			if flash > 0.0:
				_glow(Vector2(0, -12), 20, Color(color, 0.9))
			var pts := PackedVector2Array([Vector2(0, -22), Vector2(6, -13), Vector2(3, -4), Vector2(-3, -4), Vector2(-6, -13)])
			draw_colored_polygon(pts, color.lightened(0.6) if flash > 0.0 else color.darkened(0.15))
			draw_line(Vector2(-1, -20), Vector2(-4, -13), color.lightened(0.6), 1.0)
			pts.append(pts[0])
			draw_polyline(pts, Color("181425"), 1.0)
			Art.tile(self, Vector2(-8, -5), Vector2i(8, 2), Color(0.8, 0.8, 0.9))
			draw_string(font, Vector2(-4, 10), str(idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.8))
		"rune":
			Art.tile(self, Vector2(-8, -16), Vector2i(8, 1), Color.WHITE if on else Color(0.55, 0.55, 0.65))
			var color := Color("2ce8f5") if on else Color("3a4466")
			if on:
				_glow(Vector2(0, -8), 14, Color(0.2, 0.9, 1.0, 0.5))
			draw_rect(Rect2(-1, -13, 2, 10), color)
			draw_rect(Rect2(-4, -11, 8, 2), color)
			draw_rect(Rect2(-3, -6, 6, 2), color)
			draw_string(font, Vector2(-4, 10), str(idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.8))
		"dial":
			Art.tile(self, Vector2(-8, -16), Vector2i(3, 0), Color(1.1, 1.0, 0.9))
			draw_rect(Rect2(-6, -14, 12, 12), Color("181425"))
			_symbol(Vector2(0, -8), value)
			var face: String = ["SUN", "MOON", "STAR", "LEAF"][value]
			draw_string(font, Vector2(-face.length() * 4, 10), face, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
		"torch":
			draw_rect(Rect2(-2, -12, 4, 12), Color("733e39"))
			draw_rect(Rect2(-5, -15, 10, 4), Color("181425"))
			draw_rect(Rect2(-4, -14, 8, 2), Color("8b9bb4"))
			if on:
				_glow(Vector2(0, -19), 22, Color(1.0, 0.55, 0.1, 0.6))
				for i in 3:
					var h := floorf(6.0 + sin(clock * 14.0 + i * 2.0) * 2.5)
					draw_rect(Rect2(-4 + i * 3, -15 - h, 2, h), Color("f77622"))
				draw_rect(Rect2(-2, -19, 4, 4), Color("fee761"))
				if timer > 0.0:
					draw_rect(Rect2(-6, -28, ceilf(timer), 2), Color("fee761"))
		"bell":
			draw_rect(Rect2(-9, -26, 2, 26), Color("733e39"))
			draw_rect(Rect2(7, -26, 2, 26), Color("733e39"))
			draw_rect(Rect2(-9, -28, 18, 3), Color("b86f50"))
			var swing := floorf(sin(clock * 20.0) * 2.0) if flash > 0.0 else 0.0
			draw_colored_polygon(PackedVector2Array([Vector2(-3 + swing, -24), Vector2(3 + swing, -24), Vector2(6 + swing, -13), Vector2(-6 + swing, -13)]), Color("feae34"))
			draw_rect(Rect2(-1 + swing, -13, 2, 3), Color("181425"))
			_hint("E", -34)
		"pad":
			var color := Color("fee761") if on else Color("5a6988")
			draw_rect(Rect2(-10, -5, 20, 5), Color("181425"))
			draw_rect(Rect2(-9, -4, 18, 3), color)
			_img("shard", Vector2(0, -14 + bob) if on else Vector2(0, -12))
			if on or flash > 0.0:
				_glow(Vector2(0, -10), 18, Color(1.0, 0.9, 0.3, 0.6))
			draw_string(font, Vector2(-4, 10), str(idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.8))
		"orb":
			var color := Color("e43b44") if on else Color("0099db")
			_glow(Vector2(0, -8), 16 if flash <= 0.0 else 26, Color(color, 0.6))
			draw_circle(Vector2(0, -8), 7.0, Color("181425"))
			draw_circle(Vector2(0, -8), 6.0, color)
			draw_rect(Rect2(-3, -12, 2, 2), Color.WHITE)
			draw_arc(Vector2(0, -8), 9.0, clock * 2.0, clock * 2.0 + 4.5, 12, color.lightened(0.4), 1.0)


func _symbol(c: Vector2, which: int) -> void:
	match which:
		0:
			draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color("fee761"))
			for d in [Vector2(0, -5), Vector2(0, 4), Vector2(-5, 0), Vector2(4, 0), Vector2(-4, -4), Vector2(3, -4), Vector2(-4, 3), Vector2(3, 3)]:
				draw_rect(Rect2(c + d, Vector2(1, 1)), Color("fee761"))
		1:
			draw_circle(c, 4.0, Color("c0cbdc"))
			draw_circle(c + Vector2(2, -1), 3.0, Color("181425"))
		2:
			draw_rect(Rect2(c - Vector2(1, 5), Vector2(2, 10)), Color.WHITE)
			draw_rect(Rect2(c - Vector2(5, 1), Vector2(10, 2)), Color.WHITE)
			draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)
		3:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(4, -1), c + Vector2(0, 4), c + Vector2(-4, -1)]), Color("63c74d"))
			draw_line(c + Vector2(0, -3), c + Vector2(0, 5), Color("265c42"), 1.0)


## A sun shrine: dull stone until you touch it, then banner, crystal and light.
func _checkpoint() -> void:
	if on and not woke:
		woke = true
		timer = clock
	var age := clock - timer if woke else -1.0
	var lift := clampf(age * 2.5, 0.0, 1.0) if woke else 0.0
	var dark := Color("181425")
	var gold := Color("feae34") if woke else Color("5a6988")
	var light := Color("fee761") if woke else Color("8b9bb4")

	if woke:
		# A column of light and a soft halo.
		var beat := 0.8 + 0.2 * sin(clock * 3.0)
		for layer in [[11.0, 0.10], [7.0, 0.14], [3.0, 0.22]]:
			draw_rect(Rect2(-layer[0], -96, layer[0] * 2.0, 90), Color(1.0, 0.85, 0.4, layer[1] * beat * lift))
		_glow(Vector2(0, -38), 30, Color(1.0, 0.8, 0.3, 0.45 * beat))

	# Stepped stone base.
	for step in [[-13, -5, 26, 5], [-9, -9, 18, 4]]:
		draw_rect(Rect2(step[0] - 1, step[1] - 1, step[2] + 2, step[3] + 1), dark)
		draw_rect(Rect2(step[0], step[1], step[2], step[3]), Color("8b9bb4"))
		draw_rect(Rect2(step[0], step[1], step[2], 1), Color("c0cbdc"))
		draw_rect(Rect2(step[0], step[1] + step[3] - 1, step[2], 1), Color("5a6988"))
	draw_rect(Rect2(-2, -8, 4, 3), Color("2ce8f5") if woke else dark)

	# Pole and crossbar.
	draw_rect(Rect2(-2, -34, 4, 25), dark)
	draw_rect(Rect2(-1, -34, 2, 25), gold)
	draw_rect(Rect2(-10, -32, 20, 4), dark)
	draw_rect(Rect2(-9, -31, 18, 2), light)

	# The banner unrolls when the shrine wakes.
	var length := 9.0 + 11.0 * lift
	var cloth := Color("c2392e") if woke else Color("3a4466")
	for x in range(-8, 8):
		var sway := roundf(sin(clock * 4.0 + x * 0.5) * (1.2 if woke else 0.4))
		var tail := length - (3.0 - absf(x + 0.5) * 0.5 if absf(x + 0.5) < 6.0 else 0.0) + sway
		draw_rect(Rect2(x, -29, 1, tail + 1.0), dark)
		draw_rect(Rect2(x, -29, 1, tail), cloth.darkened(0.25) if x < -5 or x > 4 else cloth)
		draw_rect(Rect2(x, -29 + tail - 2.0, 1, 1), gold)
	var sun := Vector2(0, -29 + length * 0.42)
	draw_circle(sun, 3.0, light)
	if woke:
		for i in 8:
			var at := sun + Vector2.from_angle(i * TAU / 8.0 + clock) * 5.0
			draw_rect(Rect2(at.floor(), Vector2(1, 1)), light)

	# The crystal rests on the pole, then floats free.
	var c := Vector2(0, -39 - lift * 7.0 + (floorf(sin(clock * 3.0) * 2.0) if woke else 0.0))
	for layer in [[6.0, dark], [5.0, Color("2ce8f5") if woke else Color("5a6988")], [2.0, Color.WHITE if woke else Color("8b9bb4")]]:
		var d: float = layer[0]
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d - 2), c + Vector2(d, 0), c + Vector2(0, d + 2), c + Vector2(-d, 0)]), layer[1])

	if not woke:
		return
	for i in 3:
		var p := c + Vector2(cos(clock * 2.0 + i * TAU / 3.0) * 11.0, sin(clock * 2.0 + i * TAU / 3.0) * 4.0)
		draw_rect(Rect2(p.floor(), Vector2(2, 2)), Color("fee761"))
	for i in 5:
		var rise := fposmod(clock * 16.0 + i * 13.0, 52.0)
		draw_rect(Rect2(floorf(sin(i * 2.4 + clock) * 11.0), -8 - rise, 1, 2), Color(1.0, 0.95, 0.6, 1.0 - rise / 52.0))
	# Waking: two rings of light and the words.
	if age < 0.8:
		draw_arc(c, age * 60.0, 0, TAU, 32, Color(1.0, 0.95, 0.6, 1.0 - age / 0.8), 3.0)
		draw_arc(c, age * 38.0, 0, TAU, 32, Color(0.6, 1.0, 1.0, 1.0 - age / 0.8), 1.0)
	if age < 2.0:
		var at := Vector2(-20, -60 - minf(age, 0.5) * 12.0).floor()
		var fade := clampf((2.0 - age) * 2.0, 0.0, 1.0)
		draw_string_outline(font, at, "SAVED", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color(dark, fade))
		draw_string(font, at, "SAVED", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.9, 0.4, fade))
