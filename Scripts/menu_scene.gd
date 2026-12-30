@tool
extends Node2D
## The main menu painting: sunrise over a mountain castle and its lake, the
## hero on a cliff with Dawnbrand raised, and the game's logo.

const Art := preload("res://Scripts/art.gd")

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
	var w := 384.0 if Engine.is_editor_hint() else get_viewport_rect().size.x
	var mid := floorf(w * 0.5) - 14.0
	_sky(w, mid)
	_mountains(w, mid)
	_castle(mid - 4.0)
	_lake(w, mid)
	_motes()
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
	var sun := Vector2(mid - 4.0, 112)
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


# The palace, lit by the sunrise behind it: dark stone with a golden edge on the
# side facing the sun, rose roofs and warm windows.
const STONE := Color("3b2463")
const STONE_DARK := Color("271747")
const STONE_LIGHT := Color("5a3a86")
const RIM := Color("ffb46b")
const ROOF := Color("a8356f")
const ROOF_DARK := Color("6e2259")
const ROOF_LIGHT := Color("e0607e")
const GOLD := Color("fee761")


func _castle(cx: float) -> void:
	cx = floorf(cx)
	var ground := HORIZON - 26.0
	_cliff(cx, ground)
	# Far towers first, a shade paler, so the palace has depth.
	_spire(cx - 28, ground - 8, 7, 21, 13, true)
	_spire(cx + 28, ground - 8, 7, 21, 13, true)
	# The keep, its gable and the great tower.
	_block(cx - 18, ground - 21, 36, 21)
	_spire(cx, ground - 18, 11, 19, 19, false)
	_roof(cx, ground - 20, 20, 10)
	# Curtain walls out to the corner towers.
	_wall(cx - 34, ground - 11, 18)
	_wall(cx + 16, ground - 11, 18)
	_spire(cx - 37, ground, 9, 17, 11, false)
	_spire(cx + 37, ground, 9, 17, 11, false)
	_spire(cx - 19, ground, 9, 27, 14, false)
	_spire(cx + 19, ground, 9, 27, 14, false)
	# Rose window, gate and balcony.
	var rose := Vector2(cx, ground - 17)
	_glow(rose, 9.0, Color(1.0, 0.8, 0.4, 0.5))
	draw_circle(rose, 4.5, STONE_DARK)
	draw_circle(rose, 3.5, GOLD)
	draw_rect(Rect2(rose.x - 0.5, rose.y - 3.5, 1, 7), ROOF)
	draw_rect(Rect2(rose.x - 3.5, rose.y - 0.5, 7, 1), ROOF)
	_glow(Vector2(cx, ground - 4), 14.0, Color(1.0, 0.7, 0.3, 0.55))
	draw_rect(Rect2(cx - 6, ground - 10, 12, 10), STONE_DARK)
	draw_rect(Rect2(cx - 4, ground - 12, 8, 2), STONE_DARK)
	draw_rect(Rect2(cx - 4, ground - 9, 8, 9), Color("feae34"))
	draw_rect(Rect2(cx - 2, ground - 11, 4, 2), Color("feae34"))
	draw_rect(Rect2(cx - 2, ground - 7, 4, 7), Color("fff4c0"))
	for side in [-12.0, 10.0]:
		_window(cx + side, ground - 12, 2, 5, side)
		_window(cx + side, ground - 19, 2, 3, side + 3.0)
	_bridge(cx, ground)
	_birds(cx)


func _cliff(cx: float, ground: float) -> void:
	var rock := PackedVector2Array([Vector2(cx - 49, ground), Vector2(cx + 49, ground), Vector2(cx + 54, ground + 8),
		Vector2(cx + 66, ground + 13), Vector2(cx + 74, HORIZON), Vector2(cx - 74, HORIZON), Vector2(cx - 64, ground + 15), Vector2(cx - 55, ground + 9)])
	draw_colored_polygon(rock, STONE_DARK)
	# Ledges catching the light, and cracks between them.
	for ledge in [[-44, 5, 15], [-26, 12, 20], [12, 7, 24], [36, 17, 18], [-58, 19, 14], [2, 20, 12], [-8, 3, 9]]:
		draw_rect(Rect2(cx + ledge[0], ground + ledge[1], ledge[2], 1), STONE_LIGHT)
		draw_rect(Rect2(cx + ledge[0] + 3, ground + ledge[1] + 1, 1, 4), Color("1c1038"))
	draw_rect(Rect2(cx - 49, ground, 98, 1), RIM)
	# A waterfall spilling into the lake.
	var x := cx + 30.0
	draw_rect(Rect2(x, ground + 2, 5, HORIZON - ground - 2), Color(0.72, 0.86, 1.0, 0.75))
	for i in 6:
		var y := ground + 2.0 + fposmod(clock * 22.0 + i * 4.3, HORIZON - ground - 4.0)
		draw_rect(Rect2(x + (i * 2) % 5, floorf(y), 1, 3), Color.WHITE)
	for i in 5:
		draw_rect(Rect2(x - 4 + i * 3, HORIZON - 1 - absf(floorf(sin(clock * 5.0 + i * 1.7) * 2.0)), 2, 2), Color(1, 1, 1, 0.8))
	# Pine trees clinging to the rock.
	for tree in [[-55, 9, 9], [-47, 6, 12], [47, 4, 10], [57, 11, 8], [-35, 3, 7]]:
		var foot := Vector2(cx + tree[0], ground + tree[1])
		var tall: float = tree[2]
		for tier in 3:
			var top := foot.y - tall + tier * tall * 0.25
			draw_colored_polygon(PackedVector2Array([Vector2(foot.x, top), Vector2(foot.x + 2 + tier, top + tall * 0.45), Vector2(foot.x - 2 - tier, top + tall * 0.45)]), Color("1d3b4a"))
		draw_rect(Rect2(foot.x - 0.5, foot.y - tall * 0.2, 1, tall * 0.2), Color("1c1038"))


