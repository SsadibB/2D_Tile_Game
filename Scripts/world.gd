extends Node2D
## Builds one realm and runs its rules: tiles, puzzles, hazards and combat.

signal dialog(lines: Array)
signal toast(text: String)
signal completed
signal died
signal sound(sound_name: String)
signal power_gained(power: String)
signal letter_found

const Art := preload("res://Scripts/art.gd")
const Levels := preload("res://Scripts/levels.gd")
const Player := preload("res://Scripts/player.gd")
const Enemy := preload("res://Scripts/enemy.gd")
const Prop := preload("res://Scripts/prop.gd")
const Crate := preload("res://Scripts/crate.gd")
const Fx := preload("res://Scripts/fx.gd")

const T := 16
## theme: [surface, fill, liquid top, liquid body, decorations]
const THEMES := {
	"green": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(4, 9), Vector2i(4, 10), [Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 6), Vector2i(1, 5)]],
	"sand": [Vector2i(2, 0), Vector2i(2, 1), Vector2i(4, 13), Vector2i(4, 14), [Vector2i(2, 8), Vector2i(4, 8), Vector2i(1, 5)]],
	"amber": [Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 9), Vector2i(4, 10), [Vector2i(5, 7), Vector2i(5, 8), Vector2i(7, 8), Vector2i(8, 6), Vector2i(4, 8)]],
	"lava": [Vector2i(5, 0), Vector2i(5, 1), Vector2i(4, 13), Vector2i(4, 14), [Vector2i(8, 5), Vector2i(8, 7), Vector2i(1, 8)]],
	"ice": [Vector2i(7, 0), Vector2i(6, 1), Vector2i(6, 9), Vector2i(6, 10), [Vector2i(6, 8), Vector2i(6, 7), Vector2i(8, 8)]],
	"keep": [Vector2i(8, 0), Vector2i(8, 1), Vector2i(4, 11), Vector2i(4, 12), [Vector2i(8, 7), Vector2i(0, 8), Vector2i(1, 8)]],
	"swamp": [Vector2i(6, 0), Vector2i(6, 1), Vector2i(6, 9), Vector2i(6, 10), [Vector2i(1, 4), Vector2i(8, 8), Vector2i(1, 6), Vector2i(7, 8)]],
	"dusk": [Vector2i(3, 0), Vector2i(3, 1), Vector2i(4, 13), Vector2i(4, 14), [Vector2i(2, 8), Vector2i(0, 7), Vector2i(1, 7)]],
	"cave": [Vector2i(1, 0), Vector2i(1, 1), Vector2i(4, 11), Vector2i(4, 12), [Vector2i(8, 7), Vector2i(8, 6), Vector2i(0, 8)]],
	"cloud": [Vector2i(3, 0), Vector2i(2, 1), Vector2i(6, 9), Vector2i(6, 10), [Vector2i(1, 6), Vector2i(1, 5)]],
}

var data: Dictionary
var rows: Array = []
var width := 0
var height := 0
var theme: Array
var player: Player
var camera: Camera2D
var fx: Fx
var props: Array = []
var enemies: Array = []
var crates: Array = []
var bullets: Array = []
var waves: Array = []
var bodies := {}        # Vector2i -> StaticBody2D
var gates := {}         # id -> {x, body, open, lift}
var solved := {}        # id -> true
var progress := {}      # id -> index into a sequence
var colour_red := true
var checkpoint := Vector2.ZERO
var hearts := 4
var max_hearts := 4
var keys := 0
var coins := 0
var shards_found: Array = []
var running := true
var shake_amount := 0.0
var hitstop := 0.0
var effects: Node2D           # ultimates are drawn over everything
var slashes: Array = []       # Dawn Wave crescents
var swords: Array = []        # Blade Rain
var rain_left := 0.0
var rain_tick := 0.0
var still_left := 0.0
var grace_left := 0.0
var nova_time := -1.0
var nova_at := Vector2.ZERO
var song: Array = []
var song_time := 0.0
var clock := 0.0


func setup(level: Dictionary, stats: Dictionary) -> void:
	data = level
	rows = level.rows.duplicate()
	width = level.w
	height = level.h
	theme = THEMES[level.theme]
	max_hearts = stats.get("max_hearts", 4)
	hearts = max_hearts
	_build_solids()
	_build_gates()
	fx = Fx.new()
	fx.z_index = 8
	_build_items(stats)
	add_child(fx)
	player = Player.new()
	player.world = self
	player.tier = stats.get("tier", 0)
	player.max_energy = stats.get("max_energy", 100.0)
	player.energy = player.max_energy
	player.slippery = level.theme == "ice"
	for power in stats.get("powers", []):
		player.powers[power] = true
	player.skills = stats.get("skills", {})
	player.ultimate = stats.get("ultimate", "")
	effects = Node2D.new()
	effects.z_index = 7
	effects.draw.connect(_draw_effects)
	add_child(effects)
	checkpoint = Vector2(2 * T + 8, 11 * T)
	player.position = checkpoint
	player.z_index = 4
	add_child(player)
	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_right = width * T
	camera.limit_top = height * T - 216
	camera.limit_bottom = height * T
	camera.position = player.position
	add_child(camera)


func cell(c: Vector2i) -> String:
	if c.x < 0 or c.x >= width:
		return "#"
	if c.y < 0 or c.y >= height:
		return "."
	return rows[c.y][c.x]


