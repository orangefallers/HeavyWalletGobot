extends "res://ui/view.gd"

const GuestEntry = preload("res://ui/guest_entry.gd")

signal choose_difficulty
signal request_tutorial(from_prompt: bool)
signal open_ranks
signal open_settings

func home() -> void:
	clear_view()
	panel(Rect2(90, 165, 594, 300))
	var wallet := TextureRect.new()
	wallet.texture = preload("res://assets/pixel/wallet.png")
	wallet.position = Vector2(128, 207)
	wallet.scale = Vector2(1.25, 1.25)
	wallet.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(wallet)
	text_line("HEAVY", Rect2(288, 188, 370, 105), 72, PAPER)
	text_line("WALLET", Rect2(288, 280, 370, 112), 72, GOLD)
	text_line("逛夜市　・　花光錢　・　讓錢包更輕", Rect2(90, 397, 594, 42), 23, MINT)
	panel(Rect2(750, 121, 416, 448))
	text_line("夜 市 開 張", Rect2(750, 141, 416, 50), 26, GOLD)
	button("開始遊戲", Rect2(792, 210, 332, 68), start_pressed, true)
	button("遊戲教學", Rect2(792, 296, 332, 62), request_tutorial.emit.bind(false))
	button("排行榜", Rect2(792, 375, 332, 62), open_ranks.emit)
	button("遊戲設定", Rect2(792, 454, 332, 62), open_settings.emit)


func start_pressed() -> void:
	clear_view()
	var entry := GuestEntry.new()
	entry.profile = profile
	entry.back.connect(home)
	entry.accepted.connect(after_name)
	add_child(entry)
	entry.display()


func after_name() -> void:
	if profile.asked():
		choose_difficulty.emit()
		return
	# Remove the underlying input targets. Only the two explicit choices advance.
	clear_view()
	panel(Rect2(0, 0, 1280, 720), Color("0b0a23bc"), INK)
	panel(Rect2(278, 180, 724, 360))
	text_line("要先進入遊戲教學嗎？", Rect2(300, 215, 680, 62), 34, GOLD)
	text_line("跟著教學練習付款、找零和減輕錢包重量。\n也可以稍後從主選單開啟教學。", Rect2(300, 287, 680, 96), 22)
	button("進入遊戲教學", Rect2(337, 415, 286, 66), request_tutorial.emit.bind(true), true)
	button("略過遊戲教學", Rect2(657, 415, 286, 66), skip)


func skip() -> void:
	profile.acknowledge_prompt()
	choose_difficulty.emit()
