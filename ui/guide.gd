extends "res://ui/view.gd"

signal go_home
signal choose_difficulty

const Practice = preload("res://core/practice.gd")
const Walker = preload("res://world/walker.gd")
const Snack = preload("res://ui/snack_icon.gd")
const Focus = preload("res://ui/guide_focus.gd")
const Payment = preload("res://scenes/tutorial/guide_payment.tscn")
const Tender = preload("res://ui/tender.gd")
const SHOPS := [260, 640, 1020]
const TITLES := ["走到攤位", "試著付款", "多付 5 元", "自己挑錢付款", "清空錢包"]

var practice := Practice.new()
var first_visit := false
var actor: Walker
var feet := Vector2(640, 493)
var walking := false
var message: Label
var focus_ring: Focus
var step_label: Label
var balance_label: Label
var comparison := {}
var auto_continue: Tween
var leaving := false


func begin(from_prompt: bool) -> void:
	first_visit = from_prompt
	draw_market()


func header() -> void:
	panel(Rect2(0, 0, 1280, 70), INK)
	step_label = text_line("", Rect2(20, 10, 450, 48), 23, GOLD)
	update_step()
	text_line("練習中　／　不限時", Rect2(485, 10, 310, 48), 21, MINT)
	balance_label = text_line(tr("餘額  $%d") % practice.cash.value_of(practice.wallet), Rect2(818, 10, 216, 48), 21)
	button("離開教學", Rect2(1070, 9, 178, 48), leave)


func update_step() -> void:
	step_label.text = tr("教學 %d / 5　　%s") % [practice.step, tr(TITLES[practice.step - 1])]


func draw_market(cancelled := false) -> void:
	clear_view()
	header()
	panel(Rect2(62, 111, 1156, 410), Color("171630da"))
	panel(Rect2(99, 409, 1082, 96), Color("433a54"))
	focus_ring = Focus.new()
	for i in practice.stalls.size():
		var item: Dictionary = practice.stalls[i]
		var info := "點擊前往"
		if profile.enabled("prices"):
			info = "$%d" % item.price
		if item.sold:
			info = "已購買"
		var left: int = SHOPS[i] - 148
		var shop := button("\n\n%s\n%s" % [tr(item.product), tr(info)], Rect2(left, 175, 296, 195), visit.bind(i))
		var snack := Snack.new()
		snack.mouse_filter = MOUSE_FILTER_IGNORE
		snack.index = item.icon
		snack.position = Vector2(left + 116, 192)
		add_child(snack)
		if i == practice.completed:
			focus_ring.target = shop
		else:
			shop.disabled = true
			shop.modulate = Color("a09cb8")
			snack.modulate = shop.modulate
	add_child(focus_ring)
	actor = Walker.new()
	actor.position = feet
	add_child(actor)
	panel(Rect2(62, 546, 1156, 144), INK, GOLD)
	message = text_line("", Rect2(87, 555, 1106, 120), 22)
	if cancelled:
		message.text = tr("已收回所有貨幣。正式遊戲取消就停表，已用的時間不會退回。\n點一下%s，重新練習這筆付款。") % tr(practice.stalls[practice.completed].product)
	elif practice.step == 1:
		message.text = "歡迎來到 Heavy Wallet！在時間內買完所有商品，讓錢包保持輕盈。\n把錢花完就能過關。先點一下幸福地瓜球！"
	elif practice.step == 4:
		message.text = "接下來去蜜酥雞排，試試看能不能剛好付清。"
	else:
		message.text = "最後去福氣滿滿雞，把錢包花光！"


func visit(index: int) -> void:
	if walking or index != practice.completed:
		return
	walking = true
	message.text = "走路和逛地圖都不耗時間。"
	focus_ring.target = null


func _process(delta: float) -> void:
	if not walking:
		return
	var destination := Vector2(SHOPS[practice.completed], 460)
	var waypoint := destination
	if not is_equal_approx(feet.x, destination.x):
		waypoint.y = feet.y
	var direction := feet.direction_to(waypoint)
	feet = feet.move_toward(waypoint, delta * Walker.SPEED)
	actor.position = feet
	actor.pose(direction, floori((feet.x + feet.y) / 24) % 4)
	if feet.is_equal_approx(destination):
		walking = false
		actor.pose(Vector2.UP, 0)
		open_shop()


