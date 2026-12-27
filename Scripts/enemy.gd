@tool
extends Node2D
## Every creature and both bosses. Origin is at the feet (flyers: at the centre).

const Art := preload("res://Scripts/art.gd")
const SLIME_GREEN := preload("res://Sprites/sprites/slime_green.png")
const SLIME_PURPLE := preload("res://Sprites/sprites/slime_purple.png")
const KNIGHT := preload("res://Sprites/sprites/knight.png")

const HP := {"slime": 3, "slime_p": 4, "mini": 1, "bat": 2, "spitter": 4, "husk": 6, "wraith": 5,
	"king_slime": 30, "umbral": 45}

var world: Node2D
var t := ""
var group := ""
var hp := 1
var home := Vector2.ZERO
var vel := Vector2.ZERO
var dir := -1.0
var state := "idle"
var timer := 0.0
var clock := 0.0
var flash := 0.0
var stun := 0.0
var shield := false
var move := 0
var dead := false


func _ready() -> void:
	home = position
	reset()


func reset() -> void:
	position = home
	hp = HP[t]
	vel = Vector2.ZERO
	state = "idle"
	timer = 1.0
	stun = 0.0
	shield = false
	move = 0


func boss() -> bool:
	return t in ["king_slime", "umbral"]


func flying() -> bool:
	return t in ["bat", "wraith"]


func body() -> Rect2:
	match t:
		"king_slime":
			return Rect2(position + Vector2(-24, -34), Vector2(48, 34))
		"umbral":
			return Rect2(position + Vector2(-14, -48), Vector2(28, 48))
		"bat":
			return Rect2(position + Vector2(-7, -5), Vector2(14, 10))
		"wraith":
			return Rect2(position + Vector2(-6, -8), Vector2(12, 15))
		"mini":
			return Rect2(position + Vector2(-5, -8), Vector2(10, 8))
		"husk", "spitter":
			return Rect2(position + Vector2(-6, -16), Vector2(12, 16))
	return Rect2(position + Vector2(-7, -12), Vector2(14, 12))


## Returns true when the blow lands.
func hit(damage: int, from_dir: float, fire := false) -> bool:
	if dead:
		return false
	if t == "umbral" and shield:
		if fire:
			shield = false
			stun = 2.5
			world.fx.say(position + Vector2(0, -52), "SHIELD BROKEN!", Color("fee761"))
		else:
			world.sound.emit("clink")
			world.fx.say(position + Vector2(0, -52), "use SUNFIRE", Color("c0cbdc"))
		return false
	# A husk's shield stops frontal blows unless it is mid-charge or stunned.
	if t == "husk" and not fire and signf(from_dir) == -dir and state != "recover" and stun <= 0.0:
		world.sound.emit("clink")
		world.fx.burst(position + Vector2(dir * 7, -9), Color("fee761"), 5, 60.0)
		world.fx.say(position + Vector2(0, -20), "BLOCK", Color("c0cbdc"))
		return false
	hp -= damage + (2 if fire else 0)
	flash = 0.15
	world.sound.emit("hit")
	world.fx.burst(body().get_center(), Color("fee761"), 8, 90.0)
	world.fx.say(position + Vector2(0, -body().size.y - 4), str(damage + (2 if fire else 0)))
	if not boss():
		stun = 0.25
		if t != "spitter":
			position.x = _slide(from_dir * 7.0)
	if hp <= 0:
		dead = true
		world.enemy_died(self)
	return true


func _slide(dx: float) -> float:
	var edge := position.x + dx + signf(dx) * body().size.x * 0.5
	return position.x if world.solid_at(Vector2(edge, position.y - 6)) else position.x + dx


func _grounded(x: float) -> bool:
	return world.solid_at(Vector2(x, home.y + 3))


func _walk(speed: float, delta: float) -> bool:
	var nx := position.x + dir * speed * delta
	var probe := nx + dir * body().size.x * 0.5
	if world.solid_at(Vector2(probe, position.y - 6)) or not _grounded(probe):
		return false
	position.x = nx
	return true


func update(delta: float, p: Vector2) -> void:
	clock += delta
	flash -= delta
	if stun > 0.0:
		stun -= delta
		return
	timer -= delta
	var dist := position.distance_to(p)
	match t:
		"slime", "slime_p", "mini":
			_slime(delta, p, dist)
		"bat":
			_bat(delta, p, dist)
		"wraith":
			if dist < 130.0:
				var faded := fmod(clock, 4.0) > 2.8
				position += position.direction_to(p + Vector2(0, -8)) * (48.0 if faded else 24.0) * delta
			else:
				position = position.move_toward(home, 20.0 * delta)
		"spitter":
			dir = signf(p.x - position.x)
			if timer <= 0.0 and dist < 150.0:
				timer = 1.9
				var dx := p.x - position.x
				world.shoot(position + Vector2(0, -12), Vector2(clampf(dx * 1.1, -130, 130), -150), 320.0, Color("e43b44"))
		"husk":
			_husk(delta, p, dist)
		"king_slime":
			_king(delta, p)
		"umbral":
			_umbral(delta, p)


