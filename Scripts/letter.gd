extends Control
## The letter at the very end of the game, the highest achievement. A sealed
## cover first, then the pages. In the text, {h} is a heart, {s} a sunflower
## and [b]...[/b] is bold. Each line below is one paragraph.

signal closed
signal page_turned

const TITLE := "A Little Piece of My Heart"
const PARAGRAPHS := [
	"[b]My Dearest Love,[/b]",
	"Hey, my beautiful girl! {h}",
	"If you're reading this, congratulations! You've reached the end of my little game. But before you go, I have something much more important to tell you.",
	"I made this game for you, and I wish I could put all my feelings into it. Every little detail, every moment, and every part of it was made with you in my mind. I wanted to create something special that would make you smile, because seeing you happy is one of my favourite things in this world.",
	"I don't know if I'll ever find the perfect words to explain how much I love you. Sometimes, even saying \"I love you\" feels too small for everything I feel inside. You're so much more than just my girlfriend. You're the person I think about randomly throughout the day, the person whose presence makes everything feel a little better, and the person I wish I could hold a little longer every time we say goodbye.",
	"And there's one thing about you that I don't think I'll ever get tired of: [b]your sunflower smile.[/b] {s}",
	"God, I love that smile so much! It's one of my favourite things in the entire world. There's something so beautiful about the way you smile. It feels warm, bright, and comforting, just like a sunflower turning towards the sunlight. Even on my darkest days, the thought of that smile can bring a little sunshine into my heart. If I could, I'd collect every single smile of yours and keep them somewhere safe, just so I could look at them whenever I miss you.",
	"I hope you never stop smiling like that. And I hope I get to be one of the reasons behind that beautiful smile, again and again.",
	"I love everything about you. Your smile, your laugh, your voice, your little habits, your silly moments, your moods, and even those tiny things you probably don't notice about yourself. I love the way you make ordinary moments feel special just by being there.",
	"I want you to know that you don't have to be happy all the time around me. You don't have to pretend to be okay when you're not. You can be emotional, messy, tired, angry, quiet, or anything in between. I want to love you through all those versions of you, not just the easiest ones.",
	"I want to be there for your achievements, your failures, your dreams, and your fears. I want to listen to your endless stories, laugh at your silly jokes, annoy you for absolutely no reason, hold you when you need comfort, and remind you how beautiful you are, especially on the days you forget it yourself.",
	"I dream about a future where we grow together, build our little world, explore new places, fulfil our dreams, and collect countless memories. I want those random dates, late-night conversations, unexpected adventures, warm hugs, and peaceful moments where we don't even need words to understand each other.",
	"I know love isn't always about beautiful words and perfect moments. It's also about patience, understanding, forgiveness, effort, and choosing each other even when things aren't easy. And I want to keep choosing you. Not just when everything is beautiful, but through every chapter of our story.",
	"If I could go back and live my life all over again, I'd still want to find you. I'd still want to know you, make you laugh, fall for you, and experience this beautiful feeling of loving you.",
	"You are not just someone I want to spend my good days with. [b]You're the person I want beside me through life itself.[/b]",
	"And finally, my love, if you ever wonder how special you are to me, just remember that somewhere in this world, there's a heart that gets ridiculously happy just thinking about you, misses you in the smallest moments, and falls in love with your sunflower smile all over again, every single day.",
	"This little game might have an ending, but my love for you doesn't.",
	"[b]I love you, my princess. More than words can ever explain, more than this little game could ever show, and more than you'll probably ever realise.[/b] {h}",
	"[b]Forever yours,\nThe boy who is hopelessly in love with your sunflower smile. {s}{h}[/b]",
]

const INK := Color("4a2a34")
const TEXT_WIDTH := 300.0
const PAGE_HEIGHT := 138.0

var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var bold: Font = preload("res://Sprites/fonts/PixelOperator8-Bold.ttf")
var pages: Array = []       # each page is a list of paragraphs
var page := -1              # -1 is the sealed cover
var clock := 0.0
var body: RichTextLabel
var heart: Texture2D
var sunflower: Texture2D


