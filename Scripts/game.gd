extends Node2D
## Game flow: main menu, story, play, pause, forge, endings and saving.

const Art := preload("res://Scripts/art.gd")
const Levels := preload("res://Scripts/levels.gd")
const World := preload("res://Scripts/world.gd")
const Audio := preload("res://Scripts/audio.gd")
const Backdrop := preload("res://Scripts/backdrop.gd")
const MenuScene := preload("res://Scripts/menu_scene.gd")
const Hud := preload("res://Scripts/hud.gd")
const Touch := preload("res://Scripts/touch.gd")
const MapView := preload("res://Scripts/map_view.gd")
const Skills := preload("res://Scripts/skills.gd")
const FancyPanel := preload("res://Scripts/fancy_panel.gd")
const ClearScreen := preload("res://Scripts/clear_screen.gd")
const Portraits := preload("res://Scripts/portraits.gd")

## Forge wares: id, name, description, price per level.
const WARES := [
	["tier", "Dawnbrand edge", "More damage, longer reach", [60, 150, 300]],
	["heart", "Heart vessel", "+1 maximum heart", [50, 110, 200]],
	["energy", "Sun flask", "+25 Sunfire energy", [40, 90]],
]

## Keyboard instructions in the story, reworded for fingers.
const TOUCH_WORDS := [
	["A/D move, SPACE jump, E read and use.", "Arrows run, the big arrow jumps, E reads and uses."],
	["Press H for a hint.", "Tap ? for a hint."],
	["Press R to rewind.", "Tap the loop arrow to rewind."],
	["J or left click to slash. Hold W to slash upward.", "Tap the sword to slash. Hold the small arrow to slash upward."],
	["K or SHIFT to dash.", "Tap the wind button to dash."],
	["L or right click throws fire.", "Tap the flame to throw fire."],
	["In mid-air hold S and press J.", "In mid-air, tap the down arrow."],
	["Press L.", "Tap the flame."],
	[" with E and", " and"],
	[" (E)", ""],
]

var save_path := "user://dawnbrand.cfg"
var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var bold: Font = preload("res://Sprites/fonts/PixelOperator8-Bold.ttf")

var audio: Audio
var backdrop: Backdrop
var menu_scene: MenuScene
var world: World
var ui: CanvasLayer
var hud: Hud
var overlay: Control
var fade: ColorRect
var touch: Touch
var touch_mode := false

var mode := "menu"        # menu, story, play, dialog, pause, dead, clear
var level := 0
var unlocked := 0
var standing := -1        # the realm Sadib stands on in the map
var coins := 0
var bought := {"tier": 0, "heart": 0, "energy": 0}
var shards := {}          # level -> Array of shard ids
var skills := {}          # skill id -> true
var ultimate := ""
var best := {}            # level -> seconds
var options := {"music": 0.6, "sfx": 0.8, "touch": "auto"}
var level_time := 0.0

var lines: Array = []
var line_index := 0
var typed := 0.0
var speaker_label: Label
var text_label: Label
var portrait: TextureRect
var after_lines: Callable


func _ready() -> void:
	# The level shown in the editor view is only a preview.
	if has_node("EditorPreview"):
		$EditorPreview.free()
	_setup_input()
	audio = Audio.new()
	add_child(audio)
	_load()
	audio.music_volume = options.music
	audio.sfx_volume = options.sfx
	audio.apply_volume()
	var back := CanvasLayer.new()
	back.layer = -5
	add_child(back)
	backdrop = Backdrop.new()
	back.add_child(backdrop)
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	hud = Hud.new()
	hud.size = Vector2(384, 216)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	touch = Touch.new()
	touch.size = Vector2(384, 216)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch.visible = false
	ui.add_child(touch)
	overlay = Control.new()
	overlay.size = Vector2(384, 216)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)
	fade = ColorRect.new()
	fade.size = Vector2(384, 216)
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	get_tree().quit_on_go_back = false
	_apply_touch()
	get_viewport().size_changed.connect(_layout)
	_layout()
	show_menu()
	if get_tree().current_scene == self:
		_studio_intro()