func _set_cell(c: Vector2i, ch: String) -> void:
	var row: String = rows[c.y]
	row[c.x] = ch
	rows[c.y] = row


func _body(rect: Rect2, one_way := false) -> StaticBody2D:
	var body := StaticBody2D.new()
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
	_body(Rect2(-T, -T * 8, T, T * (height + 8)))
	_body(Rect2(width * T, -T * 8, T, T * (height + 8)))
	_body(Rect2(0, -T * 5, width * T, T))
	for y in height:
		var x := 0
		while x < width:
			var ch: String = rows[y][x]
			var start := x
			if ch == "#" or ch == "=":
				while x < width and rows[y][x] == ch:
					x += 1
				_body(Rect2(start * T, y * T, (x - start) * T, T if ch == "#" else 6), ch == "=")
				continue
			if ch in ["X", "V", "R", "U"]:
				bodies[Vector2i(x, y)] = _body(Rect2(x * T, y * T, T, T))
			x += 1
	_apply_colours()


func _apply_colours() -> void:
	for at in bodies:
		var ch := cell(at)
		if ch == "R" or ch == "U":
			bodies[at].get_child(0).set_deferred("disabled", (ch == "R") != colour_red)


func _build_gates() -> void:
	for id in data.gates:
		var g: Dictionary = data.gates[id]
		var body := _body(Rect2(g.x * T + 2, -T * 4, 12, T * (g.y1 + 5)))
		gates[id] = {"x": g.x, "body": body, "open": false, "lift": 0.0}
		progress[id] = 0


func _build_items(stats: Dictionary) -> void:
	var taken: Array = stats.get("shards", [])
	var shard_no := 0
	for item in data.items:
		var at: Vector2 = item.pos
		match item.t:
			"slime", "slime_p", "bat", "spitter", "husk", "wraith", "king_slime", "umbral":
				var e := Enemy.new()
				e.t = item.t
				e.group = item.get("group", "")
				e.world = self
				e.position = at - Vector2(0, 8) if item.t in ["bat", "wraith"] else at
				e.z_index = 3
				add_child(e)
				enemies.append(e)
			"crate":
				var c := Crate.new()
				c.position = at
				c.z_index = 2
				add_child(c)
				crates.append(c)
			"door":
				for i in 8:
					var c := Vector2i(item.x, item.y - i)
					_set_cell(c, "D")
					bodies[c] = _body(Rect2(c.x * T, c.y * T, T, T))
			_:
				if item.t == "shard":
					var id := shard_no
					shard_no += 1
					if id in taken:
						continue
					item = item.duplicate()
					item.idx = id
				_add_prop(item, at)
	# Set the starting state of the puzzles that begin scrambled.
	for id in data.puzzles:
		_scramble(id)


func _add_prop(item: Dictionary, at: Vector2) -> Prop:
	var p := Prop.new()
	p.t = item.t
	p.data = item.duplicate()
	p.group = item.get("group", "")
	p.idx = item.get("idx", 0)
	p.position = at
	if p.t == "crystal":
		p.data.color = data.crystal_colors[p.group][p.idx]
	if p.t == "shrine":
		p.on = false
	add_child(p)
	props.append(p)
	return p


func _parts(id: String) -> Array:
	var list := props.filter(func(p): return p.group == id and p.t in ["lever", "crystal", "rune", "dial", "torch", "pad", "plate"])
	list.sort_custom(func(a, b): return a.idx < b.idx)
	return list


func _scramble(id: String) -> void:
	var puzzle: Dictionary = data.puzzles[id]
	var parts := _parts(id)
	progress[id] = 0
	for p in parts:
		p.on = false
		p.value = 0
		p.timer = 0.0
	if puzzle.type == "runes":
		for p in parts:
			p.on = true
		for i in puzzle.presses:
			_toggle_row(parts, i)
	elif puzzle.type == "levers" and puzzle.has("start"):
		for i in parts.size():
			parts[i].on = puzzle.start[i]
		for i in puzzle.scramble:
			_toggle_row(parts, i)


func _toggle_row(parts: Array, i: int) -> void:
	for j in [i - 1, i, i + 1]:
		if j >= 0 and j < parts.size():
			parts[j].on = not parts[j].on


# ------------------------------------------------------------ puzzles

func solve(id: String) -> void:
	if solved.has(id):
		return
	solved[id] = true
	var g: Dictionary = gates[id]
	g.open = true
	g.body.get_child(0).set_deferred("disabled", true)
	sound.emit("solve")
	shake(3.0)
	fx.burst(Vector2(g.x * T + 8, 9 * T), Color("fee761"), 30, 110.0)
	toast.emit("The way is open!")


