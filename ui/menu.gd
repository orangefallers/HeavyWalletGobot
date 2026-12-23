extends Control

signal stage_started(stage_number: int, difficult: bool, session: RefCounted)
signal tutorial_started(from_prompt: bool)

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
	var error: Error = session.start(number, hard, not stage_started.has_connections())
	entering = false
	if error != OK:
		stage_select()
		text_line("無法建立關卡，請重試。", Rect2(380, 548, 540, 54), 22, GOLD)
		return
	if stage_started.has_connections():
		reset_page()
		stage_started.emit(number, hard, session)
		return
	# Phase 3 replaces this read-only preview with the playable map.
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
