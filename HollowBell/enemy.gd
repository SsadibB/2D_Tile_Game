extends Node2D
## Every creature, including the five bosses. Behaviour and looks live here;
## the World decides what happens when something is hit.

const Art := preload("art.gd")
const SLIME_GREEN := preload("res://Sprites/sprites/slime_green.png")
const SLIME_PURPLE := preload("res://Sprites/sprites/slime_purple.png")

const STATS := {
	"s": {"hp": 1, "coins": 2, "size": Vector2(14, 12)},
	"j": {"hp": 2, "coins": 3, "size": Vector2(14, 12)},
	"w": {"hp": 2, "coins": 4, "size": Vector2(14, 18)},
	"e": {"hp": 999, "coins": 0, "size": Vector2(16, 10)},
	"k": {"hp": 3, "coins": 5, "size": Vector2(12, 20)},
	"b": {"hp": 1, "coins": 3, "size": Vector2(14, 10)},
	"p": {"hp": 2, "coins": 4, "size": Vector2(14, 12)},
	"a": {"hp": 2, "coins": 5, "size": Vector2(12, 20)},
	"r": {"hp": 4, "coins": 8, "size": Vector2(20, 16)},
	"g": {"hp": 2, "coins": 4, "size": Vector2(14, 16)},
	"x": {"hp": 2, "coins": 6, "size": Vector2(16, 16)},
	"n": {"hp": 4, "coins": 10, "size": Vector2(24, 18)},
	"u": {"hp": 3, "coins": 6, "size": Vector2(14, 28)},
	"gravedigger": {"hp": 24, "coins": 60, "size": Vector2(30, 52), "name": "OSRIC THE GRAVEDIGGER"},
	"brood": {"hp": 32, "coins": 80, "size": Vector2(52, 34), "name": "THE BROOD MOTHER"},
	"foreman": {"hp": 40, "coins": 100, "size": Vector2(40, 40), "name": "THE FOREMAN"},
	"abbot": {"hp": 46, "coins": 120, "size": Vector2(30, 56), "name": "THE FROZEN ABBOT"},
	"hollow": {"hp": 999, "coins": 0, "size": Vector2(24, 40)},
}

var kind := "s"
var world: Node2D
var home := Vector2.ZERO
var hp := 1
var max_hp := 1
var timer := 0.0
var state := 0
var dir := -1.0
var velocity := Vector2.ZERO
var anim := 0.0
var hurt_flash := 0.0
var stun := 0.0
var hit_by := -1      # id of the last sword swing that connected
var is_boss := false
var awake := false    # bosses wait until you come near


func setup(k: String, w: Node2D, at: Vector2) -> void:
	kind = k
	world = w
	position = at
	# Stand small creatures on the floor of the tile they were placed in.
	if k in ["k", "a", "r", "g", "x", "n", "u"]:
		position.y += 8.0 - STATS[k].size.y * 0.5
	home = position
	hp = STATS[k].hp
	max_hp = hp
	is_boss = k in ["gravedigger", "brood", "foreman", "abbot"]
	if k == "e":
		timer = fmod(at.x * 0.023, 2.0)
	if k == "p":
		position.y += 2.0
		home = position


func size() -> Vector2:
	return STATS[kind].size


func rect() -> Rect2:
	return Rect2(position - size() * 0.5, size())


## Watching eyes: 0 closed, 1 about to open, 2 open.
func eye_state() -> int:
	var t := fmod(timer, 5.0)
	if t < 2.4:
		return 0
	return 1 if t < 3.2 else 2


func _ground_ahead(distance: float) -> bool:
	var ahead := position + Vector2(dir * distance, 0)
	return not world.solid_at(ahead) and world.solid_at(Vector2(ahead.x, home.y + size().y * 0.5 + 4.0))


func _walk(speed: float, delta: float) -> bool:
	if _ground_ahead(9.0):
		position.x += dir * speed * delta
		return true
	return false


