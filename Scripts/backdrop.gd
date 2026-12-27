extends Node2D
## Banded pixel sky with parallax hills, clouds and drifting motes.
## It follows the screen; `scroll` is the camera position.

const Art := preload("res://Scripts/art.gd")

const THEMES := {
	"green": {"sky": ["3f6fd8", "5d93e8", "8cc4f0", "c8ecf4"], "far": "6aa6b8", "near": "3f7f78", "mote": "fdf6b0"},
	"sand": {"sky": ["5a4a9c", "a8609c", "f08c74", "fbd09a"], "far": "c47c78", "near": "8c5466", "mote": "fbe3b0"},
	"amber": {"sky": ["442a5c", "8c3c5c", "dc6c48", "fca848"], "far": "9c4c48", "near": "5c2c44", "mote": "feae34"},
	"lava": {"sky": ["160c1c", "2c1224", "4c1a28", "7c2a28"], "far": "3c1828", "near": "24101c", "mote": "f77622"},
	"ice": {"sky": ["1c2a5c", "34508c", "5c84bc", "a4d0e8"], "far": "6c8cbc", "near": "445c8c", "mote": "ffffff"},
	"keep": {"sky": ["07050f", "120c24", "1f1438", "35204e"], "far": "1c1430", "near": "100b1e", "mote": "b55088"},
	"swamp": {"sky": ["10303c", "1c4c54", "34746c", "7cb08c"], "far": "3c6c64", "near": "1c4444", "mote": "c8ff9c"},
	"dusk": {"sky": ["2c1c4c", "6c2c5c", "c45448", "f4a458"], "far": "8c4450", "near": "542840", "mote": "fee761"},
	"cave": {"sky": ["080614", "100c28", "1c1844", "2c2c64"], "far": "241c48", "near": "140f2c", "mote": "2ce8f5"},
	"cloud": {"sky": ["2c7cd8", "54a4ec", "90ccf8", "e4f4fc"], "far": "b4d4ec", "near": "8cb0dc", "mote": "ffffff"},
	"menu": {"sky": ["14123c", "3c2c6c", "a4507c", "fca868"], "far": "6c3c6c", "near": "382454", "mote": "fee761"},
}

