extends Control
## On-screen controls for phones. Several fingers may be down at once, and a
## thumb can slide from one arrow to the other without lifting.

var font: Font = preload("res://Sprites/fonts/PixelOperator8.ttf")
var world: Node2D
var fingers := {}    # finger index -> button key_name
var counts := {}     # action -> number of fingers holding it


## key_name -> [centre, radius, actions]. Positions follow the screen width.
func layout() -> Dictionary:
	var w := size.x
	var out := {
		"left": [Vector2(27, 187), 21.0, ["move_left"]],
		"right": [Vector2(75, 187), 21.0, ["move_right"]],
		"up": [Vector2(51, 148), 13.0, ["up"]],
		"jump": [Vector2(w - 28, 184), 22.0, ["jump"]],
		"pause": [Vector2(w * 0.5 - 24, 11), 9.0, ["pause"]],
		"hint": [Vector2(w * 0.5, 11), 9.0, ["hint"]],
		"rewind": [Vector2(w * 0.5 + 24, 11), 9.0, ["rewind"]],
	}
	if world == null or not is_instance_valid(world):
		return out
	var powers: Dictionary = world.player.powers
	if powers.has("sword"):
		out["attack"] = [Vector2(w - 76, 191), 19.0, ["attack"]]
	if powers.has("dash"):
		out["dash"] = [Vector2(w - 26, 134), 16.0, ["dash"]]
	if powers.has("fire"):
		out["fire"] = [Vector2(w - 66, 146), 16.0, ["fire"]]
	if powers.has("slam"):
		out["slam"] = [Vector2(w - 119, 196), 15.0, ["down", "attack"]]
	if world.player.ultimate != "":
		out["ult"] = [Vector2(w - 26, 92), 17.0, ["ultimate"]]
	if world.can_interact():
		out["use"] = [Vector2(w - 112, 156), 14.0, ["interact"]]
	return out


func _button_at(at: Vector2) -> String:
	var best := ""
	var nearest := INF
	var all := layout()
	for key_name in all:
		var d: float = at.distance_to(all[key_name][0]) - all[key_name][1]
		if d < 7.0 and d < nearest:
			nearest = d
			best = key_name
	return best


func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _hold(key_name: String, pressed: bool) -> void:
	var all := layout()
	# The "use" button may vanish while a finger is still on it.
	var actions: Array = all[key_name][2] if all.has(key_name) else (["interact"] if key_name == "use" else [])
	for action in actions:
		var n: int = counts.get(action, 0) + (1 if pressed else -1)
		counts[action] = maxi(0, n)
		if pressed and n == 1:
			_send(action, true)
		elif not pressed and n <= 0:
			_send(action, false)


func _press(finger: int, key_name: String) -> void:
	var old: String = fingers.get(finger, "")
	if old == key_name:
		return
	if old != "":
		_hold(old, false)
		fingers.erase(finger)
	if key_name != "":
		fingers[finger] = key_name
		_hold(key_name, true)
		if key_name in ["jump", "attack", "slam", "ult"]:
			Input.vibrate_handheld(12)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_press(event.index, _button_at(event.position) if event.pressed else "")
	elif event is InputEventScreenDrag and fingers.get(event.index, "") in ["left", "right"]:
		var key_name := _button_at(event.position)
		if key_name in ["left", "right"]:
			_press(event.index, key_name)


func release_all() -> void:
	for finger in fingers.keys():
		_press(finger, "")
	for action in counts:
		if counts[action] > 0:
			_send(action, false)
	counts.clear()
	fingers.clear()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var all := layout()
	for key_name in all:
		var c: Vector2 = all[key_name][0]
		var r: float = all[key_name][1]
		var held: bool = key_name in fingers.values()
		var rim := Color("fee761") if held or key_name == "use" else Color(1, 1, 1, 0.55)
		draw_circle(c, r, Color(0.08, 0.06, 0.16, 0.65 if held else 0.34))
		draw_arc(c, r, 0, TAU, 28, rim, 1.0)
		draw_arc(c, r - 2.0, PI * 1.05, PI * 1.6, 10, Color(1, 1, 1, 0.3), 1.0)
		_icon(key_name, c.floor(), rim.lerp(Color.WHITE, 0.6))


func _tri(c: Vector2, dir: Vector2, s: float, color: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([c + dir * s, c - dir * s * 0.6 + side * s, c - dir * s * 0.6 - side * s]), color)


func _icon(key_name: String, c: Vector2, color: Color) -> void:
	match key_name:
		"left":
			_tri(c, Vector2.LEFT, 8, color)
		"right":
			_tri(c, Vector2.RIGHT, 8, color)
		"up":
			_tri(c, Vector2.UP, 5, color)
		"jump":
			_tri(c + Vector2(0, -3), Vector2.UP, 8, color)
			draw_rect(Rect2(c + Vector2(-8, 7), Vector2(16, 3)), color)
		"attack":
			draw_line(c + Vector2(-5, 5), c + Vector2(8, -8), Color("181425"), 5.0)
			draw_line(c + Vector2(-5, 5), c + Vector2(8, -8), color, 3.0)
			draw_line(c + Vector2(-7, 0), c + Vector2(0, 7), Color("feae34"), 2.0)
			draw_line(c + Vector2(-5, 5), c + Vector2(-8, 8), Color("b86f50"), 2.0)
		"dash":
			for i in 3:
				draw_rect(Rect2(c + Vector2(-8 + i * 2, -5 + i * 4), Vector2(12, 2)), Color("2ce8f5"))
		"fire":
			draw_colored_polygon(PackedVector2Array([c + Vector2(1, -9), c + Vector2(7, 3), c + Vector2(3, 8), c + Vector2(-4, 8), c + Vector2(-7, 2), c + Vector2(-2, -3)]), Color("f77622"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -1), c + Vector2(3, 5), c + Vector2(0, 8), c + Vector2(-3, 4)]), Color("fee761"))
		"slam":
			draw_rect(Rect2(c + Vector2(-2, -8), Vector2(4, 8)), Color("fee761"))
			_tri(c + Vector2(0, 2), Vector2.DOWN, 6, Color("fee761"))
			draw_rect(Rect2(c + Vector2(-8, 8), Vector2(16, 2)), color)
		"ult":
			var charge: float = world.player.charge / 100.0
			draw_arc(c, 14.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 28, Color("ff6fd0"), 3.0)
			var tone := Color("fee761") if charge >= 1.0 else Color(1, 1, 1, 0.5)
			var pts := PackedVector2Array()
			for i in 10:
				pts.append(c + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (9.0 if i % 2 == 0 else 4.0))
			draw_colored_polygon(pts, tone)
		"use":
			draw_string(font, c + Vector2(-4, 4), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
		"pause":
			draw_rect(Rect2(c + Vector2(-4, -4), Vector2(3, 8)), color)
			draw_rect(Rect2(c + Vector2(1, -4), Vector2(3, 8)), color)
		"hint":
			draw_string(font, c + Vector2(-3, 4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
		"rewind":
			draw_arc(c, 4.0, -PI * 0.5, PI, 12, color, 2.0)
			_tri(c + Vector2(-1, -4), Vector2.LEFT, 3, color)
