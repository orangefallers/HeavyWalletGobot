extends SceneTree

const RoundGame = preload("res://core/round.gd")
const English = preload("res://core/english.gd")
const Practice = preload("res://core/practice.gd")
const Profile = preload("res://ui/profile.gd")
const Lanes = preload("res://world/lanes.gd")

var failures := 0
var checks := 0
var prefix := "user://phase8_%d_%d_" % [OS.get_process_id(), Time.get_ticks_usec()]


func check(ok: bool, context: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)
	return ok


func _initialize() -> void:
	var history := prefix + "questions.cfg"
	var profile := prefix + "profile.cfg"
	var guest := prefix + "guest.cfg"
	check_guest(guest)
	check_ratings()
	check(check_scoring(), "scoring 驗收執行完畢")
	check(check_candidates(), "candidates 驗收執行完畢")
	check(check_lesson(), "lesson 驗收執行完畢")
	check(check_profile(profile), "profile 驗收執行完畢")
	var expected: Array = []
	for number in range(1, 5):
		check(check_routes(number), "routes 驗收執行完畢")
		for hard in [false, true]:
			check(check_session(number, hard, history, expected), "session 驗收執行完畢")
	for path in [history, profile, guest]:
		if FileAccess.file_exists(path):
			check(DirAccess.remove_absolute(path) == OK, "清理測試檔 " + path)
	print("Phase 8 checks: ", checks, ", failures: ", failures)
	quit(1 if failures else 0)


func check_ratings() -> void:
	for row in [[0, "S"], [1, "A"], [5, "A"], [6, "B"], [10, "B"], [11, "C"], [20, "C"], [21, "D"]]:
		check(RoundGame.Rating.grade(row[0]) == row[1], "評價邊界 " + str(row))
	var city := RoundGame.Cash.new(RoundGame.Stages.DATA[1].coins)
	var wallet := {500: 1, 200: 1}
	for row in [[{200: 1}, "S"], [{500: 1}, "S"], [wallet, "B"]]:
		var rating := RoundGame.Rating.new()
		var receipt := city.settle(wallet, row[0], 100, 15.9)
		check(rating.record(city, wallet, 100, receipt) == row[1], "並列最佳解與耗時 " + str(row))
	# Force selected non-S transactions by overpaying one note and getting it back.
	for scenario in [[[], 380, 120, 20], [[5, 11, 17], 62, 0, 5], [[0, 1, 2], 272, 0, 17], [[], 0, 0, 19]]:
		var game := RoundGame.new()
		game.cash = RoundGame.Cash.new(RoundGame.Stages.DATA[0].coins)
		game.wallet = {1000: 20}
		for i in 20:
			game.stalls.append({"price": 1000, "sold": false})
		for i in 20:
			check(game.open_payment(i), "連擊開啟")
			if i == 19 and scenario[3] == 19:
				game.advance(200)
				check(game.rating.pending == 342 and game.score == game.transactions, "逾時不發放")
				break
			if i == 2:
				game.cancel()
				check(game.open_payment(i), "取消再開")
			var miss: bool = scenario[0].has(i)
			var receipt := game.confirm({1000: 2 if miss else 1})
			check(receipt.grade == ("B" if miss else "S"), "重複付款評價")
			if i < 19:
				check(game.score == game.transactions and game.combo_bonus == 0, "通關前不入帳")
		check(game.combo_bonus == scenario[1] and game.perfect_bonus == scenario[2], "分段獎勵 " + str(scenario))
		check(game.rating.longest == scenario[3], "最高連擊")
		var time_bonus := 800 if game.completed == 20 else 0
		check(game.score == game.transactions + time_bonus + scenario[1] + scenario[2], "總分")
		var final_score := game.score
		check(game.confirm({1000: 1}).is_empty() and game.score == final_score, "不可重複發放")


