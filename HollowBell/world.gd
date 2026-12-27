extends Node2D
## Builds one level from its text rows and runs its rules.

signal message(text: String)
signal page_found
signal completed
signal died
signal sound(sound_name: String)
signal shake(amount: float)

const TILE := 16
const SLICE := 8    # columns per terrain node, to stay under the 2D light limit
const UNDERGROUND := Color(0.55, 0.5, 0.58)
const Thing := preload("thing.gd")
const Enemy := preload("enemy.gd")
const Art := preload("art.gd")
const PlayerScene := preload("player.tscn")
const TILES := preload("res://Sprites/sprites/world_tileset.png")
const TERRAIN := preload("res://Sprites/sprites/Free/Terrain/Terrain (16x16).png")
const OPENS := {"L": "G", "M": "J"}
const BARRIERS := ["G", "J", "H", "Z", "X", "V"]
const ENEMIES := ["s", "j", "w", "e", "k", "b", "p", "a", "r", "g", "x", "n", "u"]
const ITEMS := ["E", "c", "O", "N", "K", "L", "M", "C", "B", "1", "2", "3", "o", "*", "Q", "T", "F", "@", "Y", "f", "h", "R", "m", "A"]


class Slice extends Node2D:
	var world: Node2D
	var from := 0
	func _draw() -> void:
		world.draw_slice(self, from)


class Effects extends Node2D:
	var world: Node2D
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		world.draw_effects(self)


var rows: Array[String] = []
var offsets: Array[int] = []
var width := 0
var height := 0
var area: Dictionary
var info := {}           # level description, see setup()
var player: CharacterBody2D
var camera: Camera2D
var lantern: PointLight2D
var things: Array = []
var enemies: Array = []
var shots: Array = []    # {pos, vel, kind, falls, friendly, life}
var barriers := {}       # "segment:letter" -> Array of StaticBody2D
var doors := {}
var crumbles := {}
var spikes := {}
var slices: Array = []

var max_hearts := 3
var hearts := 3
var max_oil := 100.0
var oil := 100.0
var sanity := 100.0
var damage := 1
var magnet := 16.0
var bolt_cost := 12.0
var keys := 0
var coins_earned := 0
var new_gems: Array = []
var shuttered := false
var flare_time := 0.0
var slam_fx := 0.0
var checkpoint := Vector2.ZERO
var bell_progress := 0
var chase_x := -INF
var chase_speed := 0.0
var boss: Node2D
var running := true
var booms: Array = []    # {pos, age}
var hollow_waiting := false
## Set by the automated test so creatures and lights stay out of the way.
var test_mode := false


## options: rows, offsets, area, powers, boss, chase, hollow, has_page,
## gems_taken, hearts, damage, max_oil, magnet
func setup(options: Dictionary) -> void:
	info = options
	area = options.area
	rows = options.rows
	offsets = options.offsets
	height = rows.size()
	width = rows[0].length()
	max_hearts = options.get("hearts", 3)
	hearts = max_hearts
	max_oil = options.get("max_oil", 100.0)
	oil = max_oil
	damage = options.get("damage", 1)
	magnet = options.get("magnet", 16.0)
	_build_solids()
	_build_player(options.get("powers", {}))
	_build_things()
	for x in range(0, width, SLICE):
		var s := Slice.new()
		s.world = self
		s.from = x
		s.z_index = -1
		add_child(s)
		slices.append(s)
	var fx := Effects.new()
	fx.world = self
	fx.z_index = 3
	add_child(fx)
	chase_speed = options.get("chase", 0.0)
	if chase_speed > 0.0:
		chase_x = player.position.x - 120.0
	# The Hollow only appears once you reach the last chamber.
	hollow_waiting = options.get("hollow", false)


func cell(c: Vector2i) -> String:
	if c.y < 0 or c.y >= height or c.x < 0 or c.x >= width:
		return " "
	return rows[c.y][c.x]


func segment_of(x: int) -> int:
	var seg := 0
	for i in offsets.size():
		if x >= offsets[i]:
			seg = i
	return seg


func solid_at(pos: Vector2) -> bool:
	var at := Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))
	var ch := cell(at)
	if ch in BARRIERS:
		return _barrier_closed(_key(at.x, ch))
	return ch in ["#", "=", "~"]


## Each cracked wall breaks on its own; other barriers open together per stretch.
func _key(x: int, ch: String) -> String:
	return "%d:%s%s" % [segment_of(x), ch, str(x) if ch == "X" else ""]


func _barrier_closed(key: String) -> bool:
	return barriers.has(key) and not barriers[key][0].has_meta("open")


func _body(rect: Rect2, one_way := false, layer := 1) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = layer
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.one_way_collision = one_way
	body.position = rect.get_center()
	body.add_child(shape)
	add_child(body)
	return body