func _ready() -> void:
	size = Vector2(384, 216)
	mouse_filter = Control.MOUSE_FILTER_STOP
	heart = _icon(["..KK...KK..", ".KrrK.KrrK.", "KrwrrKrrrrK", "KrrrrrrrrrK", "KrrrrrrrrrK", ".KrrrrrrrK.", "..KrrrrrK..", "...KrrrK...", "....KrK....", ".....K.....", "..........."])
	sunflower = _icon(["....gg.....", ".gg.gg.gg..", ".gggooggg..", "..goeeog...", "ggoeeeeogg.", "ggoeeeeogg.", "..goeeog...", ".gggooggg..", ".gg.gg.gg..", "....gg..l..", "....lll...."])
	_paginate()
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.position = Vector2(42, 34)
	body.size = Vector2(TEXT_WIDTH, PAGE_HEIGHT + 8)
	body.add_theme_font_override("normal_font", font)
	body.add_theme_font_override("bold_font", bold)
	body.add_theme_font_size_override("normal_font_size", 8)
	body.add_theme_font_size_override("bold_font_size", 8)
	body.add_theme_color_override("default_color", INK)
	body.add_theme_constant_override("line_separation", 2)
	add_child(body)
	_show_page()


func _icon(rows: Array) -> Texture2D:
	var colours := {"K": "5a1826", "r": "e43b44", "w": "ffffff", "g": "feae34", "o": "d99424", "e": "5a3420", "l": "3f8f4a"}
	var img := Image.create_empty(11, 11, false, Image.FORMAT_RGBA8)
	for y in 11:
		var row: String = rows[y]
		for x in mini(11, row.length()):
			if colours.has(row[x]):
				img.set_pixel(x, y, Color(colours[row[x]]))
	return ImageTexture.create_from_image(img)


## Fill each sheet with as many whole paragraphs as fit on it.
func _paginate() -> void:
	var current: Array = []
	var height := 0.0
	for paragraph in PARAGRAPHS:
		var plain: String = paragraph.replace("[b]", "").replace("[/b]", "").replace("{h}", "MM").replace("{s}", "MM")
		var face: Font = bold if paragraph.begins_with("[b]") else font
		var lines := roundi(face.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH - 6.0, 8).y / face.get_height(8))
		var tall: float = lines * (face.get_height(8) + 2.0) + 6.0
		if height + tall > PAGE_HEIGHT and not current.is_empty():
			pages.append(current)
			current = []
			height = 0.0
		current.append(paragraph)
		height += tall
	pages.append(current)


func _show_page() -> void:
	body.clear()
	body.visible = page >= 0
	if page < 0:
		return
	var first := true
	for paragraph in pages[page]:
		if not first:
			body.append_text("\n")
			body.push_font_size(4)
			body.add_text("\n")
			body.pop()
		first = false
		var rest: String = paragraph
		var strong := false
		while rest != "":
			var at := rest.length()
			var token := ""
			for t in ["{h}", "{s}", "[b]", "[/b]"]:
				var k := rest.find(t)
				if k >= 0 and k < at:
					at = k
					token = t
			if at > 0:
				if strong:
					body.push_bold()
				body.add_text(rest.substr(0, at))
				if strong:
					body.pop()
			match token:
				"{h}":
					body.add_image(heart, 11, 11)
				"{s}":
					body.add_image(sunflower, 11, 11)
				"[b]":
					strong = true
				"[/b]":
					strong = false
			rest = rest.substr(at + token.length())


func turn(step: int) -> void:
	var next := page + step
	if next >= pages.size():
		closed.emit()
		return
	next = maxi(next, 0 if page >= 0 else -1)
	if next != page:
		page = next
		_show_page()
		page_turned.emit()


