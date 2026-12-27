@tool
extends CharacterBody2D
## A wooden crate that can be pushed and stood on. Origin is bottom-centre.

const Art := preload("res://Scripts/art.gd")
var home := Vector2.ZERO


func _ready() -> void:
	home = position
	collision_layer = 2
	collision_mask = 3
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(15, 15)
	shape.shape = box
	shape.position = Vector2(0, -7.5)
	add_child(shape)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	velocity.x = 0.0
	velocity.y = minf(velocity.y + 850.0 * delta, 280.0)
	move_and_slide()


func push(amount: float) -> void:
	move_and_collide(Vector2(amount, 0))


func reset() -> void:
	position = home
	velocity = Vector2.ZERO


func _draw() -> void:
	Art.tile(self, Vector2(-8, -16), Vector2i(7, 3))