## A sword blow on a puzzle piece.
func _use_prop(p: Prop, from_slam := false) -> void:
	if p.t == "orb":
		colour_red = not colour_red
		for o in props:
			if o.t == "orb":
				o.on = not colour_red
				o.flash = 0.2
		_apply_colours()
		sound.emit("note2")
		return
	if p.t == "chest":
		if p.on:
			return
		p.on = true
		sound.emit("power_up")
		coins += 15
		fx.burst(p.position + Vector2(0, -8), Color("fee761"), 24, 100.0)
		fx.say(p.position + Vector2(0, -18), "+15", Color("fee761"))
		return
	if p.group == "" or solved.has(p.group):
		return
	var puzzle: Dictionary = data.puzzles[p.group]
	var parts := _parts(p.group)
	p.flash = 0.35
	match puzzle.type:
		"levers":
			if puzzle.get("linked", false):
				_toggle_row(parts, p.idx)
			else:
				p.on = not p.on
			sound.emit("tap")
			if parts.map(func(q): return q.on) == puzzle.target:
				solve(p.group)
		"sequence":
			if p.t == "pad" and not from_slam:
				sound.emit("clink")
				fx.say(p.position + Vector2(0, -22), "too gentle", Color("c0cbdc"))
				return
			sound.emit("note%d" % p.idx)
			if puzzle.order[progress[p.group]] == p.idx:
				progress[p.group] += 1
				if p.t == "pad":
					p.on = true
				fx.say(p.position + Vector2(0, -28), "%d/%d" % [progress[p.group], puzzle.order.size()], Color("63c74d"))
				if progress[p.group] == puzzle.order.size():
					solve(p.group)
			else:
				progress[p.group] = 0
				for q in parts:
					q.on = false
				sound.emit("wrong")
				fx.say(p.position + Vector2(0, -28), "WRONG", Color("e43b44"))
		"runes":
			_toggle_row(parts, p.idx)
			sound.emit("note%d" % (p.idx % 5))
			if parts.all(func(q): return q.on):
				solve(p.group)
		"dials":
			p.value = (p.value + 1) % 4
			sound.emit("note%d" % p.value)
			if parts.map(func(q): return q.value) == puzzle.target:
				solve(p.group)


func light_torch(p: Prop) -> void:
	if p.on or solved.has(p.group):
		return
	p.on = true
	p.timer = data.puzzles[p.group].time
	sound.emit("fire")
	var parts := _parts(p.group)
	if parts.all(func(q): return q.on):
		for q in parts:
			q.timer = 0.0
		solve(p.group)


func ring_bell(p: Prop) -> void:
	if solved.has(p.group):
		return
	p.flash = 0.6
	progress[p.group] = 0
	song = data.puzzles[p.group].order.duplicate()
	song_time = 0.6
	toast.emit("Listen...")


func _update_puzzles(delta: float) -> void:
	if not song.is_empty():
		song_time -= delta
		if song_time <= 0.0:
			var i: int = song.pop_front()
			song_time = 0.65
			for p in props:
				if p.t == "crystal" and p.group != "" and p.idx == i and not solved.has(p.group) and absf(p.position.x - player.position.x) < 260.0:
					p.flash = 0.45
			sound.emit("note%d" % i)
	for id in data.puzzles:
		if solved.has(id):
			continue
		var puzzle: Dictionary = data.puzzles[id]
		if puzzle.type == "plates":
			var all := true
			for p in _parts(id):
				var down := false
				for c in crates:
					if absf(c.position.x - p.position.x) < 9.0 and absf(c.position.y - p.position.y) < 4.0:
						down = true
				if absf(player.position.x - p.position.x) < 9.0 and absf(player.position.y - p.position.y) < 4.0:
					down = true
				if down and not p.on:
					sound.emit("tap")
				p.on = down
				all = all and down
			if all:
				solve(id)
		elif puzzle.type == "torches":
			for p in _parts(id):
				if p.on:
					p.timer -= delta
					if p.timer <= 0.0:
						p.on = false
						sound.emit("wrong")


## R: put every unsolved puzzle and crate back and return to the checkpoint.
func rewind() -> void:
	for id in data.puzzles:
		if not solved.has(id):
			_scramble(id)
	for c in crates:
		c.reset()
	colour_red = true
	for o in props:
		if o.t == "orb":
			o.on = false
	_apply_colours()
	_respawn()


func hint() -> String:
	var best := ""
	var best_x := INF
	for id in data.puzzles:
		var x: float = data.puzzles[id].x * T
		if not solved.has(id) and x > player.position.x - T and x < best_x:
			best_x = x
			best = data.puzzles[id].hint
	return best if best != "" else "Head for the golden door."


# ------------------------------------------------------------ combat

## True while the hero stands beside something that "use" works on.
func can_interact() -> bool:
	for q in props:
		if q.t in ["sign", "npc", "bell", "lever"]:
			var d: Vector2 = q.position - player.position
			if absf(d.x) < 16.0 and absf(d.y) < 16.0:
				return true
	return false


func shake(amount: float) -> void:
	shake_amount = maxf(shake_amount, amount)


func strike(rect: Rect2, damage: int, dir: float, already: Array) -> void:
	for e in enemies:
		if not e.dead and not e in already and rect.intersects(e.body()):
			already.append(e)
			if e.hit(damage, dir):
				hitstop = 0.05
				shake(2.0)
				player.charge = minf(100.0, player.charge + 9.0)
				player.energy = minf(player.max_energy, player.energy + 8.0)
	for p in props:
		if not p in already and rect.intersects(p.rect()):
			if p.t in ["lever", "crystal", "rune", "dial", "orb", "chest", "pad"]:
				already.append(p)
				_use_prop(p)
	for b in bullets:
		if b.foe and rect.has_point(b.p):
			b.life = 0.0
			fx.burst(b.p, b.c, 6)
			sound.emit("clink")