## Tap the left edge to go back, anywhere else to go on.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and clock > 0.6:
		accept_event()
		turn(-1 if event.position.x < 90.0 and page > 0 else 1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance") or event.is_action_pressed("move_right"):
		turn(1)
	elif event.is_action_pressed("move_left"):
		turn(-1)
	elif event.is_action_pressed("pause"):
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _centered(y: float, text: String, color: Color, face: Font, big := 8, outline := true) -> void:
	var at := Vector2(192.0 - face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x * 0.5, y).floor()
	if outline:
		draw_string_outline(face, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 4, Color("181425"))
	draw_string(face, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _draw() -> void:
	var wide := get_viewport_rect().size.x
	var left := -global_position.x
	draw_rect(Rect2(left, 0, wide, 216), Color("2a1230"))
	for i in 6:
		draw_rect(Rect2(left, 216 - (i + 1) * 22, wide, 22), Color(0.75, 0.25, 0.4, 0.14 - i * 0.02))
	# Hearts and sunflowers drifting upwards.
	for i in 22:
		var x := left + fposmod(i * 67.0 + sin(clock * 0.7 + i) * 10.0, wide)
		var y := 226.0 - fposmod(clock * (9.0 + i % 5 * 3.0) + i * 41.0, 240.0)
		draw_texture(sunflower if i % 3 == 0 else heart, Vector2(x, y).floor(), Color(1, 1, 1, 0.55))
	if page < 0:
		_draw_cover()
	else:
		_draw_sheet()


func _draw_cover() -> void:
	_centered(26, "HIGHEST ACHIEVEMENT UNLOCKED", Color("fee761"), bold, 8)
	_centered(46, TITLE, Color("ffd0dc"), bold, 8)
	var beat := 1.0 + 0.05 * sin(clock * 4.0)
	draw_texture_rect(load("res://Scripts/art.gd").glow(), Rect2(Vector2(192, 112) - Vector2(100, 80) * beat, Vector2(200, 160) * beat), false, Color(1.0, 0.6, 0.7, 0.5))
	var r := Rect2(122, 68, 140, 90)
	draw_rect(r.grow(2), Color("181425"))
	draw_rect(r, Color("f4dfc0"))
	draw_colored_polygon(PackedVector2Array([r.position, Vector2(192, 122), Vector2(r.end.x, r.position.y)]), Color("e8c9a0"))
	draw_polyline(PackedVector2Array([Vector2(122, 158), Vector2(176, 112)]), Color("c99a70"), 1.0)
	draw_polyline(PackedVector2Array([Vector2(262, 158), Vector2(208, 112)]), Color("c99a70"), 1.0)
	draw_polyline(PackedVector2Array([r.position, Vector2(192, 122), Vector2(r.end.x, r.position.y)]), Color("8a5a40"), 1.0)
	draw_circle(Vector2(192, 121), 15.0 * beat, Color("181425"))
	draw_circle(Vector2(192, 121), 13.5 * beat, Color("c2283c"))
	draw_texture_rect(heart, Rect2(Vector2(181, 111), Vector2(22, 22)), false)
	if fmod(clock, 1.2) < 0.85:
		_centered(184, "Tap to open", Color.WHITE, font)


func _draw_sheet() -> void:
	var r := Rect2(28, 8, 328, 194)
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r.grow(2), Color("181425"))
	draw_rect(r, Color("b8743c"))
	draw_rect(r.grow(-3), Color("fbeed6"))
	draw_rect(r.grow(-7), Color("e4b98a"), false, 1.0)
	for corner in [Vector2(30, 10), Vector2(343, 10), Vector2(30, 189), Vector2(343, 189)]:
		draw_texture(sunflower, corner)
	draw_texture(heart, Vector2(46, 17))
	draw_texture(heart, Vector2(327, 17))
	_centered(27, TITLE, Color("a8324a"), bold, 8, false)
	draw_rect(Rect2(70, 30, 244, 1), Color("e4b98a"))
	var last := page == pages.size() - 1
	_centered(196, "%d / %d" % [page + 1, pages.size()], Color("8a5a40"), font, 8, false)
	var next := "Close" if last else "Next >"
	draw_string(font, Vector2(338 - font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 196), next, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("a8324a"))
	if page > 0:
		draw_string(font, Vector2(46, 196), "< Back", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("a8324a"))
