@tool
extends Node2D
## The root of a level scene. Select it to change the level's name and story.

const Backdrop := preload("res://Scripts/backdrop.gd")

@export var title := "New Level"
@export_enum("green", "sand", "amber", "lava", "ice", "swamp", "dusk", "cave", "cloud", "keep") var theme := "green":
	set(value):
		theme = value
		queue_redraw()
@export var goal := ""
## One line each, written as SPEAKER|What they say
@export var intro := PackedStringArray()


func _draw() -> void:
	# A preview of the sky, only while editing.
	if not Engine.is_editor_hint():
		return
	var width := 0.0
	var tiles := get_node_or_null("Tiles") as TileMapLayer
	if tiles:
		width = tiles.get_used_rect().end.x * 16.0
	var sky: Array = Backdrop.THEMES[theme].sky
	for i in 4:
		draw_rect(Rect2(0, i * 56, width, 56), Color(sky[i]))
