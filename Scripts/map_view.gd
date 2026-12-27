extends Node2D
## The world map: ten floating realms joined by a road of light.
## Drawn on a 384 wide page; the parent centres it on wider screens.

const Art := preload("res://Scripts/art.gd")
const KNIGHT := preload("res://Sprites/sprites/knight.png")

## Out along the top row, back along the bottom one.
const SPOTS := [Vector2(46, 108), Vector2(119, 100), Vector2(192, 108), Vector2(265, 100), Vector2(338, 108),
	Vector2(338, 170), Vector2(265, 178), Vector2(192, 170), Vector2(119, 178), Vector2(46, 170)]
const THEMES := ["green", "sand", "amber", "lava", "ice", "swamp", "dusk", "cave", "cloud", "keep"]
## [ground tile, fill tile, glow]
const LOOK := {
	"green": [Vector2i(0, 0), Vector2i(0, 1), "63c74d"], "sand": [Vector2i(2, 0), Vector2i(2, 1), "fee761"],
	"amber": [Vector2i(4, 0), Vector2i(4, 1), "f77622"], "lava": [Vector2i(5, 0), Vector2i(5, 1), "e43b44"],
	"ice": [Vector2i(7, 0), Vector2i(6, 1), "2ce8f5"], "keep": [Vector2i(8, 0), Vector2i(8, 1), "b55088"],
	"swamp": [Vector2i(6, 0), Vector2i(6, 1), "a8e85c"], "dusk": [Vector2i(3, 0), Vector2i(3, 1), "feae34"],
	"cave": [Vector2i(1, 0), Vector2i(1, 1), "2ce8f5"], "cloud": [Vector2i(3, 0), Vector2i(2, 1), "ffffff"],
}

