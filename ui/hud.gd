extends "res://ui/view.gd"

signal recenter
signal pause_requested

var center_button: Button
var clock_label: Label
var progress_label: Label
var balance_label: Label
var inventory: Array[Label] = []


func configure(number: int, hard: bool, session) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel(Rect2(0, 0, 1280, 70), INK)
	text_line("%02d   %s" % [number, Stages.DATA[number - 1].name], Rect2(15, 9, 214, 50), 24, GOLD)
	text_line(mode_name(hard), Rect2(230, 9, 80, 50), 19, MINT)
	clock_label = text_line("", Rect2(344, 6, 154, 54), 30)
	progress_label = text_line("", Rect2(511, 9, 332, 50), 20)
	center_button = button("回到人物", Rect2(905, 10, 168, 46), recenter.emit)
	button("暫停", Rect2(1090, 10, 162, 46), pause_requested.emit)
	panel(Rect2(0, 645, 1280, 75), INK)
	balance_label = text_line("", Rect2(10, 650, 210, 56), 23, GOLD)
	var width: float = 1050.0 / session.cash.coins.size()
	for i in session.cash.coins.size():
		inventory.append(text_line("", Rect2(222 + i * width, 654, width, 50), 18))
	refresh(session)


func set_inventory_visible(value: bool) -> void:
	for item in inventory:
		item.visible = value


func refresh_clock(session) -> void:
	var seconds := ceili(session.remaining)
	clock_label.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	clock_label.add_theme_color_override("font_color", Color("ff886b") if seconds <= 10 else PAPER)


func refresh(session) -> void:
	refresh_clock(session)
	progress_label.text = "已購  %d / %d       得分  %d" % [session.completed, session.stalls.size(), session.score]
	balance_label.text = "餘額  $%d" % session.cash.value_of(session.wallet)
	for i in inventory.size():
		var coin: int = session.cash.coins[i]
		var count: int = session.wallet.get(coin, 0)
		inventory[i].text = "%d × %d" % [coin, count]
		inventory[i].add_theme_color_override("font_color", PAPER if count else MUTED)
