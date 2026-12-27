extends Control
## On-screen controls for phones. Several fingers may be down at once.

const UI := preload("ui.gd")

var powers := {}
var fingers := {}    # finger index -> action name
var down := {}       # action name -> true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## action -> [centre, radius], measured from the screen edges.
func layout() -> Dictionary:
	var s := size
	var out := {
		"move_left": [Vector2(100, s.y - 100), 62.0],
		"move_right": [Vector2(250, s.y - 100), 62.0],
		"jump": [Vector2(s.x - 100, s.y - 105), 66.0],
		"roll": [Vector2(s.x - 245, s.y - 70), 48.0],
		"interact": [Vector2(175, s.y - 228), 40.0],
		"flare": [Vector2(s.x - 60, s.y - 345), 34.0],
		"shutter": [Vector2(s.x - 145, s.y - 345), 34.0],
		"pause": [Vector2(s.x * 0.5, 38), 28.0],
	}
	if powers.has("sword"):
		out["attack"] = [Vector2(s.x - 222, s.y - 190), 52.0]
	if powers.has("bolt"):
		out["bolt"] = [Vector2(s.x - 100, s.y - 240), 44.0]
	if powers.has("slam"):
		out["slam"] = [Vector2(s.x - 340, s.y - 150), 38.0]
	return out


func release_all() -> void:
	for action in down.keys():
		Input.action_release(action)
	down.clear()
	fingers.clear()
	queue_redraw()


func _action_at(at: Vector2) -> String:
	var best := ""
	var score := 1.35
	var buttons := layout()
	for action in buttons:
		var d: float = at.distance_to(buttons[action][0]) / buttons[action][1]
		if d < score:
			score = d
			best = action
	return best


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		_move_finger(e.index, _action_at(e.position) if e.pressed else "")
	elif event is InputEventScreenDrag:
		var e: InputEventScreenDrag = event
		var action := _action_at(e.position)
		# Sliding only switches between the two arrows, so a thumb can roll across them.
		if fingers.get(e.index, "").begins_with("move_"):
			_move_finger(e.index, action if action.begins_with("move_") else "")


func _move_finger(index: int, action: String) -> void:
	var old: String = fingers.get(index, "")
	if old == action:
		return
	if action == "":
		fingers.erase(index)
	else:
		fingers[index] = action
	if old != "" and not fingers.values().has(old):
		Input.action_release(old)
		down.erase(old)
	if action != "" and not down.has(action):
		Input.action_press(action)
		down[action] = true
	queue_redraw()


func _draw() -> void:
	var buttons := layout()
	var names := {"jump": "JUMP", "attack": "SWORD", "roll": "ROLL", "bolt": "BOLT", "slam": "SLAM", "interact": "USE", "flare": "FLARE", "shutter": "HIDE"}
	for action in buttons:
		var c: Vector2 = buttons[action][0]
		var r: float = buttons[action][1]
		var held := down.has(action)
		draw_circle(c, r, Color(0.45, 0.18, 0.08, 0.75) if held else Color(0.12, 0.06, 0.07, 0.55))
		draw_arc(c, r, 0, TAU, 40, Color(UI.GOLD, 0.95 if held else 0.65), 4.0)
		draw_arc(c, r - 7, 0, TAU, 40, Color(0.55, 0.38, 0.2, 0.6), 2.0)
		var ink := Color(UI.PARCHMENT, 0.92)
		var k := r / 60.0
		match action:
			"move_left", "move_right":
				var f := -1.0 if action == "move_left" else 1.0
				draw_colored_polygon(PackedVector2Array([c + Vector2(f * 28, 0) * k, c + Vector2(-f * 14, -28) * k, c + Vector2(-f * 14, 28) * k]), ink)
			"pause":
				draw_rect(Rect2(c + Vector2(-9, -11), Vector2(6, 22)), ink)
				draw_rect(Rect2(c + Vector2(3, -11), Vector2(6, 22)), ink)
			"attack":
				draw_line(c + Vector2(-16, 14) * k, c + Vector2(20, -24) * k, ink, 6 * k)
				draw_line(c + Vector2(-18, -2) * k, c + Vector2(2, 18) * k, ink, 5 * k)
			"jump":
				draw_polyline(PackedVector2Array([c + Vector2(-24, -4) * k, c + Vector2(0, -28) * k, c + Vector2(24, -4) * k]), ink, 7 * k)
			"roll":
				draw_arc(c + Vector2(0, -7), 16 * k, -1.0, 4.2, 20, ink, 4)
			"bolt":
				draw_colored_polygon(PackedVector2Array([c + Vector2(6, -32) * k, c + Vector2(-16, 2) * k, c + Vector2(0, 2) * k, c + Vector2(-8, 24) * k, c + Vector2(18, -10) * k, c + Vector2(2, -10) * k]), ink)
			"slam":
				draw_polyline(PackedVector2Array([c + Vector2(-22, -16) * k, c + Vector2(0, 6) * k, c + Vector2(22, -16) * k]), ink, 7 * k)
		if names.has(action):
			draw_string(UI.FONT, c + Vector2(-r, r - 12 if action in ["jump", "attack", "roll", "bolt", "slam"] else 4.0), names[action], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 8, ink)