func check_scoring() -> bool:
	var cash := RoundGame.Cash.new(RoundGame.Stages.DATA[0].coins)
	check(cash.consolidation({100: 7, 1000: 7}).warnings == {100: true}, "百元與最高面額")
	var city := RoundGame.Cash.new(RoundGame.Stages.DATA[1].coins)
	check(city.make_cash(600) == {500: 1, 100: 1}, "找零仍用最少張數")
	check(city.consolidation({200: 3}).excess == 0, "不能拆成 500 與 100")
	check(city.consolidation({200: 2, 100: 1}).excess == 2, "混合進位")
	for first in [501, 499]:
		var a := cash.settle({1000: 1}, {1000: 1}, first, 0)
		var b := cash.settle(a.wallet, a.wallet, 1000 - first, 0)
		check(a.points + b.points == (242 if first == 501 else 206), "購物順序 " + str(first))
	var wallet := {1: 5, 100: 3}
	for i in 3:
		var result := cash.settle(wallet, {100: 1}, 100, 1.99)
		check(result.excess == 4 and result.points == 82, "每筆重新計算多餘重量")
		wallet = result.wallet
	var exact := cash.settle({10: 3}, {10: 3}, 30, 0)
	var change := cash.settle({10: 3, 5: 1}, {10: 3, 5: 1}, 34, 0)
	check(exact.points == 109 and change.points == exact.points, "淨減重相同")
	# Isolate a final payment with less than a full second left.
	var game := RoundGame.new()
	game.cash = cash
	game.stalls = [{"price": 5, "sold": false}]
	game.wallet = {5: 1}
	game.open_payment(0)
	game.advance(199.5)
	var last := game.confirm(game.wallet)
	check(game.completed == 1 and game.score == -96 and last.bonus == 0, "負分仍可通關")
	var digital := RoundGame.Cash.new(RoundGame.Stages.DATA[3].coins)
	check(digital.consolidation({16: 5, 8: 2}).excess == 5, "數位世界兩組進位")
	check(digital.settle({800: 1}, {800: 1}, 720, 0).change == {80: 1}, "第四關找回 80")
	return true


func check_candidates() -> bool:
	var gen := RoundGame.Questions.new()
	gen.rng.seed = 821
	var aliases := []
	for band in gen.candidates(16000):
		for q in band:
			var parts: PackedStringArray = q.id.split(":")
			var n := int(parts[1])
			if parts[0] == "sqrt":
				check(q.price * q.price == n and q.label == "√" + str(n), q.id)
			else:
				var exponent := int(parts[2])
				var label := str(n)
				var answer := 1
				for digit in str(exponent):
					label += "⁰¹²³⁴⁵⁶⁷⁸⁹"[int(digit)]
				for i in exponent:
					answer *= n
				check(n >= 2 and exponent >= 2 and answer == q.price and label == q.label, q.id)
			if q.price == 64:
				aliases.append(q)
	check(aliases.size() == 4 and gen.draw(aliases, 2, 0, 0, false).is_empty(), "等值算式排他")
	gen.recent = [["pow:8:2"], ["pow:4:3"], ["pow:2:6", "pow:8:2"]]
	check(gen.history_weight("pow:8:2", false) == 0.0, "重複以最近一次為準")
	check(gen.history_weight("pow:4:3", false) == 0.25, "前第二局")
	check(gen.history_weight("pow:2:6", false) == 0.5, "前第三局")
	check(gen.history_weight("sqrt:4096", false) == 1.0, "新寫法")
	var limited := gen.candidates(9999)
	limited[0] = limited[0].slice(0, 3)
	gen.recent = [[limited[0][0].id]]
	check(gen.draw(limited[0], 3, 0, 0, false).is_empty(), "候選不足")
	check(gen.hard(limited).size() == 20, "受限位數允許上一局題目")
	return true


func check_routes(number: int) -> bool:
	var lanes := Lanes.new(number)
	var tag := "地圖 %d " % number
	if not check(lanes.stops.size() == 20 and lanes.shops.size() == 20, tag + "攤位數"):
		return false
	var origins := [lanes.spawn]
	for stop in lanes.stops.values():
		origins.append(lanes.graph.get_point_position(stop))
	for edge in lanes.edges:
		var a := lanes.graph.get_point_position(edge.x)
		var b := lanes.graph.get_point_position(edge.y)
		origins.append(a.lerp(b, 0.5))
	for i in 20:
		var target := lanes.graph.get_point_position(lanes.stops[i])
		var camera := lanes.camera_origin(target - Lanes.FOLLOW_ANCHOR)
		var visible_area := Rect2(camera, Lanes.VIEW)
		check(visible_area.has_point(target) and visible_area.encloses(lanes.shops[i]),
				tag + "抵達時攤位完整可見 " + str(i + 1))
		if lanes.bounds.x < Lanes.VIEW.x:
			check(camera.x * 2 == lanes.bounds.x - Lanes.VIEW.x, tag + "窄地圖置中")
		for origin in origins:
			var path := lanes.route(origin, i)
			check(not path.is_empty() and path[0] == origin and path[-1] == target,
					tag + str(origin) + " → " + str(i + 1))
		check(not lanes.graph.has_point(Lanes.TEMP), tag + "改選後清除暫時節點")
	return true


