extends "res://ui/view.gd"

signal closed
signal pause_requested
signal timed_out
signal committed(bonus: int)
signal clock_changed

const ComboBadge = preload("res://ui/combo_badge.gd")
const RATINGS := {
	"S": ["完美付款", GOLD], "A": ["非常出色", MINT],
	"B": ["表現不錯", Color("84bdff")], "C": ["尚可", Color("ffa064")],
	"D": ["再接再厲", Color("ff7279")],
}
const WeightBurst = preload("res://ui/weight_burst.gd")
const Tender = preload("res://ui/tender.gd")
const Product = preload("res://ui/product_icon.gd")
const Snack = preload("res://ui/snack_icon.gd")
const TRAY := Rect2(88, 208, 1104, 162)
enum State { OPENING, PAYING, CHANGE, SCORE, CLOSING, EXPIRED }

var state := State.OPENING
var session
var stall_index: int
var offer := {}
var wallet_slots := {}
var tray_slots := {}
var paid_label: Label
var hint: Label
var confirm_button: Button
var clear_button: Button
var transition: Tween
var frozen := false
var last_tick := 0
var burst: WeightBurst
var badge: ComboBadge


func display(index: int, game, stage_number: int) -> void:
	session = game
	stall_index = index
	var stall: Dictionary = game.stalls[index]
	panel(Rect2(0, 70, 1280, 650), Color("100c22ce"), INK)
	panel(Rect2(60, 86, 1160, 564))
	var icon = Snack.new() if stage_number == 1 else Product.new()
	if stage_number != 1:
		icon.stage = stage_number
	icon.index = stall.get("icon", index)
	icon.position = Vector2(115, 106)
	icon.scale = Vector2(1.25, 1.25)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(icon)
	formatted_line("攤位 %02d　%s", [index + 1, stall.product], Rect2(208, 108, 492, 74), 30)
	text_line(str(stall.label), Rect2(706, 102, 340, 84), 47, GOLD)
	button("×", Rect2(1128, 108, 62, 58), cancel_payment)
	add_pause_button()
	panel(TRAY, Color("24203d"), Color("615478"))
	text_line("付 款 區", Rect2(100, 211, 140, 37), 19, MINT)
	text_line("點擊已選貨幣即可收回", Rect2(776, 211, 400, 37), 19, MUTED)
	hint = text_line("點擊下方貨幣，或拖曳到這裡", Rect2(233, 253, 814, 102), 23, MUTED)
	paid_label = text_line("", Rect2(88, 383, 460, 62), 29, PAPER)
	clear_button = button("清空", Rect2(652, 383, 184, 62), clear_offer)
	confirm_button = button("確認付款", Rect2(852, 383, 340, 62), confirm_payment, true)
	text_line("我的錢包", Rect2(132, 453, 1016, 42), 19, MINT)
	var width: float = TRAY.size.x / game.cash.coins.size()
	for i in game.cash.coins.size():
		var coin: int = game.cash.coins[i]
		var x: float = TRAY.position.x + i * width
		wallet_slots[coin] = add_slot(coin, Rect2(x + 4, 496, width - 8, 112), false)
		tray_slots[coin] = add_slot(coin, Rect2(x + 4, 250, width - 8, 112), true)
	refresh_offer()
	modulate.a = 0
	transition = create_tween()
	transition.tween_property(self, "modulate:a", 1.0, 0.2)
	transition.tween_callback(begin_payment)


func add_pause_button() -> void:
	button("暫停", Rect2(1090, 10, 162, 46), pause_requested.emit)


func add_slot(coin: int, area: Rect2, tray: bool) -> Tender:
	var slot := Tender.new()
	add_child(slot)
	slot.configure(coin, area, tray, TRAY)
	slot.moved.connect(move_money)
	return slot


func begin_payment() -> void:
	if not session.open_payment(stall_index):
		close_window()
		return
	state = State.PAYING
	last_tick = Time.get_ticks_usec()
	refresh_offer()


