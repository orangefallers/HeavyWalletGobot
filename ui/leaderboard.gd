extends "res://ui/view.gd"

signal go_home
var legacy := false
var rank_stage := 1
var rank_hard := false

func leaderboard() -> void:
	screen("排行榜", "本機通關紀錄　・　各關前五名", go_home.emit)
	for i in 2:
		button(mode_name(bool(i)), Rect2(179 + i * 122, 237, 110, 52), rank_mode.bind(bool(i)), rank_hard == bool(i))
	for i in 4:
		var tab := button(Stages.DATA[i].name, Rect2(441 + i * 168, 237, 158, 52), rank_tab.bind(i + 1), i + 1 == rank_stage)
		tab.add_theme_font_size_override("font_size", 18 if profile.language() == "en" else 23)
	if profile.has_legacy_scores():
		text_line("舊版成績" if legacy else "Combo 版", Rect2(435, 548, 400, 56), 21, MINT)
		button("查看新版成績" if legacy else "查看舊版成績", Rect2(841, 548, 260, 56), toggle_version)
	var headings := ["#", "玩家", "得分", "剩餘時間", "通關日期"]
	var columns := [Rect2(171, 300, 64, 32), Rect2(242, 300, 346, 32),
			Rect2(598, 300, 126, 32), Rect2(733, 300, 167, 32), Rect2(914, 300, 185, 32)]
	for i in columns.size():
		text_line(headings[i], columns[i], 16, MUTED)
	var records := profile.ranks(rank_stage, rank_hard, legacy)
	for i in 5:
		var y := 333 + i * 40
		text_line("%02d" % (i + 1), Rect2(171, y, 64, 38), 20, GOLD)
		if i >= records.size():
			text_line("—", Rect2(242, y, 346, 38), 20, MUTED)
			continue
		var row: Dictionary = records[i]
		var seconds := floori(row.seconds)
		player_label(row, Rect2(242, y, 346, 38))
		text_line(str(row.points), Rect2(598, y, 126, 38), 21, MINT)
		text_line("%02d:%02d" % [floori(seconds / 60.0), seconds % 60], Rect2(733, y, 167, 38), 20)
		text_line(row.date, Rect2(914, y, 185, 38), 18)


func player_label(row: Dictionary, area: Rect2) -> void:
	if not row.has("nickname"):
		text_line("本機玩家", area, 19, MUTED)
		return
	var nickname: String = row.nickname
	if nickname.is_empty():
		text_line("訪客", area, 19, MUTED)
		return
	var label := text_line("", area, 20)
	# A player can choose a name that is also a translated UI string.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.text = nickname
	label.tooltip_text = nickname
	label.mouse_filter = MOUSE_FILTER_STOP


func toggle_version() -> void:
	legacy = not legacy
	leaderboard()


func rank_mode(value: bool) -> void:
	rank_hard = value
	leaderboard()


func rank_tab(value: int) -> void:
	rank_stage = value
	leaderboard()
