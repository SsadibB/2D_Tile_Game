extends Button
## Every ordinary button in the game. Its look follows its words: "Back" is a
## wooden sign, "Locked" is chained steel, finished things turn gold, and the
## rest are bevelled gems with an icon. A button with no words draws nothing.

const Icons := preload("res://Scripts/icons.gd")
const COIN := preload("res://Sprites/sprites/coin.png")
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")

## [rim, fill]
const LOOKS := {
	"go": ["ffd36b", "d9582e"],        # the thing you are most likely to want
	"plain": ["c98ad0", "4a3480"],
	"blue": ["7fd8f0", "2a5a9a"],
	"danger": ["ff9a8a", "a02c40"],
	"done": ["fee761", "2f7a4a"],
	"locked": ["6a7288", "2a2c40"],
}

var clock := 0.0


func _init() -> void:
	for style in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		add_theme_color_override(color, Color(0, 0, 0, 0))


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


## What this button looks like: [look, icon]
func _dress() -> Array:
	if text in ["Learned", "Equipped", "MASTERED"]:
		return ["done", "nova" if text != "Learned" else "grace"]
	if disabled:
		return ["locked", "lock"]
	if text.begins_with("Learn"):
		return ["go", "new"]
	if text.begins_with("Forge  "):
		return ["go", "forge"]
	var known := {"Equip": ["go", "edge"], "Resume": ["go", "play"], "Onward  >": ["go", "play"], "Rise again": ["go", "heart"],
		"Restart realm": ["blue", "whirl"], "Skills": ["plain", "tree"], "Forge": ["plain", "forge"], "Sun Forge": ["plain", "forge"],
		"Main menu": ["blue", "door"], "Keep my save": ["done", "grace"], "Erase and start": ["danger", "new"],
		"Skip": ["blue", "swift"], "Skip  >": ["blue", "swift"]}
	return known.get(text, ["plain", ""])


func _cut(r: Rect2, cut: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut),
		Vector2(r.end.x, r.end.y - cut), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y),
		Vector2(r.position.x, r.end.y - cut), Vector2(r.position.x, r.position.y + cut)]), color)