func slam(at: Vector2) -> void:
	sound.emit("slam")
	shake(5.0)
	fx.burst(at, Color("fee761"), 24, 130.0)
	var broke := false
	for dx in [-12, -4, 4, 12]:
		var c := Vector2i(floori((at.x + dx) / T), floori((at.y + 2) / T))
		if cell(c) == "X":
			# The whole cracked strip gives way together.
			var x := c.x
			while cell(Vector2i(x - 1, c.y)) == "X":
				x -= 1
			while cell(Vector2i(x, c.y)) == "X":
				var k := Vector2i(x, c.y)
				_set_cell(k, ".")
				bodies[k].queue_free()
				bodies.erase(k)
				fx.burst(Vector2(k * T) + Vector2(8, 8), Color("c0f4ff"), 14, 90.0)
				x += 1
				broke = true
	if broke:
		sound.emit("explosion")
	var rect := Rect2(at + Vector2(-30, -20), Vector2(60, 26))
	for e in enemies:
		if not e.dead and rect.intersects(e.body()):
			e.hit(2 + player.tier, signf(e.position.x - at.x), e.t == "husk")
	for p in props:
		if rect.intersects(p.rect()) and p.t == "pad" and absf(p.position.x - at.x) < 14.0:
			_use_prop(p, true)


func throw_fire(at: Vector2, dir: float) -> void:
	bullets.append({"p": at, "v": Vector2(dir * 190.0, 0), "g": 0.0, "life": 0.9, "c": Color("f77622"), "foe": false})
	sound.emit("fire")


func shoot(at: Vector2, v: Vector2, gravity: float, color: Color) -> void:
	bullets.append({"p": at, "v": v, "g": gravity, "life": 2.6, "c": color, "foe": true})


func shockwave(at: Vector2) -> void:
	sound.emit("slam")
	shake(4.0)
	for d in [-1.0, 1.0]:
		waves.append({"p": at + Vector2(d * 18, 0), "d": d, "life": 1.3})


func spawn_minion(kind: String, at: Vector2) -> void:
	if solid_at(at + Vector2(0, -6)):
		return
	var e := Enemy.new()
	e.t = kind
	e.world = self
	e.position = at
	e.z_index = 3
	add_child(e)
	enemies.append(e)


func enemy_died(e: Enemy) -> void:
	var center: Vector2 = e.body().get_center()
	sound.emit("explosion")
	fx.burst(center, Color("b55088"), 40 if e.boss() else 14, 120.0)
	var value := 50 if e.boss() else 3
	coins += value
	player.charge = minf(100.0, player.charge + (50.0 if e.boss() else 12.0))
	fx.say(center, "+%d" % value, Color("fee761"))
	e.visible = false
	if e.boss():
		shake(9.0)
		bullets.clear()
		waves.clear()
		for other in enemies:
			if other.t == "mini":
				other.dead = true
				other.visible = false
		solve(e.group)
	elif e.group != "" and not enemies.any(func(o): return o.group == e.group and not o.dead):
		solve(e.group)


func hurt(from_x: float) -> void:
	if not running or player.invulnerable > 0.0:
		return
	hearts -= 1
	sound.emit("hurt")
	shake(5.0)
	player.invulnerable = 1.2
	player.knock = 0.2
	player.slamming = false
	var away := signf(player.position.x - from_x)
	player.velocity = Vector2((away if away != 0.0 else -player.facing) * 110.0, -170.0)
	if hearts <= 0:
		_die()


func _fall() -> void:
	hearts -= 1
	sound.emit("hurt")
	shake(5.0)
	if hearts <= 0:
		_die()
	else:
		_respawn()
		player.invulnerable = 1.0


func _die() -> void:
	running = false
	player.frozen = true
	died.emit()


func _respawn() -> void:
	slashes.clear()
	swords.clear()
	rain_left = 0.0
	still_left = 0.0
	player.position = checkpoint
	player.reset_motion()
	bullets.clear()
	waves.clear()


## Back to the last flag with full health; solved puzzles stay solved.
func revive() -> void:
	hearts = max_hearts
	running = true
	player.frozen = false
	player.energy = player.max_energy
	for e in enemies:
		if e.t == "mini":
			e.dead = true
			e.visible = false
		elif not (e.boss() and e.dead):
			e.dead = false
			e.visible = true
			e.reset()
	rewind()
	player.invulnerable = 1.0


func solid_at(pos: Vector2) -> bool:
	var c := Vector2i(floori(pos.x / T), floori(pos.y / T))
	var ch := cell(c)
	if ch in ["#", "=", "X", "V", "D"]:
		return true
	if ch == "R":
		return colour_red
	if ch == "U":
		return not colour_red
	for id in gates:
		if gates[id].x == c.x and not gates[id].open:
			return true
	return false


# ------------------------------------------------------------ skills

func dawn_wave(at: Vector2, dir: float) -> void:
	slashes.append({"p": at, "d": dir, "life": 0.55, "hit": []})


## Foes close enough to be seen.
func _targets() -> Array:
	var p := player.position
	return enemies.filter(func(e): return not e.dead and absf(e.position.x - p.x) < 230.0 and absf(e.position.y - p.y) < 170.0)


