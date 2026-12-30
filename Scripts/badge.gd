extends RefCounted
## The shield that carries a realm's number on the world map. Numbers are
## painted pixel by pixel so they sit exactly in the middle.

const DIGITS := [
	[".###.", "##.##", "##.##", "##.##", "##.##", "##.##", ".###."],
	["..##.", ".###.", "..##.", "..##.", "..##.", "..##.", ".####"],
	[".###.", "##.##", "...##", "..##.", ".##..", "##...", "#####"],
	["####.", "...##", "...##", ".###.", "...##", "...##", "####."],
	["..###", ".#.##", "#..##", "#..##", "#####", "...##", "...##"],
	["#####", "##...", "####.", "...##", "...##", "##.##", ".###."],
	[".###.", "##...", "##...", "####.", "##.##", "##.##", ".###."],
	["#####", "...##", "...##", "..##.", "..##.", ".##..", ".##.."],
	[".###.", "##.##", "##.##", ".###.", "##.##", "##.##", ".###."],
	[".###.", "##.##", "##.##", ".####", "...##", "...##", ".###."],
]
## Half the width of each row of the shield, top to bottom.
const SHAPE := [7, 9, 9, 9, 9, 9, 9, 9, 9, 8, 8, 7, 5, 3, 1]

## [rim, face, lower face, digits]
const LOOKS := {
	"done": ["feae34", "8a3a8a", "622a6e", "ffffff"],
	"next": ["fff6b0", "e8633a", "b83a34", "ffffff"],
	"locked": ["8b9bb4", "3a4466", "2a3050", "a8b4cc"],
}


static func _shield(on: CanvasItem, c: Vector2, grow: int, top: Color, low: Color) -> void:
	for i in SHAPE.size():
		var half: int = SHAPE[i] + grow
		if half < 0:
			continue
		on.draw_rect(Rect2(c.x - half, c.y - 7 + i, half * 2 + 1, 1), top if i < 7 else low)


## Draws the badge centred on the pixel c.
static func draw(on: CanvasItem, c: Vector2, number: int, look: String, chosen := false) -> void:
	c = c.floor()
	var colors: Array = LOOKS[look]
	var rim := Color.WHITE if chosen else Color(colors[0])
	var dark := Color("181425")
	_shield(on, c + Vector2(1, 2), 1, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35))
	# Outline, gold rim, then the face.
	on.draw_rect(Rect2(c.x - 7, c.y - 9, 15, 2), dark)
	on.draw_rect(Rect2(c.x - 1, c.y + 8, 3, 2), dark)
	_shield(on, c, 1, dark, dark)
	on.draw_rect(Rect2(c.x - 6, c.y - 8, 13, 1), rim)
	_shield(on, c, 0, rim, rim.darkened(0.25))
	_shield(on, c, -2, Color(colors[1]), Color(colors[2]))
	on.draw_rect(Rect2(c.x - 5, c.y - 6, 11, 1), Color(1, 1, 1, 0.25))

	var text := str(number)
	var x := c.x - (text.length() * 6 - 1) / 2
	for ch in text:
		var rows: Array = DIGITS[int(ch)]
		for pass_no in 2:
			for y in 7:
				for k in 5:
					if rows[y][k] == "#":
						# A shadow first, then the digit.
						var at := Vector2(x + k, c.y - 4 + y) + (Vector2(1, 1) if pass_no == 0 else Vector2.ZERO)
						on.draw_rect(Rect2(at, Vector2.ONE), dark if pass_no == 0 else Color(colors[3]))
		x += 6