func _process(delta: float) -> void:
	if frozen:
		return
	if state == State.PAYING:
		sync_clock()
	elif state == State.SCORE:
		if burst:
			burst.advance(delta)
		if badge:
			badge.advance(delta)


# Also charge the fraction since the last frame before confirm, cancel or pause.
func sync_clock() -> bool:
	if frozen or state != State.PAYING:
		return false
	var now := Time.get_ticks_usec()
	var previous := ceili(session.remaining)
	session.advance((now - last_tick) / 1000000.0)
	last_tick = now
	if previous != ceili(session.remaining):
		if session.remaining > 0 and session.remaining <= 10:
			GameAudio.play_effect("tick", 1.18 if session.remaining <= 5 else 1.0)
		clock_changed.emit()
	if session.remaining <= 0:
		state = State.EXPIRED
		offer.clear()
		timed_out.emit()
		return false
	return true


func move_money(coin: int, amount: int) -> void:
	if frozen or state != State.PAYING:
		return
	var count: int = offer.get(coin, 0) + amount
	if count < 0 or count > session.wallet.get(coin, 0):
		return
	GameAudio.play_effect("put" if amount > 0 else "take")
	if count == 0:
		offer.erase(coin)
	else:
		offer[coin] = count
	refresh_offer()


func clear_offer() -> void:
	if not frozen and state == State.PAYING:
		if not offer.is_empty():
			GameAudio.play_effect("take")
		offer.clear()
		refresh_offer()


func refresh_offer() -> void:
	for coin in wallet_slots:
		var count: int = offer.get(coin, 0)
		wallet_slots[coin].update_count(session.wallet.get(coin, 0) - count)
		tray_slots[coin].update_count(count)
		wallet_slots[coin].mouse_filter = MOUSE_FILTER_STOP if state == State.PAYING else MOUSE_FILTER_IGNORE
	var paid: int = session.cash.value_of(offer)
	refresh_paid_label()
	confirm_button.disabled = state != State.PAYING or paid < session.stalls[stall_index].price
	clear_button.disabled = offer.is_empty()
	hint.visible = offer.is_empty()


func refresh_paid_label() -> void:
	if state in [State.OPENING, State.PAYING]:
		paid_label.text = tr("已付金額　$%d") % session.cash.value_of(offer)


func cancel_payment() -> void:
	if sync_clock():
		session.cancel()
		offer.clear()
		close_window()


func confirm_payment() -> void:
	if not sync_clock():
		return
	var before: int = session.cash.count_of(session.wallet)
	var result: Dictionary = session.confirm(offer)
	if result.is_empty():
		return
	GameAudio.play_effect("pay")
	state = State.CHANGE
	committed.emit(result.bonus)
	show_change(result, before)


func show_change(result: Dictionary, before: int) -> void:
	clear_view()
	panel(Rect2(0, 70, 1280, 650), Color("100c22e6"), INK)
	panel(Rect2(135, 133, 1010, 480))
	add_pause_button()
	var amount: int = session.cash.value_of(result.change)
	if amount == 0:
		text_line("剛好付清", Rect2(188, 209, 904, 80), 40, GOLD)
	else:
		formatted_line("找回 $%d", [amount], Rect2(188, 209, 904, 80), 40, GOLD)
	transition = create_tween()
	var width: float = 1000.0 / session.cash.coins.size()
	for i in session.cash.coins.size():
		var coin: int = session.cash.coins[i]
		var count: int = result.change.get(coin, 0)
		if count == 0:
			continue
		var token: Tender = add_slot(coin, Rect2(144 + i * width, 321, width - 8, 90), true)
		token.mouse_filter = MOUSE_FILTER_IGNORE
		token.update_count(count)
		var destination: float = 222 + (i + 0.5) * 1050 / session.cash.coins.size()
		transition.parallel().tween_property(token, "position", Vector2(destination - token.size.x / 2, 623), 0.38).set_delay(0.38)
	if amount:
		transition.parallel().tween_callback(GameAudio.play_effect.bind("change")).set_delay(0.38)
	transition.tween_interval(0.12 if amount else 0.38)
	transition.tween_callback(show_score.bind(result, before))