func unleash(kind: String) -> void:
	var at := player.position + Vector2(0, -34)
	sound.emit("solve")
	shake(6.0)
	hitstop = 0.25
	match kind:
		"nova":
			nova_time = 0.0
			nova_at = player.position + Vector2(0, -8)
			fx.say(at, "SOLAR NOVA!", Color("fee761"))
			for e in _targets():
				e.hit(5 + player.tier, signf(e.position.x - player.position.x), true)
			bullets = bullets.filter(func(b): return not b.foe)
			waves.clear()
		"rain":
			rain_left = 3.0
			fx.say(at, "BLADE RAIN!", Color("2ce8f5"))
		"still":
			still_left = 5.0
			fx.say(at, "STILL HOUR", Color("c0cbdc"))
		"grace":
			grace_left = 6.0
			hearts = max_hearts
			player.invulnerable = 6.0
			fx.say(at, "SABRINA'S GRACE", Color("ff9bd8"))


func _update_skills(delta: float) -> void:
	grace_left -= delta
	still_left -= delta
	if nova_time >= 0.0:
		nova_time += delta
		if nova_time > 0.6:
			nova_time = -1.0
	for s in slashes:
		s.life -= delta
		s.p.x += s.d * 230.0 * delta
		for e in enemies:
			if not e.dead and not e in s.hit and Rect2(s.p - Vector2(8, 12), Vector2(16, 24)).intersects(e.body()):
				s.hit.append(e)
				e.hit(player.damage(), s.d)
		if solid_at(s.p):
			s.life = 0.0
	slashes = slashes.filter(func(s): return s.life > 0.0)
	if rain_left > 0.0:
		rain_left -= delta
		rain_tick -= delta
		if rain_tick <= 0.0:
			rain_tick = 0.12
			var foes := _targets()
			var x := player.position.x + randf_range(-170.0, 170.0)
			var floor_y := 11.0 * T
			var foe: Variant = null
			if not foes.is_empty():
				foe = foes[randi() % foes.size()]
				x = foe.position.x + randf_range(-5.0, 5.0)
				floor_y = foe.position.y
			swords.append({"p": Vector2(x, floor_y - 150.0), "floor": floor_y, "foe": foe})
	for s in swords:
		s.p.y += 480.0 * delta
		if s.p.y >= s.floor - 6.0:
			if s.foe != null and is_instance_valid(s.foe) and not s.foe.dead:
				s.foe.hit(2 + player.tier, 0.0)
			fx.burst(Vector2(s.p.x, s.floor - 4.0), Color("2ce8f5"), 7, 70.0)
			s.floor = -10000.0
	swords = swords.filter(func(s): return s.floor > -9999.0)
	effects.queue_redraw()


func _draw_effects() -> void:
	var view := get_viewport_rect().size
	var centre := camera.get_screen_center_position() if camera else player.position
	var screen := Rect2(centre - view * 0.5 - Vector2(8, 8), view + Vector2(16, 16))
	if still_left > 0.0:
		effects.draw_rect(screen, Color(0.25, 0.35, 0.8, 0.22 * minf(1.0, still_left)))
		for i in 12:
			var a := i * TAU / 12.0
			effects.draw_line(player.position + Vector2(0, -8) + Vector2.from_angle(a) * 24.0, player.position + Vector2(0, -8) + Vector2.from_angle(a) * 28.0, Color(0.8, 0.9, 1.0, 0.8), 1.0)
	for s in slashes:
		var from: float = -1.2 if s.d > 0 else PI - 1.2
		effects.draw_arc(s.p - Vector2(s.d * 8, 0), 13.0, from, from + 2.4, 12, Color("feae34", minf(1.0, s.life * 4.0)), 5.0)
		effects.draw_arc(s.p - Vector2(s.d * 8, 0), 13.0, from + 0.2, from + 2.2, 12, Color(1, 1, 1, minf(1.0, s.life * 4.0)), 2.0)
	for s in swords:
		var at: Vector2 = s.p.floor()
		effects.draw_rect(Rect2(at + Vector2(-1, -26), Vector2(3, 14)), Color("2ce8f5", 0.4))
		effects.draw_rect(Rect2(at + Vector2(-1, -12), Vector2(3, 14)), Color("c0f4ff"))
		effects.draw_rect(Rect2(at + Vector2(-4, -12), Vector2(9, 2)), Color("feae34"))
		effects.draw_rect(Rect2(at + Vector2(0, 2), Vector2(1, 3)), Color.WHITE)
	if nova_time >= 0.0:
		var k := nova_time / 0.6
		effects.draw_rect(screen, Color(1.0, 0.95, 0.7, 0.6 * (1.0 - k)))
		effects.draw_arc(nova_at, k * 260.0, 0, TAU, 48, Color("fee761", 1.0 - k), 10.0)
		effects.draw_arc(nova_at, k * 200.0, 0, TAU, 48, Color(1, 1, 1, 1.0 - k), 4.0)
	if grace_left > 0.0:
		var at := player.position + Vector2(0, -9)
		effects.draw_texture_rect(Art.glow(), Rect2(at - Vector2(22, 22), Vector2(44, 44)), false, Color(1.0, 0.6, 0.85, 0.45))
		for i in 6:
			var p := at + Vector2.from_angle(clock * 3.0 + i * TAU / 6.0) * 17.0
			effects.draw_rect(Rect2(p.floor(), Vector2(2, 2)), Color("ff9bd8"))


