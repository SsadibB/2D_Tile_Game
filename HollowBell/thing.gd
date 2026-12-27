extends Node2D
## One object or trap. The World owns the rules; this node remembers state, moves
## the self-moving traps and draws.

const Art := preload("art.gd")
const TILES := preload("res://Sprites/sprites/world_tileset.png")
const COIN := preload("res://Sprites/sprites/coin.png")
const CHAIN_LENGTH := 48.0

var kind := ""
var active := false      # lit / pulled / taken / broken
var home := Vector2.ZERO
var timer := 0.0
var anim := 0.0
var segment := 0
var gem_id := ""
var reach := 0.0         # how far a crusher drops


func think(delta: float) -> void:
	anim += delta
	match kind:
		"R":
			# Waits, shivers, drops, rests, climbs back.
			var t := fmod(anim + home.x * 0.007, 3.4)
			var down := 0.0
			if t > 1.6 and t < 1.95:
				down = pow((t - 1.6) / 0.35, 2.0)
			elif t >= 1.95 and t < 2.5:
				down = 1.0
			elif t >= 2.5:
				down = 1.0 - (t - 2.5) / 0.9
			position = home + Vector2(sin(t * 60.0) if t > 1.25 and t < 1.6 else 0.0, reach * down)
		"m":
			var angle := PI * 0.5 + sin(anim * 1.8 + home.x * 0.01) * 1.1
			position = home + Vector2.from_angle(angle) * CHAIN_LENGTH
	queue_redraw()


func _stamp(frame: Texture2D, feet: Vector2, scale := 1.0) -> void:
	Art.stamp(self, frame, feet, Vector2(frame.get_width() * 0.5, frame.get_height()), scale)