func _bridge(cx: float, ground: float) -> void:
	# Steps of stone running down from the gate to the shore.
	for i in int((HORIZON - ground) / 2.0):
		var half := 5.0 + i * 0.9
		draw_rect(Rect2(floorf(cx - half), ground + i * 2, floorf(half * 2), 2), Color("8a5a86") if i % 2 == 0 else Color("6e4474"))
		draw_rect(Rect2(floorf(cx - half) - 1, ground + i * 2 - 1, 1, 3), RIM)
		draw_rect(Rect2(floorf(cx + half), ground + i * 2 - 1, 1, 3), RIM)
	# Lanterns beside them.
	for i in [2, 6, 10]:
		for side in [-1.0, 1.0]:
			var at := Vector2(floorf(cx + side * (8.0 + i * 0.9)), ground + i * 2 - 2)
			_glow(at, 4.0, Color(1.0, 0.75, 0.3, 0.5 + 0.2 * sin(clock * 5.0 + i + side)))
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), GOLD)


func _block(x: float, y: float, w: float, h: float) -> void:
	draw_rect(Rect2(x, y, w, h), STONE)
	draw_rect(Rect2(x, y, floorf(w * 0.18), h), STONE_DARK)
	draw_rect(Rect2(x, y, 1, h), RIM)
	draw_rect(Rect2(x + w - 1, y, 1, h), RIM)
	for k in int(h / 6.0):
		for j in int(w / 9.0):
			draw_rect(Rect2(x + 3 + j * 9 + (k % 2) * 4, y + 4 + k * 6, 3, 1), STONE_LIGHT)


func _wall(x: float, y: float, w: float) -> void:
	_block(x, y, w, HORIZON - 26.0 - y)
	for i in int(w / 4.0):
		draw_rect(Rect2(x + i * 4, y - 3, 2, 3), STONE)
		draw_rect(Rect2(x + i * 4, y - 3, 2, 1), RIM)
	_window(x + w * 0.5 - 1, y + 4, 2, 4, x)


## A round tower centred on x, standing on `base`, with a tall pointed roof.
func _spire(x: float, base: float, w: float, h: float, roof: float, far: bool) -> void:
	var left := floorf(x - w * 0.5)
	var top := base - h
	var body := STONE_LIGHT if far else STONE
	draw_rect(Rect2(left, top, w, h), body)
	draw_rect(Rect2(left, top, floorf(w * 0.3), h), body.darkened(0.28))
	draw_rect(Rect2(left + w - 2, top, 1, h), body.lightened(0.18))
	draw_rect(Rect2(left + w - 1, top, 1, h), RIM)
	draw_rect(Rect2(left, top, 1, h), Color(RIM, 0.45))
	# The ledge under the roof.
	draw_rect(Rect2(left - 1, top, w + 2, 3), body.darkened(0.15))
	draw_rect(Rect2(left - 1, top, w + 2, 1), RIM)
	for j in int((h - 6.0) / 11.0):
		_window(floorf(x - 1.0), top + 7 + j * 11, 2, 4, x + j * 2.0)
	_roof(floorf(left + w * 0.5), top, w + 5.0, roof, far)


