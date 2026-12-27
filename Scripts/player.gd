extends CharacterBody2D
## Kael: run, jump, dash, double jump, sword combo, Sunfire and Star Slam.
## The origin is at the feet.

const Art := preload("res://Scripts/art.gd")

const SPEED := 100.0
const GRAVITY := 850.0
const JUMP := -282.0
const MAX_FALL := 280.0
const DASH_SPEED := 270.0
const DASH_TIME := 0.18
const SLAM_SPEED := 360.0

var world: Node2D
var powers := {}
var tier := 0                 # sword look and damage
var facing := 1.0
var frozen := false
var slippery := false
var energy := 100.0
var max_energy := 100.0
var invulnerable := 0.0
## Tests replace the keyboard with this dictionary.
var scripted := {}

var coyote := 0.0
var buffer := 0.0
var dash_left := 0.0
var dash_cool := 0.0
var air_dashed := false
var air_jumped := false
var slamming := false
var attack_left := 0.0
var attack_cool := 0.0
var combo := 0
var combo_time := 0.0
var attack_up := false
var swing_hit := []
var knock := 0.0
var fire_cool := 0.0
var trail: Array = []
var clock := 0.0

var sprite: AnimatedSprite2D
var blade: Node2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(9, 14)
	shape.shape = box
	shape.position = Vector2(0, -7)
	add_child(shape)
	sprite = AnimatedSprite2D.new()
	sprite.position = Vector2(0, -12)
	sprite.sprite_frames = _frames()
	sprite.play("idle")
	add_child(sprite)
	blade = Node2D.new()
	blade.draw.connect(_draw_blade)
	add_child(blade)


func _frames() -> SpriteFrames:
	var sheet: Texture2D = load("res://Sprites/sprites/knight.png")
	var frames := SpriteFrames.new()
	var add := func(anim: String, rows: Array, count: int, fps: float) -> void:
		frames.add_animation(anim)
		frames.set_animation_speed(anim, fps)
		for row in rows:
			for i in count:
				var at := AtlasTexture.new()
				at.atlas = sheet
				at.region = Rect2(i * 32, row * 32, 32, 32)
				frames.add_frame(anim, at)
	add.call("idle", [0], 4, 6.0)
	add.call("run", [2, 3], 8, 16.0)
	add.call("roll", [5], 8, 30.0)
	add.call("hit", [6], 4, 10.0)
	return frames


func _held(action: String) -> bool:
	return scripted.get(action, false) if not scripted.is_empty() else Input.is_action_pressed(action)


func _tapped(action: String) -> bool:
	if not scripted.is_empty():
		var v: bool = scripted.get(action + "_tap", false)
		scripted[action + "_tap"] = false
		return v
	return Input.is_action_just_pressed(action)


func _physics_process(delta: float) -> void:
	clock += delta
	blade.queue_redraw()
	if frozen:
		return
	for v in ["coyote", "buffer", "dash_left", "dash_cool", "attack_cool", "combo_time", "knock", "fire_cool", "invulnerable"]:
		set(v, get(v) - delta)
	energy = minf(max_energy, energy + delta * 9.0)

	var dir := 0.0
	if _held("move_left"):
		dir -= 1.0
	if _held("move_right"):
		dir += 1.0
	if dir != 0.0 and knock <= 0.0 and attack_left <= 0.0:
		facing = dir
	var floored := is_on_floor()
	if floored:
		coyote = 0.1
		air_dashed = false
		air_jumped = false
	if _tapped("jump"):
		buffer = 0.12

	if _tapped("attack") and powers.has("sword"):
		if powers.has("slam") and not floored and _held("down") and not slamming:
			slamming = true
			dash_left = 0.0
			swing_hit.clear()
			world.sound.emit("dash")
		elif attack_cool <= 0.0 and not slamming:
			_swing()
	if _tapped("dash") and powers.has("dash") and dash_cool <= 0.0 and not air_dashed:
		dash_left = DASH_TIME
		dash_cool = 0.4
		air_dashed = not floored
		slamming = false
		invulnerable = maxf(invulnerable, DASH_TIME)
		world.sound.emit("dash")
	if _tapped("fire") and powers.has("fire") and fire_cool <= 0.0:
		if energy >= 22.0:
			energy -= 22.0
			fire_cool = 0.3
			world.throw_fire(position + Vector2(facing * 8, -8), facing)
		else:
			world.toast.emit("Not enough energy")

	if slamming:
		velocity = Vector2(0, SLAM_SPEED)
	elif dash_left > 0.0:
		velocity = Vector2(facing * DASH_SPEED, 0)
	else:
		if knock <= 0.0:
			var grip := 4.0 if slippery and floored else 30.0
			velocity.x = move_toward(velocity.x, dir * SPEED, SPEED * grip * delta)
		velocity.y = minf(velocity.y + GRAVITY * delta * (1.15 if velocity.y > 0 else 1.0), MAX_FALL)

	if buffer > 0.0 and not slamming:
		if coyote > 0.0:
			_jump(JUMP)
			coyote = 0.0
		elif powers.has("wings") and not air_jumped:
			air_jumped = true
			_jump(JUMP * 0.92)
			world.fx.burst(position, Color("c0f4ff"), 10, 60.0)
	if not _held("jump") and velocity.y < -100.0 and knock <= 0.0:
		velocity.y = -100.0

	var fall := velocity.y
	move_and_slide()
	_push_crates(dir, delta)

	if slamming and (is_on_floor() or fall <= 0.0):
		slamming = false
		velocity.y = -90.0
		invulnerable = maxf(invulnerable, 0.3)
		world.slam(position)
	elif is_on_floor() and fall > 180.0:
		world.fx.burst(position, Color(1, 1, 1, 0.6), 5, 30.0)

	_update_attack(delta)
	_animate(dir, delta)


