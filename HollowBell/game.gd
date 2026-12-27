extends Node2D
## Game flow: title, story, world map, shop, tutorials, levels and endings.

const Story := preload("story.gd")
const Levels := preload("levels.gd")
const World := preload("world.gd")
const Audio := preload("audio.gd")
const MapView := preload("mapview.gd")
const Touch := preload("touch.gd")
const UI := preload("ui.gd")
const Art := preload("art.gd")
const SAVE := "user://hollow_bell_v2.cfg"

const SHOP := [
	{"id": "hearts", "name": "Iron Heart", "text": "+1 life", "max": 3, "cost": [120, 260, 450], "money": "coins"},
	{"id": "damage", "name": "Whetstone", "text": "Sword and bolt hit harder", "max": 2, "cost": [6, 12], "money": "gems"},
	{"id": "oil", "name": "Deep Lamp", "text": "+35 lamp oil", "max": 3, "cost": [80, 160, 300], "money": "coins"},
	{"id": "magnet", "name": "Grave Magnet", "text": "Coins fly to you", "max": 2, "cost": [3, 7], "money": "gems"},
]

var audio: Node
var world: Node2D
var level := 0
var unlocked := 0
var done := {}
var pages := {}
var gems := {}          # level -> Array of gem ids
var coins := 0
var gems_spent := 0
var upgrades := {}
var seen := {}          # powers whose tutorial has been shown
var touch_on := false
var sound_on := true
var hero := "knight"
var heroes := {"knight": true}
var hud_hearts: HBoxContainer

var darkness: CanvasModulate
var ui: CanvasLayer
var hud: Control
var overlay: Control
var touch: Control
var fear_rect: ColorRect
var hud_stats: Label
var hud_goal: Label
var hud_msg: Label
var boss_box: Control
var boss_name: Label
var boss_bar: ProgressBar
var oil_bar: ProgressBar
var mind_bar: ProgressBar

var mode := "menu"        # menu, story, play, pause, card, dead
var lines: Array = []
var line_index := 0
var typed := 0.0
var story_label: Label
var after_story: Callable
var shake_amount := 0.0
var msg_time := 0.0
var scare_time := 25.0
var banked := 0           # coins of this level already added to the purse


func _ready() -> void:
	var music := get_node_or_null("/root/Music")
	if music:
		music.stop()
	touch_on = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_setup_input()
	_load()
	audio = Audio.new()
	add_child(audio)
	AudioServer.set_bus_mute(0, not sound_on)
	darkness = CanvasModulate.new()
	add_child(darkness)
	_build_ui()
	show_title()


