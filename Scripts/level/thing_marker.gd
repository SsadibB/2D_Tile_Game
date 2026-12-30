@tool
extends Node2D
## One object in a level: an enemy, collectible or puzzle piece. Drag it where
## you want it. The node sits at the object's feet.

const Art := preload("res://Scripts/art.gd")
const Prop := preload("res://Scripts/prop.gd")
const Enemy := preload("res://Scripts/enemy.gd")
const Crate := preload("res://Scripts/crate.gd")
const ENEMIES := ["slime", "slime_p", "bat", "spitter", "husk", "wraith", "king_slime", "umbral"]

@export_enum("coin", "fruit", "shard", "key", "chest", "door", "crate", "sign", "npc", "shrine", "trigger",
		"checkpoint", "exit", "letter", "plate", "lever", "crystal", "rune", "dial", "torch", "bell", "pad", "orb",
		"slime", "slime_p", "bat", "spitter", "husk", "wraith", "king_slime", "umbral") var kind := "coin":
	set(value):
		kind = value
		_refresh()
## Puzzle pieces and guards share this name with their Gate.
@export var group := ""
## Place in the row, counting from 0 (levers, stones, runes, dials).
@export var number := 0:
	set(value):
		number = value
		_refresh()
@export_multiline var text := ""
@export_enum("sword", "dash", "wings", "fire", "slam") var power := "sword":
	set(value):
		power = value
		_refresh()
@export_enum("r", "y", "e", "b", "p") var crystal_colour := "r":
	set(value):
		crystal_colour = value
		_refresh()
## Dialogue, one line each, written as SPEAKER|What they say
@export var lines := PackedStringArray()

var preview: Node2D


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if preview:
		preview.free()
		preview = null
	queue_redraw()
	if kind in ENEMIES:
		var e := Enemy.new()
		e.t = kind
		if kind in ["bat", "wraith"]:
			e.position.y = -8
		preview = e
	elif kind == "crate":
		preview = Crate.new()
	elif kind != "door":
		var p := Prop.new()
		p.t = kind
		p.data = {"color": crystal_colour, "power": power}
		p.idx = number
		preview = p
	if preview:
		add_child(preview)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	if kind == "door":
		for i in 8:
			Art.tile(self, Vector2(-8, -16 - i * 16), Vector2i(7, 4))
	elif kind == "trigger":
		draw_rect(Rect2(-1, -64, 2, 64), Color(1, 0.6, 0.9, 0.7))
		draw_string(ThemeDB.fallback_font, Vector2(3, -56), "talk", HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