func think(p: Vector2, delta: float) -> void:
	anim += delta
	hurt_flash -= delta
	queue_redraw()
	if kind == "e":
		timer += delta
		return
	if stun > 0.0:
		stun -= delta
		return
	timer -= delta
	var d := p + Vector2(0, 4) - position
	var dist := d.length()
	match kind:
		"s":
			if not _walk(24.0, delta):
				dir = -dir
		"j":
			_hop(d, delta, 100.0, -200.0, 45.0, 1.1)
		"w":
			if dist < 130.0:
				position += d.normalized() * (20.0 if world.shuttered else 32.0) * delta
		"k":
			if state == 1:      # winding up
				if timer <= 0.0:
					state = 2
					timer = 0.25
			elif state == 2:    # swinging
				if Rect2(position + Vector2(0 if dir > 0 else -22, -10), Vector2(22, 20)).has_point(p + Vector2(0, 4)):
					world.hurt_from(position)
				if timer <= 0.0:
					state = 0
					timer = 0.7
			elif absf(d.y) < 20.0 and absf(d.x) < 110.0:
				dir = signf(d.x)
				if absf(d.x) < 20.0 and timer <= 0.0:
					state = 1
					timer = 0.45
				elif absf(d.x) >= 18.0:
					_walk(34.0, delta)
			elif not _walk(18.0, delta):
				dir = -dir
		"g", "x":
			if kind == "x" and state == 0:      # hiding in a crate
				if absf(d.x) < 56.0 and absf(d.y) < 24.0:
					state = 3
					velocity = Vector2(signf(d.x) * 60.0, -190.0)
			elif state == 3:                    # leaping out
				_fall(delta, 0)
				if velocity.y == 0.0:
					state = 0 if kind == "g" else 4
			elif state == 1:
				if timer <= 0.0:
					state = 2
					timer = 0.25
			elif state == 2:
				if Rect2(position + Vector2(0 if dir > 0 else -18, -8), Vector2(18, 16)).has_point(p + Vector2(0, 4)):
					world.hurt_from(position)
				if timer <= 0.0:
					state = 0 if kind == "g" else 4
					timer = 0.9
			elif absf(d.y) < 20.0 and absf(d.x) < 120.0:
				dir = signf(d.x)
				if absf(d.x) < 18.0 and timer <= 0.0:
					state = 1
					timer = 0.4
				elif absf(d.x) >= 16.0:
					_walk(44.0, delta)
			elif not _walk(22.0, delta):
				dir = -dir
		"n":
			dir = signf(d.x)
			if dist < 190.0 and absf(d.y) < 60.0 and timer <= 0.0:
				timer = 2.8
				world.shoot(position + Vector2(dir * 14, -3), Vector2(dir * 105.0, 0), "ball", false)
				world.sound.emit("explosion")
		"u":
			var seen := absf(d.y) < 24.0 and absf(d.x) < 110.0
			if seen:
				dir = signf(d.x)
			if not _walk(62.0 if seen else 26.0, delta) and not seen:
				dir = -dir
		"b":
			if state == 0:
				position = home + Vector2(sin(anim * 1.6) * 20.0, sin(anim * 4.0) * 4.0)
				if dist < 90.0 and timer <= 0.0:
					state = 1
					velocity = d.normalized() * 105.0
					timer = 0.9
			elif state == 1:
				position += velocity * delta
				if timer <= 0.0:
					state = 2
			else:
				position = position.move_toward(home, 50.0 * delta)
				if position.distance_to(home) < 3.0:
					state = 0
					timer = 1.6
		"p":
			if state == 0:
				if absf(d.x) < 26.0 and d.y > 0.0:
					state = 1
			elif state == 1:    # dropping on its thread
				position.y += 130.0 * delta
				if world.solid_at(position + Vector2(0, 8)):
					state = 2
			else:
				dir = signf(d.x) if absf(d.x) > 4.0 else dir
				if world.solid_at(position + Vector2(0, 10)):
					home.y = position.y
					_walk(42.0 if absf(d.x) < 120.0 else 0.0, delta)
		"a":
			dir = signf(d.x)
			if dist < 170.0 and timer <= 0.0:
				timer = 2.1
				world.shoot(position + Vector2(dir * 8, -6), Vector2(clampf(d.x, -150.0, 150.0) * 0.85, -170.0), "bomb", true)
		"r":
			if state == 0:
				if not _walk(20.0, delta):
					dir = -dir
				if absf(d.y) < 16.0 and absf(d.x) < 120.0 and timer <= 0.0:
					dir = signf(d.x)
					state = 1
					timer = 0.6
			elif state == 1:
				if timer <= 0.0:
					state = 2
					timer = 1.2
			elif not _walk(170.0, delta) or timer <= 0.0:
				state = 0
				timer = 1.4
				stun = 1.0
		"gravedigger":
			dir = signf(d.x) if state == 0 else dir
			if state == 0:
				_walk(30.0, delta)
				if timer <= 0.0:
					state = 1 if absf(d.x) < 60.0 else 2
					timer = 0.6
			elif state == 1:    # slam the shovel: shock waves both ways
				if timer <= 0.0:
					for side in [-1.0, 1.0]:
						world.shoot(position + Vector2(side * 14, 14), Vector2(side * 105.0, 0), "wave", false)
					world.shake.emit(5.0)
					state = 0
					timer = 2.4 if hp > max_hp / 2 else 1.5
			elif state == 2 and timer <= 0.0:  # leap
				velocity = Vector2(dir * 80.0, -250.0)
				state = 3
			if state == 3:
				_fall(delta, 0)
		"brood":
			if state == 0:
				dir = signf(d.x)
				_walk(44.0 if hp > max_hp / 2 else 66.0, delta)
				if timer <= 0.0:
					state = 1 if randf() < 0.5 else 2
					timer = 0.5
			elif state == 1:    # spit web
				if timer <= 0.0:
					for spread in [-0.3, 0.0, 0.3]:
						world.shoot(position, d.normalized().rotated(spread) * 85.0, "web", false)
					state = 0
					timer = 2.0
			elif state == 2 and timer <= 0.0:
				velocity = Vector2(clampf(d.x, -130.0, 130.0), -270.0)
				state = 3
			if state == 3:
				_fall(delta, 0)
		"foreman":
			if state == 0:
				dir = signf(d.x)
				if timer <= 0.0:
					state = 1 if randf() < 0.55 else 3
					timer = 0.7
			elif state == 1:    # charge
				if timer <= 0.0:
					state = 2
					timer = 1.6
			elif state == 2:
				if not _walk(165.0, delta) or timer <= 0.0:
					state = 0
					timer = 1.0
					stun = 1.1
					world.shake.emit(5.0)
			elif timer <= 0.0:  # throw picks
				for i in 3:
					world.shoot(position + Vector2(0, -14), Vector2(dir * (50.0 + i * 35.0), -190.0), "pick", true)
				state = 0
				timer = 1.6
		"abbot":
			if state == 0:
				dir = signf(d.x)
				position.y = home.y - 14.0 + sin(anim * 2.0) * 6.0
				position.x = move_toward(position.x, p.x - dir * 70.0, 28.0 * delta)
				if timer <= 0.0:
					state = 1 if randf() < 0.55 else 2
					timer = 0.8
			elif state == 1:    # ring of ice
				if timer <= 0.0:
					var count := 8 if hp > max_hp / 2 else 12
					for i in count:
						world.shoot(position, Vector2.from_angle(TAU * i / count + anim) * 75.0, "ice", false)
					state = 0
					timer = 2.2
			elif timer <= 0.0:  # icicles from the ceiling
				for i in 5:
					world.shoot(Vector2(p.x - 64.0 + i * 32.0, position.y - 80.0), Vector2(0, 95.0), "ice", false)
				state = 0
				timer = 2.0
		"hollow":
			position += d.normalized() * (21.0 + world.braziers_lit() * 5.0) * delta


