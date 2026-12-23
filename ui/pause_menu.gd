extends "res://ui/view.gd"

signal resume_requested
signal leave_requested(retry: bool)
signal settings_changed

const Settings = preload("res://scenes/menu/settings.tscn")


func show_pause(view := "menu") -> void:
	clear_view()
	panel(Rect2(0, 0, 1280, 720), INK, INK)
	if view == "settings":
		var settings = Settings.instantiate()
		add_child(settings)
		settings.profile = profile
		settings.back_requested.connect(show_pause)
		settings.changed.connect(settings_changed.emit)
		settings.display()
		return
	panel(Rect2(295, 100, 690, 520))
	if view == "menu":
		text_line("遊戲暫停", Rect2(320, 127, 640, 70), 36, GOLD)
		button("繼續遊戲", Rect2(425, 227, 430, 64), resume_requested.emit, true)
		button("重新開始", Rect2(425, 315, 430, 64), show_pause.bind("retry"))
		button("遊戲設定", Rect2(425, 403, 430, 64), show_pause.bind("settings"))
		button("返回主選單", Rect2(425, 491, 430, 64), show_pause.bind("exit"))
	else:
		var prompt := "重新抽價並開始新局？" if view == "retry" else "放棄本局並返回主選單？"
		text_line(prompt, Rect2(310, 224, 660, 78), 32, GOLD)
		text_line("目前進度不會保留。", Rect2(310, 305, 660, 58), 23)
		button("取消", Rect2(370, 410, 240, 66), show_pause.bind("menu"))
		button("確定", Rect2(670, 410, 240, 66), leave_requested.emit.bind(view == "retry"), true)