func check_session(number: int, hard: bool, history: String, expected: Array) -> bool:
	var game := RoundGame.new()
	game.questions = RoundGame.Questions.new(history)
	game.questions.rng.seed = 2100 + number * 2 + int(hard)
	var tag := "關卡 %d 困難 %s " % [number, hard]
	if not check(game.start(number, hard) == OK and game.stalls.size() == 20, tag + "開局"):
		return false
	var total := 0
	var ids := []
	var prices := {}
	var four_digits := 0
	var stage: Dictionary = RoundGame.Stages.DATA[number - 1]
	var limit: int = 9999 if hard and number != 4 else stage.cap
	for stall in game.stalls:
		check(stall.price > 0 and stall.price <= limit and not prices.has(stall.price), tag + stall.label)
		prices[stall.price] = true
		total += stall.price
		four_digits += int(stall.price >= 1000 and stall.price <= 9999)
		if hard:
			check(expected.is_empty() or not expected[0].has(stall.id), tag + stall.id)
			ids.append(stall.id)
		else:
			check(stall.label == str(stall.price), tag + "整數標價")
	check(four_digits >= (2 if hard else 1), tag + "四位數")
	if hard:
		expected.push_front(ids)
		if expected.size() > 3:
			expected.pop_back()
	check(game.wallet.get(stage.coins[0], 0) >= 1, tag + "最大面額")
	check(game.cash.value_of(game.wallet) == total and game.cash.count_of(game.wallet) == game.cash.weight(total), tag + "初始錢包")
	var initial := game.wallet.duplicate()
	var labels := game.stalls.duplicate(true)
	game.advance(80)
	game.open_payment(0)
	game.advance(1.5)
	game.cancel()
	game.advance(90)
	check(game.wallet == initial and game.stalls == labels and game.remaining == 198.5, tag + "取消")
	var points := 0
	for i in 20:
		if not check(game.open_payment(i), tag + "開啟付款 " + str(i)):
			return false
		game.advance(0.5)
		game.paused = true
		game.advance(30)
		check(game.confirm(game.wallet).is_empty(), tag + "暫停禁止成交")
		game.paused = false
		game.advance(0.75)
		check(game.confirm({}).is_empty() and game.active == i, tag + "付款不足")
		var result := game.confirm(game.wallet)
		if not check(not result.is_empty(), tag + "成交 " + str(i)):
			return false
		total -= game.stalls[i].price
		points += result.points
		check(result.seconds == 1 and result.bonus == (692 if i == 19 else 0), tag + "計時與獎勵")
		check(game.cash.value_of(game.wallet) == total and not game.open_payment(i), tag + "金額守恆與重購")
	check(total == 0 and game.completed == 20 and game.score == points + 692 + game.combo_bonus + game.perfect_bonus, tag + "通關")
	var saved := RoundGame.Questions.new(history)
	saved.load_history()
	check(saved.recent == expected, tag + "最近三局")
	check(game.start(number, hard, true) == OK, tag + "預覽重開")
	check(game.rating.pending == 0 and game.rating.longest == 0 and game.rating.counts.S == 0, "重開清空連擊")
	game.open_payment(0)
	game.advance(200)
	check(game.remaining == 0 and game.confirm(game.wallet).is_empty() and game.score == 0, tag + "逾時")
	saved.load_history()
	check(saved.recent == expected, tag + "預覽不寫入")
	return true


func check_lesson() -> bool:
	var lesson := Practice.new()
	check(not lesson.open_payment(1) and lesson.open_payment(0), "教學順序")
	lesson.cancel()
	check(lesson.open_payment(0) and lesson.confirm({1000: 1}).points == 95, "教學試付")
	check(lesson.wallet == {1000: 1, 5: 1} and lesson.score == 0 and lesson.completed == 0, "試付還原")
	lesson.step = 3
	lesson.open_payment(0)
	check(lesson.confirm({1000: 1}).is_empty(), "第二次須付 1005")
	check(lesson.confirm({1000: 1, 5: 1}).points == 100 and lesson.cash.value_of(lesson.wallet) == 980, "比較")
	lesson.step = 4
	lesson.open_payment(1)
	check(lesson.confirm({50: 1, 10: 3}).points == 112 and lesson.cash.value_of(lesson.wallet) == 900, "精準付款")
	lesson.step = 5
	lesson.open_payment(2)
	lesson.confirm(lesson.wallet)
	check(lesson.finished(), "教學歸零")
	return true