func show_score(result: Dictionary, before: int) -> void:
	GameAudio.play_effect("score")
	state = State.SCORE
	clear_view()
	panel(Rect2(0, 70, 1280, 650), Color("100c22cc"), INK)
	panel(Rect2(320, 108, 640, 530))
	add_pause_button()
	var info: Array = RATINGS[result.grade]
	var area := Rect2(365, 133, 550, 41)
	if result.combo >= 2:
		area.size.x = 313
	formatted_line("%s   %s", [result.grade, info[0]], area, 24, info[1])
	if result.grade == "S":
		badge = ComboBadge.new(result.combo)
		add_child(badge)
	var high: bool = result.points >= 100
	if high:
		panel(Rect2(423, 186, 434, 78), Color("17454c"), MINT)
	var negative: bool = result.points < 0
	var title := "+%d" if result.points > 0 else "%d"
	if high:
		title = "★   +%d   ★"
	var points := text_line(title % result.points, Rect2(360, 185, 560, 78), 54, score_color(result.points))
	if high:
		points.add_theme_color_override("font_shadow_color", Color("39ffcc88"))
		points.add_theme_constant_override("shadow_outline_size", 6)
	var after: int = session.cash.count_of(session.wallet)
	formatted_line("錢包重量　%d → %d", [before, after], Rect2(360, 267, 560, 48), 25, MINT)
	var names := ["購物基礎分", "付款時間", "重複付款", "多餘重量", "減重獎勵"]
	var values := [100, -result.seconds, -10 * result.repeated, -5 * result.excess, 3 * result.reduced]
	for i in names.size():
		text_line(names[i], Rect2(394, 318 + 42 * i, 210, 40), 21)
		text_line("%+d" % values[i], Rect2(683, 318 + 42 * i, 180, 40), 22, MINT if values[i] >= 0 else GOLD)
	text_line("點擊略過", Rect2(530, 551, 220, 56), 20, MUTED)
	transition = create_tween()
	if result.reduced > 0:
		burst = WeightBurst.new(result.reduced, result.combo == 20)
		add_child(burst)
	points.pivot_offset = points.size / 2
	points.scale = Vector2.ONE * 0.75
	transition.tween_property(points, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if high:
		transition.tween_property(points, "scale", Vector2.ONE * 1.12, 0.14)
		transition.tween_property(points, "scale", Vector2.ONE, 0.16)
	elif negative:
		var center := points.position.x
		for offset in [-10, 9, -6, 4, -2, 0]:
			transition.tween_property(points, "position:x", center + offset, 0.05)
			var opacity := 0.45 if offset in [9, -2] else 1.0
			transition.parallel().tween_property(points, "modulate:a", opacity, 0.05)
	transition.tween_interval(0.95 if high or negative else 1.25)
	transition.tween_callback(close_window)


func _input(event: InputEvent) -> void:
	if frozen or state != State.SCORE:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if (make_input_local(event) as InputEventMouseButton).position.y >= 70:
			get_viewport().set_input_as_handled()
			skip_score()


func skip_score() -> void:
	if not frozen and state == State.SCORE:
		transition.kill()
		close_window()


func close_window() -> void:
	state = State.CLOSING
	transition = create_tween()
	transition.tween_property(self, "modulate:a", 0.0, 0.2)
	transition.tween_callback(closed.emit)


func freeze(value: bool) -> void:
	if value and state == State.PAYING:
		if not sync_clock():
			return
		for slot in wallet_slots.values() + tray_slots.values():
			slot.release_hold()
	frozen = value
	last_tick = Time.get_ticks_usec()
	if transition and transition.is_valid():
		if value:
			transition.pause()
		else:
			transition.play()
