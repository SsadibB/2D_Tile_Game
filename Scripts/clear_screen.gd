extends Control
## The victory screen: turning rays, shard stars, counting rewards and a rank seal.

const Art := preload("res://Scripts/art.gd")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var bold: Font = preload("res://Sprites/fonts/PixelOperator8-Bold.ttf")

var realm := ""
var seconds := 0
var coins := 0
var shards := 0
var points := 0
var rank := "C"
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _centered(at: Vector2, text: String, color: Color, big := 8, use: Font = null) -> void:
	var f: Font = use if use else font
	var from := Vector2(at.x - f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x * 0.5, at.y).floor()
	draw_string_outline(f, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 4, Color("181425"))
	draw_string(f, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _star(c: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(c + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (radius if i % 2 == 0 else radius * 0.45))
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, Color("181425"), 1.0)


func _draw() -> void:
	var centre := Vector2(192, 78)
	for i in 12:
		var a := i * TAU / 12.0 + clock * 0.25
		draw_colored_polygon(PackedVector2Array([centre, centre + Vector2.from_angle(a) * 260.0, centre + Vector2.from_angle(a + 0.22) * 260.0]), Color(1.0, 0.85, 0.35, 0.08))

	# Ribbon banner dropping in.
	var y := lerpf(-30.0, 16.0, ease(clampf(clock * 3.0, 0.0, 1.0), 0.3))
	for side in [-1.0, 1.0]:
		var end: float = 192.0 + side * 126.0
		draw_colored_polygon(PackedVector2Array([Vector2(end - side * 22, y + 6), Vector2(end + side * 16, y + 6), Vector2(end + side * 6, y + 18), Vector2(end + side * 16, y + 30), Vector2(end - side * 22, y + 30)]), Color("8a2c30"))
	draw_rect(Rect2(76, y - 1, 232, 30), Color("181425"))
	draw_rect(Rect2(77, y, 230, 28), Color("c2392e"))
	draw_rect(Rect2(77, y + 2, 230, 1), Color("fee761"))
	draw_rect(Rect2(77, y + 25, 230, 1), Color("fee761"))
	_centered(Vector2(192, y + 19), "REALM CLEARED", Color("fff6b0"), 16, bold)
	_centered(Vector2(192, 58), realm, Color("c0cbdc"))

	# One star for each sun shard.
	for i in 3:
		var at := Vector2(146 + i * 46, 86 - (8 if i == 1 else 0))
		_star(at, 15.0, Color("2a2440"))
		var k := clampf((clock - 0.5 - i * 0.28) * 4.0, 0.0, 1.0)
		if i < shards and k > 0.0:
			var pop := 15.0 * (k + sin(k * PI) * 0.6)
			draw_texture_rect(Art.glow(), Rect2(at - Vector2(26, 26), Vector2(52, 52)), false, Color(1.0, 0.85, 0.3, 0.45))
			_star(at, pop, Color("fee761"))
			_star(at, pop * 0.55, Color("fff6b0"))
			for s in 8:
				var out := (clock - 0.5 - i * 0.28) * 60.0
				if out < 26.0:
					draw_rect(Rect2(at + Vector2.from_angle(s * TAU / 8.0) * out, Vector2(2, 2)), Color.WHITE)

	var tick := clampf((clock - 0.6) / 0.9, 0.0, 1.0)
	var rows := [["TIME", "%d:%02d" % [floori(seconds / 60.0), seconds % 60], "ffffff"],
		["COINS", "+%d" % roundi(coins * tick), "feae34"],
		["SKILL POINTS", "+%d" % roundi(points * tick), "2ce8f5"]]
	for i in rows.size():
		var row := 108.0 + i * 15.0
		draw_rect(Rect2(88, row - 10, 144, 13), Color(0.08, 0.06, 0.18, 0.85))
		draw_rect(Rect2(88, row - 10, 2, 13), Color(rows[i][2]))
		draw_string(font, Vector2(94, row), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("8b9bb4"))
		var width := font.get_string_size(rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(font, Vector2(228 - width, row), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(rows[i][2]))

	# The rank seal is stamped last.
	if clock > 1.6:
		var k := clampf((clock - 1.6) * 5.0, 0.0, 1.0)
		var at := Vector2(271, 119)
		var radius := lerpf(46.0, 23.0, k)
		var color: Color = {"S": Color("feae34"), "A": Color("b55088"), "B": Color("0099db"), "C": Color("5a6988")}[rank]
		draw_circle(at, radius + 3, Color("181425"))
		draw_circle(at, radius + 1, Color("fee761"))
		draw_circle(at, radius - 2, color)
		draw_string(bold, at + Vector2(-7, 8), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		_centered(at + Vector2(0, 34), "RANK", Color("8b9bb4"))
