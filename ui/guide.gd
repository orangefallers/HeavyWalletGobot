extends "res://ui/view.gd"

signal go_home
signal choose_difficulty

func guide(index: int, from_prompt: bool) -> void:
	var steps := [
		["走到攤位", "點擊攤位，人物會自己走過去。\n逛街和走路都不耗時。", "付款畫面能操作時才開始倒數。"],
		["先買地瓜球", "商品 25 元，手上有 1000 元和 5 元。\n只付 1000 元，店家找回 975 元。", "加上手上的 5 元，共有 10 個貨幣。"],
		["多付 5 元", "付 1005 元，店家找回 980 元。\n相同的餘額，這次只剩 9 個貨幣。", "每多一個可合併的重量，每筆交易扣 5 分。"],
		["試著剛好付清", "蜜酥雞排 80 元，可以付 50 元和三枚 10 元。\n剛好付清，錢包輕了 4 個重量。", "每淨減少一個重量加 3 分，這次加 12 分。"],
		["花光錢包", "最後用剩下的 900 元買福氣滿滿雞。\n正式關卡要在 200 秒內買完 20 件商品。", "只有付款時倒數，取消不會退回已用時間。"],
	]
	var step: Array = steps[index]
	var back: Callable = go_home.emit
	if index > 0:
		back = guide.bind(index - 1, from_prompt)
	screen(step[0], "教學預覽　／　%d  ·  5" % (index + 1), back)
	if from_prompt and index == 0:
		button("略過教學", Rect2(502, 465, 276, 52), choose_difficulty.emit)
	text_line(step[1], Rect2(176, 255, 928, 126), 27)
	text_line(step[2], Rect2(176, 399, 928, 76), 23, MINT)
	if index < steps.size() - 1:
		button("下一步  ›", Rect2(867, 548, 232, 56), guide.bind(index + 1, from_prompt), true)
	else:
		button("選擇難易度", Rect2(867, 548, 232, 56), choose_difficulty.emit, true)
	button("返回主選單", Rect2(485, 548, 278, 56), go_home.emit)