func _build_solids() -> void:
	# Invisible walls at both ends and a ceiling.
	_body(Rect2(-TILE, -TILE * 6, TILE, TILE * (height + 6)))
	_body(Rect2(width * TILE, -TILE * 6, TILE, TILE * (height + 6)))
	_body(Rect2(0, -TILE * 6, width * TILE, TILE))
	var columns := {}    # "segment:letter:x" -> topmost cell
	for y in height:
		var x := 0
		while x < width:
			var ch := rows[y][x]
			var start := x
			if ch == "#" or ch == "=":
				while x < width and rows[y][x] == ch:
					x += 1
				var h := TILE if ch == "#" else 6
				_body(Rect2(start * TILE, y * TILE, (x - start) * TILE, h), ch == "=")
				continue
			var rect := Rect2(x * TILE, y * TILE, TILE, TILE)
			var at := Vector2i(x, y)
			match ch:
				"~":
					crumbles[at] = {"body": _body(rect), "timer": -1.0, "gone": 0.0}
				"^":
					spikes[at] = true
				"D":
					doors[at] = _body(Rect2(rect.position - Vector2(0, TILE * 5), Vector2(TILE, TILE * 6)))
				"G", "J", "H", "Z", "X", "V":
					var key := _key(x, ch)
					_add_barrier(key, rect, ch)
					var column := "%s:%d" % [key, x]
					if not columns.has(column):
						columns[column] = [key, x, y, ch]
			x += 1
	# Barriers reach the ceiling so they cannot be jumped over.
	for c in columns.values():
		var top: float = c[2] * TILE
		_add_barrier(c[0], Rect2(c[1] * TILE, -TILE * 5, TILE, top + TILE * 5), c[3])


func _add_barrier(key: String, rect: Rect2, ch: String) -> void:
	if not barriers.has(key):
		barriers[key] = []
	barriers[key].append(_body(rect, false, 2 if ch == "V" else 1))


func _build_player(powers: Dictionary) -> void:
	for y in height:
		var x := rows[y].find("P")
		if x >= 0:
			checkpoint = Vector2(x * TILE + 8, y * TILE + 3)
	player = PlayerScene.instantiate()
	player.position = checkpoint
	player.powers = powers
	player.hero_id = info.get("hero", "knight")
	player.z_index = 2
	add_child(player)
	camera = Camera2D.new()
	camera.zoom = Vector2(4, 4)
	# Room at the edges so thumbs do not cover the knight.
	camera.limit_left = -88
	camera.limit_right = width * TILE + 88
	camera.limit_bottom = height * TILE + 36
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	player.add_child(camera)
	lantern = _light(Color(1.0, 0.82, 0.55), 0.85, 1.25)
	player.add_child(lantern)
	player.jumped.connect(func(): sound.emit("jump"))
	player.rolled.connect(func(): sound.emit("tap"))
	player.attacked.connect(func(): sound.emit("swing"))
	player.bolt_fired.connect(_fire_bolt)
	player.slammed.connect(_slam)


func _light(color: Color, size: float, energy: float) -> PointLight2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.45, Color(1, 1, 1, 0.65))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var light := PointLight2D.new()
	light.texture = tex
	light.color = color
	light.energy = energy
	light.texture_scale = maxf(size, 0.01)
	light.visible = size > 0.0
	return light


func _spawn(kind: String, at: Vector2) -> Node2D:
	var t: Node2D = Thing.new()
	t.kind = kind
	t.position = at
	t.home = at
	t.segment = segment_of(int(at.x / TILE))
	add_child(t)
	things.append(t)
	var glow := {"C": 0.0, "B": 0.0, "E": 0.35, "N": 0.25, "K": 0.25, "O": 0.2, "c": 0.15, "*": 0.15, "Y": 0.2, "F": 0.2}
	if glow.has(kind):
		var color := Color(0.4, 0.8, 1.0) if kind in ["Y", "*"] else Color(1.0, 0.7, 0.4)
		var light := _light(color, glow[kind], 1.0)
		light.name = "Glow"
		t.add_child(light)
	return t


func _spawn_enemy(kind: String, at: Vector2) -> Node2D:
	var e: Node2D = Enemy.new()
	e.setup(kind, self, at)
	add_child(e)
	enemies.append(e)
	if kind == "e" or e.is_boss:
		var glow := Color(1.0, 0.85, 0.75) if e.is_boss else Color(1.0, 0.25, 0.2)
		e.add_child(_light(glow, 0.6 if e.is_boss else 0.18, 0.5 if e.is_boss else 1.1))
	return e


