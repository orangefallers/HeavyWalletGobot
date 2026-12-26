extends "res://ui/view.gd"

signal retry
signal select_stage
signal home
signal next_stage

const Rating = preload("res://core/payment_rating.gd")
const GRADE_COLORS := [GOLD, MINT, Color("84bdff"), Color("ffa064"), Color("ff7279")]

var heading_label: Label
var reveal: Tween
var total: Label
var final_score: int
var rows: Array[Label] = []
var amounts: Array[int] = []
var last_items: Array[Control] = []
var skip: Label


func display(number: int, hard: bool, game, bonus: int, record: bool) -> void:
	var won: bool = game.completed == game.stalls.size()
	var title := "時間到"
	if won:
		title = "全關完成！" if number == Stages.DATA.size() else "通關成功！"
	var ranks := profile.ranks(number, hard)
	var best := "—" if ranks.is_empty() else str(ranks[0].points)
	final_score = game.score
	panel(Rect2(0, 0, 1280, 720), Color("100c22ee"), INK)
	panel(Rect2(106, 29, 1068, 656))
	text_line(tr("%s　／　%s模式") % [tr(Stages.DATA[number - 1].name), tr(mode_name(hard))], Rect2(180, 43, 920, 34), 19, MUTED)
	heading_label = text_line(title, Rect2(180, 78, 920, 56), 36, GOLD)
	if game.perfect_bonus:
		heading_label.position.x = 160
		heading_label.size.x = 560
		last_items.append(text_line("★  ALL PERFECT  ★", Rect2(720, 82, 405, 44), 22, GOLD))
	var seconds := floori(game.remaining)
	var rate := "—" if game.completed == 0 else "%d%%" % roundi(100.0 * game.rating.counts.S / game.completed)
	var stats := [
		["已購攤位", "%d / %d" % [game.completed, game.stalls.size()]],
		["剩餘金額", "$%d" % game.cash.value_of(game.wallet)],
		["剩餘時間", "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]],
		["完美付款", "%d / %d" % [game.rating.counts.S, game.completed]],
		["完美率", rate],
		["最高連擊", "%d COMBO" % game.rating.longest],
	]
	for i in stats.size():
		var x := 130 + i * 170
		text_line(stats[i][0], Rect2(x, 145, 170, 32), 17, MUTED)
		text_line(stats[i][1], Rect2(x, 177, 170, 40), 22, MINT if i >= 3 else PAPER)
	panel(Rect2(154, 233, 395, 217), Color("211f40"))
	for i in Rating.GRADES.size():
		var grade: String = Rating.GRADES[i]
		var count: int = game.rating.counts[grade]
		var y := 251 + i * 37
		text_line(grade, Rect2(165, y, 53, 32), 21, GRADE_COLORS[i])
		var bar := ColorRect.new()
		bar.position = Vector2(230, y + 10)
		bar.size = Vector2(12 * count, 12)
		bar.color = GRADE_COLORS[i]
		add_child(bar)
		text_line(str(count), Rect2(472, y, 67, 32), 20)
	add_row("交易累計", game.transactions, 236)
	add_row("時間獎勵", bonus, 280)
	if won:
		add_row("連擊獎勵", game.combo_bonus, 324)
		if game.perfect_bonus:
			add_row("ALL PERFECT", game.perfect_bonus, 368)
	last_items.append(text_line("最高分", Rect2(590, 412, 325, 38), 19, MUTED))
	last_items.append(text_line(best, Rect2(915, 412, 196, 38), 22))
	total = text_line("", Rect2(190, 458, 900, 62), 39, MINT)
	skip = text_line("點擊揭曉總分", Rect2(190, 524, 900, 38), 19, MUTED)
	var note := tr("本局未通關，不列入排行榜")
	if won:
		note = tr("新紀錄！") if record else tr("通關成績已結算")
	if won and not hard and number == Stages.DATA.size() and profile.hard_unlocked():
		note += tr("　・　困難模式已解鎖")
	if won and number < Stages.DATA.size():
		note += tr("　・　下一關　") + tr(Stages.DATA[number].name)
	last_items.append(text_line(note, Rect2(130, 524, 1020, 38), 19, GOLD))
	var can_advance := won and number < Stages.DATA.size()
	var left := 179 if can_advance else 296
	button("重試", Rect2(left, 584, 214, 60), retry.emit, not won)
	button("重新選關", Rect2(left + 236, 584, 214, 60), select_stage.emit)
	button("返回主選單", Rect2(left + 472, 584, 214, 60), home.emit)
	if can_advance:
		button("下一關", Rect2(left + 708, 584, 214, 60), next_stage.emit, true)
	if won:
		animate_total()
	else:
		finish_reveal()


func add_row(title: String, amount: int, y: int) -> void:
	var tint := GOLD if rows.size() >= 2 else PAPER
	text_line(title, Rect2(590, y, 325, 40), 21, tint)
	var caption := str(amount) if rows.is_empty() else "+%d" % amount
	var label := text_line(caption, Rect2(915, y, 196, 40), 25, tint)
	label.pivot_offset = label.size / 2
	rows.append(label)
	amounts.append(amount)


# The round already committed the final score. Only animate local labels.
func animate_total() -> void:
	for item in last_items:
		item.hide()
	heading_label.modulate.a = 0.0
	reveal = create_tween()
	reveal.tween_property(heading_label, "modulate:a", 1.0, 0.5)
	var subtotal := 0
	for i in rows.size():
		var row := rows[i]
		row.hide()
		reveal.tween_callback(row.show)
		var duration: float = [0.5, 0.5, 0.7, 0.8][i]
		if i >= 2:
			row.scale = Vector2.ONE * 1.4
			reveal.tween_property(row, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			reveal.parallel()
		reveal.tween_method(show_total, subtotal, subtotal + amounts[i], duration)
		subtotal += amounts[i]
	reveal.tween_callback(finish_reveal)


func show_total(value: int) -> void:
	total.text = tr("總分　%d") % value


func finish_reveal() -> void:
	heading_label.modulate.a = 1.0
	for item in last_items:
		item.show()
		item.modulate.a = 1.0
	for row in rows:
		row.show()
		row.scale = Vector2.ONE
	show_total(final_score)
	skip.hide()


func _input(event: InputEvent) -> void:
	if not reveal or not reveal.is_running():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if (make_input_local(event) as InputEventMouseButton).position.y < 579:
			get_viewport().set_input_as_handled()
			reveal.kill()
			finish_reveal()
