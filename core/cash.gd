extends RefCounted

# Wallets are dictionaries keyed by integer denomination, with integer counts.
var coins: Array
var minimum := PackedInt32Array([0])


func _init(denominations: Array) -> void:
	coins = denominations.duplicate()


func weight(amount: int) -> int:
	for value in range(minimum.size(), amount + 1):
		var best: int = value
		for coin in coins:
			if coin <= value:
				best = mini(best, 1 + minimum[value - coin])
		minimum.append(best)
	return minimum[amount]


# Simulate merges on a copy. Each step consumes original pieces first, so
# warnings never refer to a denomination absent from the actual wallet.
func consolidation(wallet: Dictionary) -> Dictionary:
	var stock := wallet.duplicate()
	var warnings := {}
	for i in range(coins.size() - 1, 0, -1):
		var coin: int = coins[i]
		var target: int = coins[i - 1]
		# In Taipei, 200 and 500 are not divisible. Resolve both inputs
		# together before continuing the 500 -> 1000 -> 2000 chain.
		if coin == 100 and target == 200:
			_merge_taipei(stock, warnings)
		elif coin != 200 or target != 500:
			_merge_groups(stock, warnings, coin, target)
	for coin in warnings.keys():
		if wallet.get(coin, 0) == 0:
			warnings.erase(coin)
	return {"excess": count_of(wallet) - count_of(stock), "warnings": warnings}


func _merge_taipei(stock: Dictionary, warnings: Dictionary) -> void:
	var hundreds: int = stock.get(100, 0)
	var twos: int = stock.get(200, 0)
	# Any 1000 made of hundreds and twos consumes five pairs' worth.
	# Reserve one original hundred for a possible leftover 500 before
	# pairing the rest. An even number of hundreds can leave one unused.
	var remainder := (100 * hundreds + 200 * twos) % 1000
	if hundreds > 0 and remainder >= 500:
		var used_twos := mini(2, twos)
		stock[200] = twos - used_twos
		stock[100] = hundreds - (5 - 2 * used_twos)
		stock[500] = stock.get(500, 0) + 1
		warnings[100] = true
		if used_twos > 0:
			warnings[200] = true
	_merge_groups(stock, warnings, 100, 200)
	_merge_groups(stock, warnings, 200, 1000)


func _merge_groups(stock: Dictionary, warnings: Dictionary, coin: int, target: int) -> void:
	assert(target % coin == 0)
	@warning_ignore("integer_division")
	var size := target / coin
	var count: int = stock.get(coin, 0)
	if count >= size:
		stock[coin] = count % size
		@warning_ignore("integer_division")
		stock[target] = stock.get(target, 0) + count / size
		warnings[coin] = true


func can_open(amount: int) -> bool:
	var largest: int = coins[0]
	return amount >= largest and weight(amount) == 1 + weight(amount - largest)


# Descending tie break for change. Only initial wallets randomize optimal ties.
func make_cash(amount: int, opening_rng: RandomNumberGenerator = null) -> Dictionary:
	var result := {}
	if opening_rng != null:
		if not can_open(amount):
			return {}
		result[coins[0]] = 1
		amount -= coins[0]
	while amount > 0:
		var options := []
		for coin in coins:
			if coin <= amount and weight(amount) == weight(amount - coin) + 1:
				options.append(coin)
				if opening_rng == null:
					break
		var index := 0 if opening_rng == null else opening_rng.randi_range(0, options.size() - 1)
		var chosen: int = options[index]
		result[chosen] = result.get(chosen, 0) + 1
		amount -= chosen
	return result


func value_of(cash: Dictionary) -> int:
	var total := 0
	for coin in cash:
		total += coin * cash[coin]
	return total


func count_of(cash: Dictionary) -> int:
	var total := 0
	for count in cash.values():
		total += count
	return total


static func strategy_points(repeated: int, excess: int, reduced: int) -> int:
	return 100 - 10 * repeated - 5 * excess + 3 * reduced


# Pure settlement: invalid offers cannot modify inventory.
func settle(wallet: Dictionary, offer: Dictionary, price: int, seconds: float) -> Dictionary:
	if price <= 0 or seconds < 0:
		return {}
	var after := wallet.duplicate()
	for coin in offer:
		var count = offer[coin]
		if typeof(coin) != TYPE_INT or not coins.has(coin) or typeof(count) != TYPE_INT:
			return {}
		if count < 0 or count > wallet.get(coin, 0):
			return {}
		after[coin] = wallet.get(coin, 0) - count
	var paid := value_of(offer)
	if paid < price:
		return {}
	var change := make_cash(paid - price)
	var repeated := 0
	for coin in change:
		after[coin] = after.get(coin, 0) + change[coin]
		repeated += mini(offer.get(coin, 0), change[coin])
	var excess: int = consolidation(after).excess
	var reduced := maxi(0, count_of(wallet) - count_of(after))
	var score := strategy_points(repeated, excess, reduced) - floori(seconds)
	return {
		"wallet": after, "change": change, "seconds": floori(seconds),
		"repeated": repeated, "excess": excess, "reduced": reduced, "points": score,
	}
