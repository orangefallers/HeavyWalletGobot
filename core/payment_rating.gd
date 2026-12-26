extends RefCounted

const Cash = preload("res://core/cash.gd")
const GRADES := ["S", "A", "B", "C", "D"]
const PERFECT_COUNT := 20
const PERFECT_BONUS := 120

var counts := {"S": 0, "A": 0, "B": 0, "C": 0, "D": 0}
var streak := 0
var longest := 0
var pending := 0


static func grade(gap: int) -> String:
	if gap == 0:
		return "S"
	if gap <= 5:
		return "A"
	if gap <= 10:
		return "B"
	if gap <= 20:
		return "C"
	return "D"


func record(cash: Cash, wallet: Dictionary, price: int, receipt: Dictionary) -> String:
	# The lightest possible final wallet bounds the reduction bonus. The
	# bound is attainable: keep the intersection with canonical change for
	# the final balance, and offer everything else. The missing subset is
	# itself canonical (otherwise substituting a better or lexicographically
	# preferred subset improves the whole). Thus no repeats or excess.
	var minimum: int = cash.weight(cash.value_of(wallet) - price)
	var best := Cash.strategy_points(0, 0, maxi(0, cash.count_of(wallet) - minimum))
	var gap: int = best - (receipt.points + receipt.seconds)
	assert(gap >= 0)
	var rank := grade(gap)
	counts[rank] += 1
	if rank == "S":
		streak += 1
		longest = maxi(longest, streak)
		pending += 2 * (streak - 1)
	else:
		streak = 0
	return rank