## Phones are wider than 16:9, so the picture grows sideways to fill them.
func _fit_screen() -> void:
	if not OS.has_feature("mobile"):
		return
	var window := get_window()
	var screen := Vector2(DisplayServer.window_get_size())
	var wide := screen.y > 0 and screen.x / screen.y > 16.0 / 9.0
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if wide else Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func _layout() -> void:
	var w := get_viewport().get_visible_rect().size.x
	hud.size = Vector2(w, 216)
	touch.size = Vector2(w, 216)
	fade.size = Vector2(w, 216)
	# Menus are designed 384 wide and stay centred.
	overlay.position = Vector2(floorf((w - 384.0) * 0.5), 0)
	for child in overlay.get_children():
		if child.has_meta("shade"):
			child.position.x = -overlay.position.x
			child.size.x = w


func _apply_touch() -> void:
	touch_mode = options.touch == "on" or (options.touch == "auto" and (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()))
	hud.touch = touch_mode
	_fit_screen()
	# A finger also counts as a mouse click, which must not swing the sword.
	for pair in [["attack", MOUSE_BUTTON_LEFT], ["fire", MOUSE_BUTTON_RIGHT]]:
		for ev in InputMap.action_get_events(pair[0]):
			if ev is InputEventMouseButton:
				InputMap.action_erase_event(pair[0], ev)
		if not touch_mode:
			var click := InputEventMouseButton.new()
			click.button_index = pair[1]
			InputMap.action_add_event(pair[0], click)