func _hop(d: Vector2, delta: float, sight: float, jump: float, speed: float, rest: float) -> void:
	if velocity.y == 0.0 and timer <= 0.0 and d.length() < sight:
		velocity.y = jump
		dir = signf(d.x)
	if velocity.y != 0.0:
		velocity.x = dir * speed
		_fall(delta, rest)


func _fall(delta: float, rest: float) -> void:
	velocity.y += 600.0 * delta
	var next_x := position.x + velocity.x * delta
	var side := signf(velocity.x) * size().x * 0.5
	if not world.solid_at(Vector2(next_x + side, position.y)) and world.solid_at(Vector2(next_x, home.y + size().y * 0.5 + 8)):
		position.x = next_x
	position.y += velocity.y * delta
	if velocity.y > 0.0 and position.y >= home.y:
		position.y = home.y
		velocity = Vector2.ZERO
		timer = rest if rest > 0.0 else 1.2
		if is_boss:
			state = 0
			world.shake.emit(4.0)


## Which pack sprite each creature wears, and how it is scaled and tinted.
const LOOKS := {
	"g": {"pack": "pig", "scale": 1.0},
	"x": {"pack": "pig", "scale": 1.0},
	"a": {"pack": "bombpig", "scale": 1.0},
	"r": {"pack": "kingpig", "scale": 1.0},
	"k": {"pack": "2-Enemy-Bald Pirate", "scale": 0.5, "tint": Color(0.8, 0.95, 0.85)},
	"u": {"pack": "3-Enemy-Cucumber", "scale": 0.5},
	"gravedigger": {"pack": "4-Enemy-Big Guy", "scale": 1.0},
	"brood": {"pack": "6-Enemy-Whale", "scale": 1.3, "tint": Color(0.85, 0.65, 1.0)},
	"foreman": {"pack": "02-King", "scale": 2.0, "tint": Color(1.0, 0.8, 0.7)},
	"abbot": {"pack": "5-Enemy-Captain", "scale": 1.0, "tint": Color(0.75, 0.9, 1.1)},
}


