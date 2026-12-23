extends Control

signal stage_started(stage_number: int, difficult: bool, session: RefCounted)
signal tutorial_started(from_prompt: bool)

const Market = preload("res://world/market.gd")
const Game = preload("res://core/round.gd")
const Stages = preload("res://core/stages.gd")
const Profile = preload("res://ui/profile.gd")
const Typeface = preload("res://ui/fonts/NotoSansTC.ttf")
const GOLD := Color("ffcc65")
const PAPER := Color("fff1cf")
const MINT := Color("77ebd0")
const INK := Color("15142e")
const MUTED := Color("bfb9d6")
const SETTINGS := {"prices": "地圖上顯示商品金額", "music": "背景音樂", "effects": "遊戲音效"}

var profile := Profile.new()
var page: Control
var hard := false
var rank_stage := 1
var rank_hard := false
var session
var entering := false
var market
var popup: Control
var pause_layer: Control
var transition: Tween
var transitioning := false


func _ready() -> void:
	theme = Theme.new()
	theme.default_font = Typeface
	apply_audio()
	home()


func apply_audio() -> void:
	for key in ["music", "effects"]:
		var index := AudioServer.get_bus_index(key)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, key)
		AudioServer.set_bus_mute(index, not profile.enabled(key))


func box(fill: Color, edge: Color, width := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(6)
	style.shadow_color = Color("090a20ad")
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 5)
	return style


func panel(area: Rect2, fill := Color("171630f7"), edge := Color("625075")) -> void:
	var node := Panel.new()
	node.position = area.position
	node.size = area.size
	node.add_theme_stylebox_override("panel", box(fill, edge))
	page.add_child(node)


func text_line(content: String, area: Rect2, pixels := 24, tint := PAPER) -> Label:
	var node := Label.new()
	node.text = content
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", pixels)
	node.add_theme_color_override("font_color", tint)
	node.position = area.position
	node.size = area.size
	page.add_child(node)
	return node


func button(title: String, area: Rect2, action: Callable, primary := false) -> Button:
	var node := Button.new()
	node.text = title
	node.position = area.position
	node.size = area.size
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size", 23)
	node.add_theme_stylebox_override("normal", box(GOLD, PAPER) if primary else box(Color("302a50"), Color("78668e")))
	node.add_theme_stylebox_override("hover", box(MINT, PAPER))
	node.add_theme_stylebox_override("pressed", box(Color("49bfb3"), MINT))
	node.add_theme_stylebox_override("disabled", box(Color("24213b"), Color("423958")))
	node.add_theme_color_override("font_color", INK if primary else PAPER)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	node.pressed.connect(action)
	page.add_child(node)
	return node


func reset_page() -> void:
	if page:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func screen(title: String, subtitle: String, back: Callable) -> void:
	reset_page()
	panel(Rect2(126, 92, 1028, 548))
	text_line(title, Rect2(150, 113, 980, 66), 38, GOLD)
	text_line(subtitle, Rect2(150, 184, 980, 38), 20, MUTED)
	button("‹  返回", Rect2(177, 548, 150, 56), back)


func home() -> void:
	reset_page()
	panel(Rect2(102, 150, 570, 274))
	text_line("HEAVY", Rect2(102, 174, 570, 105), 78, PAPER)
	text_line("WALLET", Rect2(102, 257, 570, 112), 80, GOLD)
	text_line("逛夜市　・　花光錢　・　讓錢包更輕", Rect2(102, 366, 570, 42), 21, MINT)
	panel(Rect2(750, 121, 416, 448))
	text_line("夜 市 開 張", Rect2(750, 141, 416, 50), 26, GOLD)
	button("開始遊戲", Rect2(792, 210, 332, 68), start_pressed, true)
	button("遊戲教學", Rect2(792, 296, 332, 62), tutorial.bind(false))
	button("排行榜", Rect2(792, 375, 332, 62), leaderboard)
	button("遊戲設定", Rect2(792, 454, 332, 62), settings)


