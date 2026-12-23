extends Node2D

var facing := Vector2.UP
var phase := 0


func pose(direction: Vector2, step: int) -> void:
	if direction != facing or step != phase:
		facing = direction
		phase = step
		queue_redraw()


func pixel(x: int, y: int, w: int, h: int, tint: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(tint))


func _draw() -> void:
	var stride: int = [0, 1, 0, -1][phase]
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.32))
	draw_circle(Vector2.ZERO, 22, Color("130e29a0"))
	draw_set_transform(Vector2(0, -abs(stride) * 2), 0, Vector2(4, 4))
	var side := int(facing.x)
	var ink := "1b1631"
	pixel(-3, -6, 6, 4, ink)
	pixel(-3, -3 + mini(0, stride), 2, 3, ink)
	pixel(1, -3 + mini(0, -stride), 2, 3, ink)
	pixel(-3, -1 + mini(0, stride), 2, 1, "fff2be")
	pixel(1, -1 + mini(0, -stride), 2, 1, "fff2be")
	pixel(-3, -7, 6, 4, "52d9ba")
	pixel(-4, -6 + stride, 1, 2, "ffc38d")
	pixel(3, -6 - stride, 1, 2, "ffc38d")
	if facing != Vector2.DOWN:
		pixel(-2 - side * 2, -6, 4, 4, ink)
		pixel(-2 - side * 2, -6, 4, 3, "b85639")
		pixel(-2 - side * 2, -6, 4, 1, "ffa545")
	pixel(-4, -12, 8, 6, ink)
	if facing != Vector2.UP:
		pixel(-3 + side, -10, 6, 3, "ffcb91")
		if side == 0:
			pixel(-2, -10, 1, 2, ink)
			pixel(1, -10, 1, 2, ink)
		else:
			pixel(2 if side > 0 else -3, -10, 1, 2, ink)
	pixel(-3, -14, 6, 1, ink)
	pixel(-3, -13, 6, 2, "fa5652")
	pixel(-4 + side, -11, 8, 1, "ffb655")
