extends CharacterBody2D
## The knight: run, jump, wall jump, roll, sword, and the unlockable powers.

signal jumped
signal rolled
signal attacked
signal bolt_fired
signal slammed

const Art := preload("art.gd")

const SPEED := 90.0
const GRAVITY := 800.0
const JUMP_VELOCITY := -265.0
const MAX_FALL := 260.0
const WALL_SLIDE := 45.0
const WALL_JUMP := Vector2(115.0, -255.0)
const ROLL_SPEED := 190.0
const ROLL_TIME := 0.24
const SLAM_SPEED := 340.0

var powers := {}
var hero_id := "knight"
var hero := {}
## When true the player ignores the controls (cutscenes and automated tests).
var frozen := false
var coyote := 0.0
var buffer := 0.0
var roll_left := 0.0
var roll_cooldown := 0.0
var air_roll_used := false
var air_jump_used := false
var last_wall := 0.0      # one wall cannot be climbed alone
var lock_time := 0.0
var facing := 1.0
var invulnerable := 0.0
var attack_left := 0.0
var attack_cooldown := 0.0
var attack_id := 0        # each swing hurts an enemy once
var bolt_cooldown := 0.0
var slamming := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_build_animations()
	collision_mask = 3   # layer 2 holds veils


func _build_animations() -> void:
	hero = Art.hero(hero_id)
	var frames := SpriteFrames.new()
	for anim in ["idle", "run", "jump", "roll"]:
		frames.add_animation(anim)
		frames.set_animation_speed(anim, {"idle": 8.0, "run": 16.0, "jump": 8.0, "roll": 24.0}[anim])
		for frame in hero[anim]:
			frames.add_frame(anim, frame)
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE * hero.scale
	_place_sprite()
	sprite.play("idle")


## Puts the hero's feet on the bottom of the collision shape, facing either way.
func _place_sprite() -> void:
	var off: Vector2 = hero.size * 0.5 - hero.feet
	sprite.offset = Vector2(off.x * signf(facing), off.y + 12.0 / hero.scale)


func _physics_process(delta: float) -> void:
	if frozen:
		return
	var down := Input.is_action_pressed("down")
	var attack := Input.is_action_just_pressed("attack")
	if Input.is_action_just_pressed("slam"):
		down = true
		attack = true
	step(Input.get_axis("move_left", "move_right"),
		Input.is_action_just_pressed("jump"),
		Input.is_action_pressed("jump"),
		Input.is_action_just_pressed("roll"), delta, attack, down,
		Input.is_action_just_pressed("bolt"))