func _build_things() -> void:
	var spots: Array = []
	for x in width:
		for y in height:
			if rows[y][x] == "*":
				spots.append(Vector2i(x, y))
	var gem_spots: Array = []
	for i in mini(3, spots.size()):
		gem_spots.append(spots[int((i + 0.5) * spots.size() / mini(3, spots.size()))])
	var gem_count := 0
	for x in width:
		for y in height:
			var ch := rows[y][x]
			var at := Vector2(x * TILE + 8, y * TILE + 8)
			if ch in ENEMIES:
				_spawn_enemy(ch, at)
			elif ch == "W":
				var kind: String = info.get("boss", "gravedigger")
				boss = _spawn_enemy(kind, at + Vector2(0, 8 - Enemy.STATS[kind].size.y * 0.5))
			elif ch in ITEMS:
				if ch == "N" and info.get("has_page", false):
					continue
				var id := ""
				if ch == "*":
					if not Vector2i(x, y) in gem_spots:
						_spawn("f", at)
						continue
					id = str(gem_count)
					gem_count += 1
					if id in info.get("gems_taken", []):
						continue
				var made := _spawn(ch, at)
				made.gem_id = id
				if ch == "R":
					var below := y + 1
					while below < height and not rows[below][x] in ["#", "="]:
						below += 1
					made.reach = maxf(0.0, below * TILE - 16.0 - at.y)
	# A waystone where each new stretch of the level begins.
	for i in range(1, offsets.size()):
		var x := offsets[i] + 1
		for y in range(height - 1, 0, -1):
			if cell(Vector2i(x, y - 1)) == " " and cell(Vector2i(x, y)) == "#":
				_spawn("c", Vector2(x * TILE + 8, y * TILE - 8))
				break
	# Crates full of coins, standing about on open ground.
	var rng := RandomNumberGenerator.new()
	rng.seed = width * 31 + height
	var at_x := 14
	while at_x < width - 10:
		var row := height - 3
		if cell(Vector2i(at_x, row)) == " " and cell(Vector2i(at_x, row + 1)) == "#" and cell(Vector2i(at_x, row - 1)) == " ":
			_spawn("h", Vector2(at_x * TILE + 8, row * TILE + 8))
		at_x += rng.randi_range(17, 31)
	# A diary page for levels that do not place one by hand: just past the middle.
	if not info.get("has_page", false) and not "".join(rows).contains("N"):
		var x := int(width * 0.55)
		while x < width - 2 and not (cell(Vector2i(x, height - 3)) == " " and cell(Vector2i(x, height - 2)) == "#"):
			x += 1
		_spawn("N", Vector2(x * TILE + 8, (height - 3) * TILE + 8))


func _physics_process(delta: float) -> void:
	if not running or test_mode:
		return
	var p := player.position
	slam_fx = maxf(0.0, slam_fx - delta)
	_update_lantern(delta)
	_update_crumbles(delta)
	for t in things.duplicate():
		if not is_instance_valid(t):
			continue
		var near: bool = absf(t.position.x - p.x) < 280.0
		t.visible = near and t.kind != "O_wait"
		if near or t.kind == "O_wait":
			_update_thing(t, p, delta)
			if not running:
				return
	for e in enemies.duplicate():
		if is_instance_valid(e):
			_update_enemy(e, p, delta)
			if not running:
				return
	if hollow_waiting and p.x > (offsets[-1] + 3) * TILE:
		hollow_waiting = false
		boss = _spawn_enemy("hollow", Vector2((offsets[-1] + width) * 0.5 * TILE, (height - 11) * TILE))
		message.emit("It has been waiting for you.")
	for b in booms.duplicate():
		b.age += delta
		if b.age > 0.45:
			booms.erase(b)
	_update_shots(p, delta)
	if not running:
		return
	_update_doors(p)
	_update_chase(delta)

	var feet := Vector2i(floori(p.x / TILE), floori((p.y + 9) / TILE))
	if spikes.has(feet):
		_hurt(true)
	if p.y > height * TILE + 24:
		_hurt(true)
	if sanity <= 0.0:
		sanity = 45.0
		message.emit("The dark gets inside you.")
		_hurt(false)


func _update_lantern(delta: float) -> void:
	if Input.is_action_just_pressed("shutter"):
		shuttered = not shuttered
		sound.emit("tap")
	if Input.is_action_just_pressed("flare"):
		if oil >= 20.0 and not shuttered:
			oil -= 20.0
			flare_time = 0.6
			sound.emit("flare")
			shake.emit(2.0)
		else:
			message.emit("Not enough oil to flare." if oil < 20.0 else "Open the lantern first.")
	flare_time = maxf(0.0, flare_time - delta)
	if not shuttered:
		oil = maxf(0.0, oil - delta * 0.55)
	var size := 0.28 if shuttered else lerpf(0.45, 0.95, clampf(oil / 60.0, 0.0, 1.0))
	if flare_time > 0.0:
		size = 1.8
	lantern.texture_scale = size * (1.0 + randf_range(-0.015, 0.015))
	lantern.energy = 0.55 if shuttered else 1.25 + randf_range(-0.06, 0.06)
	if shuttered or oil <= 0.0:
		sanity = maxf(0.0, sanity - delta * 5.0)
	else:
		sanity = minf(100.0, sanity + delta * 3.0)


func _update_crumbles(delta: float) -> void:
	var p := player.position
	for at in crumbles:
		var c: Dictionary = crumbles[at]
		var shape: CollisionShape2D = c.body.get_child(0)
		if c.gone > 0.0:
			c.gone -= delta
			if c.gone <= 0.0:
				shape.disabled = false
				c.timer = -1.0
		elif c.timer >= 0.0:
			c.timer -= delta
			if c.timer < 0.0:
				c.gone = 3.0
				shape.disabled = true
				sound.emit("tap")
		elif player.is_on_floor() and absf(p.x - (at.x * TILE + 8)) < 11.0 and absf(p.y + 12 - at.y * TILE) < 4.0:
			c.timer = 0.45