# ------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	clock += delta
	if not running:
		return
	var p := player.position
	_update_skills(delta)
	_update_puzzles(delta)
	_update_props(p)
	if not running:
		return
	for e in enemies:
		if e.dead or absf(e.position.x - p.x) > 300.0:
			continue
		if still_left > 0.0:
			e.flash -= delta
			continue
		e.update(delta, p)
		var me := Rect2(p + Vector2(-4, -13), Vector2(8, 13))
		if not e.dead and e.stun <= 0.0 and me.intersects(e.body().grow(-1)) and player.dash_left <= 0.0 and not player.slamming:
			hurt(e.position.x)
	_update_bullets(delta)
	_update_hazards(p)
	for id in gates:
		var g: Dictionary = gates[id]
		if g.open:
			g.lift = minf(1.0, g.lift + delta * 1.6)
	queue_redraw()


func _update_props(p: Vector2) -> void:
	var interact := Input.is_action_just_pressed("interact")
	for q in props.duplicate():
		var d: Vector2 = q.position - p
		var near := absf(d.x) < 11.0 and absf(d.y) < 14.0
		match q.t:
			"coin":
				if near:
					coins += 1
					sound.emit("coin")
					fx.burst(q.position + Vector2(0, -8), Color("fee761"), 4, 40.0)
					_take(q)
			"fruit":
				if near and hearts < max_hearts:
					hearts += 1
					sound.emit("power_up")
					fx.say(q.position + Vector2(0, -18), "+1 HEART", Color("e43b44"))
					_take(q)
			"shard":
				if near:
					shards_found.append(q.idx)
					sound.emit("solve")
					fx.burst(q.position + Vector2(0, -8), Color("fee761"), 24, 90.0)
					fx.say(q.position + Vector2(0, -20), "SUN SHARD!", Color("fee761"))
					_take(q)
			"key":
				if near:
					keys += 1
					sound.emit("power_up")
					toast.emit("You found a key.")
					_take(q)
			"checkpoint":
				if near and not q.on:
					q.on = true
					checkpoint = q.position
					hearts = max_hearts
					sound.emit("power_up")
					fx.burst(q.position + Vector2(0, -40), Color("fee761"), 30, 110.0)
					toast.emit("Checkpoint saved - hearts restored")
			"exit", "letter":
				if near:
					if q.t == "letter":
						sound.emit("solve")
						fx.burst(q.position + Vector2(0, -16), Color("ff9bd8"), 60, 130.0)
						letter_found.emit()
					running = false
					player.frozen = true
					completed.emit()
					return
			"shrine":
				if near and not q.on:
					q.on = true
					player.powers[q.data.power] = true
					sound.emit("solve")
					fx.burst(q.position + Vector2(0, -24), Color("2ce8f5"), 40, 100.0)
					power_gained.emit(q.data.power)
					var info: Array = Levels.POWER_INFO[q.data.power]
					dialog.emit(q.data.lines + [[info[0], info[1]]])
			"trigger":
				if d.x < 0.0:
					_take(q)
					dialog.emit(q.data.lines)
			"sign", "npc", "bell":
				var close := absf(d.x) < 16.0 and absf(d.y) < 16.0
				if close and q.t != "bell":
					q.flash = 0.1
				if close and interact:
					if q.t == "sign":
						dialog.emit([["", q.data.text]])
					elif q.t == "npc":
						dialog.emit(q.data.lines)
					else:
						ring_bell(q)
			"lever":
				if near and interact:
					_use_prop(q)
	if keys > 0:
		for at in bodies.keys():
			if cell(at) == "D" and absf(p.x - (at.x * T + 8)) < 16.0 and at.y == floori((p.y - 2) / T):
				keys -= 1
				for k in bodies.keys():
					if cell(k) == "D" and k.x == at.x:
						_set_cell(k, ".")
						bodies[k].queue_free()
						bodies.erase(k)
				sound.emit("explosion")
				toast.emit("The lock gives way.")
				shake(3.0)
				break


func _take(q: Node) -> void:
	props.erase(q)
	q.queue_free()


func _update_bullets(delta: float) -> void:
	var me := Rect2(player.position + Vector2(-4, -13), Vector2(8, 13))
	for b in bullets:
		if b.foe and still_left > 0.0:
			continue
		b.life -= delta
		b.v.y += b.g * delta
		b.p += b.v * delta
		if b.foe:
			if me.grow(2).has_point(b.p):
				b.life = 0.0
				hurt(b.p.x)
			elif solid_at(b.p):
				b.life = 0.0
				fx.burst(b.p, b.c, 5)
			continue
		if randf() < 0.7:
			fx.burst(b.p, Color("feae34"), 1, 20.0)
		var area := Rect2(b.p - Vector2(5, 5), Vector2(10, 10))
		for q in props:
			if q.t == "torch" and area.intersects(q.rect().grow(1)):
				light_torch(q)
		for e in enemies:
			if not e.dead and b.life > 0.0 and area.intersects(e.body()):
				e.hit(1 + player.tier, signf(b.v.x), true)
				b.life = 0.0
		var c := Vector2i(floori(b.p.x / T), floori(b.p.y / T))
		if cell(c) == "V":
			b.life = 0.0
			# Fire runs through the whole thicket.
			var todo := [c]
			while not todo.is_empty():
				var k: Vector2i = todo.pop_back()
				if cell(k) != "V":
					continue
				_set_cell(k, ".")
				bodies[k].queue_free()
				bodies.erase(k)
				fx.burst(Vector2(k * T) + Vector2(8, 8), Color("f77622"), 8, 60.0)
				for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					todo.append(k + d)
		elif solid_at(b.p):
			b.life = 0.0
			fx.burst(b.p, b.c, 8)
	bullets = bullets.filter(func(b): return b.life > 0.0)
	for w in waves:
		if still_left > 0.0:
			continue
		w.life -= delta
		w.p.x += w.d * 110.0 * delta
		if solid_at(w.p + Vector2(0, -4)):
			w.life = 0.0
		elif Rect2(w.p + Vector2(-5, -10), Vector2(10, 10)).intersects(me):
			hurt(w.p.x)
	waves = waves.filter(func(w): return w.life > 0.0)


