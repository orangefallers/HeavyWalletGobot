extends "res://ui/view.gd"

signal recenter
signal pause_requested

var center_button: Button
var clock_label: Label
var countdown: Countdown
var progress_label: Label
var balance_label: Label
var inventory: Array[Stock] = []


class Countdown extends Control:
	var remaining := 0.0

	func _draw() -> void:
		var critical := remaining <= 10
		var tint := Color("ff637b") if critical else Color("ffcc65")
		var interval := 0.5 if remaining <= 5 else 1.0
		var beat := pow(1.0 - fposmod(-remaining, interval) / interval, 3.0)
		var lit := ceili(remaining)
		for i in 30:
			var rect := Rect2(i * 5, 50, 4, 5)
			draw_rect(rect, Color("463452"))
			if i < lit:
				draw_rect(rect, tint)
		for x in [-4, 154]:
			var h := roundf(6 + beat * 11)
			draw_rect(Rect2(x - 2, 24 - h, 4, h * 2), tint)


class Stock extends Control:
	const Tender = preload("res://ui/tender.gd")
	var coin: int
	var count := 0
	var warning := false

	func _init(value: int, area: Rect2) -> void:
		coin = value
		position = area.position.round()
		size = area.size
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var note := coin >= 100
		var icon_size := Vector2(66, 36) if note else Vector2(44, 44)
		var origin := ((size - Vector2(icon_size.x + 44, icon_size.y)) / 2).round()
		var tint := Color(Tender.COLORS[coin])
		if count == 0:
			tint = tint.darkened(0.42)
		draw_texture_rect(Tender.texture_for(coin), Rect2(origin, icon_size), false, tint)
		var pixels := 13 if coin >= 10000 else 15
		draw_string(Tender.FACE, Vector2(origin.x, 30), str(coin),
				HORIZONTAL_ALIGNMENT_CENTER, icon_size.x, pixels, Tender.INK)
		var x := origin.x + icon_size.x
		draw_string(Tender.FACE, Vector2(x, 31), "×", HORIZONTAL_ALIGNMENT_CENTER, 16, 16, Color("bfb9d6"))
		var color := Color.WHITE if count else Color("b4b3c9")
		if warning:
			color = Color("ff7279")
		var digits := str(count)
		var font_size := 28
		var available := size.x - x - 18
		while Tender.FACE.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available and font_size > 16:
			font_size -= 1
		var baseline := Vector2(x + 16, 25 + roundf(font_size * 0.37))
		draw_string_outline(Tender.FACE, baseline, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 1, color)
		draw_string(Tender.FACE, baseline, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func configure(number: int, hard: bool, session) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel(Rect2(0, 0, 1280, 70), INK)
	formatted_line("%02d   %s", [number, Stages.DATA[number - 1].name], Rect2(10, 9, 222, 50), 23, GOLD)
	text_line(mode_name(hard), Rect2(230, 9, 80, 50), 19, MINT)
	clock_label = text_line("", Rect2(344, 6, 154, 54), 30)
	clock_label.pivot_offset = clock_label.size / 2
	countdown = Countdown.new()
	countdown.position = Vector2(346, 6)
	countdown.size = Vector2(150, 55)
	countdown.mouse_filter = MOUSE_FILTER_IGNORE
	countdown.hide()
	add_child(countdown)
	progress_label = text_line("", Rect2(511, 9, 332, 50), 20)
	center_button = button("回到人物", Rect2(905, 10, 168, 46), recenter.emit)
	button("暫停", Rect2(1090, 10, 162, 46), pause_requested.emit)
	panel(Rect2(0, 646, 1280, 74), INK)
	balance_label = text_line("", Rect2(10, 650, 210, 56), 23, GOLD)
	var width: float = 1050.0 / session.cash.coins.size()
	for i in session.cash.coins.size():
		var item := Stock.new(session.cash.coins[i], Rect2(222 + i * width, 654, width, 50))
		add_child(item)
		inventory.append(item)
	refresh(session)


func set_inventory_visible(value: bool) -> void:
	for item in inventory:
		item.visible = value


func refresh_clock(session) -> void:
	var seconds := ceili(session.remaining)
	clock_label.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	clock_label.add_theme_color_override("font_color", Color("ff886b") if seconds <= 10 else (GOLD if seconds <= 30 else PAPER))


func animate_clock(seconds: float) -> void:
	if seconds <= 0 or seconds > 30:
		if countdown.visible:
			countdown.hide()
			clock_label.scale = Vector2.ONE
		return
	countdown.show()
	countdown.remaining = seconds
	countdown.queue_redraw()
	var pulse := pow(1.0 - fposmod(-seconds, 1.0), 3.0)
	clock_label.scale = Vector2.ONE * (1.0 + pulse * (0.12 if seconds <= 10 else 0.05))


func refresh(session) -> void:
	refresh_clock(session)
	progress_label.text = tr("已購  %d / %d       得分  %d") % [session.completed, session.stalls.size(), session.transactions]
	balance_label.text = tr("餘額  $%d") % session.cash.value_of(session.wallet)
	var warnings: Dictionary = session.cash.consolidation(session.wallet).warnings
	for item in inventory:
		item.count = session.wallet.get(item.coin, 0)
		item.warning = warnings.has(item.coin)
		item.queue_redraw()