func open_shop() -> void:
	if practice.step == 1:
		practice.step = 2
	update_step()
	var window = Payment.instantiate()
	add_child(window)
	window.closed.connect(draw_market.bind(true))
	window.reviewed.connect(review)
	window.display(practice.completed, practice, 1)
	# The full-screen payment control intercepts input above its panel.
	button("離開教學", Rect2(1070, 9, 178, 48), leave)


func review(result: Dictionary) -> void:
	match practice.step:
		2: first_purchase()
		3:
			comparison = result
			compare()
		4: independent_purchase(result)
		5:
			if practice.finished():
				complete()


func card(title: String, points: Variant = null) -> void:
	clear_view()
	header()
	panel(Rect2(122, 111, 1036, 553))
	var heading := "★  %s  ★" % title if points != null and points >= 100 else title
	text_line(heading, Rect2(150, 133, 980, 65), 34, score_color(points) if points != null else GOLD)


func first_purchase() -> void:
	var receipt := practice.first_result
	card(tr("試付 1000 元　・　%d 分") % receipt.points, receipt.points)
	text_line("找回 975 元。原本的一枚 5 元，加上店家找回的一枚……", Rect2(145, 214, 990, 51), 24)
	balance_label.text = tr("試付後  $%d") % practice.cash.value_of(receipt.wallet)
	for x in [477, 673]:
		var token := Tender.new()
		add_child(token)
		token.configure(5, Rect2(x, 296, 130, 92), true, Rect2())
		token.update_count(1)
		token.mouse_filter = MOUSE_FILTER_IGNORE
		var ring := Focus.new()
		ring.target = token
		add_child(ring)
	text_line("兩枚 5 元跟一枚 10 元一樣多，卻多占一個位置。\n這筆扣 5 分。試著多付一點，看看錢包有什麼變化。", Rect2(153, 404, 974, 104), 23)
	button("換個付法", Rect2(479, 540, 322, 68), repeat_purchase, true)


func repeat_purchase() -> void:
	practice.step = 3
	draw_market()
	open_shop()


func compare() -> void:
	card("同樣剩 980 元，哪個錢包比較輕？")
	for i in 2:
		var receipt: Dictionary = [practice.first_result, comparison][i]
		var x: int = 189 + i * 468
		var accent := score_color(receipt.points)
		panel(Rect2(x, 210, 434, 181), Color("25203d"), accent)
		text_line(tr("付 %d 元") % (1000 + i * 5), Rect2(x, 220, 434, 46), 25, accent)
		text_line(tr("找回 %d 元　共 %d 個貨幣") % [practice.cash.value_of(receipt.change), practice.cash.count_of(receipt.change)], Rect2(x, 273, 434, 42), 21)
		text_line(tr("錢包重量 %d　／　%d 分") % [receipt.after, receipt.points], Rect2(x, 321, 434, 47), 24, accent)
	text_line("鈔票和硬幣每個都算一個重量。找零本身不扣分。\n多餘重量每次結帳都會扣分，直到你把它花掉。", Rect2(163, 409, 954, 102), 23)
	button("怎麼計分？", Rect2(312, 544, 308, 65), scoring)
	button("看看扣分例子", Rect2(656, 544, 308, 65), penalty_examples, true)


func example_cash(coin: int, count: int, x: int, width: int) -> void:
	var token := Tender.new()
	add_child(token)
	token.configure(coin, Rect2(x, 262, width, 86), true, Rect2())
	token.update_count(count)
	token.mouse_filter = MOUSE_FILTER_IGNORE


