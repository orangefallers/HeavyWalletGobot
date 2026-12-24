extends Node2D

const SPEED := 360.0
const SHEET = preload("res://assets/pixel/walker.png")

var facing := Vector2.UP
var phase := 0


func pose(direction: Vector2, step: int) -> void:
	if direction != facing or step != phase:
		if step != phase and step % 2 == 1:
			GameAudio.play_effect("step")
		facing = direction
		phase = step
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, 18, Color("130e29a0"))
	draw_set_transform(Vector2.ZERO, 0)
	var row := 0 if facing.y > 0 else 1
	if absf(facing.x) > absf(facing.y):
		row = 2 if facing.x < 0 else 3
	draw_texture_rect_region(SHEET, Rect2(-16, -48, 32, 48), Rect2(phase * 32, row * 48, 32, 48))
