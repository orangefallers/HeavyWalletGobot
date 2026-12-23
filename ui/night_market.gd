extends Node2D

# Draw at a logical 320 x 180. Only the lanterns and lights need animation.
var tick := 0


func _ready() -> void:
	scale = Vector2(4, 4)


func _process(_delta: float) -> void:
	var next := floori(Time.get_ticks_msec() / 200.0)
	if tick != next:
		tick = next
		queue_redraw()


func block(x: int, y: int, w: int, h: int, color: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(color))


func _draw() -> void:
	block(0, 0, 320, 180, "151432")
	for j in 6:
		block(0, 24 + j * 13, 320, 14, ["201941","2b2050","432655","63315c","953f66","e46a70"][j])
	for i in 47:
		block(i * 73 % 320, (i * 31) % 61, 1, 1, "ffdf9b" if (i + tick) % 9 else "996386")
	for i in 24:
		var y := 72 + (i * 19) % 35
		block(i * 14, y, 13, 56, "282040")
		for j in 4:
			block(i * 14 + 3, y + j * 6 + 3, 3, 2, "bf5961" if i % 3 else "ffbf79")
	block(0, 120, 320, 60, "211933")
	for i in 42:
		block(i * 53 % 320, 130 + i * 13 % 50, 8 + i % 11, 1, "3d2948")
	for i in 7:
		var x := i * 49 - 8
		block(x, 113, 46, 41, "100f27")
		block(x + 4, 122, 38, 18, "cc5950")
		block(x + 6, 124, 34, 15, "ffb559")
		for k in 8:
			block(x + k * 6, 111, 6, 10, "dc495c" if k % 2 else "ffdfa2")
			block(x + k * 6, 121, 6, 2, "872e56" if k % 2 else "ec995c")
		block(x + 2, 139, 42, 3, "7e3c50")
		for k in 5:
			block(x + k * 7 + 5, 135 - k % 3, 5, 4 + k % 3, "67304d")
	for x in 320:
		block(x, 4 + roundi(7 * absf(sin(x * PI / 160))), 1, 1, "090d22")
	for i in 12:
		var x := 8 + 28 * i
		var y := 5 + roundi(7 * absf(sin(x * PI / 160)))
		block(x, y, 1, 6, "101127")
		block(x - 3, y + 4, 7, 11, "922244")
		block(x - 4, y + 6, 9, 7, "fb5840")
		block(x - 2, y + 6, 5, 7, "ffc15b" if (tick + i) % 10 else "ffe893")
		block(x, y + 15, 1, 3, "ff945e")