func check_guest(path: String) -> void:
	var profile := Profile.new(path)
	check(profile.nickname().is_empty(), "訪客預設無署名")
	for valid in ["", "夜市Player88", "𠮷田", "123", "中文".repeat(5), "aB3".repeat(10), "九".repeat(9) + "ABC"]:
		check(profile.set_nickname(valid) and profile.nickname() == valid, "有效暱稱 " + valid)
	check(Profile.PlayerName.inspect("夜市Player88").units == 14, "混合名稱格數")
	check(profile.set_nickname("　夜市Ｐｌａｙｅｒ８８ "), "全形英數")
	for invalid in ["一".repeat(11), "a".repeat(31), "九".repeat(9) + "ABCD", "A B", "A　B", "小明★", "👛", "A_B"]:
		check(not profile.set_nickname(invalid), "拒絕無效名稱 " + invalid)
	profile = Profile.new(path)
	check(profile.nickname() == "夜市Player88" and not profile.asked(), "正規化、重新讀取及獨立教學旗標")
	profile.record_clear(1, false, 200, 30)
	check(profile.set_nickname("開始遊戲"), "與介面文字同名")
	profile.record_clear(1, false, 150, 20)
	check(profile.set_nickname("　 "), "允許留空")
	profile.record_clear(1, false, 100, 10)
	var entries := Profile.new(path).ranks(1, false)
	if check(entries.size() == 3, "本機榜保留每次通關"):
		check(entries[0].nickname == "夜市Player88" and entries[1].nickname == "開始遊戲", "改名保留歷史署名")
		check(entries[2].nickname == "", "留空以訪客署名")


func check_profile(path: String) -> bool:
	var profile := Profile.new(path)
	check(not profile.asked() and profile.unlocked() == 1, "首次遊玩")
	check(profile.language() == "zh_TW", "預設使用繁體中文")
	profile.set_language("en")
	profile = Profile.new(path)
	check(profile.language() == "en" and not profile.asked(), "英文設定重載與首次提示分離")
	English.install(profile.language())
	for stage in RoundGame.Stages.DATA:
		for source in [stage.name] + stage.products:
			check(TranslationServer.translate(source) != source, "缺少英文翻譯 " + source)
	check(str(TranslationServer.translate("已付金額　$%d")) % 105 == "Offered  $105", "英文付款金額")
	profile.set_language("zh_TW")
	TranslationServer.set_locale(Profile.new(path).language())
	check(TranslationServer.translate("開始遊戲") == "開始遊戲", "重新切回繁體中文")
	profile.acknowledge_prompt()
	for key in ["prices", "music", "effects"]:
		check(profile.enabled(key), key + " 預設開啟")
		profile.toggle(key)
	profile = Profile.new(path)
	check(profile.asked() and not profile.tutorial_finished(), "略過不算完成")
	for key in ["prices", "music", "effects"]:
		check(not profile.enabled(key), key + " 自動保存")
	profile.complete_tutorial()
	check(profile.unlocked() == 1 and profile.ranks(1, false).is_empty(), "教學不解鎖或上榜")
	check(not profile.hard_unlocked(), "新存檔關閉困難模式")
	for stage in range(1, 5):
		for hard in [true, false]:
			var base: int = stage * 100 + int(hard) - 300
			check(profile.ranks(stage, hard).is_empty(), "榜單隔離")
			for offset in [0, -5, -1, -3, -2, -4]:
				profile.record_clear(stage, hard, base + offset, 10)
			profile.record_clear(stage, hard, base, 10.5)
			profile = Profile.new(path)
			check(profile.hard_unlocked() == (stage == 4 and not hard), "四關基本都通關後才可選困難")
			var entries := profile.ranks(stage, hard)
			if not check(entries.size() == 5, "前五名"):
				return false
			check(entries[0].points == base and entries[0].seconds == 10.5, "同分比較剩餘時間")
			check(entries[1].points == base and entries[4].points == base - 3, "擠榜")
			check(profile.unlocked() == mini(4, stage + 1), "兩種難度共用解鎖")
	# Mark the older entry so an exact tie remains observable after reload.
	var tied := profile.ranks(1, false)
	tied[0].date = "2000-01-01"
	profile.data.set_value(Profile.SCORE_TABLE, "1_0", tied)
	profile.record_clear(1, false, tied[0].points, tied[0].seconds)
	check(Profile.new(path).ranks(1, false)[0].date == "2000-01-01", "同分同秒先達成者優先")
	check(Profile.new(path).unlocked() == 4 and profile.tutorial_finished(), "進度不倒退")
	profile.data.erase_section_key(Profile.SCORE_TABLE, "4_0")
	profile.data.set_value("ranks", "4_0", [{"points": 9999, "seconds": 1, "date": "2020-01-01"}])
	check(profile.ranks(4, false).is_empty() and profile.hard_unlocked(), "舊成績保留解鎖")
	profile.record_clear(4, false, 500, 5)
	profile = Profile.new(path)
	check(profile.ranks(4, false)[0].points == 500 and profile.ranks(4, false, true)[0].points == 9999, "新舊榜分離")
	return true
