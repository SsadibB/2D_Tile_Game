extends Control
## The world map. Candles light along the road as the story is completed.

signal chosen(level: int)

const Levels := preload("levels.gd")
const UI := preload("ui.gd")

var unlocked := 0
var done := {}
var gems := {}
var selected := 0
var time := 0.0
var spots: Array[Vector2] = []
var buttons: Array[Button] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	# Five areas across the map, four stops in each, winding downwards into the dark.
	var shape := [Vector2(0, 0), Vector2(78, -62), Vector2(96, 42), Vector2(170, -8)]
	var bases := [Vector2(50, 190), Vector2(270, 340), Vector2(500, 190), Vector2(720, 340), Vector2(916, 200)]
	for a in 5:
		for i in 4:
			spots.append(bases[a] + shape[i])
	for i in Levels.LEVELS.size():
		var b := Button.new()
		b.text = str(i + 1)
		b.custom_minimum_size = Vector2(48, 48)
		b.position = spots[i] - Vector2(24, 24)
		b.disabled = i > unlocked
		var style := UI.box(Color(0.5, 0.3, 0.08) if done.has(i) else Color(0.25, 0.08, 0.1), UI.GOLD if i == unlocked else Color(0.55, 0.38, 0.2), 3, 4)
		style.set_corner_radius_all(24)
		style.set_content_margin_all(2)
		b.add_theme_stylebox_override("normal", style)
		b.pressed.connect(func():
			selected = i
			chosen.emit(i))
		add_child(b)
		buttons.append(b)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	draw_style_box(UI.box(Color(0.11, 0.08, 0.07), Color(0.55, 0.38, 0.2), 4, 12), Rect2(6, 86, 1108, 366))
	var tints := [Color(0.2, 0.28, 0.45), Color(0.12, 0.36, 0.24), Color(0.4, 0.24, 0.13), Color(0.22, 0.42, 0.58), Color(0.5, 0.1, 0.1)]
	for a in 5:
		var centre := Vector2(130 + a * 215, 272)
		var reached := unlocked >= a * 4
		var colour: Color = tints[a] if reached else Color(0.17, 0.16, 0.17)
		for i in 3:
			draw_circle(centre + Vector2((i - 1) * 40, sin(a + i * 2.0) * 34), 76, Color(colour, 0.33))
		_landmark(a, centre + Vector2(0, -92 if a % 2 == 1 else 112), colour.lightened(0.45))
		var name_: String = Levels.AREAS[a].name if reached else "? ? ?"
		draw_string(UI.FONT, Vector2(centre.x - 105, 444), name_, HORIZONTAL_ALIGNMENT_CENTER, 210, 8, UI.PARCHMENT if reached else UI.DIM)
	for i in spots.size() - 1:
		var lit := done.has(i)
		var a := spots[i]
		var b := spots[i + 1]
		var steps := int(a.distance_to(b) / 11.0)
		for s in range(1, steps):
			draw_circle(a.lerp(b, float(s) / steps), 2.5 if lit else 1.5, UI.GOLD if lit else Color(0.4, 0.34, 0.3))
	for i in spots.size():
		if done.has(i):
			var flame := spots[i] + Vector2(0, -34)
			draw_circle(flame + Vector2(0, sin(time * 9.0 + i) * 1.5), 6, Color(1.0, 0.6, 0.15, 0.55))
			draw_circle(flame, 3, Color(1.0, 0.95, 0.6))
		for g in 3:
			var has: bool = g < gems.get(i, []).size()
			draw_circle(spots[i] + Vector2((g - 1) * 11, 34), 3.5, Color(0.3, 1.0, 0.85) if has else Color(0.25, 0.22, 0.22))
		if Levels.LEVELS[i].has("boss") and not done.has(i):
			draw_string(UI.BOLD, spots[i] + Vector2(-30, -30), "BOSS", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, UI.BLOOD)
	# Aldren stands at the furthest point reached.
	var here := spots[mini(unlocked, spots.size() - 1)] + Vector2(-34, -30 + sin(time * 4.0) * 3.0)
	draw_texture_rect_region(load("res://Sprites/sprites/knight.png"), Rect2(here - Vector2(32, 32), Vector2(64, 64)), Rect2(int(time * 5.0) % 4 * 32, 0, 32, 32))


func _landmark(a: int, at: Vector2, c: Color) -> void:
	match a:
		0:    # houses
			for i in 3:
				var x := at.x - 40 + i * 30
				draw_rect(Rect2(x, at.y, 20, 16), c.darkened(0.3))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 3, at.y), Vector2(x + 10, at.y - 12), Vector2(x + 23, at.y)]), c)
		1:    # trees
			for i in 4:
				var x := at.x - 48 + i * 30
				draw_rect(Rect2(x - 2, at.y, 4, 16), c.darkened(0.5))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 13, at.y + 3), Vector2(x, at.y - 22), Vector2(x + 13, at.y + 3)]), c)
		2:    # mine mouth
			draw_arc(at + Vector2(0, 16), 24, PI, TAU, 16, c, 6)
			draw_line(at + Vector2(-20, -10), at + Vector2(20, -10), c, 4)
		3:    # cathedral
			draw_rect(Rect2(at.x - 22, at.y - 4, 44, 24), c.darkened(0.3))
			draw_colored_polygon(PackedVector2Array([at + Vector2(-10, -4), at + Vector2(0, -30), at + Vector2(10, -4)]), c)
			draw_line(at + Vector2(0, -38), at + Vector2(0, -28), c, 2)
			draw_line(at + Vector2(-4, -35), at + Vector2(4, -35), c, 2)
		4:    # the great bell
			draw_colored_polygon(PackedVector2Array([at + Vector2(-10, -20), at + Vector2(10, -20), at + Vector2(17, 8), at + Vector2(24, 14), at + Vector2(-24, 14), at + Vector2(-17, 8)]), c)
			draw_circle(at + Vector2(0, 18), 5, c.darkened(0.4))