func _roof(x: float, base: float, w: float, h: float, far := false) -> void:
	var half := w * 0.5
	var tip := Vector2(x, base - h)
	var main := ROOF.lightened(0.12) if far else ROOF
	draw_colored_polygon(PackedVector2Array([Vector2(x - half, base), tip, Vector2(x + half, base)]), main)
	draw_colored_polygon(PackedVector2Array([Vector2(x - half, base), tip, Vector2(x - half * 0.3, base)]), ROOF_DARK)
	draw_line(tip, Vector2(x + half, base), ROOF_LIGHT, 1.0)
	for k in range(1, int(h / 5.0)):
		var y := base - k * 5.0
		var span := half * (1.0 - k * 5.0 / h)
		draw_rect(Rect2(floorf(x - span * 0.6), y, floorf(span * 1.2), 1), ROOF_DARK)
	draw_rect(Rect2(x - half - 1, base - 1, w + 2, 2), ROOF_DARK)
	# Golden finial and a waving pennant.
	draw_rect(Rect2(x - 0.5, tip.y - 6, 1, 7), GOLD)
	draw_rect(Rect2(x - 1.5, tip.y - 1, 3, 2), GOLD)
	if not far:
		for i in 7:
			var wave := floorf(sin(clock * 5.0 - i * 0.8 + x) * 1.2)
			draw_rect(Rect2(x + 0.5 + i, tip.y - 6 + wave, 1, 4 - int(i / 2.5)), Color("ff5a5f") if i % 3 != 2 else GOLD)


func _window(x: float, y: float, w: float, h: float, seed: float) -> void:
	var lit := sin(clock * 1.3 + seed) > -0.75
	if lit:
		draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), Color(1.0, 0.7, 0.3, 0.3))
	draw_rect(Rect2(x, y, w, h), GOLD if lit else STONE_DARK)
	draw_rect(Rect2(x, y - 1, w, 1), STONE_DARK)


func _birds(cx: float) -> void:
	for i in 5:
		var at := Vector2(cx + sin(clock * 0.25 + i * 1.9) * (58.0 + i * 5.0), 84.0 + i % 3 * 7.0 + sin(clock * 0.9 + i) * 3.0).floor()
		var flap := 1.0 if sin(clock * 7.0 + i * 2.0) > 0.0 else -1.0
		draw_rect(Rect2(at, Vector2(1, 1)), STONE_DARK)
		for side in [-1.0, 1.0]:
			draw_rect(Rect2(at + Vector2(side, -flap), Vector2(1, 1)), STONE_DARK)
			draw_rect(Rect2(at + Vector2(side * 2, -flap * 2), Vector2(1, 1)), STONE_DARK)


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
		var x := mid - 4.0 + sin(clock * 1.7 + i * 2.4) * spread
		var length := rng.randf_range(3, 12)
		draw_rect(Rect2(floorf(x - length * 0.5), y, length, 1), Color(1.0, 0.86, 0.5, 0.75 - (y - HORIZON) / 110.0))
	for i in 40:
		var y := rng.randi_range(int(HORIZON) + 3, 214)
		var x := fposmod(rng.randf_range(0, w) + clock * rng.randf_range(2, 7), w)
		draw_rect(Rect2(floorf(x), y, rng.randi_range(4, 10), 1), Color(1.0, 0.7, 0.8, 0.22))


## Motes of light rising from the raised sword.
func _motes() -> void:
	var sword := get_node_or_null("Sword") as Node2D
	if sword == null:
		return
	var tip := sword.position + Vector2(8, -28)
	for i in 16:
		var y := fposmod(clock * (12.0 + i) + i * 19.0, 70.0)
		var x := tip.x - 6.0 + sin(clock * 2.0 + i) * (4.0 + i)
		draw_rect(Rect2(floorf(x), floorf(tip.y + 40.0 - y), 1, 1), Color(1.0, 0.92, 0.45, 1.0 - y / 70.0))


func _petals(w: float) -> void:
	for i in 34:
		var x := fposmod(i * 47.0 - clock * (9.0 + i % 5 * 3.0), w + 20.0) - 10.0
		var y := fposmod(i * 29.0 + clock * (7.0 + i % 4 * 2.0) + sin(clock * 2.0 + i) * 6.0, 230.0) - 8.0
		var color := Color("ff9bd8") if i % 3 else Color("fee761")
		draw_rect(Rect2(floorf(x), floorf(y), 2, 1 + i % 2), Color(color, 0.8))


func _logo(cx: float) -> void:
	var word := "DAWNBRAND"
	var unit := 4.0
	var left := cx - floorf(word.length() * 7 * unit / 2.0) + 2.0
	var top := 13.0 + floorf(sin(clock * 1.6) * 2.0)
	_glow(Vector2(cx, top + 18), 90.0, Color(1.0, 0.6, 0.3, 0.28))
	# The blade that underlines the name.
	var blade_y := top + 39.0
	var from := left - 12.0
	var to := left + word.length() * 7 * unit + 6.0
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
					var at := Vector2(left + (n * 7 + x) * unit, top + y * unit)
					if pass_no == 0:
						draw_rect(Rect2(at + Vector2(-2, -2), Vector2(unit + 4, unit + 7)), Color("181425"))
					elif pass_no == 1:
						draw_rect(Rect2(at + Vector2(0, 3), Vector2(unit, unit)), Color("8a2c30"))
					else:
						var color: Color = gold[y]
						if absf((at.x - left) - shine + y * 3.0) < 6.0:
							color = Color.WHITE
						draw_rect(Rect2(at, Vector2(unit, unit)), color)
