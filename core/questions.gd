extends RefCounted

const HISTORY_PATH := "user://heavy_wallet_questions.cfg"
var recent: Array = []
var rng := RandomNumberGenerator.new()
var storage_path: String


func _init(path: String = HISTORY_PATH) -> void:
	storage_path = path


func load_history() -> void:
	recent.clear()
	var config := ConfigFile.new()
	if config.load(storage_path) == OK:
		var saved = config.get_value("hard", "recent", [])
		if saved is Array:
			for group in saved.slice(0, 3):
				if group is Array and group.size() == 20:
					recent.append(group)


func record_map(questions: Array) -> Error:
	var ids := []
	for question in questions:
		ids.append(question.id)
	recent.push_front(ids)
	if recent.size() > 3:
		recent.pop_back()
	var config := ConfigFile.new()
	config.set_value("hard", "recent", recent)
	return config.save(storage_path)


func history_weight(id: String, relaxed: bool) -> float:
	for i in recent.size():
		if recent[i].has(id):
			if i == 0:
				return 0.125 if relaxed else 0.0
			return 0.25 if i == 1 else 0.5
	return 1.0


func basic(stage: Dictionary) -> Array:
	var prices := {}
	var lower := 1
	for band in 4:
		for slot in stage.counts[band]:
			var upper: int = stage.cap if band == 3 else lower * 10 - 1
			if band == 3 and slot == 0:
				upper = mini(upper, 9999)
			var price := rng.randi_range(lower, upper)
			while prices.has(price):
				price = rng.randi_range(lower, upper)
			prices[price] = {"price": price, "label": str(price)}
		lower *= 10
	return prices.values()


func candidates(limit: int) -> Array:
	var bands := [[], [], [], [], []]
	var roots := {150: true, 200: true, 250: true, 300: true}
	for n in range(2, 101):
		roots[n] = true
	var base := 2
	while base * base <= limit:
		var price := base * base
		var exponent := 2
		while price <= limit:
			var label := str(base)
			for digit in str(exponent):
				label += "⁰¹²³⁴⁵⁶⁷⁸⁹"[int(digit)]
			bands[str(price).length() - 1].append({
				"price": price, "label": label, "id": "pow:%d:%d" % [base, exponent],
			})
			if price <= 300:
				roots[price] = true
			price *= base
			exponent += 1
		base += 1
	for answer in roots:
		var square: int = answer * answer
		bands[str(answer).length() - 1].append({
			"price": answer, "label": "√" + str(square), "id": "sqrt:" + str(square),
		})
	return bands


# Backtrack within a digit band. Distinct bands never share an answer.
func draw(pool: Array, left: int, roots: int, tails: int, relaxed: bool) -> Array:
	if left == 0:
		return []
	var choices := []
	var weights := PackedFloat32Array()
	for q in pool:
		if roots == left and not q.id.begins_with("sqrt:"):
			continue
		if tails == left and not (q.price % 10 in [1, 3, 7, 9]):
			continue
		var w := history_weight(q.id, relaxed)
		if w > 0:
			choices.append(q)
			weights.append(w)
	while not choices.is_empty():
		var idx := rng.rand_weighted(weights)
		var pick: Dictionary = choices.pop_at(idx)
		weights.remove_at(idx)
		if left == 1:
			return [pick]
		var rest := pool.filter(func(q): return q.price != pick.price)
		var next_roots := roots - int(pick.id.begins_with("sqrt:"))
		var next_tails := tails - int(pick.price % 10 in [1, 3, 7, 9])
		var more := draw(rest, left - 1, next_roots, next_tails, relaxed)
		if not more.is_empty():
			return [pick] + more
	return []


func hard(bands: Array) -> Array:
	var five := int(not bands[4].is_empty() and rng.randf() < 0.5)
	var counts := [3, 8, 6, 3 - five, five]
	var result := []
	for i in bands.size():
		if counts[i] == 0:
			continue
		var roots := 4 if i == 1 else 0
		var tails := 2 if i == 1 else 0
		var group := draw(bands[i], counts[i], roots, tails, false)
		if group.is_empty():
			group = draw(bands[i], counts[i], roots, tails, true)
		if group.is_empty():
			return []
		result.append_array(group)
	return result


func generate(stage: Dictionary, difficult: bool, cash) -> Array:
	var bands := candidates(16000 if stage.cap == 16000 else 9999) if difficult else []
	for attempt in 128:
		var result := hard(bands) if difficult else basic(stage)
		var total := 0
		for q in result:
			total += q.price
		if result.size() != 20 or not cash.can_open(total):
			continue
		for i in range(19, 0, -1):
			var j := rng.randi_range(0, i)
			var temp = result[i]
			result[i] = result[j]
			result[j] = temp
		return result
	return []