func _update_thing(t: Node2D, p: Vector2, delta: float) -> void:
	t.think(delta)
	var dist := p.distance_to(t.position)
	var near := dist < 13.0
	var interact := Input.is_action_just_pressed("interact") and dist < 22.0
	match t.kind:
		"o":
			if dist < magnet:
				t.position = t.position.move_toward(p, 220.0 * delta)
			if near:
				coins_earned += 1
				sound.emit("coin")
				_remove(t)
		"*":
			if near:
				new_gems.append(t.gem_id)
				sound.emit("gem")
				message.emit("A soul gem!")
				_remove(t)
		"O":
			if near:
				oil = minf(max_oil, oil + 45.0)
				sound.emit("power_up")
				if info.get("hollow", false) or boss:
					t.kind = "O_wait"
					t.timer = 9.0
				else:
					_remove(t)
		"O_wait":
			t.timer -= delta
			if t.timer <= 0.0:
				t.kind = "O"
		"N":
			if near:
				sound.emit("power_up")
				page_found.emit()
				_remove(t)
		"K":
			if near:
				keys += 1
				sound.emit("coin")
				message.emit("A cold iron key.")
				_remove(t)
		"L", "M":
			if interact and not t.active:
				t.active = true
				open_barrier(t.segment, OPENS[t.kind])
				message.emit("Something heavy grinds open.")
		"C", "B":
			if interact and not t.active:
				light_thing(t)
		"1", "2", "3":
			t.timer = maxf(0.0, t.timer - delta)
			if interact:
				ring(t)
		"c":
			if dist < 22.0 and not t.active:
				t.active = true
				checkpoint = t.position - Vector2(0, 5)
				hearts = max_hearts
				sound.emit("power_up")
				message.emit("The waystone remembers you.")
		"E":
			if near:
				running = false
				completed.emit()
		"Q":
			t.timer -= delta
			if dist < 12.0 and player.velocity.y >= 0.0:
				player.velocity.y = -390.0
				player.reset_air()
				t.timer = 0.2
				sound.emit("jump")
		"T":
			if not t.active and absf(p.x - t.position.x) < 14.0 and p.y > t.position.y:
				t.active = true
				t.timer = 0.45
			elif t.active:
				t.timer -= delta
				if t.timer <= 0.0:
					shoot(t.position, Vector2(0, 40), "rock", true)
					_remove(t)
		"F":
			if fmod(t.anim + t.home.x * 0.01, 2.6) > 1.5 and absf(p.x - t.position.x) < 8.0 and p.y > t.position.y - 30.0 and p.y < t.position.y + 8.0:
				_hurt(false)
		"f":
			if near and hearts < max_hearts:
				hearts += 1
				sound.emit("power_up")
				_remove(t)
		"h":
			if t.active:
				t.timer -= delta
				if t.timer <= 0.0:
					_remove(t)
			else:
				var swing := Rect2(p + Vector2(-2 if player.facing > 0 else -22, -12), Vector2(24, 28))
				if (player.attack_left > 0.0 and swing.has_point(t.position)) or (dist < 15.0 and (player.roll_left > 0.0 or player.velocity.y > 60.0)):
					break_crate(t)
		"R":
			if Rect2(t.position - Vector2(13, 13), Vector2(26, 27)).intersects(Rect2(p + Vector2(-4, -2), Vector2(8, 14))):
				_hurt(false)
		"m":
			if t.position.distance_to(p + Vector2(0, 5)) < 12.0:
				_hurt(false)
		"A":
			if absf(p.x - t.position.x) < 11.0 and p.y < t.position.y + 8.0 and p.y > t.position.y - 110.0 and not player.slamming:
				player.velocity.y = maxf(player.velocity.y - 1500.0 * delta, -165.0)
		"@":
			t.position.x = t.home.x + sin(t.anim * 1.7) * 28.0
			if p.distance_to(t.position + Vector2(0, -2)) < 11.0:
				_hurt(false)


func _update_enemy(e: Node2D, p: Vector2, delta: float) -> void:
	if e.is_boss and not e.awake and absf(e.position.x - p.x) < 200.0:
		e.awake = true
	var near: bool = absf(e.position.x - p.x) < 260.0 or e.awake or e.kind == "hollow"
	e.visible = near
	if not near:
		return
	if flare_time > 0.0 and p.distance_to(e.position) < 95.0:
		if e.kind == "hollow" and e.stun <= 0.0:
			e.stun = 3.0
			sound.emit("sting")
		elif e.kind == "w" and e.stun <= 0.0:
			e.position = e.home
			e.stun = 6.0
			sound.emit("sting")
	e.think(p, delta)

	# The sword.
	if player.attack_left > 0.0 and e.hit_by != player.attack_id:
		var swing := Rect2(player.position + Vector2(-2 if player.facing > 0 else -22, -12), Vector2(24, 28))
		if swing.intersects(e.rect()):
			e.hit_by = player.attack_id
			damage_enemy(e, damage, player.facing)
			if e.is_queued_for_deletion():
				return

	var body := Rect2(p + Vector2(-4, -2), Vector2(8, 14))
	if e.kind == "e":
		if e.eye_state() == 2 and p.distance_to(e.position) < 105.0 and not shuttered and player.invulnerable <= 0.0:
			sound.emit("sting")
			message.emit("IT SAW YOU.")
			_hurt(false)
		return
	if e.kind in ["w", "hollow"] and p.distance_to(e.position) < 80.0:
		sanity = maxf(0.0, sanity - delta * 3.5)
	if e.stun > 0.0 and e.kind == "w":
		return
	if body.intersects(e.rect().grow(-2.0)):
		var above: bool = player.velocity.y > 40.0 and p.y + 6.0 < e.position.y - e.size().y * 0.25
		if above and e.kind in ["s", "j", "b", "p", "g", "x"]:
			player.velocity.y = -210.0
			damage_enemy(e, 2, 0.0)
		elif player.roll_left <= 0.0 and not player.slamming:
			_hurt(false)


