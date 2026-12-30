extends Control
## The painted part of the Sun Forge and Options screens. game.gd puts the
## buttons and words on top.

const Art := preload("res://Scripts/art.gd")
const Icons := preload("res://Scripts/icons.gd")
const COIN := preload("res://Sprites/sprites/coin.png")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")

const CARD_COLOURS := [Color("f77622"), Color("e43b44"), Color("2ce8f5")]

var kind := "forge"
var coins := 0
var levels: Array = []      # forge: levels bought for each of the three wares
var maxes: Array = []
var tier := 0
var music := 0.0
var sound := 0.0
var phone := false          # phones have no window switch
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _plate(r: Rect2, edge: Color, fill: Color) -> void:
	draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, Color("181425"))
	draw_rect(r.grow(-1), edge)
	draw_rect(r.grow(-2), fill.darkened(0.3))
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, floorf(r.size.y * 0.45))), fill)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 1)), Color(1, 1, 1, 0.2))


func _draw() -> void:
	if kind == "forge":
		_forge()
	else:
		_options()


func _forge() -> void:
	# Heat from below and sparks rising off the anvil.
	for i in 6:
		draw_rect(Rect2(9, 208 - (i + 1) * 9, 366, 9), Color(1.0, 0.45, 0.1, 0.20 - i * 0.032))
	for i in 34:
		var x := 14.0 + fposmod(i * 53.0 + sin(clock * 1.3 + i) * 8.0, 356.0)
		var rise := fposmod(clock * (14.0 + i % 4 * 7.0) + i * 29.0, 170.0)
		draw_rect(Rect2(floorf(x), floorf(206.0 - rise), 1, 2), Color(1.0, 0.75, 0.25, 1.0 - rise / 170.0))

	# The coin purse.
	_plate(Rect2(298, 10, 72, 18), Color("feae34"), Color("3a2a5c"))
	draw_texture_rect_region(COIN, Rect2(303, 11, 16, 16), Rect2(int(clock * 10.0) % 12 * 16, 0, 16, 16))
	draw_string(font, Vector2(322, 23), str(coins), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("fee761"))

	for i in 3:
		var color: Color = CARD_COLOURS[i]
		var card := Rect2(16 + i * 120, 34, 112, 148)
		_plate(card, color.darkened(0.15), Color("2c2150"))
		var c := card.position + Vector2(56, 34)
		var full: bool = levels[i] >= maxes[i]
		# Turning light behind each prize.
		for k in 8:
			var a := k * TAU / 8.0 + clock * 0.5
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 29.0, c + Vector2.from_angle(a + 0.3) * 29.0]), Color(color, 0.13))
		draw_texture_rect(Art.glow(), Rect2(c - Vector2(34, 34), Vector2(68, 68)), false, Color(color, 0.45))
		draw_circle(c, 21.0, Color("181425"))
		draw_circle(c, 19.5, Color("fee761") if full else color)
		draw_circle(c, 17.0, Color("1c1638"))
		var bob := floorf(sin(clock * 2.5 + i * 2.0) * 2.0)
		match i:
			0:
				draw_set_transform(c + Vector2(0, bob), -PI * 0.25, Vector2(2, 2))
				draw_texture(Art.sword(tier), -Art.sword(tier).get_size() * 0.5)
				draw_set_transform(Vector2.ZERO)
			1:
				draw_texture_rect(Art.tex("heart"), Rect2(c + Vector2(-13, -13 + bob), Vector2(26, 26)), false)
			2:
				var at := c + Vector2(0, bob)
				draw_rect(Rect2(at + Vector2(-4, -14), Vector2(8, 3)), Color("b86f50"))
				draw_rect(Rect2(at + Vector2(-3, -11), Vector2(6, 6)), Color("c0f4ff"))
				draw_circle(at + Vector2(0, 3), 10.0, Color("c0f4ff"))
				draw_circle(at + Vector2(0, 3), 8.5, Color("f77622"))
				draw_rect(Rect2(at + Vector2(-8, -1), Vector2(16, 3)), Color("feae34"))
				draw_rect(Rect2(at + Vector2(-5, -2), Vector2(3, 3)), Color.WHITE)
		# A pip for every level.
		var count: int = maxes[i]
		for k in count:
			var p := card.position + Vector2(56 + (k - (count - 1) * 0.5) * 16.0, 108)
			var on: bool = k < levels[i]
			for layer in [[6.0, Color("181425")], [5.0, Color("fee761") if on else Color("5a6988")], [3.0, color if on else Color("231c42")]]:
				var d: float = layer[0]
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]), layer[1])


func _options() -> void:
	for i in 40:
		var at := Vector2(46 + fposmod(i * 71.0, 292.0), 12 + fposmod(i * 43.0, 190.0))
		draw_rect(Rect2(at.floor(), Vector2.ONE), Color(1, 1, 1, 0.25 + 0.25 * sin(clock * 2.0 + i)))
	var rows := [["music", Color("ff6fd0")], ["sound", Color("2ce8f5")], ["touch", Color("63c74d")], ["screen", Color("feae34")]]
	if phone:
		rows.pop_back()
	for i in rows.size():
		var color: Color = rows[i][1]
		var y := 40.0 + i * 33.0
		_plate(Rect2(52, y, 280, 28), color.darkened(0.3), Color("2c2150"))
		var c := Vector2(69, y + 14)
		for layer in [[11.0, Color("181425")], [10.0, color], [8.0, Color("1c1638")]]:
			var d: float = layer[0]
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), layer[1])
		draw_texture(Icons.tex(rows[i][0]), c - Vector2(5, 5), Color.WHITE)
		if i >= 2:
			# The groove the switch slides in.
			var track := Rect2(177, y + 4, 132, 20)
			draw_rect(Rect2(track.position + Vector2(2, 0), track.size - Vector2(4, 0)), Color("181425"))
			draw_rect(Rect2(track.position + Vector2(0, 2), track.size - Vector2(0, 4)), Color("181425"))
			draw_rect(track.grow(-1), color.darkened(0.45))
			draw_rect(track.grow(-2), Color("171130"))
		if i < 2:
			# Five bars, taller as they go up.
			var value := music if i == 0 else sound
			for k in 5:
				var tall := 6.0 + k * 3.0
				var bar := Rect2(202 + k * 17, y + 23 - tall, 13, tall)
				var on := value > k * 0.2 + 0.05
				var beat := 1.0 if on and i == 0 and int(clock * 4.0 + k) % 5 == 0 else 0.0
				draw_rect(bar.grow_individual(1, 1 + beat, 1, 1), Color("181425"))
				draw_rect(bar.grow_individual(0, beat, 0, 0), color if on else Color("3a3458"))
				if on:
					draw_rect(Rect2(bar.position, Vector2(13, 2)), color.lightened(0.6))
