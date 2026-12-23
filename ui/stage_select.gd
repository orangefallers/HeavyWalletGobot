extends "res://ui/view.gd"

signal go_home
signal selected(number: int, difficult: bool)
var hard := false

func difficulty() -> void:
	screen("選擇難易度", "每關 20 攤　／　共用 200 秒　／　只有付款時倒數", go_home.emit)
	button("基本\n\n121　　 25\n整數標價", Rect2(208, 256, 408, 248), select_mode.bind(false), true)
	button("困難\n\n11²　　 √625\n次方與平方根", Rect2(664, 256, 408, 248), select_mode.bind(true))


func select_mode(difficult: bool) -> void:
	hard = difficult
	stage_select()


func stage_select() -> void:
	screen("選擇關卡", mode_name(hard) + "模式　・　兩種難度共用解鎖進度", difficulty)
	for i in 4:
		var number: int = i + 1
		var stage: Dictionary = Stages.DATA[i]
		var records := profile.ranks(number, hard)
		var best := "尚無紀錄" if records.is_empty() else "最高分 %d" % records[0].points
		var locked := number > profile.unlocked()
		var note := "先通過第 %d 關" % i if locked else best
		var title := "STAGE  0%d\n\n%s\n\n%s" % [number, stage.name, note]
		var card := button(title, Rect2(168 + i * 240, 254, 224, 250), selected.emit.bind(number, hard), not locked)
		card.disabled = locked
		if locked:
			card.mouse_default_cursor_shape = Control.CURSOR_ARROW


func failed(difficult: bool) -> void:
	select_mode(difficult)
	text_line("無法建立關卡，請重試。", Rect2(380, 548, 540, 54), 22, GOLD)


func preview(number: int, difficult: bool, session) -> void:
	hard = difficult
	screen(Stages.DATA[number - 1].name, mode_name(hard) + "模式　・　關卡預覽　・　地圖尚未開放", difficulty)
	for i in 20:
		var stall: Dictionary = session.stalls[i]
		var price := "  " + str(stall.label) if profile.enabled("prices") else ""
		var x: int = 156 + (i % 4) * 242
		var y := 249 + floori(i / 4.0) * 50
		text_line(stall.product + price, Rect2(x, y, 242, 44), 16)
	text_line("初始金額　%d" % session.cash.value_of(session.wallet), Rect2(408, 548, 464, 56), 23, MINT)
