extends RefCounted
## Shared story text, and the reader that turns a level scene into the data the
## game runs on. To change a level, open Levels/level_XX.tscn in the editor.

const H := 14
const POWERS := ["sword", "dash", "wings", "fire", "slam"]
const POWER_INFO := {
	"sword": ["DAWNBRAND", "J or left click to slash. Hold W to slash upward."],
	"dash": ["GALE DASH", "K or SHIFT to dash. It passes through enemies."],
	"wings": ["SKY WINGS", "Press jump again in mid-air."],
	"fire": ["SUNFIRE", "L or right click throws fire. It lights torches and burns thorns."],
	"slam": ["STAR SLAM", "In mid-air hold S and press J. It breaks cracked stone."],
}
const SYMBOLS := ["SUN", "MOON", "STAR", "LEAF"]

const PROLOGUE := [
	["", "In Aurelia there lived a princess so beautiful that people forgot what they were saying when she passed."],
	["", "Sabrina hated that. She hid behind a blue veil, spoke softly, and fed the sparrows from her own plate."],
	["", "She married a woodcutter named Sadib, because he was the one man who did not stare.\nHe asked if she was cold."],
	["SABRINA", "A whole year. Are you happy, Sadib? Truly?"],
	["SADIB", "Ask me in fifty more."],
	["SABRINA", "...If I ever had to go somewhere without you, would you forgive me?"],
	["", "That is the last thing he remembers. When he woke, the sun was gone, and so was she."],
	["SADIB", "A faceless king, they say. They say a sword in the Greenwood remembers the sun. Good."],
]
const ENDING := [
	["UMBRA", "Strike, then. End it. I cannot remember how to stop."],
	["SOL", "Sadib. Look at his hands. He is still holding something that is not there."],
	["SADIB", "You never let her choose. So I will. Sabrina... what do you want?"],
	["SABRINA", "...Nobody has asked me that."],
	["SABRINA", "I want to be afraid and alive, next to you. I do not want to be kept."],
	["SADIB", "Then we share it. Half your light for you, half for me."],
	["", "The crown cracks. Morning pours out like water over a dam."],
	["UMBRA", "Half... I never thought to ask for half."],
]
const ENDING_PLAIN := [
	["", "The sun rises, pale and thin. Sabrina lies beside the Greenwood stone, breathing, and does not wake."],
	["SOL", "Too much of her light is still scattered. Find every shard, Sadib. All 120."],
	["SADIB", "Then I will be right back."],
	["", "DAWNBRAND\nA Nakama Studio game\nby Md. Samirul Islam"],
]
const ENDING_TRUE := [
	["", "The last shard settles into her hands, and the morning turns gold."],
	["SABRINA", "...You came. I asked you not to."],
	["SADIB", "You asked very quietly."],
	["", "She laughs: the small laugh from behind the wedding curtain. This time she does not hide her face."],
	["", "Far off, an old woodcutter walks into the sunrise, where a woman in blue has waited three hundred years."],
	["", "THE TRUE DAWN.\nThank you for playing.\nNakama Studio - Md. Samirul Islam"],
]


# ------------------------------------------------------------ reading scenes

## Tiles from the second source of the tile set, in order.
const BLOCKS := ["=", "^", "w", "X", "V", "R", "U"]


static func count() -> int:
	return 40


static func build(i: int) -> Dictionary:
	var scene: Node2D = load("res://Levels/level_%02d.tscn" % (i + 1)).instantiate()
	var tiles: TileMapLayer = scene.get_node("Tiles")
	var width := maxi(24, tiles.get_used_rect().end.x)
	var rows: Array = []
	for y in H:
		rows.append(".".repeat(width))
	var skins := {}
	for cell in tiles.get_used_cells():
		if cell.x < 0 or cell.y < 0 or cell.y >= H:
			continue
		var ch := "#"
		if tiles.get_cell_source_id(cell) == 1:
			ch = BLOCKS[tiles.get_cell_atlas_coords(cell).x]
		else:
			skins[cell] = tiles.get_cell_atlas_coords(cell)
		var row: String = rows[cell.y]
		row[cell.x] = ch
		rows[cell.y] = row

	var decor: Array = []
	for name in ["Trees", "Decor"]:
		var layer := scene.get_node_or_null(name) as TileMapLayer
		if layer:
			for cell in layer.get_used_cells():
				decor.append([cell, layer.get_cell_atlas_coords(cell), layer.modulate])

	var lv := {"title": scene.title, "theme": scene.theme, "goal": scene.goal, "intro": _spoken(scene.intro),
		"w": width, "h": H, "rows": rows, "skins": skins, "decor": decor,
		"items": [], "gates": {}, "puzzles": {}, "crystal_colors": {}}

	for t in scene.get_node("Things").get_children():
		var item := {"t": t.kind, "x": floori(t.position.x / 16.0), "y": floori((t.position.y - 1.0) / 16.0),
			"pos": t.position, "group": t.group, "idx": t.number, "text": t.text, "power": t.power,
			"lines": _spoken(t.lines)}
		lv.items.append(item)
		if t.kind == "crystal":
			if not lv.crystal_colors.has(t.group):
				lv.crystal_colors[t.group] = {}
			lv.crystal_colors[t.group][t.number] = t.crystal_colour

	for g in scene.get_node("Gates").get_children():
		var x := roundi(g.position.x / 16.0)
		lv.gates[g.id] = {"x": x, "y0": 0, "y1": 10}
		var p := {"type": g.type, "hint": g.hint, "x": x}
		match g.type:
			"levers":
				p.target = Array(g.answer).map(func(v): return v == 1)
				if g.linked:
					p.linked = true
					p.start = p.target.duplicate()
					p.scramble = _from_one(g.presses)
			"dials":
				p.target = Array(g.answer)
			"sequence":
				p.order = _from_one(g.order)
			"runes":
				p.presses = _from_one(g.presses)
			"torches":
				p.time = g.seconds
		lv.puzzles[g.id] = p
	scene.free()
	return lv


static func _from_one(numbers: PackedInt32Array) -> Array:
	return Array(numbers).map(func(v): return v - 1)


## "SPEAKER|words" lines into [speaker, words] pairs.
static func _spoken(source: PackedStringArray) -> Array:
	var out: Array = []
	for line in source:
		var parts := line.split("|", true, 1)
		out.append([parts[0], parts[1]] if parts.size() > 1 else ["", parts[0]])
	return out