func _setup_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE, KEY_W, KEY_UP], "roll": [KEY_SHIFT, KEY_K], "attack": [KEY_J, KEY_X],
		"bolt": [KEY_L, KEY_C], "slam": [], "interact": [KEY_E], "shutter": [KEY_F], "flare": [KEY_Q],
		"pause": [KEY_ESCAPE, KEY_P], "advance": [KEY_ENTER, KEY_SPACE, KEY_E],
	}
	var pads := {"jump": JOY_BUTTON_A, "roll": JOY_BUTTON_B, "attack": JOY_BUTTON_X, "interact": JOY_BUTTON_DPAD_UP,
		"bolt": JOY_BUTTON_Y, "flare": JOY_BUTTON_RIGHT_SHOULDER, "shutter": JOY_BUTTON_LEFT_SHOULDER,
		"pause": JOY_BUTTON_START, "advance": JOY_BUTTON_A, "down": JOY_BUTTON_DPAD_DOWN,
		"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT}
	for action in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		if pads.has(action):
			var btn := InputEventJoypadButton.new()
			btn.button_index = pads[action]
			InputMap.action_add_event(action, btn)
	for pair in [["move_left", -1.0], ["move_right", 1.0]]:
		var stick := InputEventJoypadMotion.new()
		stick.axis = JOY_AXIS_LEFT_X
		stick.axis_value = pair[1]
		InputMap.action_add_event(pair[0], stick)


# ---------------------------------------------------------------- interface

func _bar(parent: Control, color: Color, at: Vector2, bar_size: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = at
	bar.size = bar_size
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(4)
	var back := UI.box(Color(0, 0, 0, 0.65), Color(0.55, 0.38, 0.2), 2, 0)
	back.set_content_margin_all(0)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	parent.add_child(bar)
	return bar


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	UI.full(root)
	root.theme = UI.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	fear_rect = ColorRect.new()
	UI.full(fear_rect)
	fear_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;
uniform float fear = 0.0;
float noise(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float d = distance(UV, vec2(0.5));
	float pulse = 0.5 + 0.5 * sin(TIME * (3.0 + fear * 6.0));
	float edge = smoothstep(0.62 - fear * 0.35, 0.8 - fear * 0.2, d);
	float grain = noise(floor(UV * 320.0) + floor(TIME * 18.0)) * (0.04 + fear * 0.12);
	vec3 col = vec3(0.25 * fear * pulse, 0.0, 0.0) + vec3(grain);
	COLOR = vec4(col, clamp(edge * 0.9 + grain, 0.0, 1.0));
}"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	fear_rect.material = mat
	root.add_child(fear_rect)

	hud = Control.new()
	UI.full(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	hud_hearts = HBoxContainer.new()
	hud_hearts.position = Vector2(18, 96)
	hud_hearts.add_theme_constant_override("separation", 2)
	hud.add_child(hud_hearts)
	hud_stats = UI.label(hud, "", 16)
	hud_stats.position = Vector2(20, 14)
	UI.label(hud, "OIL", 16).position = Vector2(20, 44)
	oil_bar = _bar(hud, Color(0.95, 0.7, 0.25), Vector2(104, 44), Vector2(190, 18))
	UI.label(hud, "MIND", 16).position = Vector2(20, 70)
	mind_bar = _bar(hud, Color(0.55, 0.45, 0.9), Vector2(104, 70), Vector2(190, 18))
	hud_goal = UI.label(hud, "", 16, Color(0.75, 0.72, 0.68))
	hud_goal.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud_goal.offset_top = 14
	hud_goal.offset_right = -20
	hud_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_msg = UI.label(hud, "", 16, Color(1.0, 0.85, 0.6))
	hud_msg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud_msg.offset_top = 124
	hud_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box = Control.new()
	boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.add_child(boss_box)
	boss_name = UI.centred(boss_box, "", 16, UI.BLOOD, true)
	boss_name.position = Vector2(-300, 72)
	boss_name.size.x = 600
	boss_bar = _bar(boss_box, UI.BLOOD, Vector2(-230, 96), Vector2(460, 16))

	touch = Touch.new()
	UI.full(touch)
	root.add_child(touch)

	overlay = Control.new()
	UI.full(overlay)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)


func _clear_overlay() -> void:
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	overlay.show()
	touch.release_all()
	touch.hide()


## Clears the screen and returns a centred column to fill.
func _screen(shade: float) -> VBoxContainer:
	_clear_overlay()
	var bg := ColorRect.new()
	bg.color = Color(0.015, 0.0, 0.025, shade)
	UI.full(bg)
	overlay.add_child(bg)
	var center := CenterContainer.new()
	UI.full(center)
	overlay.add_child(center)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	return column


func _panel(column: VBoxContainer) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	panel.add_child(inner)
	return inner


func _button(parent: Node, text: String, action: Callable, width := 320.0) -> Button:
	var b := UI.button(parent, text, func():
		audio.play("tap")
		action.call(), width)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	return row


# ---------------------------------------------------------------- menus

func gem_total() -> int:
	var n := 0
	for list in gems.values():
		n += list.size()
	return n


func show_title() -> void:
	_close_world()
	mode = "menu"
	var column := _screen(1.0)
	UI.centred(column, "THE HOLLOW BELL", 48, UI.BLOOD, true)
	UI.centred(column, "a horror story in five lands", 16, UI.DIM)
	UI.label(column, " ", 16)
	var first: Button
	if unlocked > 0 or not done.is_empty():
		first = _button(column, "Continue", show_map)
		_button(column, "New Story", _confirm_new)
	else:
		first = _button(column, "Begin the Story", new_story)
	_button(column, "Settings", show_settings)
	_button(column, "Quit", func(): get_tree().quit())
	first.grab_focus.call_deferred()


func _confirm_new() -> void:
	var column := _panel(_screen(1.0))
	UI.centred(column, "Start again?", 24, UI.GOLD, true)
	UI.centred(column, "All progress, coins and powers will be lost.", 16)
	var row := _row(column)
	_button(row, "Keep my story", show_title, 240).grab_focus.call_deferred()
	_button(row, "Start again", new_story, 240)


func new_story() -> void:
	unlocked = 0
	done.clear()
	pages.clear()
	gems.clear()
	upgrades.clear()
	seen.clear()
	hero = "knight"
	heroes = {"knight": true}
	coins = 0
	gems_spent = 0
	_save()
	play_story(Story.PROLOGUE, show_map)


func show_settings() -> void:
	mode = "menu"
	var column := _panel(_screen(1.0))
	UI.centred(column, "SETTINGS", 24, UI.GOLD, true)
	_button(column, "Touch buttons: " + ("ON" if touch_on else "OFF"), func():
		touch_on = not touch_on
		_save()
		show_settings(), 420)
	_button(column, "Sound: " + ("ON" if sound_on else "OFF"), func():
		sound_on = not sound_on
		AudioServer.set_bus_mute(0, not sound_on)
		_save()
		show_settings(), 420)
	UI.centred(column, "PC: A/D move  SPACE jump  SHIFT roll  J sword  L bolt\nE use  F hide light  Q flare  S+J slam  ESC pause", 8, UI.DIM)
	_button(column, "Back", show_title).grab_focus.call_deferred()


func show_map() -> void:
	_close_world()
	mode = "menu"
	_clear_overlay()
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.04)
	UI.full(bg)
	overlay.add_child(bg)
	# The map is drawn on a fixed 1120 x 648 board, centred on any screen.
	var center := CenterContainer.new()
	UI.full(center)
	overlay.add_child(center)
	var board := Control.new()
	board.custom_minimum_size = Vector2(1120, 648)
	center.add_child(board)

	var map: Control = MapView.new()
	map.unlocked = unlocked
	map.done = done
	map.gems = gems
	map.selected = mini(unlocked, Levels.LEVELS.size() - 1)
	UI.full(map)
	board.add_child(map)

	UI.label(board, "THE MAP OF HOLLOWMERE", 24, UI.GOLD, true).position = Vector2(20, 14)
	UI.label(board, "COINS %d    GEMS %d    PAGES %d/20" % [coins, gem_total() - gems_spent, pages.size()], 16).position = Vector2(20, 52)
	var percent := int(done.size() * 100.0 / Levels.LEVELS.size())
	UI.label(board, "STORY %d%%" % percent, 16, UI.GOLD).position = Vector2(850, 18)
	var bar := _bar(board, Color(0.85, 0.55, 0.15), Vector2(850, 46), Vector2(250, 20))
	bar.value = percent

	var info := PanelContainer.new()
	info.position = Vector2(6, 462)
	info.custom_minimum_size = Vector2(1108, 108)
	board.add_child(info)
	var text := VBoxContainer.new()
	info.add_child(text)
	var name_label := UI.centred(text, "", 16, UI.GOLD, true)
	var story_line := UI.wrapped(text, "", 8, 1040.0)
	var describe := func(i: int) -> void:
		var l: Dictionary = Levels.LEVELS[i]
		name_label.text = "%d. %s  -  %s" % [i + 1, l.name, Levels.AREAS[l.area].name]
		story_line.text = l.story[0]
	describe.call(map.selected)
	var row := HBoxContainer.new()
	row.position = Vector2(6, 582)
	row.size = Vector2(1108, 56)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	board.add_child(row)
	var chosen := [map.selected]
	map.chosen.connect(func(i: int):
		audio.play("tap")
		chosen[0] = i
		describe.call(i))
	var play := _button(row, "PLAY", func(): enter_level(chosen[0]), 300)
	_button(row, "Shop", show_shop, 150)
	_button(row, "Heroes", show_heroes, 170)
	_button(row, "Diary", show_diary.bind(0), 150)
	_button(row, "Menu", show_title, 150)
	play.grab_focus.call_deferred()


func show_shop() -> void:
	mode = "menu"
	var column := _panel(_screen(1.0))
	UI.centred(column, "THE PEDLAR'S CART", 24, UI.GOLD, true)
	UI.centred(column, "COINS %d     GEMS %d" % [coins, gem_total() - gems_spent], 16)
	for item in SHOP:
		var owned: int = upgrades.get(item.id, 0)
		var full: bool = owned >= item.max
		var price := 0 if full else int(item.cost[owned])
		var row := _row(column)
		var label := UI.label(row, "%s  %d/%d\n%s" % [item.name, owned, item.max, item.text], 16)
		label.custom_minimum_size.x = 520
		var b := _button(row, "SOLD OUT" if full else "%d %s" % [price, item.money], func():
			if item.money == "coins":
				coins -= price
			else:
				gems_spent += price
			upgrades[item.id] = owned + 1
			audio.play("gem")
			_save()
			show_shop(), 220)
		var purse := coins if item.money == "coins" else gem_total() - gems_spent
		b.disabled = full or purse < price
	_button(column, "Back to the map", show_map).grab_focus.call_deferred()


func show_heroes() -> void:
	mode = "menu"
	var column := _panel(_screen(1.0))
	UI.centred(column, "WHO WALKS THE ROAD?", 24, UI.GOLD, true)
	UI.centred(column, "COINS %d" % coins, 16)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for entry in Art.HEROES:
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = 270
		grid.add_child(card)
		var look: Dictionary = Art.hero(entry.id)
		var frame: Texture2D = look.idle[0]
		var portrait := Control.new()
		portrait.custom_minimum_size = Vector2(270, 78)
		portrait.draw.connect(func():
			Art.stamp(portrait, frame, Vector2(135, 74), look.feet, 2.4 * look.scale))
		card.add_child(portrait)
		UI.centred(card, entry.name, 16, UI.GOLD)
		UI.centred(card, entry.text, 8, UI.DIM)
		var owned: bool = heroes.has(entry.id)
		var text: String = "CHOSEN" if hero == entry.id else ("Choose" if owned else "%d coins" % entry.cost)
		var id: String = entry.id
		var cost: int = entry.cost
		var b := _button(card, text, func():
			if not heroes.has(id):
				coins -= cost
				heroes[id] = true
				audio.play("gem")
			hero = id
			_save()
			show_heroes(), 220)
		b.disabled = hero == entry.id or (not owned and coins < cost)
	_button(column, "Back to the map", show_map).grab_focus.call_deferred()


func show_diary(start: int) -> void:
	mode = "menu"
	var column := _panel(_screen(1.0))
	UI.centred(column, "WREN'S DIARY   (%d/20)" % pages.size(), 24, UI.GOLD, true)
	for i in range(start, start + 5):
		UI.wrapped(column, "%d.  %s" % [i + 1, Levels.PAGES[i] if pages.has(i) else ". . . . torn out . . . ."], 8, 860.0, UI.PARCHMENT if pages.has(i) else UI.DIM)
	var row := _row(column)
	_button(row, "Previous", show_diary.bind(maxi(0, start - 5)), 200).disabled = start == 0
	_button(row, "Back", show_map, 200).grab_focus.call_deferred()
	_button(row, "Next", show_diary.bind(mini(15, start + 5)), 200).disabled = start >= 15


# ---------------------------------------------------------------- story

func play_story(text_lines: Array, after: Callable) -> void:
	_close_world()
	mode = "story"
	lines = text_lines
	line_index = 0
	after_story = after
	var column := _screen(1.0)
	story_label = UI.wrapped(column, "", 16, 960.0)
	story_label.custom_minimum_size.y = 280
	story_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var row := _row(column)
	_button(row, "Continue", _advance_story, 240).grab_focus.call_deferred()
	_button(row, "Skip", func(): after_story.call(), 160)
	_show_line()
	audio.play("whisper")


func _show_line() -> void:
	story_label.text = lines[line_index]
	story_label.visible_characters = 0
	typed = 0.0


func _advance_story() -> void:
	if typed < story_label.text.length():
		typed = 100000.0
		story_label.visible_characters = story_label.text.length()
		return
	line_index += 1
	if line_index >= lines.size():
		after_story.call()
	else:
		_show_line()


func enter_level(i: int) -> void:
	level = i
	var l: Dictionary = Levels.LEVELS[i]
	play_story(["%d.  %s" % [i + 1, l.name]] + l.story, func(): start_level(i))


func powers_for(i: int) -> Dictionary:
	var out := {}
	# Everything taught up to this level, and everything already earned.
	for n in maxi(i, unlocked) + 1:
		if n < Levels.LEVELS.size() and Levels.LEVELS[n].has("unlock"):
			out[Levels.LEVELS[n].unlock] = true
	return out


func level_options(i: int) -> Dictionary:
	var l: Dictionary = Levels.LEVELS[i]
	var options: Dictionary = Levels.build(i)
	options.area = Levels.AREAS[l.area]
	options.hero = hero
	options.powers = powers_for(i)
	options.boss = l.get("boss", "gravedigger")
	options.chase = l.get("chase", 0.0)
	options.hollow = l.get("final", false)
	options.has_page = pages.has(i)
	options.gems_taken = gems.get(i, [])
	options.hearts = 4 + upgrades.get("hearts", 0)
	options.damage = 1 + upgrades.get("damage", 0)
	options.max_oil = 100.0 + 35.0 * upgrades.get("oil", 0)
	options.magnet = 16.0 + 30.0 * upgrades.get("magnet", 0)
	return options


func start_level(i: int) -> void:
	_close_world()
	level = i
	banked = 0
	var l: Dictionary = Levels.LEVELS[i]
	var area: Dictionary = Levels.AREAS[l.area]
	world = World.new()
	add_child(world)
	move_child(world, 0)
	world.setup(level_options(i))
	world.message.connect(say)
	world.sound.connect(audio.play)
	world.shake.connect(func(a): shake_amount = maxf(shake_amount, a))
	world.page_found.connect(_on_page)
	world.completed.connect(_on_completed, CONNECT_DEFERRED)
	world.died.connect(_on_died, CONNECT_DEFERRED)
	darkness.color = area.dark
	audio.set_tone(area.tone)
	overlay.hide()
	hud.show()
	touch.powers = world.player.powers
	hud_goal.text = "%d. %s\n%s" % [i + 1, l.name, "Defeat the boss." if l.has("boss") else "Light the braziers in the last chamber." if l.get("final", false) else ("RUN." if l.has("chase") else "Reach the far door.")]
	msg_time = 0.0
	mode = "play"
	_show_touch()
	scare_time = randf_range(12.0, 25.0)
	var power: String = l.get("unlock", "")
	if power != "" and not seen.has(power):
		_show_tutorial(power)


func _show_tutorial(power: String) -> void:
	seen[power] = true
	_save()
	mode = "card"
	_pause_world(true)
	audio.play("gem")
	var p: Dictionary = Levels.POWERS[power]
	var column := _panel(_screen(0.8))
	UI.centred(column, "NEW POWER", 16, UI.BLOOD, true)
	UI.centred(column, p.name, 24, UI.GOLD, true)
	UI.wrapped(column, p.text, 16, 760.0)
	UI.centred(column, ("Touch: " + p.touch) if touch_on else ("Keys: " + p.keys), 16, Color(0.6, 0.9, 1.0))
	UI.centred(column, "Practise on what lies just ahead.", 8, UI.DIM)
	_button(column, "I am ready", _resume).grab_focus.call_deferred()


func _show_touch() -> void:
	touch.visible = touch_on and mode == "play"
	touch.queue_redraw()


func _close_world() -> void:
	_bank()
	if world:
		world.queue_free()
		world = null
	darkness.color = Color.WHITE
	hud.hide()
	touch.release_all()
	touch.hide()
	audio.set_fear(0.0)


## Coins and gems are yours as soon as you leave the level, however you leave.
func _bank() -> void:
	if not world:
		return
	coins += world.coins_earned - banked
	banked = world.coins_earned
	if not world.new_gems.is_empty():
		var list: Array = gems.get(level, []).duplicate()
		for id in world.new_gems:
			if not id in list:
				list.append(id)
		gems[level] = list
	_save()


func say(text: String, seconds := 3.0) -> void:
	hud_msg.text = text
	msg_time = seconds


func _pause_world(value: bool) -> void:
	if world:
		world.process_mode = Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT


func _on_page() -> void:
	pages[level] = true
	_save()
	mode = "card"
	_pause_world.call_deferred(true)
	var column := _panel(_screen(0.85))
	UI.centred(column, "A torn diary page  (%d/20)" % pages.size(), 16, UI.GOLD, true)
	UI.wrapped(column, Levels.PAGES[level], 16, 760.0)
	_button(column, "Put it away", _resume).grab_focus.call_deferred()


func _resume() -> void:
	overlay.hide()
	mode = "play"
	_pause_world(false)
	_show_touch()


func _show_pause() -> void:
	mode = "pause"
	_pause_world(true)
	var column := _panel(_screen(0.75))
	UI.centred(column, "PAUSED", 24, UI.GOLD, true)
	_button(column, "Resume", _resume).grab_focus.call_deferred()
	_button(column, "Restart level", func(): start_level(level))
	_button(column, "Back to the map", show_map)


func _on_died() -> void:
	mode = "dead"
	audio.play("sting")
	_pause_world(true)
	var column := _screen(0.92)
	UI.centred(column, "THE DARK KEEPS YOU", 32, UI.BLOOD, true)
	_button(column, "Rise at the waystone", func():
		world.revive()
		_resume()).grab_focus.call_deferred()
	_button(column, "Back to the map", show_map)


func _on_completed() -> void:
	audio.play("power_up")
	var i := level
	var l: Dictionary = Levels.LEVELS[i]
	done[i] = true
	if i + 1 < Levels.LEVELS.size():
		unlocked = maxi(unlocked, i + 1)
	_bank()
	var earned: int = world.coins_earned
	var found: int = gems.get(i, []).size()
	_close_world()
	var next := func() -> void:
		if l.get("final", false):
			_show_choice()
		else:
			_show_results(i, earned, found)
	if l.has("outro"):
		play_story(l.outro, next)
	else:
		next.call()


func _show_results(i: int, earned: int, found: int) -> void:
	mode = "menu"
	var column := _panel(_screen(1.0))
	UI.centred(column, "A CANDLE IS LIT", 24, UI.GOLD, true)
	UI.centred(column, Levels.LEVELS[i].name, 16)
	UI.centred(column, "Coins +%d     Gems %d/3     Story %d%%" % [earned, found, int(done.size() * 100.0 / Levels.LEVELS.size())], 16)
	var row := _row(column)
	_button(row, "Map", show_map, 220).grab_focus.call_deferred()
	_button(row, "Next level", enter_level.bind(mini(i + 1, Levels.LEVELS.size() - 1)), 260)


func _show_choice() -> void:
	mode = "menu"
	audio.play("toll")
	var column := _panel(_screen(1.0))
	UI.centred(column, "The Hollow is ash. The great bell waits.", 16)
	UI.centred(column, "Diary pages found: %d of 20" % pages.size(), 8, UI.DIM)
	_button(column, "Ring it. Give yourself for them.", func():
		play_story(Story.END_RING, show_title), 620).grab_focus.call_deferred()
	_button(column, "Break the bell.", func():
		play_story(Story.END_BREAK if pages.size() >= 20 else Story.END_BREAK_EMPTY, show_title), 620)


# ---------------------------------------------------------------- loop

func _unhandled_input(event: InputEvent) -> void:
	match mode:
		"story":
			if event.is_action_pressed("pause"):
				after_story.call()
		"play":
			if event.is_action_pressed("pause"):
				_show_pause()
		"pause":
			if event.is_action_pressed("pause"):
				_resume()


func _notification(what: int) -> void:
	# The Android back button, and the app going to the background.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode == "play":
			_show_pause()
		elif mode == "pause":
			_resume()
		elif mode == "menu" and audio:
			show_title()
	elif what == NOTIFICATION_APPLICATION_PAUSED and mode == "play":
		_show_pause()


func _process(delta: float) -> void:
	if mode == "story" and is_instance_valid(story_label):
		typed += delta * 45.0
		story_label.visible_characters = mini(int(typed), story_label.text.length())
	var mat: ShaderMaterial = fear_rect.material
	if not world:
		mat.set_shader_parameter("fear", 0.0)
		return
	# The touch pause button is an action press, which never reaches _unhandled_input.
	if mode == "play" and touch.visible and Input.is_action_just_pressed("pause"):
		_show_pause()

	var fear := clampf(1.0 - world.sanity / 100.0, 0.0, 1.0)
	if world.hearts == 1:
		fear = maxf(fear, 0.45)
	if world.chase_speed > 0.0:
		fear = maxf(fear, clampf(1.3 - (world.player.position.x - world.chase_x) / 130.0, 0.2, 1.0))
	mat.set_shader_parameter("fear", fear)
	audio.set_fear(fear if mode == "play" else 0.0)

	shake_amount = move_toward(shake_amount, 0.0, delta * 14.0)
	world.camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amount * 0.6

	_show_hearts(world.hearts, world.max_hearts)
	hud_stats.text = "COINS %d  GEMS %d%s%s" % [coins + world.coins_earned - banked, gem_total() - gems_spent + world.new_gems.size(),
		("  KEYS %d" % world.keys) if world.keys > 0 else "", "  [HIDDEN]" if world.shuttered else ""]
	oil_bar.value = world.oil / world.max_oil * 100.0
	mind_bar.value = world.sanity
	msg_time -= delta
	hud_msg.visible = msg_time > 0.0
	var boss: Node2D = world.boss
	boss_box.visible = boss != null and boss.kind != "hollow" and absf(boss.position.x - world.player.position.x) < 260.0
	if boss_box.visible:
		boss_name.text = boss.STATS[boss.kind].name
		boss_bar.value = boss.hp * 100.0 / boss.max_hp

	if mode == "play":
		_update_scares(delta)


func _show_hearts(count: int, most: int) -> void:
	while hud_hearts.get_child_count() < most:
		var icon := TextureRect.new()
		icon.texture = Art.strip(Art.PIGS + "12-Live and Coins/Big Heart Idle (18x14).png", 18)[0]
		icon.custom_minimum_size = Vector2(36, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hud_hearts.add_child(icon)
	for i in hud_hearts.get_child_count():
		var icon: TextureRect = hud_hearts.get_child(i)
		icon.visible = i < most
		icon.modulate = Color.WHITE if i < count else Color(0.15, 0.1, 0.12, 0.8)


func _update_scares(delta: float) -> void:
	scare_time -= delta
	if scare_time > 0.0:
		return
	scare_time = randf_range(18.0, 40.0)
	var area: Dictionary = world.area
	var base: Color = area.dark
	var tween := create_tween()
	if area.outdoor:
		# Lightning.
		tween.tween_property(darkness, "color", Color(0.85, 0.85, 1.0), 0.05)
		tween.tween_property(darkness, "color", base, 0.5)
		tween.tween_callback(audio.play.bind("thunder"))
	else:
		# The light gutters and something whispers.
		audio.play("whisper")
		tween.tween_property(darkness, "color", Color(0, 0, 0), 0.08)
		tween.tween_interval(0.25)
		tween.tween_property(darkness, "color", base, 0.6)
		var whispers := ["...Aldren...", "you promised", "one for one", "Papa?", "it is behind you"]
		say(whispers.pick_random(), 2.0)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return
	unlocked = clampi(cfg.get_value("save", "unlocked", 0), 0, Levels.LEVELS.size() - 1)
	for i in cfg.get_value("save", "done", []):
		done[i] = true
	for i in cfg.get_value("save", "pages", []):
		pages[i] = true
	gems = cfg.get_value("save", "gems", {})
	coins = cfg.get_value("save", "coins", 0)
	gems_spent = cfg.get_value("save", "gems_spent", 0)
	upgrades = cfg.get_value("save", "upgrades", {})
	seen = cfg.get_value("save", "seen", {})
	touch_on = cfg.get_value("save", "touch", touch_on)
	sound_on = cfg.get_value("save", "sound", true)
	hero = cfg.get_value("save", "hero", "knight")
	heroes = cfg.get_value("save", "heroes", {"knight": true})


func _save() -> void:
	var cfg := ConfigFile.new()
	var values := {"unlocked": unlocked, "done": done.keys(), "pages": pages.keys(), "gems": gems, "coins": coins,
		"gems_spent": gems_spent, "upgrades": upgrades, "seen": seen, "touch": touch_on, "sound": sound_on,
		"hero": hero, "heroes": heroes}
	for key in values:
		cfg.set_value("save", key, values[key])
	cfg.save(SAVE)
