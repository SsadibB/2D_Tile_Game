extends Node2D
## The world map: floating realms joined by a road of light, ten to a page.
## Drawn on a 384 wide page; the parent centres it on wider screens.

const Art := preload("res://Scripts/art.gd")
const KNIGHT := preload("res://Sprites/sprites/knight.png")
const Badge := preload("res://Scripts/badge.gd")

## Out along the top row, back along the bottom one.
const SPOTS := [Vector2(46, 108), Vector2(119, 100), Vector2(192, 108), Vector2(265, 100), Vector2(338, 108),
	Vector2(338, 170), Vector2(265, 178), Vector2(192, 170), Vector2(119, 178), Vector2(46, 170)]
## [ground tile, fill tile, glow]
const LOOK := {
	"green": [Vector2i(0, 0), Vector2i(0, 1), "63c74d"], "sand": [Vector2i(2, 0), Vector2i(2, 1), "fee761"],
	"amber": [Vector2i(4, 0), Vector2i(4, 1), "f77622"], "lava": [Vector2i(5, 0), Vector2i(5, 1), "e43b44"],
	"ice": [Vector2i(7, 0), Vector2i(6, 1), "2ce8f5"], "keep": [Vector2i(8, 0), Vector2i(8, 1), "b55088"],
	"swamp": [Vector2i(6, 0), Vector2i(6, 1), "a8e85c"], "dusk": [Vector2i(3, 0), Vector2i(3, 1), "feae34"],
	"cave": [Vector2i(1, 0), Vector2i(1, 1), "2ce8f5"], "cloud": [Vector2i(3, 0), Vector2i(2, 1), "ffffff"],
}

## The theme of every level, in order.
var themes: Array = []
var page := 0
var unlocked := 0
var shards: Dictionary = {}
var selected := 0
var clock := 0.0

## Sadib's place on this page's road: 0 is the first island, 1.5 is halfway
## between the second and third. A little below 0 is off the start of the road.
var walker := 0.0
var goal := 0.0
var speed := 0.0
var facing := 1.0

signal arrived


func walking() -> bool:
	return speed > 0.0


## Walk the road to a place, briskly: no trip takes much over a second.
func walk_to(place: float) -> void:
	goal = place
	speed = maxf(2.6, absf(goal - walker) / 1.2)


func road_point(place: float) -> Vector2:
	var last := SPOTS.size() - 1
	if place < 0.0:
		return SPOTS[0] + Vector2(place * 60.0, 0)
	var i := mini(floori(place), last - 1)
	var t := clampf(place - i, 0.0, 1.0)
	return SPOTS[i].lerp(SPOTS[i + 1], t) + Vector2(0, sin(t * PI) * -14.0)


func _process(delta: float) -> void:
	clock += delta
	if speed > 0.0:
		var before := road_point(walker)
		walker = move_toward(walker, goal, speed * delta)
		var step := road_point(walker).x - before.x
		if absf(step) > 0.01:
			facing = signf(step)
		if is_equal_approx(walker, goal):
			speed = 0.0
			arrived.emit()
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

	for i in _shown() - 1:
		var a: Vector2 = SPOTS[i]
		var b: Vector2 = SPOTS[i + 1]
		var open := page * SPOTS.size() + i + 1 <= unlocked
		for s in 9:
			var t := (s + 1) / 10.0
			var at := a.lerp(b, t) + Vector2(0, sin(t * PI) * -14.0)
			var lit := open and int(clock * 8.0 - s) % 9 == 0
			draw_rect(Rect2(at.floor() - Vector2(1, 1), Vector2(3, 3)), Color("181425"))
			draw_rect(Rect2(at.floor(), Vector2(1, 1) if not lit else Vector2(2, 2)), Color("fee761") if open else Color("5a6988"))

	for i in _shown():
		_island(i)
	# Numbers go on after every island, so no tree can cover one.
	for i in _shown():
		_badge(i)
	_walker()


func _walker() -> void:
	var at := road_point(walker)
	# Islands bob, so Sadib bobs with the one he stands on.
	var near := roundi(walker)
	if near >= 0 and absf(walker - near) < 0.5:
		at.y += sin(clock * 1.2 + (page * SPOTS.size() + near) * 1.7) * 2.0 * (1.0 - absf(walker - near) * 2.0)
	var frame := int(clock * (14.0 if walking() else 5.0))
	var source := Rect2(frame % 8 * 32, 64 + (frame / 8 % 2) * 32, 32, 32) if walking() else Rect2(frame % 4 * 32, 0, 32, 32)
	draw_set_transform(at.floor(), 0.0, Vector2(facing, 1))
	draw_texture_rect_region(KNIGHT, Rect2(-16, -28, 32, 32), source)
	draw_set_transform(Vector2.ZERO)
	if walking() and int(clock * 12.0) % 2 == 0:
		draw_rect(Rect2((at + Vector2(-facing * 8, -2)).floor(), Vector2(2, 2)), Color(1, 1, 1, 0.6))


## The numbered shield under each island: purple and gold when cleared, red and
## pulsing for the one to play next, grey while locked. Gems show the shards.
func _badge(i: int) -> void:
	var level := page * SPOTS.size() + i
	var at: Vector2 = (SPOTS[i] + Vector2(0, 27 + sin(clock * 1.2 + i * 1.7) * 2.0)).floor()
	var look := "next" if level == unlocked else ("done" if level < unlocked else "locked")
	if look == "next":
		var wave := fposmod(clock * 8.0, 7.0)
		draw_arc(at, 11.0 + wave, 0, TAU, 24, Color(1.0, 0.95, 0.6, 1.0 - wave / 7.0), 1.0)
	Badge.draw(self, at, level + 1, look, level == selected)
	if look == "done":
		var got: int = shards.get(level, []).size()
		for k in 3:
			var p := at + Vector2((k - 1) * 7, -11 if k == 1 else -10)
			for layer in [[3.5, Color("181425")], [2.5, Color("2ce8f5") if k < got else Color("4a4468")]]:
				var d: float = layer[0]
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]), layer[1])


## Islands on the current page.
func _shown() -> int:
	return mini(SPOTS.size(), themes.size() - page * SPOTS.size())


func _island(i: int) -> void:
	var level := page * SPOTS.size() + i
	var theme: String = themes[level]
	var look: Array = LOOK[theme]
	var open := level <= unlocked
	var at: Vector2 = (SPOTS[i] + Vector2(0, sin(clock * 1.2 + i * 1.7) * 2.0)).floor()
	var tint := Color.WHITE if open else Color(0.32, 0.34, 0.48)
	if open:
		var r := 34.0 + (6.0 + sin(clock * 4.0) * 3.0 if level == selected else 0.0)
		draw_texture_rect(Art.glow(), Rect2(at - Vector2(r, r), Vector2(r, r) * 2), false, Color(Color(look[2]), 0.55 if level == selected else 0.28))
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