func start_pressed() -> void:
	if profile.asked():
		difficulty()
		return
	# Remove the underlying input targets. Only the two explicit choices advance.
	reset_page()
	panel(Rect2(0, 0, 1280, 720), Color("0b0a23bc"), INK)
	panel(Rect2(278, 180, 724, 360))
	text_line("要先進入遊戲教學嗎？", Rect2(300, 215, 680, 62), 34, GOLD)
	text_line("跟著教學練習付款、找零和減輕錢包重量。\n也可以稍後從主選單開啟教學。", Rect2(300, 287, 680, 96), 22)
	button("進入遊戲教學", Rect2(337, 415, 286, 66), tutorial.bind(true), true)
	button("略過遊戲教學", Rect2(657, 415, 286, 66), skip)


func skip() -> void:
	profile.mark_tutorial(false)
	difficulty()


func difficulty() -> void:
	screen("選擇難易度", "每關 20 攤　／　共用 200 秒　／　只有付款時倒數", home)
	button("基本\n\n121　　 25\n整數標價", Rect2(208, 256, 408, 248), select_mode.bind(false), true)
	button("困難\n\n11²　　 √625\n次方與平方根", Rect2(664, 256, 408, 248), select_mode.bind(true))


func select_mode(difficult: bool) -> void:
	hard = difficult
	stage_select()


func mode_name(difficult: bool) -> String:
	return "困難" if difficult else "基本"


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
		var card := button(title, Rect2(168 + i * 240, 254, 224, 250), enter.bind(number), not locked)
		card.disabled = locked
		if locked:
			card.mouse_default_cursor_shape = Control.CURSOR_ARROW


func enter(number: int) -> void:
	if entering or number > profile.unlocked():
		return
	entering = true
	session = Game.new()
	var error: Error = session.start(number, hard, number != 1 and not stage_started.has_connections())
	entering = false
	if error != OK:
		stage_select()
		text_line("無法建立關卡，請重試。", Rect2(380, 548, 540, 54), 22, GOLD)
		return
	if number == 1:
		show_market()
		return
	if stage_started.has_connections():
		reset_page()
		stage_started.emit(number, hard, session)
		return
	# Other stages keep their read-only preview until their maps are available.
	screen(Stages.DATA[number - 1].name, mode_name(hard) + "模式　・　關卡預覽　・　地圖尚未開放", leave_preview)
	for i in 20:
		var stall: Dictionary = session.stalls[i]
		var price := "  " + str(stall.label) if profile.enabled("prices") else ""
		var x: int = 156 + (i % 4) * 242
		var y := 249 + floori(i / 4.0) * 50
		text_line(stall.product + price, Rect2(x, y, 242, 44), 16)
	text_line("初始金額　%d" % session.cash.value_of(session.wallet), Rect2(408, 548, 464, 56), 23, MINT)


func leave_preview() -> void:
	session = null
	difficulty()


func settings() -> void:
	screen("遊戲設定", "變更立即生效，自動儲存在此瀏覽器", home)
	var i := 0
	for key in SETTINGS:
		var state := "開啟" if profile.enabled(key) else "關閉"
		button(SETTINGS[key] + "　　 " + state, Rect2(316, 252 + i * 88, 648, 66), toggle.bind(key), profile.enabled(key))
		i += 1


func toggle(key: String) -> void:
	profile.toggle(key)
	apply_audio()
	settings()


func leaderboard() -> void:
	screen("排行榜", "本機通關紀錄　・　各關前五名", home)
	for i in 2:
		button(mode_name(bool(i)), Rect2(179 + i * 122, 237, 110, 52), rank_mode.bind(bool(i)), rank_hard == bool(i))
	for i in 4:
		button(Stages.DATA[i].name, Rect2(441 + i * 168, 237, 158, 52), rank_tab.bind(i + 1), i + 1 == rank_stage)
	var records := profile.ranks(rank_stage, rank_hard)
	for i in 5:
		var line := "—"
		if i < records.size():
			var row: Dictionary = records[i]
			line = "%d 分　　 剩餘 %d 秒　　 %s" % [row.points, floori(row.seconds), row.date]
		text_line("%02d" % (i + 1), Rect2(252, 315 + i * 44, 80, 40), 20, GOLD)
		text_line(line, Rect2(340, 315 + i * 44, 680, 40), 21)


