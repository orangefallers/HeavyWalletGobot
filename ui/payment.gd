extends "res://ui/view.gd"

signal closed
signal pause_requested
var transition: Tween
var transitioning := false


# Preview only. Phase 4 starts the clock after the opening animation.
func display(index: int, stall: Dictionary) -> void:
	panel(Rect2(0, 70, 1280, 650), Color("100c22c0"), INK)
	panel(Rect2(336, 160, 608, 396))
	text_line("攤位  %02d" % (index + 1), Rect2(426, 186, 428, 44), 21, MINT)
	text_line(stall.product, Rect2(362, 238, 556, 68), 36)
	text_line(str(stall.label), Rect2(362, 312, 556, 88), 48, GOLD)
	text_line("商品預覽　・　尚未開放付款", Rect2(356, 409, 568, 40), 18, MUTED)
	button("×", Rect2(863, 180, 54, 48), close_stall)
	button("返回夜市", Rect2(506, 467, 268, 58), close_stall, true)
	button("暫停", Rect2(1090, 10, 162, 46), pause_requested.emit)
	modulate.a = 0
	transitioning = true
	transition = create_tween()
	transition.tween_property(self, "modulate:a", 1.0, 0.2)
	transition.tween_callback(func(): transitioning = false)


func close_stall() -> void:
	if transitioning:
		return
	transitioning = true
	transition = create_tween()
	transition.tween_property(self, "modulate:a", 0.0, 0.2)
	transition.tween_callback(closed.emit)


func freeze(value: bool) -> void:
	if transitioning:
		if value:
			transition.pause()
		else:
			transition.play()