func _jump(power: float) -> void:
	velocity.y = power
	buffer = 0.0
	dash_left = 0.0
	world.sound.emit("jump")


func _push_crates(dir: float, delta: float) -> void:
	if dir == 0.0 or not is_on_floor():
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var other := c.get_collider()
		if other is CharacterBody2D and other.has_method("push") and absf(c.get_normal().x) > 0.7:
			other.push(dir * 45.0 * delta)


func _swing() -> void:
	combo = (combo + 1) % 3 if combo_time > 0.0 else 0
	attack_up = _held("up")
	attack_left = 0.16
	attack_cool = 0.3 if combo == 2 else 0.2
	combo_time = 0.45
	swing_hit.clear()
	world.sound.emit("swing")


func attack_rect() -> Rect2:
	var reach := 22.0 + tier * 3.0 + (6.0 if combo == 2 else 0.0)
	if attack_up:
		return Rect2(position + Vector2(-12, -16 - reach), Vector2(24, reach + 4))
	var x := -4.0 if facing > 0 else -reach
	return Rect2(position + Vector2(x, -22), Vector2(reach + 4, 24))


func damage() -> int:
	return 1 + tier + (1 if combo == 2 else 0)


func _update_attack(delta: float) -> void:
	if attack_left > 0.0:
		attack_left -= delta
		world.strike(attack_rect(), damage(), facing, swing_hit)


func _animate(dir: float, delta: float) -> void:
	sprite.flip_h = facing < 0.0
	sprite.visible = not (invulnerable > 0.0 and dash_left <= 0.0 and int(clock * 16.0) % 2 == 0)
	var anim := "idle"
	if knock > 0.0:
		anim = "hit"
	elif dash_left > 0.0 or slamming or (air_jumped and velocity.y < 0.0):
		anim = "roll"
	elif dir != 0.0:
		anim = "run"
	if sprite.animation != anim:
		sprite.play(anim)
	if dash_left > 0.0 or slamming:
		trail.append({"pos": position, "life": 0.2})
	for t in trail:
		t.life -= delta
	trail = trail.filter(func(t): return t.life > 0.0)


func _draw_blade() -> void:
	var color := Art.blade_color(tier)
	for t in trail:
		var at: Vector2 = t.pos - position
		blade.draw_rect(Rect2(at + Vector2(-4, -16), Vector2(8, 16)), Color(color, t.life * 2.5))
	if not powers.has("sword"):
		return
	var sword := Art.sword(tier)
	var hand := Vector2(facing * 3, -8)
	if slamming:
		_blade_at(sword, hand, PI * 0.5, 1.2)
		blade.draw_texture_rect(Art.glow(), Rect2(-14, -12, 28, 28), false, Color(color, 0.55))
	elif attack_left > 0.0:
		var k := 1.0 - clampf(attack_left / 0.16, 0.0, 1.0)
		var sweep := -1.0 if combo == 1 else 1.0
		var base := -PI * 0.5 if attack_up else (0.0 if facing > 0 else PI)
		var from := base - 1.9 * sweep * facing
		var now := from + 3.6 * sweep * facing * minf(1.0, k * 1.4)
		var radius := 21.0 + tier * 3.0 + (6.0 if combo == 2 else 0.0)
		# A crescent of light behind the edge.
		for layer in [[radius, color, 6.0], [radius - 2.0, Color.WHITE, 2.0], [radius - 8.0, color.darkened(0.2), 3.0]]:
			var pts := PackedVector2Array()
			for i in 12:
				var a := lerpf(from, now, i / 11.0)
				pts.append(hand + Vector2(cos(a), sin(a)) * layer[0])
			for i in 11:
				var fade := (i + 1) / 11.0
				blade.draw_line(pts[i], pts[i + 1], Color(layer[1], fade * (1.0 - k * 0.4)), maxf(1.0, layer[2] * fade))
		_blade_at(sword, hand, now, 1.2 if combo == 2 else 1.0)
	else:
		# Resting on the shoulder, gently glowing.
		var pulse := 0.16 + 0.08 * sin(clock * 3.0)
		blade.draw_texture_rect(Art.glow(), Rect2(Vector2(-facing * 8 - 9, -26), Vector2(18, 18)), false, Color(color, pulse))
		_blade_at(sword, Vector2(-facing * 3, -7), -PI * 0.5 - facing * 0.75, 0.9)
		if tier > 0 or int(clock * 2.0) % 3 == 0:
			var y := -10.0 - fmod(clock * 14.0, 14.0)
			blade.draw_rect(Rect2(-facing * 10 + sin(clock * 5.0) * 3.0, y, 1, 1), color)


func _blade_at(texture: Texture2D, hand: Vector2, angle: float, size: float) -> void:
	blade.draw_set_transform(hand, angle, Vector2(size, size))
	blade.draw_texture(texture, Vector2(-3, -3.5))
	blade.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func reset_motion() -> void:
	velocity = Vector2.ZERO
	dash_left = 0.0
	attack_left = 0.0
	slamming = false
	knock = 0.0
	buffer = 0.0
	coyote = 0.0
	trail.clear()
