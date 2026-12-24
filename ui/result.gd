extends "res://ui/view.gd"

signal retry
signal select_stage
signal home
signal next_stage


func display(number: int, hard: bool, game, bonus: int, record: bool) -> void:
	var won: bool = game.completed == game.stalls.size()
	var title := "時間到"
	if won:
		title = "全關完成！" if number == Stages.DATA.size() else "通關成功！"
	var ranks := profile.ranks(number, hard)
	var best := "—" if ranks.is_empty() else str(ranks[0].points)
	panel(Rect2(0, 0, 1280, 720), Color("100c22ee"), INK)
	panel(Rect2(137, 51, 1006, 610))
	text_line(tr("%s　／　%s模式") % [tr(Stages.DATA[number - 1].name), tr(mode_name(hard))], Rect2(180, 72, 920, 42), 21, MUTED)
	text_line(title, Rect2(180, 119, 920, 70), 41, GOLD)
	var seconds := floori(game.remaining)
	var stats := [
		["已購攤位", "%d / %d" % [game.completed, game.stalls.size()]],
		["剩餘金額", "$%d" % game.cash.value_of(game.wallet)],
		["剩餘時間", "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]],
		["交易累計", str(game.score - bonus)],
		["時間獎勵", "+%d" % bonus],
		["最高分", best],
	]
	for i in stats.size():
		var x: int = 190 + (i % 3) * 304
		var y := 207 + floori(i / 3.0) * 97
		text_line(stats[i][0], Rect2(x, y, 290, 32), 18, MUTED)
		text_line(stats[i][1], Rect2(x, y + 32, 290, 48), 28)
	text_line(tr("總分　%d") % game.score, Rect2(190, 397, 900, 68), 42, MINT)
	var note := "本局未通關，不列入排行榜"
	if won:
		note = tr("新紀錄！") if record else tr("通關成績已結算")
	if won and not hard and number == Stages.DATA.size() and profile.hard_unlocked():
		note += tr("　・　困難模式已解鎖")
	if won and number < Stages.DATA.size():
		note += tr("　・　下一關　") + tr(Stages.DATA[number].name)
	text_line(note, Rect2(190, 467, 900, 42), 21, GOLD)
	var can_advance := won and number < Stages.DATA.size()
	var left := 179 if can_advance else 296
	button("重試", Rect2(left, 549, 214, 64), retry.emit, not won)
	button("重新選關", Rect2(left + 236, 549, 214, 64), select_stage.emit)
	button("返回主選單", Rect2(left + 472, 549, 214, 64), home.emit)
	if can_advance:
		button("下一關", Rect2(left + 708, 549, 214, 64), next_stage.emit, true)