func damage_enemy(e: Node2D, amount: int, knock: float) -> void:
	if e.hp >= 999:
		if e.kind == "hollow":
			message.emit("Steel passes through it. Only fire and light!")
		return
	e.hp -= amount
	e.hurt_flash = 0.12
	sound.emit("hit")
	if not e.is_boss:
		e.stun = 0.3
		if e.kind != "p":
			var nx: float = e.position.x + knock * 8.0
			if not solid_at(Vector2(nx, e.position.y)):
				e.position.x = nx
	if e.hp > 0:
		return
	coins_earned += e.STATS[e.kind].coins
	sound.emit("explosion")
	enemies.erase(e)
	e.queue_free()
	if e == boss:
		boss = null
		shots.clear()
		shake.emit(10.0)
		message.emit("It is over. The way is open.")
		for key in barriers:
			if key.ends_with(":H"):
				_open(key)


func shoot(at: Vector2, vel: Vector2, kind: String, falls: bool, friendly := false) -> void:
	shots.append({"pos": at, "vel": vel, "kind": kind, "falls": falls, "friendly": friendly, "life": 3.0})


func _fire_bolt() -> void:
	if oil < bolt_cost:
		message.emit("Not enough oil.")
		return
	oil -= bolt_cost
	sound.emit("bolt")
	shoot(player.position + Vector2(player.facing * 8, 4), Vector2(player.facing * 230.0, 0), "bolt", false, true)


func _update_shots(p: Vector2, delta: float) -> void:
	var body := Rect2(p + Vector2(-4, -2), Vector2(8, 14))
	var swing := Rect2(p + Vector2(-2 if player.facing > 0 else -22, -12), Vector2(24, 28))
	for s in shots.duplicate():
		s.life -= delta
		if s.falls:
			s.vel.y += 380.0 * delta
		s.pos += s.vel * delta
		var gone: bool = s.life <= 0.0
		if s.friendly:
			for t in things:
				if t.kind == "Y" and not t.active and t.position.distance_to(s.pos) < 11.0:
					t.active = true
					open_barrier(t.segment, "Z")
					gone = true
			for t in things:
				if t.kind == "h" and not t.active and t.position.distance_to(s.pos) < 12.0:
					break_crate(t)
					gone = true
			for e in enemies:
				if e.kind != "e" and e.rect().grow(2.0).has_point(s.pos):
					damage_enemy(e, damage + 1, signf(s.vel.x))
					gone = true
					break
			# Light passes through iron bars.
			var at := Vector2i(floori(s.pos.x / TILE), floori(s.pos.y / TILE))
			if cell(at) != "Z" and solid_at(s.pos):
				gone = true
		else:
			if player.attack_left > 0.0 and s.kind != "wave" and swing.has_point(s.pos):
				gone = true
				sound.emit("hit")
			elif body.grow(2.0).has_point(s.pos):
				gone = true
				_hurt(false)
			elif s.kind != "ice" and solid_at(s.pos):
				gone = true
			if s.kind == "bomb" and (gone or s.life < 1.4):
				gone = true
				booms.append({"pos": s.pos, "age": 0.0})
				sound.emit("explosion")
				if body.grow(16.0).has_point(s.pos):
					_hurt(false)
		if gone:
			shots.erase(s)
		if not running:
			return


func break_crate(t: Node2D) -> void:
	t.active = true
	t.timer = 0.3
	coins_earned += 4
	sound.emit("coin")


func _slam() -> void:
	slam_fx = 0.3
	sound.emit("explosion")
	shake.emit(6.0)
	var p := player.position
	for t in things:
		if t.kind == "h" and not t.active and t.position.distance_to(p) < 40.0:
			break_crate(t)
	for e in enemies.duplicate():
		if e.position.distance_to(p) < 48.0:
			damage_enemy(e, damage + 1, signf(e.position.x - p.x))
	for key in barriers:
		if key.contains(":X") and _barrier_closed(key):
			for body in barriers[key]:
				if absf(body.position.x - p.x) < 40.0:
					_open(key)
					message.emit("The cracked stone gives way.")
					break


func braziers_lit() -> int:
	var lit := 0
	for t in things:
		if t.kind == "B" and t.active:
			lit += 1
	return lit


func light_thing(t: Node2D) -> void:
	t.active = true
	var light: PointLight2D = t.get_node("Glow")
	light.texture_scale = 0.55
	light.visible = true
	sound.emit("flare")
	var left := 0
	for other in things:
		if other.kind == t.kind and other.segment == t.segment and not other.active:
			left += 1
	if left == 0:
		open_barrier(t.segment, "H")
		message.emit("The way is open.")
	else:
		message.emit("%d still dark..." % left)