func rank_mode(value: bool) -> void:
	rank_hard = value
	leaderboard()


func rank_tab(value: int) -> void:
	rank_stage = value
	leaderboard()


func tutorial(from_prompt: bool) -> void:
	if from_prompt:
		profile.mark_tutorial(false)
	if tutorial_started.has_connections():
		reset_page()
		tutorial_started.emit(from_prompt)
		return
	guide(0, from_prompt)


func guide(index: int, from_prompt: bool) -> void:
	var steps := [
		["走到攤位", "點擊攤位，人物會自己走過去。\n逛街和走路都不耗時。", "付款畫面能操作時才開始倒數。"],
		["先買地瓜球", "商品 25 元，手上有 1000 元和 5 元。\n只付 1000 元，店家找回 975 元。", "加上手上的 5 元，共有 10 個貨幣。"],
		["多付 5 元", "付 1005 元，店家找回 980 元。\n相同的餘額，這次只剩 9 個貨幣。", "每多一個可合併的重量，每筆交易扣 5 分。"],
		["試著剛好付清", "蜜酥雞排 80 元，可以付 50 元和三枚 10 元。\n剛好付清，錢包輕了 4 個重量。", "每淨減少一個重量加 3 分，這次加 12 分。"],
		["花光錢包", "最後用剩下的 900 元買福氣滿滿雞。\n正式關卡要在 200 秒內買完 20 件商品。", "只有付款時倒數，取消不會退回已用時間。"],
	]
	var step: Array = steps[index]
	var back: Callable = home
	if index > 0:
		back = guide.bind(index - 1, from_prompt)
	screen(step[0], "教學預覽　／　%d  ·  5" % (index + 1), back)
	if from_prompt and index == 0:
		button("略過教學", Rect2(502, 465, 276, 52), difficulty)
	text_line(step[1], Rect2(176, 255, 928, 126), 27)
	text_line(step[2], Rect2(176, 399, 928, 76), 23, MINT)
	if index < steps.size() - 1:
		button("下一步  ›", Rect2(867, 548, 232, 56), guide.bind(index + 1, from_prompt), true)
	else:
		button("選擇難易度", Rect2(867, 548, 232, 56), difficulty, true)
	button("返回主選單", Rect2(485, 548, 278, 56), home)


func finish_tutorial() -> void:
	profile.mark_tutorial(true)
	difficulty()


func show_market() -> void:
	reset_page()
	market = Market.new()
	page.add_child(market)
	market.mount(session, profile.enabled("prices"))
	market.arrived.connect(show_stall)
	market.pause_requested.connect(pause_game)
	panel(Rect2(0, 0, 1280, 70), INK)
	text_line("01   寧夏夜市", Rect2(15, 9, 214, 50), 24, GOLD)
	text_line(mode_name(hard), Rect2(230, 9, 80, 50), 19, MINT)
	text_line("03:20", Rect2(344, 6, 154, 54), 30)
	text_line("已購  0 / 20       得分  0", Rect2(523, 9, 306, 50), 20)
	button("回到人物", Rect2(905, 10, 168, 46), market.recenter)
	button("暫停", Rect2(1090, 10, 162, 46), pause_game)
	panel(Rect2(0, 645, 1280, 75), INK)
	text_line("餘額  $%d" % session.cash.value_of(session.wallet), Rect2(10, 650, 210, 56), 23, GOLD)
	for i in session.cash.coins.size():
		var coin: int = session.cash.coins[i]
		var count: int = session.wallet.get(coin, 0)
		text_line("%d × %d" % [coin, count], Rect2(222 + i * 150, 654, 148, 50), 19, PAPER if count else MUTED)


func overlay() -> Control:
	var layer := Control.new()
	page.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer


