extends Control
## The banner and the realm card at the top of the world map.

var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var bold: Font = preload("res://Sprites/fonts/PixelOperator8-Bold.ttf")

const Badge := preload("res://Scripts/badge.gd")

var page := 0
var pages := 1
var number := 1
var title := ""
var shards := 0
var best := ""
var locked := false
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _write(at: Vector2, text: String, color: Color, face: Font = null, big := 8) -> void:
	face = face if face else font
	draw_string_outline(face, at.floor(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 4, Color("181425"))
	draw_string(face, at.floor(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _width(text: String, face: Font = null, big := 8) -> float:
	return (face if face else font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x


func _diamond(c: Vector2, d: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), color)


func _ribbon(r: Rect2, edge: Color, fill: Color, notch: float) -> void:
	for layer in [[2.0, Color("181425")], [1.0, edge], [-0.5, fill]]:
		var q: Rect2 = r.grow(layer[0])
		var mid := q.position.y + q.size.y * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(q.position.x, q.position.y), Vector2(q.end.x, q.position.y), Vector2(q.end.x - notch, mid),
			Vector2(q.end.x, q.end.y), Vector2(q.position.x, q.end.y), Vector2(q.position.x + notch, mid)]), layer[1])


func _draw() -> void:
	# The title ribbon, with its tails behind.
	_ribbon(Rect2(86, 10, 40, 16), Color("b8743c"), Color("6e2239"), 7.0)
	_ribbon(Rect2(258, 10, 40, 16), Color("b8743c"), Color("6e2239"), 7.0)
	var head := Rect2(108, 4, 168, 23)
	draw_rect(head.grow(2), Color("181425"))
	draw_rect(head.grow(1), Color("feae34"))
	draw_rect(head, Color("8a2f48"))
	draw_rect(Rect2(head.position, Vector2(head.size.x, 9)), Color("a8405c"))
	_write(Vector2(192 - _width("WORLD MAP", bold, 16) * 0.5, 23), "WORLD MAP", Color("fee761"), bold, 16)
	for x in [113.0, 271.0]:
		_diamond(Vector2(x, 15.5), 4.0, Color("181425"))
		_diamond(Vector2(x, 15.5), 3.0, Color("fee761"))
	# The page counter the two arrow gems sit on.
	var pager := Rect2(313, 8, 56, 17)
	draw_rect(Rect2(pager.position + Vector2(1, 3), pager.size), Color(0, 0, 0, 0.35))
	draw_rect(pager.grow(1), Color("181425"))
	draw_rect(pager, Color("2a6a9a"))
	draw_rect(pager.grow(-1), Color("17203f"))
	_write(Vector2(341 - _width("%d/%d" % [page + 1, pages]) * 0.5, 21), "%d/%d" % [page + 1, pages], Color("c0f4ff"))
	for i in pages:
		draw_rect(Rect2(341 - pages * 3 + i * 6 + 1, 29, 4, 2), Color("2ce8f5") if i == page else Color("3a4466"))

	# The chosen realm: number, name, shards and best time.
	var note := "LOCKED" if locked else best
	var wide := 28.0 + _width(title) + (44.0 if not locked else 0.0) + (_width(note) + 10.0 if note != "" else 0.0) + 8.0
	var card := Rect2(floorf(192 - wide * 0.5), 34, ceilf(wide), 16)
	draw_rect(Rect2(card.position + Vector2(2, 3), card.size), Color(0, 0, 0, 0.35))
	draw_rect(card.grow(1), Color("181425"))
	draw_rect(card, Color("5a6988") if locked else Color("feae34"))
	draw_rect(card.grow(-1), Color("241a40"))
	Badge.draw(self, card.position + Vector2(10, 7), number, "locked" if locked else "done")
	var x := card.position.x + 26.0
	_write(Vector2(x, 46), title, Color("c0cbdc") if locked else Color.WHITE)
	x += _width(title) + 10.0
	if not locked:
		for i in 3:
			var p := Vector2(x + i * 11.0, 42)
			_diamond(p, 5.0, Color("181425"))
			_diamond(p, 4.0, Color("2ce8f5") if i < shards else Color("4a4468"))
			if i < shards:
				_diamond(p + Vector2(-1, -1), 1.0, Color.WHITE)
		x += 36.0
	if note != "":
		_write(Vector2(x, 46), note, Color("ff8a8a") if locked else Color("c0cbdc"))