func ring(t: Node2D) -> void:
	if bell_progress >= 3:
		return
	t.timer = 1.0
	# The chalk rhyme: high (1) first, low (3) last.
	var order := ["1", "2", "3"]
	sound.emit("bell" + t.kind)
	if t.kind == order[bell_progress]:
		bell_progress += 1
		t.active = true
		if bell_progress == 3:
			open_barrier(t.segment, "H")
			message.emit("Far below, a great bell answers.")
			shake.emit(6.0)
	else:
		bell_progress = 0
		for other in things:
			if other.kind in order:
				other.active = false
		message.emit("Wrong. Something laughs beneath the floor.")
		sound.emit("sting")
		sanity = maxf(5.0, sanity - 20.0)


func open_barrier(segment: int, letter: String) -> void:
	_open("%d:%s" % [segment, letter])


func _open(key: String) -> void:
	if not _barrier_closed(key):
		return
	for body in barriers[key]:
		body.get_child(0).set_deferred("disabled", true)
		body.set_meta("open", true)
	sound.emit("explosion")
	shake.emit(4.0)
	redraw_terrain()


func redraw_terrain() -> void:
	for s in slices:
		s.queue_redraw()


func _update_doors(p: Vector2) -> void:
	for at in doors.keys():
		if keys > 0 and absf(p.x - (at.x * TILE + 8)) < 16.0 and absf(p.y - (at.y * TILE + 8)) < 24.0:
			keys -= 1
			doors[at].queue_free()
			doors.erase(at)
			sound.emit("explosion")
			message.emit("The lock gives way.")
			redraw_terrain()


func _update_chase(delta: float) -> void:
	if chase_speed <= 0.0:
		return
	chase_x += chase_speed * delta
	# It never falls far behind, so there is no resting.
	chase_x = maxf(chase_x, player.position.x - 180.0)
	shake.emit(clampf(1.6 - (player.position.x - chase_x) / 100.0, 0.0, 1.2))
	if player.position.x < chase_x + 8.0:
		sound.emit("sting")
		_hurt(true)


## An enemy attack.
func hurt_from(_origin: Vector2) -> void:
	_hurt(false)


func _hurt(respawn: bool) -> void:
	if not running or (player.invulnerable > 0.0 and not respawn):
		return
	hearts -= 1
	sound.emit("hurt")
	shake.emit(6.0)
	player.invulnerable = 1.4
	if hearts <= 0:
		running = false
		player.frozen = true
		died.emit()
		return
	if respawn:
		_to_checkpoint()
	else:
		player.velocity = Vector2(-player.facing * 60.0, -140.0)
		player.lock_time = 0.18
		player.slamming = false
		if boss and boss.kind == "hollow":
			boss.stun = 1.5


func _to_checkpoint() -> void:
	player.position = checkpoint
	player.reset_motion()
	camera.reset_smoothing()
	shots.clear()
	if chase_speed > 0.0:
		chase_x = checkpoint.x - 140.0


## Stand up again at the last waystone, keeping what was done.
func revive() -> void:
	hearts = max_hearts
	oil = max_oil
	sanity = 100.0
	player.frozen = false
	player.invulnerable = 2.0
	running = true
	_to_checkpoint()
	if boss:
		boss.position = boss.home
		boss.hp = boss.max_hp
		boss.state = 0
		boss.timer = 1.5
		boss.velocity = Vector2.ZERO
		boss.awake = false


func _remove(t: Node2D) -> void:
	things.erase(t)
	t.queue_free()


# ---------------------------------------------------------------- drawing