func _write(at: Vector2, words: String, color: Color) -> void:
	draw_string_outline(font, at.floor(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color("181425"))
	draw_string(font, at.floor(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


func _gems() -> void:
	for x in [0.0, size.x]:
		var c := Vector2(x, floorf(size.y * 0.5))
		for layer in [[5.0, Color("181425")], [4.0, Color("fee761")], [2.0, Color("e43b44")]]:
			var d: float = layer[0]
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), layer[1])


func _draw() -> void:
	if text == "":
		return
	if text == "Back":
		_sign()
		return
	var dress := _dress()
	var chosen := has_focus() and not disabled
	var down := Vector2(0, 1 if button_pressed and not disabled else 0)
	var rim := Color(LOOKS[dress[0]][0])
	var fill := Color(LOOKS[dress[0]][1])
	if chosen:
		fill = fill.lightened(0.18)
		rim = Color("fff6b0")
	var r := Rect2(down, size)
	_cut(Rect2(r.position + Vector2(1, 3), r.size), 4, Color(0, 0, 0, 0.4))
	_cut(r.grow(1), 4, Color("181425"))
	_cut(r, 4, rim)
	var inner := r.grow(-1.5)
	_cut(inner, 3, fill.darkened(0.3))
	_cut(Rect2(inner.position, Vector2(inner.size.x, floorf(inner.size.y * 0.55))), 3, fill)
	draw_rect(Rect2(inner.position + Vector2(4, 1), Vector2(inner.size.x - 8, 1)), Color(1, 1, 1, 0.3))
	if dress[0] == "locked":
		# Iron bars across it.
		for i in range(6, int(size.x) - 8, 9):
			draw_line(r.position + Vector2(i, size.y - 3), r.position + Vector2(i + 6, 3), Color(0, 0, 0, 0.25), 2.0)
	if chosen:
		var x := fposmod(clock * 80.0, size.x + 60.0) - 20.0
		for i in int(inner.size.y):
			var at := x - i * 0.6
			if at > 4.0 and at < size.x - 12.0:
				draw_rect(Rect2(at + down.x, inner.position.y + i, 7, 1), Color(1, 1, 1, 0.18))

	var mid := floorf(size.y * 0.5)
	var tone := Color("8b9bb4") if dress[0] == "locked" else Color.WHITE
	if text == "+" or text == "-":
		var c := (size * 0.5).floor() + down
		for part in [[Vector2(5, 2), Color("181425")], [Vector2(4, 1), tone]]:
			var half: Vector2 = part[0]
			draw_rect(Rect2(c - half, half * 2.0), part[1])
			if text == "+":
				draw_rect(Rect2(c - Vector2(half.y, half.x), Vector2(half.y, half.x) * 2.0), part[1])
		if chosen:
			_gems()
		return

	var words := text
	var price := ""
	if text.begins_with("Forge  "):
		words = "Forge"
		price = text.substr(7)
	elif text.begins_with("Learn ("):
		words = "Learn"
		price = text.get_slice("(", 1).get_slice(" ", 0)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var extra := 0.0
	if price != "":
		extra = font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 16.0
	var icon: String = dress[1]
	var total := wide + extra + (15.0 if icon != "" else 0.0)
	var x := floorf((size.x - total) * 0.5) + down.x
	if icon != "":
		draw_texture(Icons.tex(icon), Vector2(x, mid - 4 + down.y), Color("181425"))
		draw_texture(Icons.tex(icon), Vector2(x, mid - 5 + down.y), Color("fff4c0") if tone == Color.WHITE else tone)
		x += 15.0
	_write(Vector2(x, mid + 4 + down.y), words, tone)
	if price != "":
		# What it costs, with a coin or a skill star beside it.
		x += wide + 5.0
		if words == "Forge":
			draw_texture_rect_region(COIN, Rect2(x - 3, mid - 8 + down.y, 16, 16), Rect2(0, 0, 16, 16))
		else:
			draw_texture(Icons.tex("nova"), Vector2(x, mid - 5 + down.y), Color("2ce8f5"))
		_write(Vector2(x + 12, mid + 4 + down.y), price, Color("fee761"))
	if chosen:
		_gems()


## Back: a sign board whose left end is cut to a point, showing the way out.
func _sign() -> void:
	var chosen := has_focus()
	var push := Vector2(0, 1 if button_pressed else 0)
	var w := size.x
	var h := size.y
	var board := func(grow: float) -> PackedVector2Array:
		return Transform2D(0, push) * PackedVector2Array([Vector2(-grow, h * 0.5), Vector2(10, -grow), Vector2(w + grow, -grow),
			Vector2(w - 5 + grow, h * 0.5), Vector2(w + grow, h + grow), Vector2(10, h + grow)])
	draw_colored_polygon(Transform2D(0, Vector2(1, 3)) * (board.call(2.0) as PackedVector2Array), Color(0, 0, 0, 0.4))
	draw_colored_polygon(board.call(2.0), Color("181425"))
	draw_colored_polygon(board.call(1.0), Color("fff6b0") if chosen else Color("e4a672"))
	draw_colored_polygon(board.call(-1.0), Color("c2403c") if chosen else Color("8a4836"))
	draw_rect(Rect2(push + Vector2(11, 2), Vector2(w - 18, floorf(h * 0.35))), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(push + Vector2(12, h - 5), Vector2(w - 22, 1)), Color(0, 0, 0, 0.25))
	for nail in [Vector2(w - 8, 3), Vector2(w - 8, h - 5)]:
		draw_rect(Rect2(push + nail, Vector2(2, 2)), Color("fee761"))
	var x := floorf((w - 39.0) * 0.5) + 3.0
	draw_texture(Icons.tex("door"), push + Vector2(x - (1 if chosen and fmod(clock, 0.6) < 0.3 else 0), floorf(h * 0.5) - 5), Color("fff4c0"))
	_write(push + Vector2(x + 14, floorf(h * 0.5) + 4), "Back", Color.WHITE)
