extends SceneTree

const GameRound = preload("res://core/round.gd")
const Tender = preload("res://ui/tender.gd")
# First count that makes one larger piece, zero for the largest.
const LIMITS := [
	{1000: 0, 500: 2, 100: 5, 50: 2, 10: 5, 5: 2, 1: 5},
	{2000: 0, 1000: 2, 500: 2, 200: 5, 100: 2, 50: 2, 10: 5, 5: 2, 1: 5},
	{10000: 0, 5000: 2, 1000: 5, 500: 2, 100: 5, 50: 2, 10: 5, 5: 2, 1: 5},
	{1600: 0, 800: 2, 80: 10, 16: 5, 8: 2, 1: 8},
]
var failures := 0
var checks := 0
var memo := {}


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 10:
			push_error(label)


func verify(game, hud, wallet: Dictionary, excess: int, red: Array) -> void:
	# Pay one extra top note exactly. Net reduction +3 and time -2.
	var top: int = game.cash.coins[0]
	var before := wallet.duplicate()
	before[top] = before.get(top, 0) + 1
	var receipt: Dictionary = game.cash.settle(before, {top: 1}, top, 2.9)
	check(receipt.excess == excess and receipt.points == 101 - 5 * excess, str(wallet))
	game.wallet = receipt.wallet
	hud.refresh(game)
	for slot in hud.inventory:
		check(slot.warning == red.has(slot.coin) and slot.count == wallet.get(slot.coin, 0),
				"HUD %s %d" % [wallet, slot.coin])


# Independent oracle. Partition hundreds into single legal outputs, taking
# the largest remaining input first and trying every way to fill its group.
func min_outputs(a: int, b: int, c: int, d: int) -> int:
	var key := Vector4i(a, b, c, d)
	if memo.has(key):
		return memo[key]
	var best := a + b + c + d
	for tens in range(mini(d, 2), int(d > 0) - 1, -1):
		for fives in range(mini(c, 4 - 2 * tens), int(d == 0 and c > 0) - 1, -1):
			var base := 10 * tens + 5 * fives
			for twos in range(mini(b, floori((20 - base) / 2.0)), int(base == 0 and b > 0) - 1, -1):
				for target in [1, 2, 5, 10, 20]:
					var ones: int = target - base - 2 * twos
					if ones >= 0 and ones <= a:
						best = mini(best, 1 + min_outputs(a - ones, b - twos, c - fives, d - tens))
	memo[key] = best
	return best


func _initialize() -> void:
	for i in LIMITS.size():
		var game := GameRound.new()
		game.cash = GameRound.Cash.new(GameRound.Stages.DATA[i].coins)
		var hud = load("res://ui/hud.gd").new()
		hud.configure(i + 1, false, game)
		check(game.cash.coins == LIMITS[i].keys(), "面額 %d" % (i + 1))
		for coin in LIMITS[i]:
			check(Tender.COLORS.has(coin), "顏色 %d" % coin)
			var limit: int = LIMITS[i][coin]
			if limit == 0:
				verify(game, hud, {coin: 25}, 0, [])
				continue
			verify(game, hud, {coin: limit - 1}, 0, [])
			verify(game, hud, {coin: limit}, limit - 1, [coin])
			verify(game, hud, {coin: limit + 1}, limit - 1, [coin])
		match i:
			0:
				verify(game, hud, {1: 5, 5: 1, 10: 4}, 9, [1, 5, 10])
			1:
				verify(game, hud, {200: 2, 100: 2}, 2, [200, 100])
				verify(game, hud, {200: 3}, 0, [])
				verify(game, hud, {200: 2, 100: 1}, 2, [200, 100])
				verify(game, hud, {200: 5, 100: 1}, 4, [200])
				verify(game, hud, {200: 7, 100: 1, 500: 1}, 8, [200, 100, 500])
				for a in 11:
					for b in 11:
						for c in 5:
							for d in 3:
								var stock := {100: a, 200: b, 500: c, 1000: d}
								check(game.cash.consolidation(stock).excess == a + b + c + d - min_outputs(a, b, c, d), str(stock))
			2:
				verify(game, hud, {1000: 4, 500: 2, 5000: 1}, 6, [1000, 500, 5000])
			3:
				verify(game, hud, {16: 4, 8: 1, 1: 8}, 12, [16, 8, 1])
				verify(game, hud, {16: 50}, 49, [16])
		hud.free()
	print("Consolidation checks: ", checks, ", failures: ", failures)
	quit(1 if failures else 0)