func _tile(c: CanvasItem, at: Vector2i, atlas: Vector2i, tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(TILES, Rect2(at * TILE, Vector2(TILE, TILE)), Rect2(atlas * TILE, Vector2(TILE, TILE)), tint)


func _terrain(c: CanvasItem, at: Vector2i, atlas: Vector2i, tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(TERRAIN, Rect2(at * TILE, Vector2(TILE, TILE)), Rect2(atlas * TILE, Vector2(TILE, TILE)), tint)


## Picks the edge, corner or middle of the land's ground block to suit the neighbours.
func _ground(c: CanvasItem, at: Vector2i) -> void:
	var left := at.x == 0 or cell(at + Vector2i.LEFT) == "#"
	var right := at.x == width - 1 or cell(at + Vector2i.RIGHT) == "#"
	var up := at.y == 0 or cell(at + Vector2i.UP) == "#"
	var down := at.y == height - 1 or cell(at + Vector2i.DOWN) == "#"
	var col := 0 if (right and not left) else (2 if (left and not right) else 1)
	var row := 0 if not up else (2 if not down else 1)
	_terrain(c, at, Vector2i(area.block) + Vector2i(col, row), UNDERGROUND if at.y >= height - 1 else Color.WHITE)


## Furniture and clutter from the sprite packs, standing behind the action.
func _decorate(c: CanvasItem, from: int, to: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = from * 131 + height + width
	var objects := Art.PIGS + "7-Objects/"
	for x in range(from, to):
		if rng.randf() > 0.13:
			continue
		var row := height - 3
		if cell(Vector2i(x, row)) != " " or cell(Vector2i(x, row + 1)) != "#":
			continue
		var list: Array = area.decor
		var item: String = list[rng.randi() % list.size()]
		var frame := Art.tex(objects + item)
		var feet := Vector2(x * TILE + 8, (row + 1) * TILE)
		if item.begins_with("8-Window") or item.ends_with("Windows.png"):
			feet.y -= rng.randf_range(44, 70)
		if item.begins_with("10-Big") or item.begins_with("9-Small"):
			# Chains hang from above.
			var h := float(frame.get_height())
			for i in 2:
				c.draw_texture(frame, Vector2(feet.x, feet.y - 150 + i * h * 0.6 + rng.randf_range(-20, 10)), Color(0.7, 0.7, 0.75))
			continue
		Art.stamp(c, frame, feet, Art.anchor(frame), 0.5, false, Color(0.8, 0.8, 0.85))


func draw_slice(c: CanvasItem, from: int) -> void:
	var to := mini(from + SLICE, width)
	_draw_backdrop(c, from, to)
	_decorate(c, from, to)
	var bars := {"G": Color(0.9, 0.35, 0.3), "J": Color(0.4, 0.6, 1.0), "H": Color(0.8, 0.7, 0.4), "Z": Color(0.4, 0.8, 1.0)}
	for y in height:
		for x in range(from, to):
			var at := Vector2i(x, y)
			match rows[y][x]:
				"#":
					_ground(c, at)
				"=":
					c.draw_texture_rect_region(TERRAIN, Rect2(x * TILE, y * TILE, TILE, 5), Rect2(272, 16, 16, 5))
				"^":
					c.draw_texture_rect(Art.tex(Art.FREE + "Traps/Spikes/Idle.png"), Rect2(x * TILE, y * TILE, TILE, TILE), false)
	# Ground carries on below the screen edge.
	for x in range(from, to):
		if rows[height - 1][x] == "#":
			for i in 3:
				_terrain(c, Vector2i(x, height + i), Vector2i(area.block) + Vector2i(1, 1), UNDERGROUND)
	for at in doors:
		if at.x >= from and at.x < to:
			for i in 6:
				_tile(c, at - Vector2i(0, i), Vector2i(7, 3), Color(0.8, 0.7, 0.7))
	for key in barriers:
		if not _barrier_closed(key):
			continue
		var letter: String = key.get_slice(":", 1).left(1)
		for body in barriers[key]:
			var size: Vector2 = body.get_child(0).shape.size
			var corner: Vector2 = body.position - size * 0.5
			if corner.x < from * TILE or corner.x >= to * TILE:
				continue
			if letter == "X":
				var y := corner.y
				while y < corner.y + size.y - 1:
					c.draw_texture_rect_region(TILES, Rect2(corner.x, y, TILE, TILE), Rect2(16, 0, 16, 16), Color(0.75, 0.7, 0.7))
					c.draw_polyline(PackedVector2Array([Vector2(corner.x + 3, y + 1), Vector2(corner.x + 9, y + 7), Vector2(corner.x + 6, y + 10), Vector2(corner.x + 13, y + 15)]), Color(0.1, 0.05, 0.05), 1)
					y += TILE
			elif letter == "V":
				c.draw_rect(Rect2(corner, size), Color(0.55, 0.25, 0.9, 0.45))
				var y := corner.y
				while y < corner.y + size.y:
					c.draw_line(Vector2(corner.x + 3, y), Vector2(corner.x + 13, y + 8), Color(0.85, 0.6, 1.0, 0.8), 1)
					y += 9.0
			else:
				var bx := 2.0
				while bx < TILE:
					c.draw_rect(Rect2(corner.x + bx, corner.y, 3, size.y), bars[letter].darkened(0.35))
					bx += 5.0


func _draw_backdrop(c: CanvasItem, from: int, to: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = from * 977 + int(area.tone * 100)
	var floor_y := float(height * TILE)
	var left := float(from * TILE)
	var span := float((to - from) * TILE)
	var extra_left := 300.0 if from == 0 else 0.0
	var extra_right := 300.0 if to == width else 0.0
	c.draw_rect(Rect2(left - extra_left, -300, span + extra_left + extra_right, floor_y + 400), area.sky)
	var land: String = area.name
	if from % 40 == 8 and area.outdoor:
		c.draw_circle(Vector2(left + 30, floor_y - 150), 12, Color(1.0, 1.0, 0.95))
	var shade: Color = area.sky.darkened(0.35)
	if land.contains("Village"):
		var h := rng.randf_range(34, 80)
		var x := left + rng.randf_range(10, 60)
		c.draw_rect(Rect2(x, floor_y - h, 30, h), shade)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, floor_y - h), Vector2(x + 15, floor_y - h - 18), Vector2(x + 34, floor_y - h)]), shade)
		c.draw_rect(Rect2(x + 11, floor_y - h + 8, 6, 8), Color(0.55, 0.45, 0.3) if rng.randf() < 0.25 else shade.darkened(0.4))
	elif land.contains("Woods"):
		for i in 3:
			var x := left + i * 42 + rng.randf_range(0, 20)
			var h := rng.randf_range(60, 150)
			c.draw_rect(Rect2(x, floor_y - h, 7, h), shade)
			for j in 3:
				c.draw_circle(Vector2(x + 3 + (j - 1) * 9, floor_y - h - (8 if j == 1 else 0)), 13, shade)
	elif land.contains("Mines"):
		c.draw_rect(Rect2(left + 20, floor_y - 130, 6, 130), shade)
		c.draw_rect(Rect2(left, floor_y - 130, span, 6), shade)
		for i in 8:
			c.draw_rect(Rect2(left + rng.randf_range(0, span - 10), rng.randf_range(0, floor_y - 40), rng.randf_range(5, 12), 4), shade)
	elif land.contains("Cathedral"):
		c.draw_rect(Rect2(left + 8, floor_y - 160, 12, 160), shade)
		c.draw_arc(Vector2(left + 72, floor_y - 120), 52, PI, TAU, 20, shade, 8)
		c.draw_rect(Rect2(left + 62, floor_y - 120, 20, 40), Color(0.25, 0.4, 0.6))
		for i in 14:
			c.draw_circle(Vector2(left + rng.randf_range(0, span), rng.randf_range(0, floor_y - 30)), 0.8, Color(0.8, 0.85, 1.0, 0.7))
	else:
		for i in 4:
			var x := left + i * 32 + rng.randf_range(0, 14)
			var h := rng.randf_range(20, 90)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, floor_y), Vector2(x, floor_y - h), Vector2(x + 9, floor_y)]), shade)
			c.draw_circle(Vector2(x + 10, rng.randf_range(20, floor_y - 60)), 1.2, Color(1.0, 0.4, 0.2))


