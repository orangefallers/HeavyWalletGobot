extends "res://ui/payment.gd"

signal reviewed(result: Dictionary)

const Focus = preload("res://ui/guide_focus.gd")
enum Drill { PLACE_FIVE, TAKE_BACK, PAY_NOTE }
var drill := Drill.PLACE_FIVE
var prompt: Label
var focus_ring: Focus
var show_hint := false


func add_pause_button() -> void:
	# The lesson header provides a persistent exit instead of a pause action.
	pass


func begin_payment() -> void:
	panel(Rect2(94, 621, 1092, 86), INK, GOLD)
	prompt = text_line("", Rect2(104, 628, 1072, 70), 20)
	focus_ring = Focus.new()
	add_child(focus_ring)
	if session.step == 4:
		button("提示", Rect2(1008, 451, 180, 40), reveal_hint)
	super.begin_payment()


func sync_clock() -> bool:
	return state == State.PAYING


func _process(_delta: float) -> void:
	pass


func reveal_hint() -> void:
	show_hint = true
	refresh_offer()


func move_money(coin: int, amount: int) -> void:
	if state != State.PAYING:
		return
	if session.step == 2 and amount > 0:
		if drill == Drill.PLACE_FIVE and coin != 5:
			prompt.text = "先放入一枚 5 元，練習收回貨幣。"
			return
		if drill == Drill.TAKE_BACK:
			prompt.text = "先點付款區的 5 元收回，或按「清空」。"
			return
	super.move_money(coin, amount)


func refresh_offer() -> void:
	super.refresh_offer()
	if state != State.PAYING:
		return
	var next: Control
	match session.step:
		2:
			if drill == Drill.PLACE_FIVE and offer.has(5):
				drill = Drill.TAKE_BACK
			elif drill == Drill.TAKE_BACK and offer.is_empty():
				drill = Drill.PAY_NOTE
			if drill == Drill.PLACE_FIVE:
				prompt.text = "正式遊戲從現在開始倒數，練習時可以慢慢來。\n點一下 5 元，或把它拖進付款區。"
				next = wallet_slots[5]
			elif drill == Drill.TAKE_BACK:
				prompt.text = "還不夠。點付款區的 5 元把它收回來，也可以按「清空」。"
				next = tray_slots[5]
			elif offer.has(5):
				prompt.text = "這次只付一張 1000 元。請先收回 5 元。"
				next = tray_slots[5]
			elif offer.is_empty():
				prompt.text = "這次只放一張 1000 元，再按「確認付款」。"
				next = wallet_slots[1000]
			else:
				prompt.text = "按「確認付款」，看看店家會找回多少錢。"
				next = confirm_button
			confirm_button.disabled = next != confirm_button
		3:
			prompt.text = "同樣買 25 元的地瓜球。這次多付 5 元，試著支付 1005 元。"
			confirm_button.disabled = not (offer.has(1000) and offer.has(5))
			if not confirm_button.disabled:
				next = confirm_button
			else:
				next = wallet_slots[5 if offer.has(1000) else 1000]
		4:
			prompt.text = "試試一枚 50 元加三枚 10 元。" if show_hint else "蜜酥雞排 80 元。試試看能不能剛好付清？也可以用其他足額付法。"
		5:
			prompt.text = "最後一攤！把剩下的 900 元全部放進付款區，再確認付款。"
	focus_ring.target = next
	for slot in wallet_slots.values() + tray_slots.values():
		slot.modulate = Color.WHITE if next == null or slot == next else Color("b3adc5")


func show_change(result: Dictionary, _before: int) -> void:
	reviewed.emit(result)
