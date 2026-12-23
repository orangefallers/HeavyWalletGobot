extends RefCounted

# The lesson only shares currency rules with a ranked round. No clock, question
# generator, profile, leaderboard or unlock state is owned by this object.
const Cash = preload("res://core/cash.gd")
const Stages = preload("res://core/stages.gd")
const PRODUCTS := [14, 18, 9]
const PRICES := [25, 80, 900]

var cash := Cash.new(Stages.DATA[0].coins)
var stalls := []
var wallet := {1000: 1, 5: 1}
var active := -1
var completed := 0
var score := 0
var step := 1
var first_result := {}


func _init() -> void:
	for i in PRODUCTS.size():
		stalls.append({
			"product": Stages.DATA[0].products[PRODUCTS[i]],
			"icon": PRODUCTS[i], "price": PRICES[i], "label": str(PRICES[i]), "sold": false,
		})


func open_payment(index: int) -> bool:
	if active != -1 or index != completed or index >= stalls.size():
		return false
	active = index
	step = maxi(2, step)
	return true


func cancel() -> void:
	active = -1


func confirm(offer: Dictionary) -> Dictionary:
	if active < 0:
		return {}
	if step == 2 and offer != {1000: 1}:
		return {}
	if step == 3 and offer != {1000: 1, 5: 1}:
		return {}
	var result := cash.settle(wallet, offer, PRICES[active], 0.0)
	if result.is_empty():
		return {}
	result.bonus = 0
	result.before = cash.count_of(wallet)
	result.after = cash.count_of(result.wallet)
	if step == 2:
		# A simulation, shown for comparison only. Leave the real purchase pending.
		first_result = result
	else:
		wallet = result.wallet.duplicate()
		score += result.points
		stalls[active].sold = true
		completed += 1
	active = -1
	return result


func finished() -> bool:
	return completed == stalls.size() and cash.value_of(wallet) == 0