## Things that change every frame: crumbling floor, shots, shock waves and the chaser.
func draw_effects(c: CanvasItem) -> void:
	for at in crumbles:
		var cr: Dictionary = crumbles[at]
		if cr.gone <= 0.0 and absf(at.x * TILE - player.position.x) < 260.0:
			var jitter := Vector2(randf_range(-1, 1), 0) if cr.timer >= 0.0 else Vector2.ZERO
			c.draw_texture_rect_region(TERRAIN, Rect2(Vector2(at * TILE) + jitter, Vector2(TILE, TILE)), Rect2(12 * TILE, 0, TILE, TILE))
	for s in shots:
		var at: Vector2 = s.pos
		match s.kind:
			"arrow":
				var d: Vector2 = s.vel.normalized()
				c.draw_line(at - d * 7.0, at, Color(0.8, 0.7, 0.5), 1.5)
				c.draw_circle(at, 1.5, Color(0.9, 0.9, 0.95))
			"bolt":
				c.draw_circle(at, 5.0, Color(1.0, 0.8, 0.35, 0.4))
				c.draw_circle(at, 2.5, Color(1.0, 0.98, 0.85))
			"wave":
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 2), at + Vector2(0, -11), at + Vector2(6, 2)]), Color(0.85, 0.65, 0.4, 0.9))
			"web":
				c.draw_circle(at, 3.5, Color(0.92, 0.92, 0.95, 0.85))
			"ice":
				c.draw_circle(at, 3.0, Color(0.6, 0.9, 1.0))
				c.draw_circle(at, 1.2, Color.WHITE)
			"bomb":
				var frames := Art.strip(Art.PIGS + "09-Bomb/Bomb On (52x56).png", 52)
				Art.stamp(c, Art.pick(frames, s.life), at + Vector2(0, 6), Art.anchor(Art.tex(Art.PIGS + "09-Bomb/Bomb Off.png")), 0.7)
			"ball":
				var ball := Art.tex(Art.PIGS + "10-Cannon/Cannon Ball.png")
				c.draw_texture(ball, at - ball.get_size() * 0.5)
			_:
				c.draw_circle(at, 4.0, Color(0.55, 0.5, 0.5))
	for b in booms:
		var frames := Art.strip(Art.PIGS + "09-Bomb/Boooooom (52x56).png", 52)
		c.draw_texture(frames[mini(int(b.age * 14.0), frames.size() - 1)], b.pos - Vector2(26, 34))
	if slam_fx > 0.0:
		c.draw_arc(player.position + Vector2(0, 11), (0.3 - slam_fx) * 160.0 + 6.0, PI, TAU, 24, Color(1.0, 0.85, 0.5, slam_fx * 3.0), 3.0)
	if chase_speed > 0.0:
		var h := height * TILE
		c.draw_rect(Rect2(chase_x - 500, -200, 500, h + 240), Color(0.02, 0.0, 0.03))
		var time := Time.get_ticks_msec() / 1000.0
		for i in 18:
			var y := i * 14.0
			c.draw_circle(Vector2(chase_x + sin(time * 4.0 + i) * 5.0, y), 11, Color(0.02, 0.0, 0.03))
			if i % 4 == 2:
				c.draw_rect(Rect2(chase_x - 4 + sin(time * 4.0 + i) * 5.0, y, 3, 2), Color(1, 0.1, 0.1))