func _slime(delta: float, p: Vector2, dist: float) -> void:
	var purple := t != "slime"
	if state == "jump":
		vel.y += 600.0 * delta
		var nx := position.x + vel.x * delta
		if not world.solid_at(Vector2(nx + signf(vel.x) * 7.0, position.y - 4)) and _grounded(nx):
			position.x = nx
		position.y += vel.y * delta
		if position.y >= home.y:
			position.y = home.y
			state = "idle"
			timer = 0.5 if purple else 0.9
		return
	if state == "crouch":
		if timer <= 0.0:
			state = "jump"
			dir = signf(p.x - position.x)
			vel = Vector2(dir * (75.0 if purple else 60.0), -190.0 if purple else -150.0)
		return
	if timer <= 0.0 and dist < 85.0:
		state = "crouch"
		timer = 0.35
	elif not _walk(26.0, delta):
		dir = -dir


func _bat(delta: float, p: Vector2, dist: float) -> void:
	match state:
		"idle":
			position = home + Vector2(sin(clock * 1.3) * 20.0, sin(clock * 3.0) * 4.0)
			if dist < 95.0 and timer <= 0.0:
				state = "aim"
				timer = 0.55
		"aim":
			if timer <= 0.0:
				state = "swoop"
				vel = position.direction_to(p + Vector2(0, -8)) * 150.0
				timer = 0.8
		"swoop":
			position += vel * delta
			if timer <= 0.0 or world.solid_at(position):
				state = "return"
		"return":
			position = position.move_toward(home, 65.0 * delta)
			if position.distance_to(home) < 3.0:
				state = "idle"
				timer = 1.0


func _husk(delta: float, p: Vector2, dist: float) -> void:
	var see := absf(p.y - position.y) < 22.0 and dist < 110.0
	match state:
		"idle":
			if see:
				dir = signf(p.x - position.x)
				if dist < 70.0 and timer <= 0.0:
					state = "windup"
					timer = 0.5
					return
			if not _walk(22.0, delta) and not see:
				dir = -dir
		"windup":
			if timer <= 0.0:
				state = "charge"
				timer = 0.6
		"charge":
			if not _walk(150.0, delta) or timer <= 0.0:
				state = "recover"
				timer = 1.1
		"recover":
			if timer <= 0.0:
				state = "idle"
				timer = 0.6


func _king(delta: float, p: Vector2) -> void:
	var angry: bool = hp < HP[t] / 2
	if absf(p.x - position.x) > 190.0 and state == "idle":
		return
	match state:
		"idle":
			dir = signf(p.x - position.x)
			if timer <= 0.0:
				state = "crouch"
				timer = 0.45 if angry else 0.7
		"crouch":
			if timer <= 0.0:
				state = "jump"
				move += 1
				vel = Vector2(clampf((p.x - position.x) * 1.1, -130, 130), -270.0)
		"jump":
			vel.y += 600.0 * delta
			var nx := position.x + vel.x * delta
			if not world.solid_at(Vector2(nx + signf(vel.x) * 26.0, position.y - 8)):
				position.x = nx
			position.y += vel.y * delta
			if position.y >= home.y:
				position.y = home.y
				state = "idle"
				timer = 1.1 if angry else 1.6
				world.shockwave(position)
				if angry and move % 3 == 0:
					world.spawn_minion("mini", position + Vector2(-30, 0))
					world.spawn_minion("mini", position + Vector2(30, 0))


func _umbral(delta: float, p: Vector2) -> void:
	var angry: bool = hp < HP[t] / 2
	if absf(p.x - position.x) > 200.0 and state == "idle":
		return
	match state:
		"idle":
			dir = signf(p.x - position.x)
			if timer <= 0.0:
				move += 1
				state = ["windup", "cast", "leap"][move % 3]
				timer = 0.6
				if angry and move % 4 == 0:
					shield = true
		"windup":
			if timer <= 0.0:
				state = "charge"
				timer = 0.9
		"charge":
			if not _walk(170.0 if angry else 135.0, delta) or timer <= 0.0:
				_rest(angry)
		"cast":
			if timer <= 0.0:
				var n := 5 if angry else 3
				for i in n:
					var aim := (p + Vector2(0, -8) - (position + Vector2(0, -30))).angle() + (i - (n - 1) * 0.5) * 0.28
					world.shoot(position + Vector2(0, -30), Vector2(cos(aim), sin(aim)) * 95.0, 0.0, Color("b55088"))
				_rest(angry)
		"leap":
			if timer <= 0.0:
				state = "air"
				vel = Vector2(clampf((p.x - position.x) * 1.0, -150, 150), -300.0)
		"air":
			vel.y += 650.0 * delta
			var nx := position.x + vel.x * delta
			if not world.solid_at(Vector2(nx + signf(vel.x) * 16.0, position.y - 8)):
				position.x = nx
			position.y += vel.y * delta
			if position.y >= home.y:
				position.y = home.y
				world.shockwave(position)
				_rest(angry)


