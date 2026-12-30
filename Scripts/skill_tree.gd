extends Control
## Draws the skill tree: roots of light from Dawnbrand to every skill.
## The buttons that sit on the nodes are made by game.gd.

const Art := preload("res://Scripts/art.gd")
const Icons := preload("res://Scripts/icons.gd")
const Skills := preload("res://Scripts/skills.gd")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")

var owned: Dictionary = {}
var equipped := ""
var points := 0
var chosen := ""
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _link(from: Vector2, to: Vector2, lit: bool, color: Color) -> void:
	var mid := floorf((from.y + to.y) * 0.5)
	var path := PackedVector2Array([from, Vector2(from.x, mid), Vector2(to.x, mid), to])
	draw_polyline(path, Color("181425"), 5.0)
	draw_polyline(path, color if lit else Color("4a4468"), 2.0)
	if lit:
		# A spark of light running down the branch.
		var lengths := [mid - from.y, absf(to.x - from.x), to.y - mid]
		var walk := fposmod(clock * 45.0, lengths[0] + lengths[1] + lengths[2])
		for i in 3:
			if walk <= lengths[i]:
				var at := path[i].move_toward(path[i + 1], walk)
				draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3, 3)), Color.WHITE)
				break
			walk -= lengths[i]


func _draw() -> void:
	for branch in Skills.BRANCHES:
		var color := Color(branch[1])
		for skill in branch[2]:
			var id: String = skill[0]
			var needs: Array = Skills.REQUIRES.get(id, [])
			if needs.is_empty():
				_link(Skills.ROOT, Skills.PLACES[id], owned.has(id), color)
			for other in needs:
				_link(Skills.PLACES[other], Skills.PLACES[id], owned.has(other) and owned.has(id), color)

	draw_texture_rect(Art.glow(), Rect2(Skills.ROOT - Vector2(20, 20), Vector2(40, 40)), false, Color(1.0, 0.8, 0.3, 0.6))
	draw_circle(Skills.ROOT, 9.0, Color("181425"))
	draw_circle(Skills.ROOT, 7.5, Color("fee761"))
	draw_texture(Icons.tex("nova"), Skills.ROOT - Vector2(5, 5), Color("a8501e"))

	for branch in Skills.BRANCHES:
		var color := Color(branch[1])
		for skill in branch[2]:
			_node(skill, color)
		var top: Vector2 = Skills.PLACES[branch[2][0][0]]
		var width := font.get_string_size(branch[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := Vector2(top.x - 20 - width, top.y + 4).floor()
		draw_string_outline(font, at, branch[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color("181425"))
		draw_string(font, at, branch[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


func _node(skill: Array, color: Color) -> void:
	var id: String = skill[0]
	var c: Vector2 = Skills.PLACES[id]
	var have := owned.has(id)
	var open := Skills.unlocked(id, owned)
	var ready: bool = not have and open and points >= skill[2]
	if have:
		draw_texture_rect(Art.glow(), Rect2(c - Vector2(19, 19), Vector2(38, 38)), false, Color(color, 0.6))
	if id == chosen:
		var spin := clock * 2.0
		for i in 4:
			draw_arc(c, 15.0, spin + i * PI * 0.5, spin + i * PI * 0.5 + 0.9, 6, Color.WHITE, 2.0)
	var rim := Color("fee761") if have else (color if open else Color("5a6988"))
	if ready:
		rim = color.lerp(Color.WHITE, 0.5 + 0.5 * sin(clock * 6.0))
	draw_circle(c, 12.0, Color("181425"))
	draw_circle(c, 11.0, rim)
	draw_circle(c, 9.0, color.darkened(0.35) if have else Color("231c42"))
	draw_arc(c, 7.5, PI * 1.05, PI * 1.6, 6, Color(1, 1, 1, 0.3), 1.0)
	var tone := Color.WHITE if have else (color.lerp(Color.WHITE, 0.35) if open else Color("5a5678"))
	draw_texture(Icons.tex(id), c - Vector2(5, 5), tone)
	if not open and not have:
		draw_texture(Icons.tex("lock"), c + Vector2(3, 1), Color("c0cbdc"))
	elif not have:
		var tag := Rect2(c + Vector2(5, 3), Vector2(11, 10))
		draw_rect(tag, Color("181425"))
		draw_string(font, tag.position + Vector2(2 if skill[2] < 10 else -1, 9), str(skill[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("2ce8f5") if ready else Color("8b9bb4"))
	elif equipped == id:
		var pts := PackedVector2Array()
		for i in 10:
			pts.append(c + Vector2(9, 8) + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (6.0 if i % 2 == 0 else 2.6))
		draw_colored_polygon(pts, Color("fee761"))
