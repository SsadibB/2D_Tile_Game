@tool
extends Node2D
## A barred gate and the puzzle that opens it. Drag it left or right.

@export var id := "a"
@export_enum("plates", "levers", "sequence", "runes", "dials", "torches", "arena", "kill") var type := "plates"
## Shown when the player asks for a hint.
@export_multiline var hint := ""
## levers: 1 = up, 0 = down. dials: 0 sun, 1 moon, 2 star, 3 leaf.
@export var answer := PackedInt32Array()
## sequence: the numbers to strike, in order, counting from 1.
@export var order := PackedInt32Array()
## runes and linked levers: the numbers that solve it, counting from 1.
@export var presses := PackedInt32Array()
## levers that also move their neighbours.
@export var linked := false
## torches: how long a flame lasts.
@export var seconds := 10.0


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	for x in [3, 7, 11]:
		draw_rect(Rect2(x, -176, 3, 176), Color("8b9bb4"))
	for y in range(-168, 0, 24):
		draw_rect(Rect2(1, y, 14, 3), Color("5a6988"))
	draw_string(ThemeDB.fallback_font, Vector2(-6, -178), "%s: %s" % [id, type], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("fee761"))