func _draw() -> void:
	var items := Art.FREE + "Items/"
	var traps := Art.FREE + "Traps/"
	var pigs := Art.PIGS
	match kind:
		"o":
			var frame := int(anim * 10.0 + home.x * 0.1) % 12
			draw_texture_rect_region(COIN, Rect2(-6, -6, 12, 12), Rect2(frame * 16, 0, 16, 16))
		"*":
			var y := sin(anim * 3.0) * 2.0
			var frames := Art.strip(pigs + "12-Live and Coins/Big Diamond Idle (18x14).png", 18)
			_stamp(Art.pick(frames, anim), Vector2(0, 7 + y))
		"f":
			var fruit := ["Apple", "Cherries", "Strawberry", "Bananas"]
			var frames := Art.strip(items + "Fruits/%s.png" % fruit[int(home.x / 16) % fruit.size()], 32)
			_stamp(Art.pick(frames, anim, 16.0), Vector2(0, 16), 0.9)
		"h":
			var box := items + "Boxes/Box%d/" % (1 + int(home.x / 16) % 3)
			if active:
				var frames := Art.strip(box + "Break.png", 28)
				_stamp(frames[mini(int((0.3 - timer) * 14.0), frames.size() - 1)], Vector2(0, 8), 0.8)
			else:
				_stamp(Art.tex(box + "Idle.png"), Vector2(0, 8), 0.8)
		"O":
			var y := sin(anim * 3.0)
			draw_texture_rect_region(TILES, Rect2(-8, -8 + y, 16, 16), Rect2(16, 112, 16, 16))
		"N":
			var y := sin(anim * 2.0) * 1.5
			draw_rect(Rect2(-4, -5 + y, 8, 10), Color(0.93, 0.88, 0.7))
			for i in 3:
				draw_rect(Rect2(-2, -3 + i * 3 + y, 5, 1), Color(0.35, 0.2, 0.15))
		"K":
			var y := sin(anim * 3.0) * 1.5
			var gold := Color(1.0, 0.82, 0.25)
			draw_arc(Vector2(-3, y), 3, 0, TAU, 10, gold, 2)
			draw_rect(Rect2(0, -1 + y, 7, 2), gold)
			draw_rect(Rect2(5, 1 + y, 2, 3), gold)
		"L", "M":
			var tint := Color(0.9, 0.3, 0.25) if kind == "L" else Color(0.35, 0.6, 1.0)
			draw_rect(Rect2(-5, 5, 10, 3), Color(0.5, 0.45, 0.4))
			var tip := Vector2(5 if active else -5, -4)
			draw_line(Vector2(0, 6), tip, Color(0.7, 0.65, 0.55), 2)
			draw_circle(tip, 2.5, tint)
		"C":
			var frames := Art.numbered(pigs + "7-Objects/6-Candle")
			if active:
				_stamp(Art.pick(frames, anim), Vector2(0, 8), 0.6)
			else:
				draw_rect(Rect2(-2, 0, 4, 8), Color(0.9, 0.87, 0.75))
		"B":
			draw_rect(Rect2(-6, 2, 12, 3), Color(0.45, 0.4, 0.4))
			draw_rect(Rect2(-2, 5, 4, 3), Color(0.35, 0.3, 0.3))
			if active:
				for i in 3:
					var h := 7.0 + sin(anim * 12.0 + i * 2.0) * 2.0
					draw_colored_polygon(PackedVector2Array([Vector2(-6 + i * 4, 2), Vector2(-4 + i * 4, 2 - h), Vector2(-2 + i * 4, 2)]), Color(1.0, 0.5, 0.1))
		"1", "2", "3":
			var s := {"1": 0.75, "2": 1.0, "3": 1.3}[kind] as float
			var swing := sin(anim * 20.0) * 0.3 * clampf(timer, 0.0, 1.0)
			draw_set_transform(Vector2(0, -7), swing, Vector2(s, s))
			var bronze := Color(1.0, 0.75, 0.3) if active else Color(0.6, 0.45, 0.25)
			draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(5, 9), Vector2(7, 11), Vector2(-7, 11), Vector2(-5, 9)]), bronze)
			draw_circle(Vector2(0, 12), 1.8, bronze.darkened(0.4))
		"E":
			_stamp(Art.tex(pigs + "11-Door/Idle.png"), Vector2(0, 8), 0.75)
			draw_rect(Rect2(-9, -18, 18, 26), Color(0.7, 0.5, 0.9, 0.15 + 0.1 * sin(anim * 2.0)))
		"c":
			# The waystone is a flag that unfurls when it remembers you.
			var flag := items + "Checkpoints/Checkpoint/"
			if active:
				var frames := Art.strip(flag + "Checkpoint (Flag Idle)(64x64).png", 64)
				_stamp(Art.pick(frames, anim, 16.0), Vector2(0, 8), 0.6)
			else:
				_stamp(Art.tex(flag + "Checkpoint (No Flag).png"), Vector2(0, 8), 0.6)
		"Q":
			var spring := traps + "Trampoline/"
			if timer > 0.0:
				var frames := Art.strip(spring + "Jump (28x28).png", 28)
				_stamp(frames[mini(int((0.2 - timer) * 40.0), frames.size() - 1)], Vector2(0, 8), 0.75)
			else:
				_stamp(Art.tex(spring + "Idle.png"), Vector2(0, 8), 0.75)
		"T":
			var shiver := sin(anim * 50.0) if active and timer > 0.0 else 0.0
			draw_colored_polygon(PackedVector2Array([Vector2(-6 + shiver, -8), Vector2(6 + shiver, -8), Vector2(shiver, 8)]), Color(0.5, 0.52, 0.6))
		"F":
			var fire := traps + "Fire/"
			var phase := fmod(anim + home.x * 0.01, 2.6)
			if phase > 1.5:
				_stamp(Art.pick(Art.strip(fire + "On (16x32).png", 16), anim, 14.0), Vector2(0, 8))
			elif phase > 1.1:
				_stamp(Art.pick(Art.strip(fire + "Hit (16x32).png", 16), anim, 14.0), Vector2(0, 8))
			else:
				_stamp(Art.tex(fire + "Off.png"), Vector2(0, 8))
		"@":
			draw_line(Vector2(home.x - position.x - 30, 8), Vector2(home.x - position.x + 30, 8), Color(0.3, 0.3, 0.33), 1)
			var frames := Art.strip(traps + "Saw/On (38x38).png", 38)
			var frame: Texture2D = Art.pick(frames, anim, 20.0)
			Art.stamp(self, frame, Vector2(0, 3), frame.get_size() * 0.5, 0.5)
		"R":
			var head := traps + "Rock Head/"
			var falling := position.y - home.y > 2.0
			var frame := Art.tex(head + ("Idle.png" if not falling else "Blink (42x42).png"))
			if falling:
				frame = Art.pick(Art.strip(head + "Blink (42x42).png", 42), anim)
			Art.stamp(self, frame, Vector2.ZERO, frame.get_size() * 0.5, 0.75)
		"m":
			var from := home - position
			var link := Art.tex(traps + "Spiked Ball/Chain.png")
			for i in 6:
				draw_texture(link, from.lerp(Vector2.ZERO, i / 6.0) - Vector2(4, 4))
			var ball := Art.tex(traps + "Spiked Ball/Spiked Ball.png")
			Art.stamp(self, ball, Vector2.ZERO, ball.get_size() * 0.5, 0.75)
		"A":
			var frames := Art.strip(traps + "Fan/On (24x8).png", 24)
			_stamp(Art.pick(frames, anim, 20.0), Vector2(0, 8), 0.8)
			for i in 9:
				var rise := fmod(anim * 60.0 + i * 37.0, 108.0)
				draw_rect(Rect2(-8 + (i * 7) % 16, 2 - rise, 1, 5), Color(0.8, 0.9, 1.0, 0.5 * (1.0 - rise / 108.0)))
		"Y":
			var c := Color(0.35, 0.4, 0.55) if active else Color(0.3, 0.75, 1.0)
			var y := 0.0 if active else sin(anim * 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -9 + y), Vector2(5, y), Vector2(0, 8 + y), Vector2(-5, y)]), c)