func step(dir: float, jump_pressed: bool, jump_held: bool, roll_pressed: bool, delta: float,
		attack_pressed := false, down := false, bolt_pressed := false) -> void:
	coyote -= delta
	buffer -= delta
	roll_left -= delta
	roll_cooldown -= delta
	lock_time -= delta
	invulnerable -= delta
	attack_left -= delta
	attack_cooldown -= delta
	bolt_cooldown -= delta

	if is_on_floor():
		coyote = 0.1
		last_wall = 0.0
		air_roll_used = false
		air_jump_used = false
	if jump_pressed:
		buffer = 0.12
	if dir != 0.0 and lock_time <= 0.0:
		facing = signf(dir)

	if attack_pressed and powers.has("slam") and down and not is_on_floor() and not slamming:
		slamming = true
		roll_left = 0.0
	elif attack_pressed and powers.has("sword") and attack_cooldown <= 0.0 and not slamming:
		attack_left = 0.16
		attack_cooldown = 0.3
		attack_id += 1
		attacked.emit()

	if bolt_pressed and powers.has("bolt") and bolt_cooldown <= 0.0:
		bolt_cooldown = 0.45
		bolt_fired.emit()

	if roll_pressed and roll_cooldown <= 0.0 and not air_roll_used and not slamming:
		roll_left = ROLL_TIME
		roll_cooldown = 0.55
		air_roll_used = not is_on_floor()
		rolled.emit()

	# Veils are solid unless you are rolling with Shadow Step.
	var ghost: bool = powers.has("veil") and roll_left > 0.0
	collision_mask = 1 if ghost or (powers.has("veil") and _inside_veil()) else 3

	var on_wall := is_on_wall_only() and dir != 0.0 and signf(dir) == -signf(get_wall_normal().x)

	if slamming:
		velocity = Vector2(0.0, SLAM_SPEED)
	elif roll_left > 0.0:
		velocity = Vector2(facing * ROLL_SPEED, 0.0)
	else:
		if lock_time <= 0.0:
			velocity.x = dir * SPEED
		velocity.y = minf(velocity.y + GRAVITY * delta, WALL_SLIDE if on_wall and velocity.y >= 0.0 else MAX_FALL)

	if buffer > 0.0 and not slamming:
		if coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			roll_left = 0.0
			buffer = 0.0
			coyote = 0.0
			jumped.emit()
		elif is_on_wall_only() and signf(get_wall_normal().x) != last_wall:
			var away := signf(get_wall_normal().x)
			last_wall = away
			velocity = Vector2(away * WALL_JUMP.x, WALL_JUMP.y)
			facing = away
			lock_time = 0.14
			roll_left = 0.0
			buffer = 0.0
			air_roll_used = false
			jumped.emit()
		elif powers.has("double") and not air_jump_used:
			air_jump_used = true
			velocity.y = JUMP_VELOCITY * 0.95
			roll_left = 0.0
			buffer = 0.0
			jumped.emit()

	# Short hop when the jump button is released early.
	if not jump_held and velocity.y < -90.0 and lock_time <= 0.0:
		velocity.y = -90.0

	move_and_slide()
	if slamming and is_on_floor():
		slamming = false
		slammed.emit()
	_animate(dir)
	queue_redraw()


func _inside_veil() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 4.5
	query.shape = shape
	query.transform = Transform2D(0.0, global_position + Vector2(0, 7))
	query.collision_mask = 2
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _animate(dir: float) -> void:
	sprite.flip_h = facing < 0.0
	_place_sprite()
	sprite.modulate = Color(1, 1, 1)
	if roll_left > 0.0 and powers.has("veil"):
		sprite.modulate = Color(0.7, 0.5, 1.0, 0.7)
	if invulnerable > 0.0 and int(invulnerable * 12.0) % 2 == 0:
		sprite.modulate.a = 0.4
	var anim := "idle"
	if roll_left > 0.0 or slamming:
		anim = "roll"
	elif not is_on_floor():
		anim = "jump"
	elif dir != 0.0:
		anim = "run"
	if sprite.animation != anim:
		sprite.play(anim)


func _draw() -> void:
	if not powers.has("sword"):
		return
	var steel := Color(0.85, 0.88, 0.95)
	if attack_left > 0.0:
		var t := 1.0 - attack_left / 0.16
		var angle := lerpf(-1.7, 1.0, t)
		var pts := PackedVector2Array()
		for i in 8:
			var a := angle - 1.1 + i * 0.157
			pts.append(Vector2(cos(a) * facing, sin(a)) * 19.0 + Vector2(0, 4))
		draw_polyline(pts, Color(1, 1, 1, 0.55), 4.0)
		var tip := Vector2(cos(angle) * facing, sin(angle))
		draw_line(Vector2(0, 4) + tip * 5.0, Vector2(0, 4) + tip * 19.0, steel, 2.0)
	else:
		draw_line(Vector2(-facing * 5, 6), Vector2(-facing * 11, -4), steel, 1.5)


## A spring gives back the air moves.
func reset_air() -> void:
	air_jump_used = false
	air_roll_used = false
	last_wall = 0.0


func reset_motion() -> void:
	reset_air()
	velocity = Vector2.ZERO
	coyote = 0.0
	buffer = 0.0
	roll_left = 0.0
	roll_cooldown = 0.0
	lock_time = 0.0
	slamming = false
