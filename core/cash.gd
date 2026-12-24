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


# Map hints consider each denomination separately and never change the wallet.
func can_consolidate(coin: int, count: int) -> bool:
	return count > 1 and coin < coins[0] and weight(coin * count) < count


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
	var excess := count_of(after) - weight(value_of(after))
	var reduced := maxi(0, count_of(wallet) - count_of(after))
	var score := 100 - floori(seconds) - 10 * repeated - 5 * excess + 3 * reduced
	return {
		"wallet": after, "change": change, "seconds": floori(seconds),
		"repeated": repeated, "excess": excess, "reduced": reduced, "points": score,
	}
