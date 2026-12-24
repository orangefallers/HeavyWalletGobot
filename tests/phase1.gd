extends SceneTree

const GameRound = preload("res://core/round.gd")
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	var money = GameRound.Cash.new(GameRound.Stages.DATA[0].coins)
	var wallet := {1000: 1, 5: 1}
	for row in [
		[25, {1000: 1}, 95], [25, wallet, 100], [5, {5: 1}, 103],
		[5, {1000: 1}, 45], [5, wallet, 93],
	]:
		var result: Dictionary = money.settle(wallet, row[1], row[0], 0)
		check(result.points == row[2], str(row))
		check(money.value_of(result.wallet) == 1005 - row[0], "金額守恆")
	check(money.settle({1000: 1}, {1000: 1}, 501, 0).points == 100, "必要找零")
	check(money.settle(wallet, {5: 2}, 5, 0).is_empty(), "庫存不足")
	check(money.settle(wallet, {5: 1}, 25, 0).is_empty(), "付款不足")
	check(money.settle(wallet, wallet, 5, 150).points == -57, "重複付款與耗時可造成負分")
	for seconds in [44, 45, 46, 50, 60]:
		var receipt := money.settle(wallet, {1000: 1}, 5, seconds)
		check(receipt.points == 45 - seconds, "分數跨越零點 " + str(seconds))
	var digital = GameRound.Cash.new(GameRound.Stages.DATA[3].coins)
	check(digital.make_cash(80) == {16: 5}, "第四關沒有 80 元")
	check(digital.weight(16000) == 10, "第四關上限")
	check(digital.weight(112) == 6, "100 + 8 + 4 個 1")
	check_generation()
	check_round()
	print("Phase 1 failures: ", failures)
	quit(1 if failures else 0)


func check_generation() -> void:
	var generator = GameRound.Questions.new()
	generator.rng.seed = 210
	for stage in GameRound.Stages.DATA:
		var money = GameRound.Cash.new(stage.coins)
		for hard_mode in [false, true]:
			for sample in 5:
				var batch: Array = generator.generate(stage, hard_mode, money)
				var total := 0
				var prices := {}
				var ids := []
				var bands := [0, 0, 0, 0]
				var roots := 0
				var tails := 0
				for item in batch:
					total += item.price
					prices[item.price] = true
					var digits: int = str(item.price).length()
					bands[mini(3, digits - 1)] += 1
					if hard_mode:
						check(generator.history_weight(item.id, false) > 0, "上一局算式")
						ids.append(item.id)
						if digits == 2:
							roots += int(item.id.begins_with("sqrt:"))
							tails += int(item.price % 10 in [1, 3, 7, 9])
				check(batch.size() == 20 and prices.size() == 20, "20 個唯一價格")
				check(money.can_open(total), "初始錢包")
				check(bands == ([3, 8, 6, 3] if hard_mode else stage.counts), "位數分布")
				if hard_mode:
					check(roots >= 4 and tails >= 2, "兩位數配額")
					generator.recent.push_front(ids)
					generator.recent.resize(mini(3, generator.recent.size()))


func check_round() -> void:
	var game = GameRound.new()
	check(game.start(1, false) == OK, "新局")
	game.advance(30)
	game.open_payment(0)
	game.advance(7)
	game.cancel()
	game.open_payment(0)
	game.paused = true
	game.advance(10)
	game.paused = false
	game.advance(4)
	check(game.remaining == 189, "暫停與取消")
	var result: Dictionary = game.confirm(game.wallet)
	check(result.seconds == 4 and not game.open_payment(0), "成交時間與防止重購")
	for i in range(1, 20):
		game.open_payment(i)
		result = game.confirm(game.wallet)
	check(result.bonus == 756 and game.cash.value_of(game.wallet) == 0, "通關獎勵")
	check(game.confirm({}).is_empty(), "不可重複結算")
	game.start(1, false)
	game.open_payment(0)
	game.advance(200)
	check(game.confirm(game.wallet).is_empty() and game.score == 0, "逾時不得成交")