func _rest(angry: bool) -> void:
	state = "idle"
	timer = 0.9 if angry else 1.5


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var tint := Color.WHITE
	if flash > 0.0:
		tint = Color(3.0, 3.0, 3.0)
	match t:
		"slime", "slime_p", "mini", "king_slime":
			var tex: Texture2D = SLIME_GREEN if t == "slime" else SLIME_PURPLE
			var size := 3.0 if t == "king_slime" else (0.7 if t == "mini" else 1.0)
			var squash := 1.0
			if state == "crouch":
				squash = 0.7
			elif state == "jump":
				squash = 1.2
			var frame := int(clock * 7.0) % 4
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(size * (2.0 - squash), size * squash))
			draw_texture_rect_region(tex, Rect2(-12, -23, 24, 24), Rect2(frame * 24, 48 if flash > 0.0 else 24, 24, 24))
			draw_set_transform(Vector2.ZERO)
			if t == "king_slime":
				var y := -38.0 * squash - 6.0
				draw_rect(Rect2(-12, y, 24, 6), Color("feae34"))
				for i in 3:
					draw_rect(Rect2(-12 + i * 10, y - 6, 4, 6), Color("fee761"))
				draw_rect(Rect2(-2, y + 1, 4, 3), Color("e43b44"))
		"bat":
			var tex := Art.tex("bat0" if int(clock * 8.0) % 2 == 0 or state == "aim" else "bat1")
			if state == "aim":
				tint = Color(2.0, 0.8, 0.8)
			draw_texture(tex, -tex.get_size() * 0.5, tint)
		"wraith":
			var tex := Art.tex("wraith")
			var alpha := 0.45 if fmod(clock, 4.0) > 2.8 else 0.95
			draw_texture(tex, (-tex.get_size() * 0.5 + Vector2(0, sin(clock * 3.0) * 2.0)).floor(), Color(tint, alpha))
		"spitter":
			var puff := 1.0 + (0.25 if timer < 0.35 else 0.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(puff, puff))
			Art.tile(self, Vector2(-8, -16), Vector2i(8, 5), tint)
			draw_set_transform(Vector2.ZERO)
			draw_rect(Rect2(-4, -6, 2, 2), Color.BLACK)
			draw_rect(Rect2(2, -6, 2, 2), Color.BLACK)
		"husk":
			var frame := int(clock * (16.0 if state == "charge" else 7.0)) % 8
			var color := Color(0.55, 0.4, 0.8) if flash <= 0.0 else tint
			if state == "windup":
				color = Color(1.6, 0.5, 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1))
			draw_texture_rect_region(KNIGHT, Rect2(-16, -28, 32, 32), Rect2(frame * 32, 64, 32, 32), color)
			if state != "recover":
				draw_rect(Rect2(5, -14, 5, 11), Color("181425"))
				draw_rect(Rect2(6, -13, 3, 9), Color("8b9bb4"))
				draw_rect(Rect2(7, -11, 1, 5), Color("fee761"))
			draw_set_transform(Vector2.ZERO)
			if state == "recover":
				for i in 3:
					var a := clock * 6.0 + i * TAU / 3.0
					draw_rect(Rect2(cos(a) * 7.0, -20 + sin(a) * 2.0, 2, 2), Color("fee761"))
		"umbral":
			var frame := int(clock * 8.0) % 8
			var color := Color(0.4, 0.2, 0.55) if flash <= 0.0 else tint
			if state in ["windup", "cast", "leap"]:
				color = Color(1.4, 0.35, 0.5)
			draw_texture_rect(Art.glow(), Rect2(-36, -62, 72, 72), false, Color(0.5, 0.1, 0.7, 0.45))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir * 3.0, 3.0))
			draw_texture_rect_region(KNIGHT, Rect2(-16, -28, 32, 32), Rect2(frame * 32, 64 if state == "charge" else 0, 32, 32), color)
			draw_set_transform(Vector2.ZERO)
			# Crown and burning eyes.
			draw_rect(Rect2(-10, -54, 20, 4), Color("feae34"))
			for i in 3:
				draw_rect(Rect2(-10 + i * 8, -59, 4, 5), Color("fee761"))
			draw_rect(Rect2(dir * 2 - 4, -36, 3, 2), Color("ff6fd0"))
			draw_rect(Rect2(dir * 2 + 3, -36, 3, 2), Color("ff6fd0"))
			if shield:
				draw_arc(Vector2(0, -24), 30 + sin(clock * 6.0), 0, TAU, 24, Color("b55088"), 2.0)
				draw_arc(Vector2(0, -24), 26, clock * 3.0, clock * 3.0 + 3.0, 16, Color("ff6fd0"), 1.0)
	if not boss() and hp < HP[t] and hp > 0:
		var top := -body().size.y - 5.0
		draw_rect(Rect2(-7, top, 14, 2), Color("181425"))
		draw_rect(Rect2(-7, top, ceilf(14.0 * hp / HP[t]), 2), Color("e43b44"))
