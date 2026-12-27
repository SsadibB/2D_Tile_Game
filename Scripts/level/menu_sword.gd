@tool
extends Sprite2D
## The raised Dawnbrand on the menu: a soft glow and a sparkle at the tip.

const Art := preload("res://Scripts/art.gd")
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(clock * 2.0)
	var tip := Vector2(16.5, 0)
	draw_texture_rect(Art.glow(), Rect2(tip - Vector2(12, 12), Vector2(24, 24)), false, Color(1.0, 0.85, 0.35, 0.25 + 0.2 * pulse))
	# Undo the sword's own turn so the sparkle stays upright.
	draw_set_transform(tip, -rotation, Vector2.ONE / scale)
	var r := 2.0 + pulse * 7.0
	draw_rect(Rect2(-r, 0, r * 2 + 1, 1), Color.WHITE)
	draw_rect(Rect2(0, -r, 1, r * 2 + 1), Color.WHITE)
	draw_set_transform(Vector2.ZERO)