var theme := "green"
var scroll := Vector2.ZERO
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	var wide := get_viewport_rect().size.x
	var t: Dictionary = THEMES[theme]
	var sky: Array = t.sky
	var bands := [0, 64, 112, 150, 216]
	for i in 4:
		draw_rect(Rect2(0, bands[i], wide, bands[i + 1] - bands[i]), Color(sky[i]))
		if i > 0:
			# Dithered seam between the bands.
			for x in range(0, int(wide), 4):
				draw_rect(Rect2(x, bands[i] - 2, 2, 2), Color(sky[i]))
				draw_rect(Rect2(x + 2, bands[i] - 4, 1, 1), Color(sky[i]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	if theme in ["keep", "menu", "lava", "cave"]:
		for i in 60:
			var at := Vector2(rng.randi_range(0, 383), rng.randi_range(0, 100))
			if sin(clock * 2.0 + i) > -0.6:
				draw_rect(Rect2(at, Vector2(1, 1)), Color(1, 1, 1, 0.7))
		# Pixel moon or dead sun.
		var moon := Vector2(300, 44)
		draw_texture_rect(Art.glow(), Rect2(moon - Vector2(40, 40), Vector2(80, 80)), false, Color(1.0, 0.7, 0.5, 0.45))
		draw_circle(moon, 17, Color("fbe3c0") if theme != "keep" else Color("07050f"))
		if theme == "keep":
			draw_arc(moon, 18, 0, TAU, 32, Color("ff6fd0"), 2.0)
	else:
		draw_texture_rect(Art.glow(), Rect2(272, 8, 80, 80), false, Color(1.0, 0.95, 0.7, 0.55))
		draw_circle(Vector2(312, 48), 13, Color("fff4c8"))
		for i in 6:
			var w := rng.randi_range(24, 52)
			var x := fposmod(rng.randf_range(0, 460) + clock * (3.0 + i % 3) - scroll.x * 0.08, 460.0) - 60.0
			var y := rng.randi_range(14, 90)
			var c := Color(1, 1, 1, 0.55)
			draw_rect(Rect2(floorf(x), y, w, 5), c)
			draw_rect(Rect2(floorf(x) + 6, y - 4, w - 16, 4), c)
			draw_rect(Rect2(floorf(x) + 10, y + 5, w - 18, 3), Color(1, 1, 1, 0.3))
	_ridge(Color(t.far), 0.2, 128.0, 34.0, 0.021)
	_skyline(Color(t.far).darkened(0.12), wide)
	_ridge(Color(t.near), 0.45, 168.0, 24.0, 0.037)
	for i in 30:
		var speed := rng.randf_range(4, 14)
		var x := fposmod(rng.randf_range(0, 400) + sin(clock + i) * 6.0 - scroll.x * 0.7, 400.0) - 8.0
		var up := theme in ["lava", "menu", "keep", "amber"]
		var y := fposmod(rng.randf_range(0, 216) + clock * speed * (-1.0 if up else 1.0), 216.0)
		draw_rect(Rect2(floorf(x), floorf(y), 1 + i % 2, 1 + i % 2), Color(Color(t.mote), 0.75))


## Landmarks that give every realm its own horizon.
func _skyline(color: Color, wide: float) -> void:
	var span := 230.0
	for i in range(-1, int(wide / span) + 2):
		var x := floorf(i * span + 70.0 - fposmod(scroll.x * 0.3, span))
		var base := 150.0
		match theme:
			"green", "swamp":
				for k in 7:
					var h := 26.0 + (k * 17) % 23
					var bx := x + k * 13
					for tier in 3:
						var y := base - h + tier * h * 0.22
						draw_colored_polygon(PackedVector2Array([Vector2(bx - 5 - tier * 2, y + 14), Vector2(bx, y), Vector2(bx + 5 + tier * 2, y + 14)]), color)
					draw_rect(Rect2(bx - 1, base - h * 0.4, 2, h), color)
			"cave":
				for k in 8:
					var h := 30.0 + (k * 31) % 46
					var sx := x + k * 30
					draw_colored_polygon(PackedVector2Array([Vector2(sx - 7, base + 20), Vector2(sx - 3, base - h), Vector2(sx + 2, base - h - 9), Vector2(sx + 8, base + 20)]), color)
					draw_line(Vector2(sx + 2, base - h - 9), Vector2(sx - 2, base), Color("2ce8f5", 0.45 + 0.25 * sin(clock * 2.0 + k)), 1.0)
			"cloud":
				for ruin in [[0, 70], [70, 46], [130, 84]]:
					var p := Vector2(x + ruin[0], base - ruin[1] + sin(clock * 0.6 + ruin[0]) * 3.0).floor()
					for k in 3:
						draw_rect(Rect2(p + Vector2(k * 14, 0), Vector2(7, 26)), color)
					draw_rect(Rect2(p + Vector2(-4, -5), Vector2(43, 5)), color)
					draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 26), p + Vector2(39, 26), p + Vector2(16, 44)]), color)
			"sand", "dusk":
				for pyramid in [[0, 54], [44, 34]]:
					var p := Vector2(x + pyramid[0], base)
					var h: float = pyramid[1]
					draw_colored_polygon(PackedVector2Array([p + Vector2(-h, 0), p + Vector2(0, -h), p + Vector2(h, 0)]), color)
					draw_colored_polygon(PackedVector2Array([p + Vector2(0, -h), p + Vector2(h, 0), p + Vector2(h * 0.25, 0)]), color.darkened(0.18))
			"amber":
				for shroom in [[0, 62, 30], [52, 38, 18], [88, 50, 22]]:
					var p := Vector2(x + shroom[0], base)
					draw_rect(Rect2(p + Vector2(-4, -shroom[1]), Vector2(8, shroom[1])), color)
					draw_circle(p + Vector2(0, -shroom[1]), shroom[2] * 0.62, color)
					draw_rect(Rect2(p + Vector2(-shroom[2], -shroom[1]), Vector2(shroom[2] * 2, 6)), color)
					draw_rect(Rect2(p + Vector2(-6, -shroom[1] - 8), Vector2(3, 3)), color.lightened(0.35))
					draw_rect(Rect2(p + Vector2(7, -shroom[1] - 3), Vector2(2, 2)), color.lightened(0.35))
			"lava":
				for k in 9:
					var h := 18.0 + (k * 29) % 40
					var sx := x + k * 26
					draw_colored_polygon(PackedVector2Array([Vector2(sx - 9, 0), Vector2(sx + 9, 0), Vector2(sx, h)]), color)
				draw_texture_rect(Art.glow(), Rect2(x, 120, 180, 90), false, Color(1.0, 0.35, 0.1, 0.4 + 0.08 * sin(clock * 2.0)))
			"ice":
				for peak in [[0, 84], [62, 58], [118, 72]]:
					var p := Vector2(x + peak[0], base)
					var h: float = peak[1]
					draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.7, 0), p + Vector2(0, -h), p + Vector2(h * 0.7, 0)]), color)
					draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.2, -h * 0.71), p + Vector2(0, -h), p + Vector2(h * 0.2, -h * 0.71), p + Vector2(h * 0.05, -h * 0.8), p + Vector2(-h * 0.07, -h * 0.69)]), Color("e8f4ff"))
			"keep":
				for tower in [[0, 62], [18, 94], [38, 74], [58, 50]]:
					var p := Vector2(x + tower[0], base - tower[1])
					draw_rect(Rect2(p, Vector2(14, tower[1] + 20)), color)
					draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 0), p + Vector2(7, -16), p + Vector2(17, 0)]), color)
					for k in 3:
						if sin(clock + tower[0] + k * 3.0) > -0.3:
							draw_rect(Rect2(p + Vector2(6, 8 + k * 16), Vector2(2, 4)), Color("ff6fd0"))


func _ridge(color: Color, depth: float, base: float, height: float, freq: float) -> void:
	for x in range(0, int(get_viewport_rect().size.x), 2):
		var wx := x + floorf(scroll.x * depth)
		var y := base - absf(sin(wx * freq)) * height - absf(sin(wx * freq * 2.7 + 1.3)) * height * 0.45
		y = floorf((y - scroll.y * depth * 0.3) / 2.0) * 2.0
		draw_rect(Rect2(x, y, 2, 216 - y), color)
		draw_rect(Rect2(x, y, 2, 2), color.lightened(0.18))