func _moving() -> bool:
	match kind:
		"a":
			return false
		"g", "x":
			return state == 0 or state == 4
	return state == 0 or state == 2


func _attacking() -> bool:
	match kind:
		"a":
			return timer > 1.7
		"k", "g", "x", "r":
			return state == 1 or state == 2
		"u":
			return false
		"abbot":
			return state != 0
	return state == 1


func _frames(pack: String) -> Array:
	var p := Art.PIGS
	match pack:
		"pig":
			if _attacking():
				return Art.strip(p + "03-Pig/Attack (34x28).png", 34)
			return Art.strip(p + ("03-Pig/Run (34x28).png" if _moving() else "03-Pig/Idle (34x28).png"), 34)
		"bombpig":
			return Art.strip(p + "05-Pig Thowing a Bomb/Idle (26x26).png", 26)
		"kingpig", "02-King":
			if _attacking():
				return Art.strip(p + "02-King Pig/Attack (38x28).png", 38)
			return Art.strip(p + ("02-King Pig/Run (38x28).png" if _moving() else "02-King Pig/Idle (38x28).png"), 38)
	if _attacking():
		return Art.numbered(p + pack + "/7-Attack")
	return Art.numbered(p + pack + ("/2-Run" if _moving() else "/1-Idle"))


func _draw_sprite() -> void:
	var look: Dictionary = LOOKS[kind]
	var tint: Color = look.get("tint", Color.WHITE)
	var feet := Vector2(0, size().y * 0.5)
	# A flashing tint warns of the blow that is coming.
	if state == 1 and int(anim * 14.0) % 2 == 0:
		tint = Color(1.6, 0.6, 0.5)
	if kind == "x" and state == 0:
		var box := Art.strip(Art.PIGS + "06-Pig Hide in the Box/Jump Anticipation (26x20).png", 26)
		var frame: Texture2D = box[0]
		Art.stamp(self, frame, feet, Art.anchor(frame), 1.0, false)
		return
	# Pigs face left in their sheets, the sailors too.
	var idle: Array
	match look.pack:
		"pig":
			idle = Art.strip(Art.PIGS + "03-Pig/Idle (34x28).png", 34)
		"bombpig":
			idle = Art.strip(Art.PIGS + "05-Pig Thowing a Bomb/Idle (26x26).png", 26)
		"kingpig", "02-King":
			idle = Art.strip(Art.PIGS + "02-King Pig/Idle (38x28).png", 38)
		_:
			idle = Art.numbered(Art.PIGS + look.pack + "/1-Idle")
	var frames := _frames(look.pack)
	Art.stamp(self, Art.pick(frames, anim, 14.0), feet, Art.anchor(idle[0]), look.scale, dir > 0.0, tint)
	if _attacking() and state == 1:
		var bang := Art.numbered(Art.PIGS + "7-Objects/5-Exclamation Dialog/1-Opening")
		var mark: Texture2D = bang[bang.size() - 1]
		Art.stamp(self, mark, Vector2(0, -size().y * 0.5 - 4.0), Art.anchor(mark), 0.5)


