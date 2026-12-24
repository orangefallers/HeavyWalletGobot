extends "res://ui/view.gd"

signal go_home
signal selected(number: int, difficult: bool)
var hard := false

func difficulty() -> void:
	screen("選擇難易度", "", go_home.emit)
	button("基本", Rect2(208, 274, 408, 170), select_mode.bind(false), true)
	var advanced := button("困難", Rect2(664, 274, 408, 170), select_mode.bind(true))
	if not profile.hard_unlocked():
		lock_card(advanced, "困難")


func lock_card(card: Button, caption: String) -> void:
	card.disabled = true
	card.mouse_default_cursor_shape = Control.CURSOR_ARROW
	card.text = ""
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(0, 6)
	label.size = Vector2(card.size.x, card.size.y - 94)
	label.add_theme_font_size_override("font_size", 23)
	label.add_theme_color_override("font_color", MUTED)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(label)
	var chain := ChainLock.new()
	chain.size = Vector2(card.size.x, 80)
	chain.position.y = card.size.y - 94
	chain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(chain)


func select_mode(difficult: bool) -> void:
	if difficult and not profile.hard_unlocked():
		return
	hard = difficult
	stage_select()


func stage_select() -> void:
	screen("選擇關卡", mode_name(hard) + "模式", difficulty)
	for i in 4:
		var number: int = i + 1
		var stage: Dictionary = Stages.DATA[i]
		var records := profile.ranks(number, hard)
		var best := "尚無紀錄" if records.is_empty() else "最高分 %d" % records[0].points
		var locked := number > profile.unlocked()
		var title := "STAGE  0%d\n\n%s\n\n%s" % [number, stage.name, best]
		var card := button(title, Rect2(168 + i * 240, 254, 224, 250), selected.emit.bind(number, hard), not locked)
		if locked:
			lock_card(card, "STAGE  0%d\n\n%s" % [number, stage.name])


func failed(difficult: bool) -> void:
	select_mode(difficult)
	text_line("無法建立關卡，請重試。", Rect2(380, 548, 540, 54), 22, GOLD)


class ChainLock extends Control:
	const OUTLINE := Color("100f23")

	func _draw() -> void:
		draw_set_transform(Vector2(size.x / 2, 40), 0, Vector2(2, 2))
		for side in [-1, 1]:
			for i in range(ceili((size.x / 4 - 13) / 10)):
				var x: int = side * (13 + i * 10)
				var y := 4 - i
				draw_rect(Rect2(x - 7, y - 5, 14, 10), OUTLINE)
				draw_rect(Rect2(x - 6, y - 4, 12, 8), Color("8188aa"))
				draw_rect(Rect2(x - 5, y - 4, 10, 1), Color("dce6fa"))
				draw_rect(Rect2(x - 4, y - 2, 8, 4), OUTLINE)
				draw_rect(Rect2(x - 5, y - 1, 10, 2), Color("555c80"))
		# Steel shackle, brass case and keyhole.
		draw_rect(Rect2(-8, -14, 16, 16), OUTLINE)
		draw_rect(Rect2(-6, -16, 12, 4), OUTLINE)
		draw_rect(Rect2(-6, -13, 12, 13), Color("adb9d8"))
		draw_rect(Rect2(-5, -14, 10, 2), Color("f4f7ff"))
		draw_rect(Rect2(-3, -10, 6, 10), OUTLINE)
		draw_rect(Rect2(-12, -4, 24, 20), OUTLINE)
		draw_rect(Rect2(-10, -2, 20, 16), Color("cb7426"))
		draw_rect(Rect2(-10, -2, 20, 13), Color("ffc348"))
		draw_rect(Rect2(-9, -2, 18, 2), Color("fff3aa"))
		draw_rect(Rect2(-3, 2, 6, 5), OUTLINE)
		draw_rect(Rect2(-1, 7, 2, 3), OUTLINE)
