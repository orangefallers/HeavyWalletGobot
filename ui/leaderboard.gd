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
	var records := profile.ranks(rank_stage, rank_hard, legacy)
	for i in 5:
		var line := "—"
		if i < records.size():
			var row: Dictionary = records[i]
			line = tr("%d 分　　 剩餘 %d 秒　　 %s") % [row.points, floori(row.seconds), row.date]
		text_line("%02d" % (i + 1), Rect2(252, 315 + i * 44, 80, 40), 20, GOLD)
		text_line(line, Rect2(340, 315 + i * 44, 680, 40), 21)


func toggle_version() -> void:
	legacy = not legacy
	leaderboard()


func rank_mode(value: bool) -> void:
	rank_hard = value
	leaderboard()


func rank_tab(value: int) -> void:
	rank_stage = value
	leaderboard()