func _setup_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE, KEY_W, KEY_UP], "attack": [KEY_J, KEY_X],
		"dash": [KEY_K, KEY_SHIFT, KEY_C], "fire": [KEY_L, KEY_V],
		"interact": [KEY_E], "rewind": [KEY_R], "hint": [KEY_H],
		"pause": [KEY_ESCAPE, KEY_P], "ultimate": [KEY_Q, KEY_I], "advance": [KEY_ENTER, KEY_SPACE, KEY_E, KEY_J],
	}
	var pads := {"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "dash": JOY_BUTTON_B, "fire": JOY_BUTTON_Y,
		"interact": JOY_BUTTON_RIGHT_SHOULDER, "rewind": JOY_BUTTON_LEFT_SHOULDER, "hint": JOY_BUTTON_BACK,
		"pause": JOY_BUTTON_START, "ultimate": JOY_BUTTON_RIGHT_STICK, "advance": JOY_BUTTON_A, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
		"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT}
	for action in binds:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.4)
		for key in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		if pads.has(action):
			var btn := InputEventJoypadButton.new()
			btn.button_index = pads[action]
			InputMap.action_add_event(action, btn)
	for pair in [["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
			["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]:
		var stick := InputEventJoypadMotion.new()
		stick.axis = pair[1]
		stick.axis_value = pair[2]
		InputMap.action_add_event(pair[0], stick)


# ---------------------------------------------------------------- widgets

func _clear(shade := 0.0) -> void:
	hud.visible = true
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	if shade > 0.0:
		var bg := ColorRect.new()
		bg.set_meta("shade", true)
		bg.color = Color(0.03, 0.02, 0.08, shade)
		bg.position.x = -overlay.position.x
		bg.size = Vector2(get_viewport().get_visible_rect().size.x, 216)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(bg)


func _label(text: String, at: Vector2, width: float, color := Color.WHITE, centered := true, size := 8, use_font: Font = null, parent: Control = null) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", use_font if use_font else font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("181425"))
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_constant_override("line_spacing", 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = at
	l.size = Vector2(width, 0)
	l.text = text
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(parent if parent else overlay).add_child(l)
	return l


func _panel(rect: Rect2) -> Control:
	var p := FancyPanel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = rect.position
	p.size = rect.size
	overlay.add_child(p)
	return p


func _button(text: String, at: Vector2, width: float, action: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.position = at
	b.size = Vector2(width, 17)
	b.disabled = not enabled
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 8)
	var styles := {
		"normal": Art.frame(Color(0.2, 0.16, 0.38, 0.94), Color("8a5a9c"), Color("d09ac8")),
		"hover": Art.frame(Color("c2602e"), Color("feae34"), Color("fff6b0")),
		"pressed": Art.frame(Color("8a3a2c"), Color("feae34"), Color("fee761")),
		"disabled": Art.frame(Color("22202f"), Color("3a3a4a"), Color("4a4a5a")),
	}
	for s in styles:
		styles[s].set_content_margin_all(3)
		b.add_theme_stylebox_override(s, styles[s])
	var focus := Art.frame(Color(0, 0, 0, 0), Color("fee761"), Color.WHITE)
	focus.draw_center = false
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_color", Color("ead4aa"))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("6a6a7a"))
	b.pressed.connect(func():
		audio.play("tap")
		action.call())
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	# Gems mark the chosen button.
	b.draw.connect(func():
		if not b.has_focus() or b.text == "":
			return
		for x in [0.0, b.size.x]:
			var c := Vector2(x, floorf(b.size.y * 0.5))
			for layer in [[5.0, Color("181425")], [4.0, Color("fee761")], [2.0, Color("e43b44")]]:
				var d: float = layer[0]
				b.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), layer[1]))
	overlay.add_child(b)
	return b


func _fade_in() -> void:
	fade.color = Color(0.02, 0.01, 0.05, 1.0)
	create_tween().tween_property(fade, "color:a", 0.0, 0.45)


# ---------------------------------------------------------------- menus

func _close_world() -> void:
	if world:
		remove_child(world)
		world.queue_free()
		world = null
	hud.world = null
	touch.world = null


func _menu_picture() -> void:
	_close_world()
	backdrop.theme = "menu"
	backdrop.scroll = Vector2.ZERO
	if menu_scene == null:
		menu_scene = load("res://Scenes/main_menu.tscn").instantiate()
		add_child(menu_scene)


func _drop_picture() -> void:
	if menu_scene:
		menu_scene.queue_free()
		menu_scene = null


## "Nakama Studio presents", fading into the menu. A tap or key skips it.
func _studio_intro() -> void:
	var card := ColorRect.new()
	card.color = Color("100c24")
	card.position = Vector2(-overlay.position.x, 0)
	card.size = Vector2(get_viewport().get_visible_rect().size.x, 216)
	var holder := Control.new()
	holder.size = card.size
	card.add_child(holder)
	ui.add_child(card)
	card.position = Vector2.ZERO
	var w := card.size.x
	_label("NAKAMA STUDIO", Vector2(0, 88), w, Color("fee761"), true, 16, bold, holder)
	_label("presents", Vector2(0, 116), w, Color("c0cbdc"), true, 8, null, holder)
	_label("A game by Md. Samirul Islam", Vector2(0, 140), w, Color.WHITE, true, 8, null, holder)
	holder.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(holder, "modulate:a", 1.0, 0.5)
	tween.tween_interval(1.4)
	tween.tween_property(card, "modulate:a", 0.0, 0.5)
	tween.tween_callback(card.queue_free)
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			tween.kill()
			card.queue_free())


func show_menu() -> void:
	mode = "menu"
	_menu_picture()
	menu_scene.show_logo = true
	_clear()
	_label("~ the sword that remembers the sun ~", Vector2(0, 60), 384, Color("fff4c0"))
	_label("A NAKAMA STUDIO GAME", Vector2(68, 189), 200, Color("fee761"))
	_label("by Md. Samirul Islam", Vector2(68, 202), 200, Color("fff4c0"))
	var rows: Array = []
	if unlocked > 0:
		rows.append(["Continue", func(): begin_level(mini(unlocked, Levels.count() - 1))])
	rows.append_array([["New Game", new_game], ["World Map", show_realms], ["Skills", func(): show_skills(show_menu)], ["Sun Forge", func(): show_forge(show_menu)],
		["How to Play", show_help], ["Options", show_options]])
	if not OS.has_feature("mobile"):
		rows.append(["Quit", func(): get_tree().quit()])
	var y := 70.0 + (8 - rows.size()) * 8.0
	var first: Button = null
	for i in rows.size():
		var b := _button(rows[i][0], Vector2(262, y + i * 18), 108, rows[i][1])
		# The buttons slide in one after another.
		b.position.x = 400
		create_tween().tween_property(b, "position:x", 262.0, 0.35).set_delay(i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if not first:
			first = b
	first.grab_focus()


func new_game() -> void:
	if unlocked > 0 and mode != "confirm":
		mode = "confirm"
		_clear(0.65)
		_panel(Rect2(72, 60, 240, 100))
		_label("Start over?\nYour saved progress will be erased.", Vector2(80, 72), 224, Color("fee761"))
		_button("Keep my save", Vector2(132, 108), 120, show_menu).grab_focus()
		_button("Erase and start", Vector2(132, 130), 120, new_game)
		return
	unlocked = 0
	standing = -1
	coins = 0
	bought = {"tier": 0, "heart": 0, "energy": 0}
	shards = {}
	best = {}
	skills = {}
	ultimate = ""
	_save()
	play_lines(Levels.PROLOGUE, func(): begin_level(0))


## The world map, ten realms to a page. Opens on the newest realm by default.
func show_realms(page := -1, travel_to := -1) -> void:
	mode = "map"
	_drop_picture()
	_close_world()
	_clear()
	var map := MapView.new()
	map.unlocked = unlocked
	var per := MapView.SPOTS.size()
	var pages := ceili(Levels.count() / float(per))
	var newest := mini(unlocked, Levels.count() - 1)
	if standing < 0:
		standing = newest
	if page < 0:
		page = floori((travel_to if travel_to >= 0 else standing) / float(per))
	var first := page * per
	map.page = page
	map.selected = clampi(newest, first, mini(first + per, Levels.count()) - 1)
	map.themes = range(Levels.count()).map(func(i): return Levels.build(i).theme)
	# Sadib starts where he stood, or walks in from the side of a new page.
	var last := mini(first + per, Levels.count()) - 1
	if standing < first:
		map.walker = -0.6 if travel_to >= 0 else 0.0
	else:
		map.walker = mini(standing, last) - first
	map.goal = map.walker
	overlay.add_child(map)
	_panel(Rect2(92, 4, 200, 26))
	_label("WORLD MAP", Vector2(92, 9), 200, Color("fee761"), true, 16, bold)
	var caption := _label("", Vector2(0, 33), 384, Color.WHITE)
	var describe := func(i: int):
		map.selected = i
		var time: String = "   Best %d:%02d" % [best[i] / 60, best[i] % 60] if best.has(i) else ""
		var note: String = "Shards %d/3%s" % [shards.get(i, []).size(), time] if i <= unlocked else "LOCKED"
		caption.text = "%d. %s   %s" % [i + 1, Levels.build(i).title, note]
	var buttons: Array = []
	for i in range(first, mini(first + per, Levels.count())):
		var spot: Vector2 = MapView.SPOTS[i - first]
		var b := _button("", spot - Vector2(26, 30), 48, _map_pick.bind(map, i))
		b.size = Vector2(52, 54)
		for style in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		b.focus_entered.connect(describe.bind(i))
		buttons.append(b)
	if travel_to >= 0:
		_travel(map, travel_to, buttons)
		return
	_button("Back", Vector2(6, 6), 60, show_menu)
	_button("<", Vector2(320, 6), 26, show_realms.bind(page - 1), page > 0)
	_button(">", Vector2(350, 6), 26, show_realms.bind(page + 1), page < pages - 1)
	describe.call(map.selected)
	buttons[map.selected - first].grab_focus()


## A realm was clicked: hurry there if it is open, or stop short and say why.
func _map_pick(map: MapView, i: int) -> void:
	var first := map.page * MapView.SPOTS.size()
	for link in map.arrived.get_connections():
		map.arrived.disconnect(link.callable)
	_clear_notice()
	map.selected = i
	if i <= unlocked:
		var enter := func():
			standing = i
			begin_level(i)
		if is_equal_approx(map.walker, i - first):
			enter.call()
		else:
			map.arrived.connect(enter, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
			map.walk_to(i - first)
		return
	# As far as the last open realm, plus a few steps along the dark road.
	var open := unlocked - first
	var place := -0.45 if open < 0 else minf(open + 0.4, i - first)
	var refuse := func():
		if unlocked >= first:
			standing = unlocked
		map.facing = 1.0
		_locked_notice()
	if is_equal_approx(map.walker, place):
		refuse.call()
	else:
		map.arrived.connect(refuse, CONNECT_ONE_SHOT)
		map.walk_to(place)


func _clear_notice() -> void:
	for child in overlay.get_children():
		if child.has_meta("notice"):
			overlay.remove_child(child)
			child.queue_free()


func _locked_notice() -> void:
	_clear_notice()
	audio.play("hurt")
	var holder := Control.new()
	holder.set_meta("notice", true)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.pivot_offset = Vector2(192, 118)
	holder.scale = Vector2(0.6, 0.6)
	overlay.add_child(holder)
	var box := FancyPanel.new()
	box.position = Vector2(62, 90)
	box.size = Vector2(260, 58)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)
	_label("THIS REALM IS LOCKED", Vector2(62, 99), 260, Color("ff6f7a"), true, 8, bold, holder)
	_label("Complete the previous one to unlock it.\nNext to clear: realm %d" % (unlocked + 1), Vector2(68, 116), 248, Color.WHITE, true, 8, null, holder)
	var tween := holder.create_tween()
	tween.tween_property(holder, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.2)
	tween.tween_property(holder, "modulate:a", 0.0, 0.3)
	tween.tween_callback(holder.queue_free)


## Between realms: watch Sadib cross to the next one, then its story begins.
func _travel(map: MapView, to: int, buttons: Array) -> void:
	for b in buttons:
		b.disabled = true
	var arrive := func():
		standing = to
		begin_level(to)
	_button("Skip  >", Vector2(312, 6), 64, arrive).grab_focus()
	map.selected = to
	var first := map.page * MapView.SPOTS.size()
	var tween := map.create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(func():
		map.arrived.connect(func():
			var rest := map.create_tween()
			rest.tween_interval(0.45)
			rest.tween_callback(arrive), CONNECT_ONE_SHOT)
		map.walk_to(to - first))


func show_forge(back: Callable) -> void:
	_clear(0.55)
	_panel(Rect2(30, 14, 324, 188))
	_label("THE SUN FORGE", Vector2(30, 24), 324, Color("fee761"), true, 16, bold)
	_label("Your coins: %d" % coins, Vector2(30, 44), 324, Color("feae34"))
	var sword := TextureRect.new()
	sword.texture = Art.sword(bought.tier)
	sword.position = Vector2(52, 24)
	sword.scale = Vector2(2, 2)
	overlay.add_child(sword)
	var first: Button = null
	var y := 60.0
	for w in WARES:
		var id: String = w[0]
		var have: int = bought[id]
		var prices: Array = w[3]
		var maxed := have >= prices.size()
		_label("%s  %d/%d" % [w[1], have, prices.size()], Vector2(44, y), 210, Color.WHITE, false)
		_label(w[2], Vector2(44, y + 13), 210, Color("8b9bb4"), false)
		var b := _button("MAX" if maxed else "%d coins" % prices[have], Vector2(256, y + 2), 84, func():
			coins -= prices[have]
			bought[id] += 1
			_save()
			audio.play("power_up")
			show_forge(back), not maxed and coins >= (0 if maxed else prices[have]))
		if not b.disabled and not first:
			first = b
		y += 36
	var done := _button("Back", Vector2(148, 176), 88, back)
	(first if first else done).grab_focus()


## Skill points come from clearing realms and gathering shards.
func skill_points() -> int:
	var total := 0
	for key in shards:
		total += shards[key].size()
	return maxi(0, 2 + best.size() + floori(total / 2.0) - Skills.spent(skills))


func show_skills(back: Callable, chosen := "upper") -> void:
	_clear(0.7)
	_panel(Rect2(6, 4, 372, 208))
	_label("SKILLS OF THE DAWN", Vector2(6, 11), 372, Color("fee761"), true, 16, bold)
	_label("Skill points: %d" % skill_points(), Vector2(6, 31), 372, Color("2ce8f5"))
	var focus: Button = null
	for column in Skills.BRANCHES.size():
		var branch: Array = Skills.BRANCHES[column]
		var x := 16.0 + column * 120.0
		_label(branch[0], Vector2(x, 44), 112, Color(branch[1]))
		for row in branch[2].size():
			var id: String = branch[2][row][0]
			var mark := str(branch[2][row][2])
			if skills.has(id):
				mark = "ON" if ultimate == id else ("USE" if id in Skills.ULTIMATES else "OK")
			var short: String = "Grace" if id == "grace" else branch[2][row][1]
			var b := _button("%s  %s" % [short, mark], Vector2(x, 55 + row * 21), 112, show_skills.bind(back, id))
			if skills.has(id):
				b.add_theme_color_override("font_color", Color(branch[1]))
			if id == chosen:
				focus = b
	var info := Skills.info(chosen)
	_label("%s: %s" % [info[1], info[3]], Vector2(18, 154), 348, Color.WHITE)
	var owned := skills.has(chosen)
	var text := "Learn (%d points)" % info[2]
	var can: bool = skill_points() >= info[2]
	if owned:
		text = "Learned"
		can = chosen in Skills.ULTIMATES and ultimate != chosen
		if chosen in Skills.ULTIMATES:
			text = "Equipped" if ultimate == chosen else "Equip"
	var act := _button(text, Vector2(92, 188), 112, func():
		if not skills.has(chosen):
			skills[chosen] = true
			audio.play("power_up")
		if chosen in Skills.ULTIMATES:
			ultimate = chosen
		_save()
		show_skills(back, chosen), can)
	var done := _button("Back", Vector2(212, 188), 80, back)
	(act if can else (focus if focus else done)).grab_focus()


func show_help() -> void:
	_clear(0.55)
	_panel(Rect2(18, 8, 348, 200))
	_label("HOW TO PLAY", Vector2(18, 17), 348, Color("fee761"), true, 16, bold)
	var rows := [["A / D", "Run"], ["SPACE", "Jump (again in air with Sky Wings)"], ["J / click", "Slash. Hold W to slash up"],
		["K / SHIFT", "Gale Dash"], ["L / r-click", "Sunfire"], ["air S + J", "Star Slam"], ["E", "Read, talk, ring, pull"],
		["H / R", "Puzzle hint / rewind to flag"], ["Q", "Ultimate (learn it in Skills)"], ["ESC / F11", "Pause / Fullscreen"]]
	if touch_mode:
		rows = [["< >", "Run. Slide your thumb to turn"], ["big arrow", "Jump (again in air with Sky Wings)"],
			["sword", "Slash. Hold the small arrow to aim up"], ["wind lines", "Gale Dash"], ["flame", "Sunfire"],
			["down arrow", "Star Slam, while in the air"], ["E", "Appears when you can use something"],
			["? / loop", "Puzzle hint / rewind to flag"], ["star", "Ultimate (learn it in Skills)"], ["II", "Pause"]]
	for i in rows.size():
		_label(rows[i][0], Vector2(32, 37 + i * 13), 100, Color("2ce8f5"), false)
		_label(rows[i][1], Vector2(128, 37 + i * 13), 232, Color.WHITE, false)
	_button("Back", Vector2(148, 180), 88, show_menu).grab_focus()


func show_options() -> void:
	_clear(0.55)
	_panel(Rect2(72, 28, 240, 164))
	_label("OPTIONS", Vector2(72, 38), 240, Color("fee761"), true, 16, bold)
	var y := 60.0
	var first: Button = null
	for key in ["music", "sfx"]:
		var caption: String = "Music" if key == "music" else "Sounds"
		var b := _button("%s: %d%%" % [caption, roundi(options[key] * 100)], Vector2(112, y), 160, func():
			options[key] = 0.0 if options[key] > 0.95 else snappedf(options[key] + 0.2, 0.2)
			audio.music_volume = options.music
			audio.sfx_volume = options.sfx
			audio.apply_volume()
			_save()
			show_options())
		if not first:
			first = b
		y += 21
	_button("Touch controls: %s" % options.touch.to_upper(), Vector2(112, y), 160, func():
		options.touch = {"auto": "on", "on": "off", "off": "auto"}[options.touch]
		_apply_touch()
		_save()
		show_options())
	_button("Toggle fullscreen", Vector2(112, y + 21), 160, _toggle_fullscreen)
	_button("Back", Vector2(148, 164), 88, show_menu)
	first.grab_focus()


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


# ---------------------------------------------------------------- story and dialogue

## Full screen story telling between realms.
func play_lines(text_lines: Array, done: Callable) -> void:
	mode = "story"
	_menu_picture()
	menu_scene.show_logo = false
	_clear(0.45)
	_dialog_box(text_lines, done)


func _dialog_box(text_lines: Array, done: Callable) -> void:
	lines = text_lines
	after_lines = done
	line_index = 0
	# Talking in the world sits at the top, so the hero stays in view.
	var top := 34.0 if mode == "dialog" else 134.0
	_panel(Rect2(8, top, 368, 76))
	speaker_label = _label("", Vector2(18, top + 9), 280, Color("fee761"), false)
	text_label = _label("", Vector2(18, top + 23), 348, Color.WHITE, false)
	portrait = TextureRect.new()
	portrait.position = Vector2(16, top + 8)
	portrait.scale = Vector2(3, 3)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(portrait)
	if touch_mode:
		_label("TAP >", Vector2(312, top + 62), 56, Color("8b9bb4"), false)
		_button("Skip", Vector2(318, top + 79 if mode == "dialog" else top - 20), 58, func(): after_lines.call())
	else:
		_label("ENTER >   ESC skip", Vector2(214, top + 62), 156, Color("8b9bb4"), false)
	_show_line()


func _show_line() -> void:
	speaker_label.text = lines[line_index][0]
	var face := Portraits.face(lines[line_index][0])
	portrait.texture = face
	portrait.size = Vector2(20, 20)
	var indent := 84.0 if face else 18.0
	speaker_label.position.x = indent
	text_label.position.x = indent
	text_label.size.x = 366.0 - indent
	var words: String = lines[line_index][1]
	if touch_mode:
		for pair in TOUCH_WORDS:
			words = words.replace(pair[0], pair[1])
	text_label.text = words
	text_label.visible_characters = 0
	typed = 0.0


func _advance() -> void:
	if text_label.visible_characters < text_label.text.length():
		typed = 100000.0
		return
	line_index += 1
	if line_index >= lines.size():
		after_lines.call()
	else:
		audio.play("tap")
		_show_line()


func _on_dialog(text_lines: Array) -> void:
	mode = "dialog"
	_freeze.call_deferred(true)
	_clear()
	_dialog_box(text_lines, _resume)


# ---------------------------------------------------------------- play

func _stats() -> Dictionary:
	var owned: Array = Levels.POWERS.slice(0, level)
	return {"powers": owned, "skills": skills, "ultimate": ultimate, "tier": bought.tier, "max_hearts": 4 + bought.heart,
		"max_energy": 100.0 + bought.energy * 25.0, "shards": shards.get(level, [])}


func begin_level(i: int) -> void:
	level = i
	var data := Levels.build(i)
	var intro: Array = [["", "REALM %d\n%s" % [i + 1, data.title]]] + data.intro
	play_lines(intro, func(): start_level(i))


func start_level(i: int) -> void:
	level = i
	_drop_picture()
	_close_world()
	_clear()
	var data := Levels.build(i)
	data.had_shards = shards.get(i, []).size()
	world = World.new()
	add_child(world)
	world.setup(data, _stats())
	world.sound.connect(audio.play)
	world.toast.connect(hud.say)
	world.dialog.connect(_on_dialog)
	world.completed.connect(_on_completed, CONNECT_DEFERRED)
	world.died.connect(_on_died, CONNECT_DEFERRED)
	world.power_gained.connect(_on_power)
	backdrop.theme = data.theme
	hud.world = world
	touch.world = world
	hud.coins_before = coins
	hud.goal_time = 4.0
	hud.toast_time = 0.0
	level_time = 0.0
	mode = "play"
	_fade_in()


func _on_power(power: String) -> void:
	hud.say("%s unlocked!" % Levels.POWER_INFO[power][0], 4.0)


func _freeze(value: bool) -> void:
	if world:
		world.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT


func _resume() -> void:
	# Forge purchases made while paused take effect at once.
	if world:
		var stats := _stats()
		world.player.tier = stats.tier
		world.player.max_energy = stats.max_energy
		world.player.skills = stats.skills
		world.player.ultimate = stats.ultimate
		world.hearts += maxi(0, stats.max_hearts - world.max_hearts)
		world.max_hearts = stats.max_hearts
	_clear()
	mode = "play"
	_freeze(false)


func show_pause() -> void:
	mode = "pause"
	_freeze(true)
	_clear(0.6)
	_panel(Rect2(112, 30, 160, 160))
	_label("PAUSED", Vector2(112, 42), 160, Color("fee761"), true, 16, bold)
	_button("Resume", Vector2(132, 68), 120, _resume).grab_focus()
	_button("Restart realm", Vector2(132, 90), 120, func(): start_level(level))
	_button("Skills", Vector2(132, 112), 120, func(): show_skills(show_pause))
	_button("Forge", Vector2(132, 134), 120, func(): show_forge(show_pause))
	_button("Main menu", Vector2(132, 156), 120, show_menu)


func _on_died() -> void:
	mode = "dead"
	_freeze(true)
	_clear(0.7)
	_panel(Rect2(68, 44, 248, 116))
	_label("THE DARK TAKES YOU", Vector2(0, 56), 384, Color("e43b44"), true, 16, bold)
	_label("Dawnbrand is not done with you yet.", Vector2(0, 84), 384, Color("c0cbdc"))
	_button("Rise again", Vector2(132, 110), 120, func():
		_freeze(false)
		world.revive()
		_resume()).grab_focus()
	_button("Main menu", Vector2(132, 130), 120, show_menu)


func _on_completed() -> void:
	audio.play("solve")
	var earned: int = world.coins
	var got: Array = shards.get(level, []).duplicate()
	for id in world.shards_found:
		if not id in got:
			got.append(id)
	shards[level] = got
	coins += earned
	var seconds := int(level_time)
	var before := skill_points()
	best[level] = mini(best.get(level, seconds), seconds)
	unlocked = maxi(unlocked, mini(level + 1, Levels.count() - 1))
	_save()
	_show_clear(earned, got.size(), seconds, skill_points() - before)


func _show_clear(earned: int, got: int, seconds: int, points: int) -> void:
	mode = "clear"
	_freeze(true)
	_clear(0.8)
	var screen := ClearScreen.new()
	screen.realm = Levels.build(level).title
	screen.coins = earned
	screen.shards = got
	screen.seconds = seconds
	screen.points = points
	hud.goal_time = 0.0
	hud.toast_time = 0.0
	hud.visible = false
	screen.rank = "S" if got == 3 and seconds < 300 else ("A" if got == 3 else ("B" if got >= 1 else "C"))
	overlay.add_child(screen)
	var on := func():
		if level + 1 < Levels.count():
			standing = level
			show_realms(-1, level + 1)
		else:
			_ending()
	_button("Onward  >", Vector2(132, 172), 120, on).grab_focus()
	var again := func(): _show_clear(earned, got, seconds, points)
	_button("Skills", Vector2(72, 194), 116, func(): show_skills(again))
	_button("Sun Forge", Vector2(196, 194), 116, func(): show_forge(again))


func _ending() -> void:
	var total := 0
	for key in shards:
		total += shards[key].size()
	var tail: Array = Levels.ENDING_TRUE if total >= Levels.count() * 3 else Levels.ENDING_PLAIN
	play_lines(Levels.ENDING + tail, show_menu)


# ---------------------------------------------------------------- loop

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F11:
		_toggle_fullscreen()
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	match mode:
		"story", "dialog":
			if event.is_action_pressed("pause"):
				after_lines.call()
			elif event.is_action_pressed("advance") or click:
				_advance()
			else:
				return
			get_viewport().set_input_as_handled()
		"play":
			if event.is_action_pressed("pause"):
				show_pause()
			elif event.is_action_pressed("hint"):
				hud.say("")
				_on_dialog([["SOL", world.hint()]])
			elif event.is_action_pressed("rewind"):
				world.rewind()
				hud.say("Rewound")
		"pause":
			if event.is_action_pressed("pause"):
				_resume()


## Android's back button, and leaving the app, pause the game.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		match mode:
			"play":
				show_pause()
			"pause":
				_resume()
			"story", "dialog":
				after_lines.call()
			"menu":
				get_tree().quit()
			"map":
				show_menu()
	elif what == NOTIFICATION_APPLICATION_PAUSED and mode == "play":
		show_pause()


func _process(delta: float) -> void:
	var playing := touch_mode and mode == "play"
	if touch.visible and not playing:
		touch.release_all()
	touch.visible = playing
	if mode in ["story", "dialog"] and is_instance_valid(text_label):
		typed += delta * 55.0
		text_label.visible_characters = mini(int(typed), text_label.text.length())
	if world and world.camera:
		backdrop.scroll = Vector2(world.camera.get_screen_center_position().x, 0)
	if mode == "play":
		level_time += delta
		if world.hitstop > 0.0:
			world.hitstop -= delta
			Engine.time_scale = 0.15
		else:
			Engine.time_scale = 1.0
	else:
		Engine.time_scale = 1.0


# ---------------------------------------------------------------- saving

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	unlocked = clampi(cfg.get_value("save", "unlocked", 0), 0, Levels.count() - 1)
	coins = cfg.get_value("save", "coins", 0)
	bought.merge(cfg.get_value("save", "bought", {}), true)
	shards = cfg.get_value("save", "shards", {})
	best = cfg.get_value("save", "best", {})
	options.merge(cfg.get_value("save", "options", {}), true)
	skills = cfg.get_value("save", "skills", {})
	ultimate = cfg.get_value("save", "ultimate", "")


func _save() -> void:
	var cfg := ConfigFile.new()
	for pair in [["unlocked", unlocked], ["coins", coins], ["bought", bought], ["shards", shards], ["best", best], ["options", options], ["skills", skills], ["ultimate", ultimate]]:
		cfg.set_value("save", pair[0], pair[1])
	cfg.save(save_path)