func _update_hazards(p: Vector2) -> void:
	var c := Vector2i(floori(p.x / T), floori((p.y - 2) / T))
	if cell(c) == "^" or cell(c) == "w" and p.y - c.y * T > 8.0 or p.y > height * T + 8:
		_fall()


func _process(delta: float) -> void:
	if camera == null:
		return
	var target := player.position + Vector2(player.facing * 28.0, -24.0)
	camera.position = camera.position.lerp(target, minf(1.0, delta * 7.0))
	shake_amount = move_toward(shake_amount, 0.0, delta * 18.0)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * roundf(shake_amount * 0.6)


# ------------------------------------------------------------ drawing

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(data.title)
	for d in data.decor:
		Art.tile(self, Vector2(d[0]) * T, d[1], d[2])
	var span := ceili(get_viewport_rect().size.x / T) + 4
	var first := maxi(0, floori(camera.get_screen_center_position().x / T) - int(span * 0.5)) if camera else 0
	var last := mini(width, first + span)
	for y in height:
		for x in range(first, last):
			_draw_cell(x, y)
	_draw_gates()
	_draw_ambience(rng)
	for w in waves:
		for i in 3:
			var h := 10.0 - i * 3.0
			draw_rect(Rect2(w.p.x - w.d * i * 4 - 2, w.p.y - h, 4, h), Color(1.0, 0.9, 0.4, 1.0 - i * 0.3))
	for b in bullets:
		draw_texture_rect(Art.glow(), Rect2(b.p - Vector2(9, 9), Vector2(18, 18)), false, Color(b.c, 0.7))
		draw_rect(Rect2(b.p - Vector2(3, 3), Vector2(6, 6)), b.c)
		draw_rect(Rect2(b.p - Vector2(1, 1), Vector2(3, 3)), Color.WHITE)


## Lantern posts, grass, flowers and small living things along the path.
func _draw_ambience(rng: RandomNumberGenerator) -> void:
	var floor_y := 11.0 * T
	var tufts: Array = {"green": ["63c74d", "a8e85c"], "sand": ["c8a060", "e8c890"], "amber": ["f77622", "feae34"],
		"lava": ["f77622", "fee761"], "ice": ["c0f4ff", "ffffff"], "keep": ["68386c", "b55088"],
		"swamp": ["265c42", "63c74d"], "dusk": ["b86f50", "e4a672"], "cave": ["68386c", "2ce8f5"], "cloud": ["63c74d", "ffffff"]}[data.theme]
	var flame := Color({"green": "fee761", "sand": "feae34", "amber": "feae34", "lava": "f77622", "ice": "2ce8f5", "keep": "ff6fd0",
		"swamp": "63c74d", "dusk": "feae34", "cave": "2ce8f5", "cloud": "fee761"}[data.theme])
	for i in range(1, width - 1):
		if data.rows[11][i] != "#" or data.rows[10][i] != ".":
			continue
		var x := i * T
		for k in 3:
			var bx := x + rng.randi_range(0, 14)
			var h := rng.randi_range(2, 5)
			var sway := roundf(sin(clock * 2.0 + bx * 0.2))
			draw_rect(Rect2(bx, floor_y - h + 1, 1, h), Color(tufts[0]))
			draw_rect(Rect2(bx + sway, floor_y - h, 1, 1), Color(tufts[1]))
		if rng.randf() < 0.12 and data.theme in ["green", "amber", "sand", "swamp", "cloud"]:
			var at := Vector2(x + rng.randi_range(3, 12), floor_y - 4)
			var petal: Color = [Color("ff9bd8"), Color("ffffff"), Color("fee761")][rng.randi() % 3]
			draw_rect(Rect2(at.x - 1, at.y, 3, 1), petal)
			draw_rect(Rect2(at.x, at.y - 1, 1, 3), petal)
			draw_rect(Rect2(at.x, at.y, 1, 1), Color("f77622"))
		if i % 13 == 6:
			draw_rect(Rect2(x + 7, floor_y - 30, 2, 30), Color("3a2a38"))
			draw_rect(Rect2(x + 4, floor_y - 2, 8, 2), Color("3a2a38"))
			var beat := 0.34 + 0.06 * sin(clock * 6.0 + i)
			draw_texture_rect(Art.glow(), Rect2(x - 18, floor_y - 60, 52, 52), false, Color(flame, beat))
			draw_rect(Rect2(x + 4, floor_y - 38, 8, 9), Color("181425"))
			draw_rect(Rect2(x + 5, floor_y - 37, 6, 7), flame)
			draw_rect(Rect2(x + 7, floor_y - 35, 2, 3), Color.WHITE)
			draw_rect(Rect2(x + 3, floor_y - 40, 10, 2), Color("181425"))
		if i % 7 == 3:
			# Fireflies, snow glints or embers circling above the grass.
			var at := Vector2(x + sin(clock * 0.9 + i) * 14.0, floor_y - 30 - absf(sin(clock * 0.6 + i * 2.0)) * 26.0).floor()
			draw_texture_rect(Art.glow(), Rect2(at - Vector2(4, 4), Vector2(9, 9)), false, Color(flame, 0.55))
			draw_rect(Rect2(at, Vector2.ONE), Color.WHITE)


