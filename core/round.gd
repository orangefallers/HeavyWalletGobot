extends RefCounted

const Rating = preload("res://core/payment_rating.gd")
const Stages = preload("res://core/stages.gd")
const Cash = preload("res://core/cash.gd")
const Questions = preload("res://core/questions.gd")

var cash
var questions = Questions.new()
var stalls := []
var wallet := {}
var remaining := 200.0
var score := 0
var transactions := 0
var rating := Rating.new()
var combo_bonus := 0
var perfect_bonus := 0
var active := -1
var elapsed := 0.0
var paused := false
var completed := 0


# Called once per new map, not when returning from a payment.
func start(stage_number: int, difficult: bool, preview := false) -> Error:
	if stage_number < 1 or stage_number > Stages.DATA.size():
		return ERR_INVALID_PARAMETER
	var stage: Dictionary = Stages.DATA[stage_number - 1]
	var money = Cash.new(stage.coins)
	if difficult:
		questions.load_history()
	var batch: Array = questions.generate(stage, difficult, money)
	if batch.is_empty():
		return ERR_CANT_CREATE
	var total := 0
	for i in batch.size():
		batch[i].product = stage.products[i]
		batch[i].sold = false
		total += batch[i].price
	cash = money
	stalls = batch
	wallet = cash.make_cash(total, questions.rng)
	remaining = 200.0
	score = 0
	transactions = 0
	rating = Rating.new()
	combo_bonus = 0
	perfect_bonus = 0
	completed = 0
	paused = false
	cancel()
	if difficult and not preview and questions.record_map(stalls) != OK:
		push_warning("無法儲存最近三局出題紀錄")
	return OK


func open_payment(index: int) -> bool:
	if paused or active != -1 or remaining <= 0 or index < 0 or index >= stalls.size():
		return false
	if stalls[index].sold:
		return false
	active = index
	elapsed = 0.0
	return true


func advance(delta: float) -> void:
	if active == -1 or paused or delta <= 0:
		return
	elapsed += minf(delta, remaining)
	remaining = maxf(0.0, remaining - delta)
	if remaining == 0:
		cancel()


func cancel() -> void:
	active = -1
	elapsed = 0.0


func confirm(offer: Dictionary) -> Dictionary:
	if paused or active == -1 or remaining <= 0:
		return {}
	var result: Dictionary = cash.settle(wallet, offer, stalls[active].price, elapsed)
	if result.is_empty():
		return {}
	result.grade = rating.record(cash, wallet, stalls[active].price, result)
	result.combo = rating.streak
	wallet = result.wallet.duplicate()
	stalls[active].sold = true
	completed += 1
	cancel()
	result.bonus = floori(remaining) * 4 if completed == stalls.size() else 0
	transactions += result.points
	if completed == Rating.PERFECT_COUNT and completed == stalls.size():
		combo_bonus = rating.pending
		if rating.streak == Rating.PERFECT_COUNT:
			perfect_bonus = Rating.PERFECT_BONUS
	score = transactions + result.bonus + combo_bonus + perfect_bonus
	return result