var unlocked := 0
var selected := 0
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	var off: float = -get_parent().position.x if get_parent() is Control else 0.0
	var w := get_viewport_rect().size.x
	var bands := ["0f1030", "181c48", "222c62", "2e427c", "3c5c94"]
	for i in bands.size():
		draw_rect(Rect2(off, i * 44 - 2, w, 46), Color(bands[i]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 80:
		var at := Vector2(off + rng.randf_range(0, w), rng.randf_range(0, 150)).floor()
		draw_rect(Rect2(at, Vector2.ONE), Color(1, 1, 1, 0.35 + 0.35 * sin(clock * 2.0 + i)))
	# A sea of cloud under the islands.
	for layer in 3:
		var color: Color = [Color("5a78ac"), Color("8aa4cc"), Color("c4d4ec")][layer]
		for i in range(-2, int(w / 30) + 3):
			var x: float = off + i * 30.0 + fposmod(clock * (3.0 + layer * 3.0), 30.0)
			var y := 188.0 + layer * 10.0 + sin(i * 2.1 + layer) * 4.0
			draw_circle(Vector2(x, y + 8), 19, color)

	for i in SPOTS.size() - 1:
		var a: Vector2 = SPOTS[i]
		var b: Vector2 = SPOTS[i + 1]
		var open := i + 1 <= unlocked
		for s in 9:
			var t := (s + 1) / 10.0
			var at := a.lerp(b, t) + Vector2(0, sin(t * PI) * -14.0)
			var lit := open and int(clock * 8.0 - s) % 9 == 0
			draw_rect(Rect2(at.floor() - Vector2(1, 1), Vector2(3, 3)), Color("181425"))
			draw_rect(Rect2(at.floor(), Vector2(1, 1) if not lit else Vector2(2, 2)), Color("fee761") if open else Color("5a6988"))

	for i in SPOTS.size():
		_island(i)


func _island(i: int) -> void:
	var theme: String = THEMES[i]
	var look: Array = LOOK[theme]
	var open := i <= unlocked
	var at: Vector2 = (SPOTS[i] + Vector2(0, sin(clock * 1.2 + i * 1.7) * 2.0)).floor()
	var tint := Color.WHITE if open else Color(0.32, 0.34, 0.48)
	if open:
		var r := 34.0 + (6.0 + sin(clock * 4.0) * 3.0 if i == selected else 0.0)
		draw_texture_rect(Art.glow(), Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, Color(Color(look[2]), 0.55 if i == selected else 0.28))
	for x in 3:
		Art.tile(self, at + Vector2(-24 + x * 16, 0), look[0], tint)
	Art.tile(self, at + Vector2(-16, 16), look[1], tint.darkened(0.2))
	Art.tile(self, at + Vector2(0, 16), look[1], tint.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-12, 32), at + Vector2(12, 32), at + Vector2(0, 42)]), Color("2a1f38"))
	match theme:
		"swamp":
			for k in 3:
				Art.tile(self, at + Vector2(6, -16 - k * 16), Vector2i(6, 5 - k), tint)
			Art.tile(self, at + Vector2(-20, -16), Vector2i(7, 8), tint)
		"dusk":
			var hub := at + Vector2(0, -14)
			for k in 8:
				var a := k * TAU / 8.0 + (clock if open else 0.0)
				draw_rect(Rect2((hub + Vector2.from_angle(a) * 12.0).floor() - Vector2(2, 2), Vector2(5, 5)), Color("feae34") * tint)
			draw_circle(hub, 10, Color("b86f50") * tint)
			draw_circle(hub, 3, Color("181425"))
		"cave":
			for gem in [[-16, 18, "2ce8f5"], [-2, 30, "b55088"], [13, 22, "63c74d"]]:
				var g := at + Vector2(gem[0], 0)
				draw_colored_polygon(PackedVector2Array([g + Vector2(-6, 0), g + Vector2(-4, -gem[1] + 6), g + Vector2(0, -gem[1]), g + Vector2(5, -gem[1] + 7), g + Vector2(6, 0)]), Color(gem[2]) * tint)
		"cloud":
			for k in 3:
				draw_rect(Rect2(at + Vector2(-18 + k * 15, -26), Vector2(6, 26)), Color("ead4aa") * tint)
			draw_rect(Rect2(at + Vector2(-21, -31), Vector2(43, 5)), Color("e4a672") * tint)
		"green":
			for k in 3:
				Art.tile(self, at + Vector2(-22, -16 - k * 16), Vector2i(0, 5 - k), tint)
			Art.tile(self, at + Vector2(6, -16), Vector2i(1, 6), tint)
		"sand":
			for k in 2:
				Art.tile(self, at + Vector2(-20, -16 - k * 16), Vector2i(3, 8 - k), tint)
			draw_texture_rect_region(Art.TILES, Rect2(at + Vector2(-28, -40), Vector2(32, 16)), Rect2(40, 80, 32, 16), tint)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, 0), at + Vector2(12, -16), at + Vector2(24, 0)]), Color("e4a672") * tint)
		"amber":
			for k in 3:
				Art.tile(self, at + Vector2(6, -16 - k * 16), Vector2i(5, 5 - k), tint)
			Art.tile(self, at + Vector2(-20, -16), Vector2i(7, 5), tint)
		"lava":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-20, 0), at + Vector2(-5, -28), at + Vector2(7, -28), at + Vector2(22, 0)]), Color("4c1a28") * tint)
			draw_rect(Rect2(at + Vector2(-5, -29), Vector2(12, 3)), Color("f77622") * tint)
			if open:
				for k in 5:
					var y := fposmod(clock * 14.0 + k * 7.0, 26.0)
					draw_rect(Rect2(at + Vector2(sin(k + clock) * 6.0, -30 - y).floor(), Vector2(2, 2)), Color("feae34", 1.0 - y / 26.0))
		"ice":
			for peak in [[-14, 30], [6, 22]]:
				var base := at + Vector2(peak[0], 0)
				draw_colored_polygon(PackedVector2Array([base + Vector2(-12, 0), base + Vector2(0, -peak[1]), base + Vector2(12, 0)]), Color("6c8cbc") * tint)
				draw_colored_polygon(PackedVector2Array([base + Vector2(-4, -peak[1] + 10), base + Vector2(0, -peak[1]), base + Vector2(4, -peak[1] + 10)]), Color.WHITE * tint)
		"keep":
			for tower in [[-18, 24], [-5, 36], [9, 22]]:
				draw_rect(Rect2(at + Vector2(tower[0], -tower[1]), Vector2(9, tower[1])), Color("35204e") * tint)
				draw_colored_polygon(PackedVector2Array([at + Vector2(tower[0] - 2, -tower[1]), at + Vector2(tower[0] + 4, -tower[1] - 9), at + Vector2(tower[0] + 11, -tower[1])]), Color("68386c") * tint)
				draw_rect(Rect2(at + Vector2(tower[0] + 3, -tower[1] + 6), Vector2(2, 3)), Color("ff6fd0") * tint)
	if not open:
		draw_arc(at + Vector2(0, -3), 4, PI, TAU, 8, Color("c0cbdc"), 2.0)
		draw_rect(Rect2(at + Vector2(-6, -3), Vector2(12, 9)), Color("181425"))
		draw_rect(Rect2(at + Vector2(-5, -2), Vector2(10, 7)), Color("8b9bb4"))
		draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, 3)), Color("181425"))
	if i == selected:
		var hop := floorf(absf(sin(clock * 3.0)) * 3.0)
		draw_texture_rect_region(KNIGHT, Rect2(at + Vector2(-14, -28 - hop), Vector2(32, 32)), Rect2(int(clock * 5.0) % 4 * 32, 0, 32, 32))