func _draw_cell(x: int, y: int) -> void:
	var at := Vector2(x * T, y * T)
	match rows[y][x]:
		"#":
			var top := y > 0 and cell(Vector2i(x, y - 1)) != "#"
			var fallback: Vector2i = theme[0] if top else theme[1]
			Art.tile(self, at, data.skins.get(Vector2i(x, y), fallback), Color.WHITE if top or y < 13 else Color(0.75, 0.75, 0.8))
		"=":
			Art.tile(self, at, Vector2i(9 + (0 if cell(Vector2i(x - 1, y)) != "=" else (2 if cell(Vector2i(x + 1, y)) != "=" else 1)), 1 if data.theme in ["sand", "ice", "keep", "dusk", "cloud"] else 0))
		"^":
			draw_texture(Art.tex("spike"), at + Vector2(0, 8))
		"w":
			var surface := cell(Vector2i(x, y - 1)) != "w"
			Art.tile(self, at + Vector2(0, floorf(sin(clock * 3.0 + x)) if surface else 0.0), theme[2] if surface else theme[3])
		"X":
			Art.tile(self, at, Vector2i(6, 2), Color(0.9, 1.0, 1.1))
			draw_polyline(PackedVector2Array([at + Vector2(3, 0), at + Vector2(7, 6), at + Vector2(5, 10), at + Vector2(10, 16)]), Color("181425"), 1.0)
			draw_line(at + Vector2(7, 6), at + Vector2(14, 8), Color("181425"), 1.0)
		"V":
			Art.tile(self, at, Vector2i(1, 3), Color(0.75, 0.55, 0.75))
			for i in 4:
				draw_rect(Rect2(at + Vector2((i * 7 + y * 3) % 13 + 1, (i * 5 + x * 3) % 13 + 1), Vector2(2, 1)), Color("e4a672"))
		"R", "U":
			var red: bool = rows[y][x] == "R"
			var on := red == colour_red
			var color := Color("e43b44") if red else Color("0099db")
			if on:
				draw_rect(Rect2(at, Vector2(T, T)), Color("181425"))
				draw_rect(Rect2(at + Vector2(1, 1), Vector2(14, 14)), color)
				draw_rect(Rect2(at + Vector2(2, 2), Vector2(12, 2)), color.lightened(0.5))
				draw_rect(Rect2(at + Vector2(5, 6), Vector2(6, 6)), color.darkened(0.3))
			else:
				for i in range(0, 16, 4):
					for q in [Vector2(i, 0), Vector2(i + 2, 15), Vector2(0, i + 2), Vector2(15, i)]:
						draw_rect(Rect2(at + q, Vector2(1, 1)), color)
		"D":
			Art.tile(self, at, Vector2i(7, 4), Color(0.9, 0.8, 0.6))
			if y == 10:
				draw_rect(Rect2(at + Vector2(5, 3), Vector2(6, 7)), Color("fee761"))
				draw_rect(Rect2(at + Vector2(7, 5), Vector2(2, 3)), Color("181425"))


func _draw_gates() -> void:
	for id in gates:
		var g: Dictionary = gates[id]
		var x: float = g.x * T
		var top := height * T - 216.0
		# Stone frame on the floor and a rune that shows the state.
		var color := Color("63c74d") if g.open else Color("e43b44")
		draw_rect(Rect2(x - 1, 11 * T - 3, 18, 3), Color("181425"))
		draw_rect(Rect2(x, 11 * T - 2, 16, 2), color)
		var bottom: float = lerpf(11 * T - 2.0, top, g.lift)
		if g.lift >= 1.0:
			continue
		for bx in [3.0, 7.0, 11.0]:
			draw_rect(Rect2(x + bx - 1, top, 4, bottom - top), Color("181425"))
			draw_rect(Rect2(x + bx, top, 2, bottom - top), Color("8b9bb4"))
			draw_rect(Rect2(x + bx, bottom, 2, 3), Color("c0cbdc"))
		var y := top + 8.0
		while y < bottom - 6.0:
			draw_rect(Rect2(x + 1, y, 14, 3), Color("5a6988"))
			draw_rect(Rect2(x + 1, y, 14, 1), Color("c0cbdc"))
			y += 24.0
		draw_rect(Rect2(x + 4, bottom - 24, 8, 8), Color("181425"))
		draw_rect(Rect2(x + 6, bottom - 22, 4, 4), color)