func _draw() -> void:
	var tint := Color(3, 3, 3) if hurt_flash > 0.0 else Color.WHITE
	self_modulate = tint
	var flip := 1.0 if dir >= 0.0 else -1.0
	var warn := state == 1 and int(anim * 14.0) % 2 == 0
	if LOOKS.has(kind):
		_draw_sprite()
		return
	match kind:
		"n":
			var p := Art.PIGS + "10-Cannon/"
			var frames := Art.strip(p + "Shoot (44x28).png", 44)
			var idle := Art.tex(p + "Idle.png")
			var firing := timer > 2.4
			var frame: Texture2D = frames[mini(int((2.8 - timer) * 10.0), frames.size() - 1)] if firing else idle
			Art.stamp(self, frame, Vector2(0, size().y * 0.5), Art.anchor(idle), 1.0, dir > 0.0)
		"s", "j":
			var tex := SLIME_GREEN if kind == "s" else SLIME_PURPLE
			var frame := int(anim * 6.0) % 4
			draw_texture_rect_region(tex, Rect2(-12, -16, 24, 24), Rect2(frame * 24, 24, 24, 24))
		"w":
			var bob := sin(anim * 3.0) * 2.0
			var body := Color(0.75, 0.82, 0.9, 0.75)
			draw_circle(Vector2(0, -3 + bob), 6, body)
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -3 + bob), Vector2(6, -3 + bob),
				Vector2(5, 11 + bob), Vector2(2, 7 + bob), Vector2(0, 12 + bob), Vector2(-3, 7 + bob), Vector2(-6, 10 + bob)]), body)
			draw_rect(Rect2(-4, -5 + bob, 2, 3), Color.BLACK)
			draw_rect(Rect2(2, -5 + bob, 2, 3), Color.BLACK)
			draw_rect(Rect2(-1, 0 + bob, 2, 4), Color.BLACK)
		"e":
			var s := eye_state()
			var open := [0.8, 2.5 + sin(anim * 30.0), 5.0][s] as float
			var pts := PackedVector2Array()
			for i in 16:
				var a := TAU * i / 16.0
				pts.append(Vector2(cos(a) * 9.0, sin(a) * open))
			draw_colored_polygon(pts, Color(0.85, 0.8, 0.75) if s == 2 else Color(0.35, 0.2, 0.25))
			if s > 0:
				draw_circle(Vector2.ZERO, minf(open, 3.0), Color(1.0, 0.85, 0.3) if s == 1 else Color(1.0, 0.1, 0.1))
				draw_rect(Rect2(-0.5, -minf(open, 3.0), 1, minf(open, 3.0) * 2), Color.BLACK)
		"b":
			var flap := sin(anim * 18.0) * 6.0
			var fur := Color(0.45, 0.25, 0.55)
			draw_colored_polygon(PackedVector2Array([Vector2(-2, 0), Vector2(-11, -flap), Vector2(-6, 3)]), fur)
			draw_colored_polygon(PackedVector2Array([Vector2(2, 0), Vector2(11, -flap), Vector2(6, 3)]), fur)
			draw_circle(Vector2.ZERO, 4, fur.darkened(0.3))
			draw_rect(Rect2(-2.5, -2, 1.5, 1.5), Color(1, 0.3, 0.2))
			draw_rect(Rect2(1, -2, 1.5, 1.5), Color(1, 0.3, 0.2))
		"p":
			if state < 2:
				draw_line(Vector2(0, -3), Vector2(0, home.y - position.y - 8), Color(0.8, 0.8, 0.85, 0.5), 0.5)
			var legs := Color(0.35, 0.22, 0.3)
			for side in [-1.0, 1.0]:
				for i in 3:
					var w := sin(anim * 12.0 + i * 2.0) * 1.5
					draw_polyline(PackedVector2Array([Vector2(side * 2, 0), Vector2(side * (6 + i), -4 + i * 2 + w), Vector2(side * (8 + i), 5)]), legs, 1.0)
			draw_circle(Vector2(0, 0), 5, Color(0.2, 0.1, 0.18))
			draw_circle(Vector2(0, -1), 2.5, Color(0.55, 0.12, 0.15) if not warn else Color(1, 0.6, 0.2))
			draw_rect(Rect2(flip * 3 - 2, -1, 1, 1), Color(1, 0.2, 0.2))
			draw_rect(Rect2(flip * 3 + 1, -1, 1, 1), Color(1, 0.2, 0.2))
		"hollow":
			var bob := sin(anim * 2.0) * 3.0
			var smoke := Color(0.06, 0.0, 0.08, 0.92)
			for i in 7:
				var a := anim * 1.3 + i * TAU / 7.0
				draw_circle(Vector2(cos(a) * 9.0, sin(a) * 12.0 + bob), 9, smoke)
			draw_circle(Vector2(0, -14 + bob), 8, Color(0.2, 0.2, 0.25))
			draw_rect(Rect2(-2, -26 + bob, 4, 8), Color(0.5, 0.05, 0.08))
			var eye := Color(0.5, 0.5, 0.5) if stun > 0.0 else Color(1.0, 0.1, 0.1)
			draw_rect(Rect2(-5, -15 + bob, 3, 2), eye)
			draw_rect(Rect2(2, -15 + bob, 3, 2), eye)