# Phase 4 will replace the preview body with the payment tray.
func show_stall(index: int) -> void:
	var stall: Dictionary = session.stalls[index]
	var base := page
	popup = overlay()
	page = popup
	panel(Rect2(0, 70, 1280, 650), Color("100c22c0"), INK)
	panel(Rect2(336, 160, 608, 396))
	text_line("攤位  %02d" % (index + 1), Rect2(426, 186, 428, 44), 21, MINT)
	text_line(stall.product, Rect2(362, 238, 556, 68), 36)
	text_line(str(stall.label), Rect2(362, 312, 556, 88), 48, GOLD)
	text_line("商品預覽　・　尚未開放付款", Rect2(356, 409, 568, 40), 18, MUTED)
	button("×", Rect2(863, 180, 54, 48), close_stall)
	button("返回夜市", Rect2(506, 467, 268, 58), close_stall, true)
	button("暫停", Rect2(1090, 10, 162, 46), pause_game)
	page = base
	popup.modulate.a = 0
	transitioning = true
	transition = popup.create_tween()
	transition.tween_property(popup, "modulate:a", 1.0, 0.2)
	transition.tween_callback(func(): transitioning = false)


func close_stall() -> void:
	if transitioning or session.paused:
		return
	transitioning = true
	transition = popup.create_tween()
	transition.tween_property(popup, "modulate:a", 0.0, 0.2)
	transition.tween_callback(finish_close)


func finish_close() -> void:
	popup.queue_free()
	popup = null
	transitioning = false
	market.set_blocked(false)


func _input(event: InputEvent) -> void:
	if market == null or session.paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_P]:
			get_viewport().set_input_as_handled()
			pause_game()


func pause_game() -> void:
	if market == null or session.paused:
		return
	session.paused = true
	market.set_blocked(true)
	if transitioning:
		transition.pause()
	show_pause("menu")


func show_pause(view: String) -> void:
	if pause_layer:
		page.remove_child(pause_layer)
		pause_layer.queue_free()
	var base := page
	pause_layer = overlay()
	page = pause_layer
	panel(Rect2(0, 0, 1280, 720), INK, INK)
	panel(Rect2(295, 100, 690, 520))
	if view == "menu":
		text_line("遊戲暫停", Rect2(320, 127, 640, 70), 36, GOLD)
		button("繼續遊戲", Rect2(425, 227, 430, 64), resume_game, true)
		button("重新開始", Rect2(425, 315, 430, 64), show_pause.bind("retry"))
		button("遊戲設定", Rect2(425, 403, 430, 64), show_pause.bind("settings"))
		button("返回主選單", Rect2(425, 491, 430, 64), show_pause.bind("exit"))
	elif view == "settings":
		text_line("遊戲設定", Rect2(320, 127, 640, 70), 36, GOLD)
		var i := 0
		for key in SETTINGS:
			var state := "開啟" if profile.enabled(key) else "關閉"
			button(SETTINGS[key] + "　　 " + state, Rect2(380, 220 + 80 * i, 520, 60), pause_toggle.bind(key), profile.enabled(key))
			i += 1
		button("返回", Rect2(525, 490, 230, 64), show_pause.bind("menu"))
	else:
		var prompt := "重新抽價並開始新局？" if view == "retry" else "放棄本局並返回主選單？"
		text_line(prompt, Rect2(310, 224, 660, 78), 32, GOLD)
		text_line("目前進度不會保留。", Rect2(310, 305, 660, 58), 23)
		button("取消", Rect2(370, 410, 240, 66), show_pause.bind("menu"))
		button("確定", Rect2(670, 410, 240, 66), leave_market.bind(view == "retry"), true)
	page = base


func pause_toggle(key: String) -> void:
	profile.toggle(key)
	apply_audio()
	market.art.prices = profile.enabled("prices")
	market.art.queue_redraw()
	show_pause("settings")


func resume_game() -> void:
	pause_layer.queue_free()
	pause_layer = null
	session.paused = false
	market.set_blocked(popup != null)
	if transitioning:
		transition.play()


func leave_market(retry: bool) -> void:
	if transitioning:
		transition.kill()
	transitioning = false
	market = null
	pause_layer = null
	popup = null
	session = null
	if retry:
		enter(1)
	else:
		home()