func penalty_examples() -> void:
	# Illustrations only. Keep step 3 and the actual $980 wallet intact.
	card("第一關為什麼會扣分？")
	panel(Rect2(164, 202, 464, 312), Color("25203d"), GOLD)
	panel(Rect2(652, 202, 464, 312), Color("25203d"), MINT)
	text_line("進位扣分（百元鈔滿 5 張）", Rect2(169, 212, 454, 42), 25, GOLD)
	example_cash(100, 5, 182, 285)
	text_line("→", Rect2(467, 276, 47, 55), 29, PAPER)
	example_cash(500, 1, 514, 96)
	text_line("5 張 100 元能換成 1 張 500 元。\n多出 4 張，每張扣 5 分。", Rect2(170, 352, 452, 74), 19)
	text_line("多餘重量　−20 分", Rect2(170, 426, 452, 43), 24, Color("ff8e86"))
	text_line("只要還能進位，每次結帳都會再扣。", Rect2(169, 468, 454, 34), 17, MUTED)
	text_line("重複付款", Rect2(657, 212, 454, 42), 25, MINT)
	example_cash(50, 1, 705, 92)
	text_line("＋", Rect2(797, 276, 40, 55), 24)
	example_cash(10, 1, 837, 92)
	text_line("→", Rect2(929, 276, 50, 55), 29)
	example_cash(10, 1, 979, 92)
	text_line("買 50 元的商品，付 50 元加 10 元。\n剛付的 10 元又找回來了！", Rect2(658, 352, 452, 74), 19)
	text_line("重複付款　−10 分", Rect2(658, 426, 452, 43), 24, Color("ff8e86"))
	text_line("這筆只付 50 元，就能避免扣分。", Rect2(657, 468, 454, 34), 17, MUTED)
	button("回到比較", Rect2(312, 544, 308, 65), compare)
	button("繼續逛", Rect2(656, 544, 308, 65), next_shop, true)


func scoring() -> void:
	card("每筆交易怎麼計分？")
	text_line("購物基礎分　＋100　　單筆和總分都可能為負\n付款每完整秒　−1　　重複付出又找回每個　−10\n多餘重量每個　−5　　淨減少重量每個　＋3\n通關剩餘每完整秒　＋4", Rect2(155, 211, 970, 186), 24)
	text_line("正式遊戲連續獲得 S 可累積連擊獎勵，通關時最高加 500 分。", Rect2(155, 400, 970, 44), 20, GOLD)
	text_line("教學不倒數，示範得分不計時間。", Rect2(180, 454, 920, 48), 21, MINT)
	button("回到比較", Rect2(481, 540, 318, 66), compare, true)


func next_shop() -> void:
	practice.step += 1
	draw_market()


func independent_purchase(result: Dictionary) -> void:
	card(tr("蜜酥雞排　・　%d 分") % result.points, result.points)
	text_line(tr("錢包重量　%d → %d") % [result.before, result.after], Rect2(155, 220, 970, 75), 34, MINT)
	var note := tr("找回 %d 元。下一攤會沿用你現在的鈔票和硬幣。") % practice.cash.value_of(result.change)
	if result.change.is_empty():
		note = "剛好付清！錢包輕了 4 個，獎勵 12 分！"
	text_line(note, Rect2(150, 310, 980, 60), 23)
	text_line(tr("基礎 100　　重複付款 −%d　　多餘重量 −%d　　減重 ＋%d") % [result.repeated * 10, result.excess * 5, result.reduced * 3], Rect2(150, 405, 980, 58), 22, GOLD)
	button("前往最後一攤", Rect2(466, 540, 348, 68), next_shop, true)


func complete() -> void:
	profile.complete_tutorial()
	card("教學完成！")
	text_line("購買商品 3 / 3　　 剩餘金額 0 元　　 錢包重量 0", Rect2(160, 228, 960, 63), 25, MINT)
	text_line("正式關卡有 20 攤，共用 200 秒。只有付款畫面可以操作時才倒數。\n用完時間前花光錢就能過關！\n基本看整數，困難看次方或平方根。", Rect2(147, 311, 986, 173), 23)
	if first_visit:
		button("選擇難易度", Rect2(458, 540, 364, 65), continue_game, true)
		auto_continue = create_tween()
		auto_continue.tween_interval(6.0)
		auto_continue.tween_callback(continue_game)
	else:
		button("返回主選單", Rect2(312, 544, 308, 65), leave)
		button("開始遊戲", Rect2(656, 544, 308, 65), continue_game, true)


func leave() -> void:
	if leaving:
		return
	leaving = true
	if auto_continue:
		auto_continue.kill()
	go_home.emit()


func continue_game() -> void:
	if leaving:
		return
	leaving = true
	choose_difficulty.emit()
